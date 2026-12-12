import 'package:get/get.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/models/coupon_model.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

class OfferController extends GetxController {
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    getOffers();
    super.onInit();
  }

  RxList<CouponModel> offerList = <CouponModel>[].obs;

  Future<void> getOffers() async {
    await FireStoreUtils.getOffer(Constant.userModel!.vendorID.toString()).then(
      (value) {
        offerList.value = value;
      },
    );
    isLoading.value = false;
  }
}
