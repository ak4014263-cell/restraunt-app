import 'dart:io';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/document_model.dart';
import 'package:restaurant/models/driver_document_model.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class DetailsUploadController extends GetxController {
  Rx<DocumentModel> documentModel = DocumentModel().obs;

  Rx<DateTime?> selectedDate = DateTime.now().obs;

  RxString frontImage = "".obs;
  RxString backImage = "".obs;

  RxBool isLoading = true.obs;

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  Future<void> getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      documentModel.value = argumentData['documentModel'];
    }
    getDocument();
    update();
  }

  Rx<Documents> documents = Documents().obs;

  Future<void> getDocument() async {
    await FireStoreUtils.getDocumentOfDriver().then((value) {
      isLoading.value = false;
      if (value != null) {
        var contain = value.documents!.where((element) => element.documentId == documentModel.value.id);
        if (contain.isNotEmpty) {
          documents.value = value.documents!.firstWhere((itemToCheck) => itemToCheck.documentId == documentModel.value.id);
          frontImage.value = documents.value.frontImage!;
          backImage.value = documents.value.backImage!;
        }
      }
    });
  }

  final ImagePicker _imagePicker = ImagePicker();

  Future pickFile({required ImageSource source, required String type}) async {
    try {
      XFile? image = await _imagePicker.pickImage(source: source);
      if (image == null) return;
      Get.back();

      if (type == "front") {
        frontImage.value = image.path;
      } else {
        backImage.value = image.path;
      }
    } catch (e) {
      if (source == ImageSource.camera) {
        ShowToastDialog.showToast("Camera access is not enabled. Please allow camera permission.");
      } else {
        ShowToastDialog.showToast("Storage permission is not enabled. Please allow it.");
      }
    }
  }

  Future<void> uploadDocument() async {
    try {
      String frontImageFileName = File(frontImage.value).path.split('/').last;
      String backImageFileName = File(backImage.value).path.split('/').last;

      if (frontImage.value.isNotEmpty && Constant().hasValidUrl(frontImage.value) == false) {
        frontImage.value = await Constant.uploadUserImageToFireStorage(File(frontImage.value), "driverDocument/${FireStoreUtils.getCurrentUid()}", frontImageFileName);
      }

      if (backImage.value.isNotEmpty && Constant().hasValidUrl(backImage.value) == false) {
        backImage.value = await Constant.uploadUserImageToFireStorage(File(backImage.value), "driverDocument/${FireStoreUtils.getCurrentUid()}", backImageFileName);
      }
      documents.value.frontImage = frontImage.value;
      documents.value.backImage = backImage.value;
      documents.value.documentId = documentModel.value.id;
      documents.value.status = "uploaded";

      final ok = await FireStoreUtils.uploadDriverDocument(documents.value);
      ShowToastDialog.closeLoader();
      if (ok) {
        ShowToastDialog.showToast("Document upload successfully");
        Get.back(result: true);
      } else {
        ShowToastDialog.showToast("Failed to upload document. Please try again.");
      }
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Failed to upload document. Please try again.");
    }
  }
}
