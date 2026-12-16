import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:restaurant/utils/timestamp.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/models/AttributesModel.dart';
import 'package:restaurant/models/ai_title_description_model.dart';
import 'package:restaurant/models/ai_variant_data_model.dart';
import 'package:restaurant/models/product_model.dart';
import 'package:restaurant/models/tax_model.dart';
import 'package:restaurant/models/vendor_category_model.dart';
import 'package:restaurant/models/vendor_model.dart';
import 'package:restaurant/service/api.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class AddProductController extends GetxController {
  RxBool isLoading = true.obs;
  Rx<TextEditingController> attributesValueController = TextEditingController().obs;

  Rx<TextEditingController> productTitleController = TextEditingController().obs;
  Rx<TextEditingController> productDescriptionController = TextEditingController().obs;
  Rx<TextEditingController> regularPriceController = TextEditingController().obs;
  Rx<TextEditingController> discountedPriceController = TextEditingController().obs;
  Rx<TextEditingController> productQuantityController = TextEditingController().obs;
  Rx<TextEditingController> caloriesController = TextEditingController().obs;
  Rx<TextEditingController> gramsController = TextEditingController().obs;
  Rx<TextEditingController> proteinController = TextEditingController().obs;
  Rx<TextEditingController> fatsController = TextEditingController().obs;

  Rx<ItemAttribute?> itemAttributes = ItemAttribute(attributes: [], variants: []).obs;

  RxBool isTitleGenerated = false.obs;
  RxBool generateVariationDataGenerated = false.obs;
  RxBool generateIngredientsGenerated = false.obs;
  RxBool generateSpecificationGenerated = false.obs;
  RxBool generateAddOnsGenerated = false.obs;
  RxList<VendorCategoryModel> vendorCategoryList = <VendorCategoryModel>[].obs;
  Rx<VendorCategoryModel> selectedProductCategory = VendorCategoryModel().obs;

  final myKey1 = GlobalKey<DropdownSearchState<AttributesModel>>();

  Rx<ProductModel> productModel = ProductModel().obs;
  Rx<VendorModel> vendorModel = VendorModel().obs;
  RxList<ProductModel> productList = <ProductModel>[].obs;
  RxList images = <dynamic>[].obs;

  RxList<AttributesModel> attributesList = <AttributesModel>[].obs;
  RxList<AttributesModel> selectedAttributesList = <AttributesModel>[].obs;

  RxList<ProductSpecificationModel> specificationList = <ProductSpecificationModel>[].obs;
  RxList<ProductSpecificationModel> addonsList = <ProductSpecificationModel>[].obs;

  RxString title = "".obs;

  RxBool isPublish = true.obs;
  RxBool isPureVeg = true.obs;
  RxBool isNonVeg = false.obs;

  RxBool takeAway = false.obs;
  RxBool isDiscountedPriceOk = false.obs;
  RxString aiPhotoFile = "".obs;

  RxList<TaxModel> taxList = <TaxModel>[].obs;

  @override
  void onInit() {
    getArgument();
    priceAndDiscountPriceListen();
    super.onInit();
  }

  void addAttribute(String id) {
    ItemAttribute itemAttribute = itemAttributes.value ?? ItemAttribute(attributes: [], variants: []);
    itemAttribute.attributes ??= [];
    itemAttribute.variants ??= [];
    itemAttribute.attributes!.add(Attributes(attributeId: id, attributeOptions: []));
    itemAttributes.value = itemAttribute;
    update();
  }

  RxDouble regularPrice = 0.0.obs;
  RxDouble discountPrice = 0.0.obs;

  void priceAndDiscountPriceListen() {
    regularPriceController.value.addListener(() {
      regularPrice.value = double.tryParse(regularPriceController.value.text.trim()) ?? 0.0;
      if (discountPrice.value != 0.0 && regularPrice.value < discountPrice.value) {
        ShowToastDialog.showToast("Enter a regular price greater than the discount price.");
      }
    });
    discountedPriceController.value.addListener(() {
      discountPrice.value = double.tryParse(discountedPriceController.value.text.trim()) ?? 0.0;

      if (regularPrice.value != 0.0 && discountPrice.value > regularPrice.value) {
        isDiscountedPriceOk.value = true;
        ShowToastDialog.showToast("Enter a discount price less than the regular price.");
      } else {
        isDiscountedPriceOk.value = false;
      }
      update();
    });
  }

  @override
  void dispose() {
    regularPriceController.value.dispose();
    discountedPriceController.value.dispose();
    super.dispose();
  }

  Future<void> getArgument() async {
    if (Constant.userModel!.vendorID != null && Constant.userModel!.vendorID!.isNotEmpty) {
      await FireStoreUtils.getVendorById(Constant.userModel!.vendorID.toString()).then((value) {
        if (value != null) {
          vendorModel.value = value;
        }
      });
      taxList.value = Constant.taxProductList ?? [];
      if (taxList.isNotEmpty) {
        for (var tax in taxList) {
          tax.isSelected = false;
        }
      }
    }

    await FireStoreUtils.getVendorCategoryById().then((value) {
      if (value != null) {
        final categoryIds = vendorModel.value.categoryID ?? [];
        final filtered = categoryIds.isNotEmpty
            ? value.where((category) => categoryIds.contains(category.id)).toList()
            : value;
        vendorCategoryList.value = filtered.isNotEmpty ? filtered : value;
      }
    });

    await FireStoreUtils.getAttributes().then((value) {
      if (value != null) {
        attributesList.value = value;
      }
    });

    await FireStoreUtils.getProduct().then((value) {
      if (value != null) {
        final subCreatedAt = Constant.userModel?.subscriptionPlan?.createdAt;
        for (var productModel in value) {
          if (subCreatedAt == null || (productModel.createdAt != null && productModel.createdAt!.compareTo(subCreatedAt) > 0)) {
            productList.add(productModel);
          }
        }
        log("ProductList :: ${productList.length}");
      }
    });

    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      productModel.value = argumentData['productModel'];
      final existingPhotos = productModel.value.photos ?? [];
      if (existingPhotos.isEmpty && productModel.value.photo?.isNotEmpty == true) {
        images.add(productModel.value.photo);
      } else {
        images.addAll(existingPhotos);
      }

      isPublish.value = productModel.value.publish ?? false;
      productTitleController.value.text = productModel.value.name ?? '';
      productDescriptionController.value.text = productModel.value.description ?? '';
      regularPriceController.value.text = productModel.value.price ?? '';
      discountedPriceController.value.text = productModel.value.disPrice ?? '';
      productQuantityController.value.text = (productModel.value.quantity ?? 0).toString();

      caloriesController.value.text = (productModel.value.calories ?? 0).toString();
      gramsController.value.text = (productModel.value.grams ?? 0).toString();
      fatsController.value.text = (productModel.value.fats ?? 0).toString();
      proteinController.value.text = (productModel.value.proteins ?? 0).toString();
      isPureVeg.value = productModel.value.veg ?? true;
      isNonVeg.value = productModel.value.nonveg ?? false;
      takeAway.value = productModel.value.takeawayOption ?? false;
      if (productModel.value.productSpecification != null) {
        productModel.value.productSpecification!.forEach((key, value) {
          specificationList.add(ProductSpecificationModel(lable: key, value: value?.toString() ?? ''));
        });
      }

      itemAttributes.value = productModel.value.itemAttribute ?? ItemAttribute(attributes: [], variants: []);
      itemAttributes.value?.attributes ??= [];
      itemAttributes.value?.variants ??= [];

      if (productModel.value.itemAttribute?.attributes != null) {
        for (var element in productModel.value.itemAttribute!.attributes!) {
          final attributesModel = attributesList.where((product) => product.id == element.attributeId).firstOrNull;
          if (attributesModel != null) {
            selectedAttributesList.add(attributesModel);
          }
        }
      }

      for (var element in vendorCategoryList) {
        if (element.id == productModel.value.categoryID) {
          selectedProductCategory.value = element;
        }
      }

      final titles = productModel.value.addOnsTitle ?? [];
      final prices = productModel.value.addOnsPrice ?? [];
      for (int i = 0; i < titles.length; i++) {
        final title = titles[i]?.toString() ?? '';
        final price = i < prices.length ? (prices[i]?.toString() ?? '0') : '0';
        if (title.isNotEmpty) {
          addonsList.add(ProductSpecificationModel(lable: title, value: price));
        }
      }
    }

    if (productModel.value.taxSetting?.isNotEmpty == true) {
      final selectedTaxIds = productModel.value.taxSetting!.map((e) => e.id).toSet();
      for (var tax in taxList) {
        tax.isSelected = selectedTaxIds.contains(tax.id);
      }
    }
    isLoading.value = false;
  }

  Map<String, dynamic> specification = {};

  Future<void> saveDetails() async {
    // if(selectedAttributesList.isNotEmpty){
    //   if(itemAttributes.value!.attributes!.isNotEmpty){
    //     if(itemAttributes.value!.variants!.isEmpty){
    //       isAttributeNotAvailable.value = true;
    //     }
    //   }
    // }else{
    //   isAttributeNotAvailable.value = false;
    // }

    if (selectedProductCategory.value.id == null) {
      ShowToastDialog.showToast("Please Select category");
    } else if (productTitleController.value.text.isEmpty) {
      ShowToastDialog.showToast("Please enter title");
    } else if (productDescriptionController.value.text.isEmpty) {
      ShowToastDialog.showToast("Please enter description");
    } else if (regularPriceController.value.text.isEmpty) {
      ShowToastDialog.showToast("Please enter valid regular price");
    } else if (isDiscountedPriceOk.value == true) {
      ShowToastDialog.showToast("Please enter valid discount price");
    } else if (productQuantityController.value.text.isEmpty) {
      ShowToastDialog.showToast("Please enter product quantity");
    } else if ((double.tryParse(regularPriceController.value.text.trim()) ?? 0.0) <= 0) {
      ShowToastDialog.showToast("Please enter valid regular price");
    } else {
      specification.clear();
      for (var element in specificationList) {
        if ((element.value ?? '').isNotEmpty && (element.lable ?? '').isNotEmpty) {
          specification.addEntries([MapEntry(element.lable.toString(), element.value)]);
        }
      }

      ShowToastDialog.showLoader("Please wait");
      bool saved = false;
      try {
        for (int i = 0; i < images.length; i++) {
          if (images[i] is XFile) {
            String url = await Constant.uploadUserImageToFireStorage(
              File(images[i].path),
              "profileImage/${FireStoreUtils.getCurrentUid()}",
              File(images[i].path).path.split('/').last,
            );
            images.removeAt(i);
            images.insert(i, url);
          }
        }

        List listAddTitle = [];
        List listAddPrice = [];
        for (var element in addonsList) {
          if ((element.value ?? '').isNotEmpty && (element.lable ?? '').isNotEmpty) {
            listAddTitle.add(element.lable.toString());
            listAddPrice.add(element.value.toString());
          }
        }

        productModel.value.photo = images.isNotEmpty ? images.first.toString() : "";
        productModel.value.photos = List.from(images);
        productModel.value.price = regularPriceController.value.text.trim();
        productModel.value.disPrice = discountedPriceController.value.text.trim().isEmpty ? "0" : discountedPriceController.value.text.trim();
        productModel.value.quantity = int.tryParse(productQuantityController.value.text.trim()) ?? -1;
        productModel.value.description = productDescriptionController.value.text;
        productModel.value.calories = int.tryParse(caloriesController.value.text.trim()) ?? 0;
        productModel.value.grams = int.tryParse(gramsController.value.text.trim()) ?? 0;
        productModel.value.proteins = int.tryParse(proteinController.value.text.trim()) ?? 0;
        productModel.value.fats = int.tryParse(fatsController.value.text.trim()) ?? 0;
        productModel.value.name = productTitleController.value.text;
        productModel.value.veg = isPureVeg.value;
        productModel.value.nonveg = isNonVeg.value;
        productModel.value.publish = isPublish.value;
        productModel.value.vendorID = Constant.userModel!.vendorID;
        productModel.value.categoryID = selectedProductCategory.value.id.toString();
        productModel.value.itemAttribute =
            ((itemAttributes.value?.attributes == null || itemAttributes.value!.attributes!.isEmpty) &&
                    (itemAttributes.value?.variants == null || itemAttributes.value!.variants!.isEmpty))
                ? null
                : itemAttributes.value;
        productModel.value.addOnsTitle = listAddTitle;
        productModel.value.addOnsPrice = listAddPrice;
        productModel.value.takeawayOption = takeAway.value;
        productModel.value.productSpecification = specification;
        productModel.value.taxSetting = List.from(selectedTaxes);
        if (productModel.value.id == null || productModel.value.id!.isEmpty) {
          productModel.value.createdAt = Timestamp.now();
          productModel.value.id = null;
        }
        saved = await FireStoreUtils.updateProduct(productModel.value);
        if (!saved) {
          ShowToastDialog.showToast("Failed to save product. Please try again.");
        }
      } catch (e) {
        ShowToastDialog.showToast("Failed to save product: $e");
      } finally {
        ShowToastDialog.closeLoader();
      }
      if (saved) {
        Get.back(result: true);
      }
    }
  }

  final ImagePicker _imagePicker = ImagePicker();

  Future pickFile({required ImageSource source}) async {
    try {
      XFile? image = await _imagePicker.pickImage(source: source);
      if (image == null) return;
      images.add(image);
      Get.back();
    } catch (e) {
      if (source == ImageSource.camera) {
        ShowToastDialog.showToast("Camera access is not enabled. Please allow camera permission.");
      } else {
        ShowToastDialog.showToast("Storage permission is not enabled. Please allow it.");
      }
    }
  }

  Future pickFileForAI({required ImageSource source}) async {
    try {
      XFile? image = await _imagePicker.pickImage(source: source);
      if (image == null) return;
      aiPhotoFile.value = "";
      aiPhotoFile.value = image.path;
      Get.back();
      generateAllRecordByImage();
    } catch (e) {
      if (source == ImageSource.camera) {
        ShowToastDialog.showToast("Camera access is not enabled. Please allow camera permission.");
      } else {
        ShowToastDialog.showToast("Storage permission is not enabled. Please allow it.");
      }
    }
  }

  List<dynamic> getCombination(List<List<dynamic>> listArray) {
    if (listArray.isEmpty) {
      return [];
    }
    if (listArray.length == 1) {
      return listArray[0];
    } else {
      List<dynamic> result = [];
      var allCasesOfRest = getCombination(listArray.sublist(1));
      for (var i = 0; i < allCasesOfRest.length; i++) {
        for (var j = 0; j < listArray[0].length; j++) {
          result.add(listArray[0][j] + "-" + allCasesOfRest[i]);
        }
      }
      return result;
    }
  }

  Future<void> generateTitleAndDescription() async {
    isTitleGenerated.value = true;
    Map<String, dynamic> bodyParams = {
      'name': productTitleController.value.text,
    };
    log("âœ… API :: HEADER :: ${jsonEncode(API.headers)}");
    log("âœ… API :: BODY :: ${jsonEncode(bodyParams)}");
    await API.handleApiRequest(request: () => http.post(Uri.parse(API.generateTitleAndDescription), headers: API.headers, body: jsonEncode(bodyParams)), showLoader: false).then(
      (value) {
        isTitleGenerated.value = false;

        if (value != null) {
          if (value['success'] == "Failed") {
            ShowToastDialog.showToast(value['error']);
          } else {
            AITitleDescriptionModel aiTitleDescriptionModel = AITitleDescriptionModel.fromJson(value);
            productTitleController.value.text = aiTitleDescriptionModel.data!.title ?? "";
            productDescriptionController.value.text = aiTitleDescriptionModel.data!.description ?? "";
          }
        }
      },
    );
  }

  Future<void> generateVariationData() async {
    generateVariationDataGenerated.value = true;

    Map<String, dynamic> bodyParams = {
      'name': productTitleController.value.text,
      'description': productDescriptionController.value.text,
      'categories': vendorCategoryList.map((e) => e.toJson()).toList(),
      'item_attribute': attributesList.map((e) => e.toJson()).toList(),
    };
    log("Body Params :: $bodyParams");
    await API.handleApiRequest(request: () => http.post(Uri.parse(API.generateVariationData), headers: API.headers, body: jsonEncode(bodyParams)), showLoader: false).then(
      (value) {
        generateVariationDataGenerated.value = false;

        if (value != null) {
          if (value['status'] == "failed") {
            ShowToastDialog.showToast(value['message']);
          } else {
            selectedAttributesList.clear();
            AIVariationDataModel aiVariationDataModel = AIVariationDataModel.fromJson(value);
            itemAttributes.value = aiVariationDataModel.data!.itemAttribute ?? ItemAttribute();

            if (aiVariationDataModel.data!.itemAttribute?.attributes != null) {
              for (var element in aiVariationDataModel.data!.itemAttribute!.attributes!) {
                final attributesModel = attributesList.where((product) => product.id == element.attributeId).firstOrNull;
                if (attributesModel != null) {
                  selectedAttributesList.add(attributesModel);
                }

                update();
              }
            }

            for (var element in vendorCategoryList) {
              if (element.id == aiVariationDataModel.data!.categoryId) {
                selectedProductCategory.value = element;
              }
            }
            update();
          }
        }
      },
    );
  }

  Future<void> generateIngredients() async {
    generateIngredientsGenerated.value = true;

    Map<String, dynamic> bodyParams = {
      'name': productTitleController.value.text,
      'description': productDescriptionController.value.text,
    };
    log("Body Params :: $bodyParams");
    await API.handleApiRequest(request: () => http.post(Uri.parse(API.generateIngredients), headers: API.headers, body: jsonEncode(bodyParams)), showLoader: false).then(
      (value) {
        generateIngredientsGenerated.value = false;

        if (value != null) {
          if (value['status'] == "failed") {
            ShowToastDialog.showToast(value['message']);
          } else {
            caloriesController.value.text = value['data']['calories'].toString();
            gramsController.value.text = value['data']['grams'].toString();
            proteinController.value.text = value['data']['proteins'].toString();
            fatsController.value.text = value['data']['fats'].toString();
          }
        }
      },
    );
  }

  Future<void> generateSpecification() async {
    generateSpecificationGenerated.value = true;

    Map<String, dynamic> bodyParams = {
      'name': productTitleController.value.text,
      'description': productDescriptionController.value.text,
    };
    log("Body Params :: $bodyParams");
    await API.handleApiRequest(request: () => http.post(Uri.parse(API.generateSpecification), headers: API.headers, body: jsonEncode(bodyParams)), showLoader: false).then(
      (value) {
        generateSpecificationGenerated.value = false;

        if (value != null) {
          if (value['status'] == "failed") {
            ShowToastDialog.showToast(value['message']);
          } else {
            value['data']['product_specification'].forEach((key, value) {
              specificationList.add(ProductSpecificationModel(lable: key, value: value));
            });
          }
        }
      },
    );
  }

  Future<void> generateAddOns() async {
    generateAddOnsGenerated.value = true;

    Map<String, dynamic> bodyParams = {
      'name': productTitleController.value.text,
      'description': productDescriptionController.value.text,
    };
    log("Body Params :: $bodyParams");
    await API.handleApiRequest(request: () => http.post(Uri.parse(API.generateAddons), headers: API.headers, body: jsonEncode(bodyParams)), showLoader: false).then(
      (value) {
        generateAddOnsGenerated.value = false;

        if (value != null) {
          if (value['status'] == "failed") {
            ShowToastDialog.showToast(value['message']);
          } else {
            final List<dynamic>? titles = value['data']['addOnsTitle'];
            final List<dynamic>? prices = value['data']['addOnsPrice'];

            if (titles != null && prices != null) {
              for (int i = 0; i < titles.length; i++) {
                final title = titles[i].toString();
                final price = i < prices.length ? prices[i].toString() : '0';
                addonsList.add(ProductSpecificationModel(lable: title, value: price));
              }
            }
          }
        }
      },
    );
  }

  Future<void> generateAllRecordByImage() async {
    isTitleGenerated.value = true;
    generateVariationDataGenerated.value = true;
    generateIngredientsGenerated.value = true;
    generateSpecificationGenerated.value = true;
    generateAddOnsGenerated.value = true;

    List<http.MultipartFile> files = [];

    final imageFile = http.MultipartFile.fromBytes(
      'image',
      File(aiPhotoFile.value).readAsBytesSync(),
      filename: File(aiPhotoFile.value).path.split('/').last,
    );
    files.add(imageFile);

    Map<String, String> fields = {
      'categories': jsonEncode(vendorCategoryList.map((e) => e.toJson()).toList()),
      'item_attribute': jsonEncode(attributesList.map((e) => e.toJson()).toList()),
    };
    final response = await API.handleMultipartRequest(
      url: API.generateImageData,
      headers: API.headers,
      fields: fields,
      files: files,
      showLoader: false,
    );

    isTitleGenerated.value = false;
    generateVariationDataGenerated.value = false;
    generateIngredientsGenerated.value = false;
    generateSpecificationGenerated.value = false;
    generateAddOnsGenerated.value = false;

    if (response != null && response['status'] == 'success') {
      productTitleController.value.text = response['data']['title'] ?? "";
      productDescriptionController.value.text = response['data']['description'] ?? "";
      caloriesController.value.text = response['data']['ingredients']['calories'].toString();
      gramsController.value.text = response['data']['ingredients']['grams'].toString();
      proteinController.value.text = response['data']['ingredients']['proteins'].toString();
      fatsController.value.text = response['data']['ingredients']['fats'].toString();

      selectedAttributesList.clear();
      AIVariationData aiVariationDataModel = AIVariationData.fromJson(response['data']['variation']);
      itemAttributes.value = aiVariationDataModel.itemAttribute ?? ItemAttribute();

      if (aiVariationDataModel.itemAttribute?.attributes != null) {
        for (var element in aiVariationDataModel.itemAttribute!.attributes!) {
          final attributesModel = attributesList.where((product) => product.id == element.attributeId).firstOrNull;
          if (attributesModel != null) {
            selectedAttributesList.add(attributesModel);
          }

          update();
        }
      }

      for (var element in vendorCategoryList) {
        if (element.id == aiVariationDataModel.categoryId) {
          selectedProductCategory.value = element;
        }
      }
      update();

      final List<dynamic>? titles = response['data']['addons']['addOnsTitle'];
      final List<dynamic>? prices = response['data']['addons']['addOnsPrice'];

      if (titles != null && prices != null) {
        for (int i = 0; i < titles.length; i++) {
          final title = titles[i].toString();
          final price = i < prices.length ? prices[i].toString() : '0';
          addonsList.add(ProductSpecificationModel(lable: title, value: price));
        }
      }

      response['data']['specification']['product_specification'].forEach((key, value) {
        specificationList.add(ProductSpecificationModel(lable: key, value: value));
      });
    } else {
      ShowToastDialog.showToast(response['message'] ?? "Something went wrong, please try again.");
      log("Book Parcel Error: ${response.toString()}");
    }
  }

  void toggleSelection(int index, bool value) {
    taxList[index].isSelected = value;
    taxList.refresh();
  }

  List<TaxModel> get selectedTaxes => taxList.where((e) => e.isSelected).toList();
}
