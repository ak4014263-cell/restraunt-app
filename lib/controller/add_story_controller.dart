import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/models/story_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class AddStoryController extends GetxController {
  RxBool isLoading = true.obs;

  Rx<StoryModel> storyModel = StoryModel().obs;
  final ImagePicker imagePicker = ImagePicker();

  RxList<dynamic> mediaFiles = <dynamic>[].obs;
  RxList<dynamic> thumbnailFile = <dynamic>[].obs;

  @override
  void onInit() {
    getStory();
    super.onInit();
  }

  RxDouble videoDuration = 0.0.obs;

  Future<void> getStory() async {
    await FireStoreUtils.getStory(Constant.userModel!.vendorID.toString()).then(
      (value) {
        storyModel.value = (value ?? StoryModel());
        if (value != null) {
          thumbnailFile.add(storyModel.value.videoThumbnail);
          for (var element in storyModel.value.videoUrl) {
            mediaFiles.add(element);
          }
        }
      },
    );
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        if (data['story'] is Map && data['story']['videoDuration'] != null) {
          videoDuration.value = double.parse(data['story']['videoDuration'].toString());
        }
      }
    } catch (_) {}
    isLoading.value = false;
  }
}
