import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/models/conversation_model.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/services/socket_service.dart';
import 'package:restaurant/utils/fire_store_utils.dart';
import 'package:restaurant/utils/preferences.dart';
import 'package:restaurant/utils/timestamp.dart';
import 'package:uuid/uuid.dart';

class HelpSupportController extends GetxController {
  Rx<TextEditingController> messageController = TextEditingController().obs;
  Rx<UserModel> userModel = UserModel().obs;
  Rx<ScrollController> scrollController = ScrollController().obs;
  RxList<ConversationModel> messages = <ConversationModel>[].obs;
  RxBool isLoading = true.obs;
  RxString threadId = "".obs;
  Future<String?>? _threadFuture;

  @override
  void onInit() {
    _initChat();
    SocketService().onChatMessage((data) {
      final uid = FireStoreUtils.getCurrentUid();
      if (data is Map<String, dynamic> &&
          ((threadId.value.isNotEmpty && data['threadId'] == threadId.value) ||
              data['receiverId'] == uid ||
              data['senderId'] == uid)) {
        messages.insert(0, ConversationModel.fromJson(data));
      }
    });
    super.onInit();
  }

  Future<void> _initChat() async {
    await setPref();
    await _ensureThreadId();
    await setSeen();
    await fetchMessages();
  }

  Future<String?> _ensureThreadId() {
    if (threadId.value.isNotEmpty) {
      return Future.value(threadId.value);
    }
    if (_threadFuture != null) {
      return _threadFuture!;
    }
    _threadFuture = () async {
      try {
        final api = ApiService();
        final response = await api.post(ApiConfig.chatThreads, {'with': 'admin'});
        if (api.isSuccess(response)) {
          final data = api.parseResponse(response);
          final id = data['id']?.toString() ?? data['threadId']?.toString();
          if (id != null && id.isNotEmpty) {
            threadId.value = id;
            return id;
          }
        }
      } catch (_) {}
      return null;
    }().whenComplete(() => _threadFuture = null);
    return _threadFuture!;
  }

  Future<void> fetchMessages() async {
    final id = await _ensureThreadId();
    if (id == null || id.isEmpty) {
      isLoading.value = false;
      return;
    }
    try {
      final api = ApiService();
      final response = await api.get(ApiConfig.chatMessagesById(id));
      if (api.isSuccess(response)) {
        final decoded = jsonDecode(response.body);
        final list = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? decoded['messages']) : null);
        if (list is List) {
          messages.assignAll(list.map((e) => ConversationModel.fromJson(Map<String, dynamic>.from(e))).toList());
        }
      }
    } catch (_) {}
    isLoading.value = false;
  }

  @override
  void onClose() {
    SocketService().off('chat.message');
    FireStoreUtils.stopSeenListener();
    super.onClose();
  }

  Future<void> setPref() async {
    await Preferences.setBoolean(Preferences.isClickOnNotification, false);
  }

  Future<void> setSeen() async {
    final id = await _ensureThreadId();
    if (id != null && id.isNotEmpty) {
      try {
        await ApiService().post(ApiConfig.chatSeenById(id), {});
      } catch (_) {}
    }
    final uid = FireStoreUtils.getCurrentUid();
    if (uid.isNotEmpty) {
      await FireStoreUtils.getUserProfile(uid).then((value) {
        if (value?.id != null) {
          userModel.value = value!;
        }
      });
    }
  }

  Future<void> sendMessage({required String message, Url? url, required String videoThumbnail, required String messageType}) async {
    final id = await _ensureThreadId();
    final uid = userModel.value.id ?? FireStoreUtils.getCurrentUid();

    ConversationModel conversationModel = ConversationModel(
        id: const Uuid().v4(),
        message: message,
        senderId: uid,
        receiverId: Constant.adminType,
        createdAt: Timestamp.now(),
        url: url,
        orderId: null,
        messageType: messageType,
        videoThumbnail: videoThumbnail,
        seen: false);

    if (url != null) {
      if (url.mime.contains('image')) {
        conversationModel.message = "sent an image";
      } else if (url.mime.contains('video')) {
        conversationModel.message = "sent an Video";
      } else if (url.mime.contains('audio')) {
        conversationModel.message = "Sent a voice message";
      }
    }

    messages.insert(0, conversationModel);
    if (id != null && id.isNotEmpty) {
      await FireStoreUtils.addChat(conversationModel, threadId: id);
    }
    Timer(const Duration(milliseconds: 500), () {
      if (scrollController.value.hasClients) {
        scrollController.value.jumpTo(scrollController.value.position.minScrollExtent);
      }
    });
  }
}
