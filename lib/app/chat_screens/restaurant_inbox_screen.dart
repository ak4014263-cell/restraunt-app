import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:restaurant/app/chat_screens/chat_screen.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/inbox_model.dart';
import 'package:restaurant/models/user_model.dart';
import 'package:restaurant/themes/app_them_data.dart';
import 'package:restaurant/themes/responsive.dart';
import 'package:restaurant/utils/dark_theme_provider.dart';

import 'package:restaurant/utils/fire_store_utils.dart';
import 'package:restaurant/utils/network_image_widget.dart';
import 'package:restaurant/widget/translated_text.dart';

class RestaurantInboxScreen extends StatelessWidget {
  const RestaurantInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
        centerTitle: false,
        titleSpacing: 0,
        title: TranslatedText(
          "Restaurant Inbox",
          textAlign: TextAlign.start,
          style: TextStyle(
            fontFamily: AppThemeData.medium,
            fontSize: 16,
            color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
          ),
        ),
      ),
      body: FutureBuilder<List<InboxModel>>(
        future: FireStoreUtils.getChatThreads(chatType: Constant.userRoleVendor, type: 'orderChat'),
        builder: (context, threadSnapshot) {
          if (threadSnapshot.connectionState == ConnectionState.waiting) {
            return Constant.loader();
          }
          final threads = threadSnapshot.data ?? [];
          if (threads.isEmpty) {
            return Constant.showEmptyView(message: "No conversion found");
          }
          return ListView.builder(
            shrinkWrap: true,
            physics: const BouncingScrollPhysics(),
            itemCount: threads.length,
            itemBuilder: (context, index) {
              InboxModel inboxModel = threads[index];

          return FutureBuilder<UserModel?>(
              future: FireStoreUtils.getUserProfile(inboxModel.receiverId == FireStoreUtils.getCurrentUid() ? inboxModel.senderId! : inboxModel.receiverId!),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.hasError || snapshot.connectionState == ConnectionState.waiting) {
                  return SizedBox();
                } else {
                  UserModel? customer = snapshot.data;
                  return InkWell(
                    onTap: () async {
                      ShowToastDialog.showLoader("Please wait");
                      UserModel? restaurant = await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid());
                      UserModel? customer = snapshot.data;
                      ShowToastDialog.closeLoader();
                      log("receivedId.value :: ${customer?.id}");
                      Get.to(const ChatScreen(), arguments: {
                        "senderName": restaurant!.fullName(),
                        "senderId": restaurant.id,
                        "senderProfileUrl": restaurant.profilePictureURL,
                        "receivedName": customer?.fullName(),
                        "receivedId": customer?.id,
                        "receivedProfileUrl": customer?.profilePictureURL,
                        "orderId": inboxModel.orderId,
                        "token": restaurant.fcmToken,
                        "chatType": Constant.userRoleVendor,
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                      child: Container(
                        decoration: ShapeDecoration(
                          color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.all(Radius.circular(10)),
                                child: NetworkImageWidget(
                                  imageUrl: customer?.profilePictureURL ?? '',
                                  fit: BoxFit.cover,
                                  height: Responsive.height(6, context),
                                  width: Responsive.width(12, context),
                                ),
                              ),
                              const SizedBox(
                                width: 10,
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TranslatedText(
                                            "${customer?.fullName()}",
                                            textAlign: TextAlign.start,
                                            style: TextStyle(
                                              fontFamily: AppThemeData.semiBold,
                                              fontSize: 16,
                                              color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                            ),
                                          ),
                                        ),
                                        TranslatedText(
                                          Constant.timestampToDate(inboxModel.createdAt!),
                                          textAlign: TextAlign.start,
                                          style: TextStyle(
                                            fontFamily: AppThemeData.regular,
                                            fontSize: 16,
                                            color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(
                                      height: 5,
                                    ),
                                    TranslatedText(
                                      "${"Order"} ${Constant.orderId(orderId: inboxModel.orderId.toString())}",
                                      textAlign: TextAlign.start,
                                      style: TextStyle(
                                        fontFamily: AppThemeData.medium,
                                        fontSize: 14,
                                        color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }
              });
        },
      );
        },
      ),
    );
  }
}
