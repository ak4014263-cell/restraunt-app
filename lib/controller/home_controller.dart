import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:restaurant/controller/wallet_controller.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/services/socket_service.dart';
import 'package:restaurant/models/order_model.dart';
import 'package:restaurant/models/tax_model.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/models/vendor_model.dart';
import 'package:restaurant/service/audio_player_service.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class HomeController extends GetxController with WidgetsBindingObserver {
  RxBool isLoading = true.obs;

  /// Bumped to rebuild the tab controller when we jump to a tab from code.
  RxInt tabEpoch = 0.obs;
  Timer? _pollTimer;

  /// Jump to the New tab and reload orders (used when a notification is tapped).
  Future<void> showNewOrders() async {
    selectedTabIndex.value = 0;
    tabEpoch.value++;
    await refreshOrdersNow(playSoundIfNew: false);
  }

  Rx<TextEditingController> estimatedTimeController = TextEditingController().obs;

  RxInt selectedTabIndex = 0.obs;

  Set<String> _knownNewOrderIds = <String>{};
  bool _applyingOrders = false;
  int _lastCompletedOrderCount = 0;
  bool _hasCompletedSnapshot = false;

  @override
  void onInit() {
    getUserProfile();
    WidgetsBinding.instance.addObserver(this);
    // Safety net: poll so the board stays current even if a socket event is missed.
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      refreshOrdersNow(playSoundIfNew: true);
    });
    super.onInit();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SocketService().ensureConnected();
      refreshOrdersNow(playSoundIfNew: true);
    }
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    SocketService().off('order.updated');
    super.onClose();
  }

  RxList<OrderModel> allOrderList = <OrderModel>[].obs;
  RxList<OrderModel> newOrderList = <OrderModel>[].obs;
  RxList<OrderModel> acceptedOrderList = <OrderModel>[].obs;
  RxList<OrderModel> completedOrderList = <OrderModel>[].obs;
  RxList<OrderModel> rejectedOrderList = <OrderModel>[].obs;
  RxList<OrderModel> cancelledOrderList = <OrderModel>[].obs;

  Rx<UserModel> userModel = UserModel().obs;
  Rx<VendorModel> vendermodel = VendorModel().obs;

  Future<void> getUserProfile({Map<String, dynamic>? location}) async {
    await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid()).then(
      (value) {
        if (value != null) {
          userModel.value = value;
        }
      },
    );

    if (location != null) {
      await getProductTax(
        latitude: location['lat'],
        longitude: location['lng'],
      );
    }

    if (userModel.value.vendorID != null || userModel.value.vendorID?.isNotEmpty == true) {
      await FireStoreUtils.getVendorById(userModel.value.vendorID!).then(
        (vender) async {
          if (vender?.id != null) {
            vendermodel.value = vender!;
          }
        },
      );
    }

    await getOrder();
    isLoading.value = false;
  }

  Future<void> getProductTax({required double latitude, required double longitude}) async {
    await FireStoreUtils.getTaxList(latitude, longitude).then((value) {
      if (value != null) {
        Constant.taxProductList = value.where((TaxModel taxModel) => taxModel.scope == "product" && taxModel.enable == true).toList();
      }
    });
  }

  RxList<UserModel> driverUserList = <UserModel>[].obs;
  Rx<UserModel> selectDriverUser = UserModel().obs;
  Future<void> getAllDriverList() async {
    await FireStoreUtils.getAvalibleDrivers().then(
      (value) {
        driverUserList.value = value;
      },
    );
    isLoading.value = false;
  }

  /// Bound live board so historical orders are not streamed forever.
  /// Uses existing vendorID+createdAt index (no new composite required).
  static const int _liveOrderLimit = 100;

  Future<void> getOrder() async {
    final vendorId = Constant.userModel?.vendorID ?? userModel.value.vendorID;
    if (vendorId == null || vendorId.isEmpty) {
      return;
    }

    SocketService().off('order.updated');
    SocketService().onOrderUpdate((_) {
      refreshOrdersNow(playSoundIfNew: true);
    });
    await refreshOrdersNow(playSoundIfNew: true);
  }

  /// One-shot refresh used after reject/FCM so UI paints even if TabBarView was stale.
  Future<void> refreshOrdersNow({bool playSoundIfNew = false}) async {
    final vendorId = Constant.userModel?.vendorID ?? userModel.value.vendorID;
    if (vendorId == null || vendorId.isEmpty) return;
    try {
      final api = ApiService();
      final response = await api.get(
        ApiConfig.orders,
        queryParams: {'vendorID': vendorId, 'limit': '$_liveOrderLimit'},
      );
      if (api.isSuccess(response)) {
        final data = api.parseResponse(response);
        final list = data['items'] ?? data['data'] ?? data['orders'] ?? data;
        if (list is List) {
          final docs = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          await _applyOrderDocs(docs, playSoundIfNew: playSoundIfNew);
        }
      }
    } catch (e, st) {
      log('HomeController.refreshOrdersNow: $e\n$st');
    }
  }

  Future<void> _applyOrderDocs(
    List<Map<String, dynamic>> docs, {
    required bool playSoundIfNew,
  }) async {
    if (_applyingOrders) return;
    _applyingOrders = true;
    try {
      final List<OrderModel> nextAll = [];
      final Set<String> hydratedReady = {};
      final Set<String> hydratedHandover = {};
      for (final element in docs) {
        try {
          final order = OrderModel.fromJson(element);
          nextAll.add(order);
          final orderId = order.id?.toString() ?? '';
          if (orderId.isNotEmpty) {
            final pd = element['partnerData'] is Map ? element['partnerData'] as Map : null;
            final hasReadyAt = pd != null && pd['readyAt'] != null && pd['readyAt'].toString().isNotEmpty;
            final hasHandoverAt = pd != null && pd['handoverAt'] != null && pd['handoverAt'].toString().isNotEmpty;
            // "Order Shipped" now means the driver picked it up, which is BEFORE the restaurant's handover.
            final isPastHandoverStatus = order.status == Constant.orderInTransit || order.status == Constant.orderCompleted;
            if (hasReadyAt || isPastHandoverStatus) {
              hydratedReady.add(orderId);
            }
            if (hasHandoverAt || isPastHandoverStatus) {
              hydratedHandover.add(orderId);
            }
          }
        } catch (e, st) {
          log('HomeController skip bad order ${element['id']}: $e\n$st');
        }
      }
      readyOrderIds.addAll(hydratedReady);
      handoverOrderIds.addAll(hydratedHandover);

      final nextNew =
          nextAll.where((p0) => p0.status == Constant.orderPlaced).toList();
      final nextAccepted = nextAll
          .where((p0) =>
              p0.status == Constant.orderAccepted ||
              p0.status == Constant.driverAccepted ||
              p0.status == Constant.driverPending ||
              p0.status == Constant.driverRejected ||
              p0.status == Constant.orderShipped ||
              p0.status == Constant.orderInTransit ||
              p0.status == Constant.noRiderAvailable)
          .toList();
      final nextCompleted =
          nextAll.where((p0) => p0.status == Constant.orderCompleted).toList();
      final nextRejected =
          nextAll.where((p0) => p0.status == Constant.orderRejected).toList();
      final nextCancelled =
          nextAll.where((p0) => p0.status == Constant.orderCancelled).toList();

      // Fresh list refs so GetX always notifies (assignAll alone can miss TabBarView).
      allOrderList.value = List<OrderModel>.from(nextAll);
      newOrderList.value = List<OrderModel>.from(nextNew);
      acceptedOrderList.value = List<OrderModel>.from(nextAccepted);
      completedOrderList.value = List<OrderModel>.from(nextCompleted);
      rejectedOrderList.value = List<OrderModel>.from(nextRejected);
      cancelledOrderList.value = List<OrderModel>.from(nextCancelled);
      newOrderList.refresh();
      acceptedOrderList.refresh();
      update();

      final currentCompletedCount = nextCompleted.length;
      if (_hasCompletedSnapshot && currentCompletedCount > _lastCompletedOrderCount && Get.isRegistered<WalletController>()) {
        Get.find<WalletController>().getWalletTransaction(false);
      }
      _lastCompletedOrderCount = currentCompletedCount;
      _hasCompletedSnapshot = true;

      final currentNewIds = nextNew
          .map((e) => e.id?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();
      final hasBrandNew =
          currentNewIds.any((id) => !_knownNewOrderIds.contains(id));
      _knownNewOrderIds = currentNewIds;

      if (playSoundIfNew) {
        SchedulerBinding.instance.addPostFrameCallback((_) async {
          if (nextNew.isNotEmpty) {
            if (hasBrandNew && nextNew.every((element) => element.scheduleTime == null)) {
              await AudioPlayerService.playSound(true);
            }
          } else {
            await AudioPlayerService.playSound(false);
          }
        });
      }
    } finally {
      _applyingOrders = false;
    }
  }

  final RxSet<String> readyOrderIds = <String>{}.obs;
  final RxSet<String> handoverOrderIds = <String>{}.obs;
  final RxString busyOrderActionId = ''.obs;

  Future<void> markOrderReady(String orderId) async {
    if (orderId.isEmpty || readyOrderIds.contains(orderId) || busyOrderActionId.value == orderId) {
      return;
    }
    busyOrderActionId.value = orderId;
    try {
      final res = await ApiService().post(ApiConfig.orderReady(orderId), {});
      if (ApiService().isSuccess(res)) {
        readyOrderIds.add(orderId);
        ShowToastDialog.showToast("Order marked ready");
        await refreshOrdersNow(playSoundIfNew: false);
      } else {
        ShowToastDialog.showToast(ApiService().getErrorMessage(res));
      }
    } catch (e) {
      ShowToastDialog.showToast("Failed to mark order ready");
    } finally {
      busyOrderActionId.value = '';
    }
  }

  Future<void> markOrderHandover(String orderId) async {
    if (orderId.isEmpty ||
        !readyOrderIds.contains(orderId) ||
        handoverOrderIds.contains(orderId) ||
        busyOrderActionId.value == orderId) {
      return;
    }
    busyOrderActionId.value = orderId;
    try {
      final res = await ApiService().post(ApiConfig.orderHandover(orderId), {});
      if (ApiService().isSuccess(res)) {
        handoverOrderIds.add(orderId);
        ShowToastDialog.showToast("Order handed over");
        await refreshOrdersNow(playSoundIfNew: false);
      } else {
        ShowToastDialog.showToast(ApiService().getErrorMessage(res));
      }
    } catch (e) {
      ShowToastDialog.showToast("Failed to mark order handover");
    } finally {
      busyOrderActionId.value = '';
    }
  }
}
