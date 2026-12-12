import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/send_notification.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/conversation_model.dart';
import 'package:restaurant/models/inbox_model.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/services/socket_service.dart';
import 'package:restaurant/utils/fire_store_utils.dart';
import 'package:restaurant/utils/timestamp.dart';
import 'package:uuid/uuid.dart';

class ChatController extends GetxController {
  Rx<TextEditingController> messageController = TextEditingController().obs;

  Rx<ScrollController> scrollController = ScrollController().obs;

  @override
  void onInit() {
    if (scrollController.value.hasClients) {
      Timer(const Duration(milliseconds: 500), () => scrollController.value.jumpTo(scrollController.value.position.minScrollExtent));
    }
    getArgument();
    super.onInit();
  }

  RxBool isLoading = true.obs;
  RxString orderId = "".obs;
  RxString threadId = "".obs;
  RxString receivedId = "".obs;
  RxString receivedName = "".obs;
  RxString receivedProfileUrl = "".obs;
  RxString senderId = "".obs;
  RxString senderName = "".obs;
  RxString senderProfileUrl = "".obs;
  RxString token = "".obs;
  RxString chatType = "".obs;
  RxString sectionType = "".obs;
  Rx<UserModel?> receiverUser = UserModel().obs;
  RxList<ConversationModel> messages = <ConversationModel>[].obs;

  Future<void> getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      sectionType.value = argumentData['sectionType'] ?? '';
      orderId.value = argumentData['orderId'] ?? '';
      threadId.value = argumentData['threadId'] ?? '';
      receivedId.value = argumentData['receivedId'] ?? '';
      receivedName.value = argumentData['receivedName'] ?? '';
      receivedProfileUrl.value = argumentData['receivedProfileUrl'] ?? "";
      senderId.value = argumentData['senderId'] ?? '';
      senderName.value = argumentData['senderName'] ?? '';
      senderProfileUrl.value = argumentData['senderProfileUrl'] ?? "";
      token.value = argumentData['token'] ?? '';
      chatType.value = argumentData['chatType'] ?? '';
      if (receivedId.value != 'admin') {
        receiverUser.value = await FireStoreUtils.getUserProfile(receivedId.value);
      }
    }
    await _ensureThreadId();
    await fetchMessages();
    SocketService().onChatMessage((data) {
      if (data is Map<String, dynamic> &&
          ((threadId.value.isNotEmpty && data['threadId'] == threadId.value) ||
              (orderId.value.isNotEmpty && data['orderId'] == orderId.value))) {
        messages.insert(0, ConversationModel.fromJson(data));
      }
    });
    ShowToastDialog.closeLoader();
    setSeen();

    isLoading.value = false;
  }

  String get _withParty {
    if (chatType.value == 'driver' || chatType.value == Constant.userRoleDriver) {
      return 'driver';
    }
    return 'customer';
  }

  Future<void> _ensureThreadId() async {
    if (threadId.value.isNotEmpty || orderId.value.isEmpty) return;
    final resolved = await FireStoreUtils.openChatThread(
      orderId: orderId.value,
      withParty: _withParty,
    );
    if (resolved != null && resolved.isNotEmpty) {
      threadId.value = resolved;
    }
  }

  Future<void> fetchMessages() async {
    await _ensureThreadId();
    if (threadId.value.isEmpty) return;
    try {
      final api = ApiService();
      final response = await api.get(ApiConfig.chatMessagesById(threadId.value));
      if (api.isSuccess(response)) {
        final decoded = jsonDecode(response.body);
        final list = decoded is List ? decoded : (decoded is Map ? (decoded['items'] ?? decoded['data'] ?? decoded['messages']) : null);
        if (list is List) {
          messages.assignAll(list.map((e) => ConversationModel.fromJson(Map<String, dynamic>.from(e))).toList());
        }
      }
    } catch (e) {
      log("fetchMessages error: $e");
    }
  }

  @override
  void onClose() {
    SocketService().off('chat.message');
    super.onClose();
  }

  Future<void> setSeen() async {
    await _ensureThreadId();
    if (threadId.value.isEmpty) return;
    FireStoreUtils.setSeenChatForOrder(orderId: orderId.value, threadId: threadId.value);
  }

  Future<void> sendMessage(String message, Url? url, String videoThumbnail, String messageType) async {
    await _ensureThreadId();
    List<String> senderReceiverId = [receivedId.value, senderId.value];
    InboxModel inboxModel = InboxModel(
        chatType: chatType.value,
        senderReceiverId: senderReceiverId,
        lastSenderId: senderId.value,
        senderId: senderId.value,
        receiverId: receivedId.value,
        createdAt: Timestamp.now(),
        orderId: orderId.value,
        lastMessage: messageController.value.text,
        lastMessageType: messageType,
        type: chatType.value == 'admin' ? 'admin' : 'orderChat');

    ConversationModel conversationModel = ConversationModel(
        id: const Uuid().v4(),
        message: message,
        senderId: FireStoreUtils.getCurrentUid(),
        receiverId: receivedId.value,
        createdAt: Timestamp.now(),
        url: url,
        orderId: orderId.value,
        messageType: messageType,
        videoThumbnail: videoThumbnail,
        seen: false);

    if (url != null) {
      if (url.mime.contains('image')) {
        conversationModel.message = "sent a message";
      } else if (url.mime.contains('video')) {
        conversationModel.message = "Sent a video";
      } else if (url.mime.contains('audio')) {
        conversationModel.message = "Sent a audio";
      }
    }

    messages.insert(0, conversationModel);
    FireStoreUtils.addChat(conversationModel, threadId: threadId.value);
    log("receiverUser.value :: ${receiverUser.value?.fullName()} :: ${conversationModel.message.toString()} :: ${receiverUser.value?.fcmToken} :: ${inboxModel.type} :: ${inboxModel.chatType}");
    if (receiverUser.value?.fcmToken != null) {
      SendNotification.sendChatFcmMessage(receivedName.value, conversationModel.message.toString(), receiverUser.value?.fcmToken ?? '',
          {'type': inboxModel.type, 'chatType': inboxModel.chatType, 'orderId': orderId.value, 'senderId': FireStoreUtils.getCurrentUid()});
    }
  }

  final ImagePicker imagePicker = ImagePicker();

// Future pickFile({required ImageSource source}) async {
//   try {
//     XFile? image = await imagePicker.pickImage(source: source);
//     if (image == null) return;
//     Url url = await FireStoreUtils.uploadChatImageToFireStorage(File(image.path), Get.context!);
//     sendMessage('', url, '', 'image');
//     Get.back();
//   } on PlatformException catch (e) {
//     ShowToastDialog.showToast("${"failed_to_pick"} : \n $e");
//   }
// }
}
