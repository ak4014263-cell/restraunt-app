import 'dart:io';

import 'package:restaurant/utils/timestamp.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/controller/add_story_controller.dart';
import 'package:restaurant/models/story_model.dart';
import 'package:restaurant/themes/app_them_data.dart';
import 'package:restaurant/themes/responsive.dart';
import 'package:restaurant/themes/round_button_fill.dart';
import 'package:restaurant/utils/dark_theme_provider.dart';

import 'package:restaurant/utils/fire_store_utils.dart';
import 'package:restaurant/utils/network_image_widget.dart';
import 'package:restaurant/widget/translated_text.dart';
import 'package:restaurant/widget/video_widget.dart';
import 'package:video_player/video_player.dart';

class AddStoryScreen extends StatelessWidget {
  const AddStoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
        init: AddStoryController(),
        builder: (controller) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: AppThemeData.secondary300,
              centerTitle: false,
              iconTheme: IconThemeData(color: AppThemeData.grey50, size: 20),
              title: TranslatedText(
                "Add Story",
                style: TextStyle(color: AppThemeData.grey50, fontSize: 18, fontFamily: AppThemeData.medium),
              ),
            ),
            body: controller.isLoading.value
                ? Constant.loader()
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DottedBorder(
                            options: RoundedRectDottedBorderOptions(
                              radius: const Radius.circular(12),
                              dashPattern: const [6, 6, 6, 6],
                              color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(12),
                                ),
                              ),
                              child: SizedBox(
                                  height: Responsive.height(20, context),
                                  width: Responsive.width(90, context),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SvgPicture.asset(
                                        'assets/icons/ic_folder.svg',
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      TranslatedText(
                                        "Choose a image for thumbnail",
                                        style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.medium, fontSize: 16),
                                      ),
                                      const SizedBox(
                                        height: 5,
                                      ),
                                      TranslatedText(
                                        "JPEG, PNG, JPG, GIF format",
                                        style: TextStyle(fontSize: 12, color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700, fontFamily: AppThemeData.regular),
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      RoundedButtonFill(
                                        title: "Browse Image",
                                        color: themeChange.getThem() ? AppThemeData.secondary600 : AppThemeData.secondary50,
                                        width: 30,
                                        height: 5,
                                        textColor: AppThemeData.secondary300,
                                        onPress: () async {
                                          onCameraClick(context, controller, false);
                                        },
                                      ),
                                    ],
                                  )),
                            ),
                          ),
                          controller.thumbnailFile.isEmpty
                              ? const SizedBox()
                              : Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: const BorderRadius.all(Radius.circular(10)),
                                        child: controller.thumbnailFile[0].runtimeType == XFile
                                            ? Image.file(
                                                File(controller.thumbnailFile[0].path),
                                                fit: BoxFit.cover,
                                                width: 80,
                                                height: 80,
                                              )
                                            : NetworkImageWidget(
                                                imageUrl: controller.thumbnailFile[0],
                                                fit: BoxFit.cover,
                                                width: 80,
                                                height: 80,
                                              ),
                                      ),
                                      Positioned(
                                        right: 5,
                                        top: 5,
                                        child: InkWell(
                                          splashColor: Colors.transparent,
                                          onTap: () {
                                            controller.thumbnailFile.clear();
                                          },
                                          child: const Icon(
                                            Icons.delete,
                                            color: AppThemeData.danger300,
                                          ),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                          const SizedBox(
                            height: 10,
                          ),
                          DottedBorder(
                            options: RoundedRectDottedBorderOptions(
                              radius: const Radius.circular(12),
                              dashPattern: const [6, 6, 6, 6],
                              color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(12),
                                ),
                              ),
                              child: SizedBox(
                                  height: Responsive.height(20, context),
                                  width: Responsive.width(90, context),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SvgPicture.asset(
                                        'assets/icons/ic_folder.svg',
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      TranslatedText(
                                        "Choose a story video",
                                        style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.medium, fontSize: 16),
                                      ),
                                      const SizedBox(
                                        height: 5,
                                      ),
                                      TranslatedText(
                                        "${'mp4 format,  less then'.tr} ${double.parse(controller.videoDuration.toString()).toStringAsFixed(0)} ${'sec.'.tr}",
                                        style: TextStyle(fontSize: 12, color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700, fontFamily: AppThemeData.regular),
                                      ),
                                      const SizedBox(
                                        height: 10,
                                      ),
                                      RoundedButtonFill(
                                        title: "Browse Video",
                                        color: themeChange.getThem() ? AppThemeData.secondary600 : AppThemeData.secondary50,
                                        width: 30,
                                        height: 5,
                                        textColor: AppThemeData.secondary300,
                                        onPress: () async {
                                          onCameraClick(context, controller, true);
                                        },
                                      ),
                                    ],
                                  )),
                            ),
                          ),
                          const SizedBox(
                            height: 10,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: SizedBox(
                              height: 200,
                              child: ListView.builder(
                                itemCount: controller.mediaFiles.length,
                                shrinkWrap: true,
                                scrollDirection: Axis.horizontal,
                                padding: EdgeInsets.zero,
                                physics: const NeverScrollableScrollPhysics(),
                                itemBuilder: (context, index) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 5),
                                    child: Stack(children: [
                                      VideoWidget(url: controller.mediaFiles[index]),
                                      Positioned(
                                          right: 0,
                                          child: InkWell(
                                            splashColor: Colors.transparent,
                                            onTap: () {
                                              controller.mediaFiles.removeAt(index);
                                            },
                                            child: const Padding(
                                              padding: EdgeInsets.all(8.0),
                                              child: Icon(
                                                Icons.remove_circle,
                                                color: Colors.red,
                                              ),
                                            ),
                                          ))
                                    ]),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            bottomNavigationBar: Container(
              color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Padding(
                padding: EdgeInsets.only(bottom: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if ((controller.storyModel.value.videoThumbnail?.isNotEmpty == true || controller.storyModel.value.videoUrl.isNotEmpty == true))
                      InkWell(
                        onTap: () async {
                          ShowToastDialog.showLoader("Please wait");
                          await FireStoreUtils.removeStory(controller.storyModel.value.id ?? '').then((value) async {
                            ShowToastDialog.closeLoader();
                            ShowToastDialog.showToast("Story remove successfully");
                            await controller.getStory();
                            controller.thumbnailFile.value = <dynamic>[];
                            controller.mediaFiles.value = <dynamic>[];
                          });
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              "assets/icons/ic_delete.svg",
                              height: 14,
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            TranslatedText(
                              "Delete Story",
                              style: TextStyle(color: themeChange.getThem() ? AppThemeData.danger300 : AppThemeData.danger300, fontSize: 16, fontFamily: AppThemeData.medium),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(
                      height: 10,
                    ),
                    RoundedButtonFill(
                      title: "Save Story",
                      height: 5.5,
                      color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300,
                      textColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                      fontSizes: 16,
                      onPress: () async {
                        if (controller.thumbnailFile.isEmpty) {
                          ShowToastDialog.showToast("Please select thumbnail.");
                        } else if (controller.mediaFiles.isEmpty) {
                          ShowToastDialog.showToast("Please Select video");
                        } else {
                          ShowToastDialog.showLoader("Please wait...");

                          String? url;
                          if (controller.thumbnailFile[0] is XFile) {
                            url = await FireStoreUtils.uploadImageOfStory(File(controller.thumbnailFile[0].path), context, getFileExtension(controller.thumbnailFile[0]!.path)!);
                          } else {
                            url = controller.thumbnailFile[0];
                          }

                          List<String> mediaFilesURLs = controller.mediaFiles.whereType<String>().toList().cast<String>();
                          List<File> imagesToUpload = controller.mediaFiles.whereType<File>().toList().cast<File>();

                          if (imagesToUpload.isNotEmpty) {
                            for (int i = 0; i < imagesToUpload.length; i++) {
                              String? url = await FireStoreUtils.uploadVideoStory(
                                imagesToUpload[i],
                                context,
                              );
                              mediaFilesURLs.add(url!);
                            }
                          }

                          StoryModel? storyModel = StoryModel(
                            vendorID: Constant.userModel!.vendorID,
                            videoThumbnail: url,
                            videoUrl: mediaFilesURLs,
                            createdAt: Timestamp.now(),
                          );
                          await FireStoreUtils.addOrUpdateStory(storyModel).then((value) {
                            ShowToastDialog.closeLoader();
                            ShowToastDialog.showToast("Story upload successfully");
                            Get.back();
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        });
  }

  void onCameraClick(BuildContext context, AddStoryController controller, bool multipleSelect) {
    final action = CupertinoActionSheet(
      message: TranslatedText(
        'Send Video',
        style: TextStyle(fontSize: 15.0),
      ),
      actions: <Widget>[
        Visibility(
          visible: multipleSelect,
          child: CupertinoActionSheetAction(
            isDefaultAction: false,
            onPressed: () async {
              Navigator.pop(context);
              XFile? galleryVideo = await controller.imagePicker.pickVideo(source: ImageSource.gallery);
              if (galleryVideo != null) {
                VideoPlayerController controllers = VideoPlayerController.file(File(galleryVideo.path)); //Your file here

                String rounded = prettyDuration(double.parse(controllers.value.duration.inSeconds.toString()));

                if (double.parse(rounded).round() <= controller.videoDuration.value) {
                  controller.mediaFiles.add(File(galleryVideo.path));
                } else {
                  ShowToastDialog.showToast("${'Please select'.tr} ${controller.videoDuration.value.toString()} ${'second below video.'.tr}");
                }
              }
            },
            child: TranslatedText('Choose video from gallery'),
          ),
        ),
        Visibility(
          visible: !multipleSelect,
          child: CupertinoActionSheetAction(
            isDefaultAction: false,
            onPressed: () async {
              Navigator.pop(context);
              try {
                XFile? galleryVideo = await controller.imagePicker.pickImage(source: ImageSource.gallery);
                if (galleryVideo != null) {
                  controller.thumbnailFile.clear();
                  controller.thumbnailFile.add(galleryVideo);
                }
              } catch (e) {
                ShowToastDialog.showToast("Storage permission is not enabled. Please allow it.");
              }
            },
            child: TranslatedText('Choose thimbling image / GIF'),
          ),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        child: TranslatedText(
          'Cancel',
        ),
        onPressed: () {
          Navigator.pop(context);
        },
      ),
    );
    showCupertinoModalPopup(context: context, builder: (context) => action);
  }

  String prettyDuration(double duration) {
    var seconds = duration / 1000.round();
    return '$seconds';
  }

  String? getFileExtension(String fileName) {
    try {
      return ".${fileName.split('.').last}";
    } catch (e) {
      return null;
    }
  }
}
