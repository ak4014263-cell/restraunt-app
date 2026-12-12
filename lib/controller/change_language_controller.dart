import 'package:get/get.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/models/language_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/utils/preferences.dart';

class ChangeLanguageController extends GetxController {
  Rx<LanguageModel> selectedLanguage = LanguageModel().obs;
  RxList<LanguageModel> languageList = <LanguageModel>[].obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    getLanguage();

    super.onInit();
  }

  Future<void> getLanguage() async {
    try {
      final res = await ApiService().get(ApiConfig.settings, needsAuth: false);
      if (ApiService().isSuccess(res)) {
        final data = ApiService().parseResponse(res);
        final languagesDoc = data['languages'];
        if (languagesDoc is Map && languagesDoc['list'] is List) {
          for (var element in languagesDoc['list']) {
            LanguageModel languageModel = LanguageModel.fromJson(Map<String, dynamic>.from(element));
            if (languageModel.isActive == true) {
              languageList.add(languageModel);
            }
          }

          if (Preferences.getString(Preferences.languageCodeKey).toString().isNotEmpty) {
            LanguageModel pref = Constant.getLanguage();
            for (var element in languageList) {
              if (element.slug == pref.slug) {
                selectedLanguage.value = element;
              }
            }
          }
        }
      }
    } catch (_) {}

    isLoading.value = false;
  }
}
