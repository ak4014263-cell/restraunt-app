import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:restaurant/utils/invoice_download.dart';
import 'package:provider/provider.dart';
import 'package:restaurant/app/product_rating_view_screen/product_rating_view_screen.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/controller/order_details_controller.dart';
import 'package:restaurant/models/cart_product_model.dart';
import 'package:restaurant/models/order_model.dart';
import 'package:restaurant/themes/app_them_data.dart';
import 'package:restaurant/themes/responsive.dart';
import 'package:restaurant/themes/round_button_fill.dart';
import 'package:restaurant/utils/dark_theme_provider.dart';

import 'package:restaurant/utils/network_image_widget.dart';
import 'package:restaurant/widget/my_separator.dart';
import 'package:restaurant/widget/translated_text.dart';

class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
        init: OrderDetailsController(),
        builder: (controller) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: AppThemeData.secondary300,
              centerTitle: false,
              titleSpacing: 0,
              iconTheme: const IconThemeData(color: AppThemeData.grey50, size: 20),
              title: TranslatedText(
                "Order Summary",
                style: TextStyle(color: AppThemeData.grey50, fontSize: 18, fontFamily: AppThemeData.medium),
              ),
            ),
            body: controller.isLoading.value
                ? Constant.loader()
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    TranslatedText(
                                      "${"Order".tr} ${Constant.orderId(orderId: controller.orderModel.value.id.toString())}",
                                      textAlign: TextAlign.start,
                                      style: TextStyle(
                                        fontFamily: AppThemeData.semiBold,
                                        fontSize: 18,
                                        color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              RoundedButtonFill(
                                title: Constant.statusDisplayLabel(status: controller.orderModel.value.status.toString(), stage: controller.orderModel.value.stageLabel),
                                color: Constant.statusColor(status: controller.orderModel.value.status.toString()),
                                width: 32,
                                height: 4.2,
                                radius: 10,
                                textColor: Constant.statusTranslatedText(status: controller.orderModel.value.status.toString()),
                                onPress: () async {},
                              ),
                            ],
                          ),
                          const SizedBox(
                            height: 10,
                          ),
                          Container(
                            width: Responsive.width(100, context),
                            decoration: ShapeDecoration(
                              color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              shadows: const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 52,
                                )
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      ClipOval(
                                        child: NetworkImageWidget(
                                          imageUrl: controller.orderModel.value.author!.profilePictureURL.toString(),
                                          width: 40,
                                          height: 40,
                                        ),
                                      ),
                                      const SizedBox(
                                        width: 10,
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            TranslatedText(
                                              controller.orderModel.value.author!.fullName().toString(),
                                              style: TextStyle(
                                                color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                                fontSize: 14,
                                                fontFamily: AppThemeData.semiBold,
                                              ),
                                            ),
                                            controller.orderModel.value.takeAway == true
                                                ? TranslatedText(
                                                    "Take Away",
                                                    style: TextStyle(
                                                      color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey500,
                                                      fontSize: 12,
                                                      fontFamily: AppThemeData.medium,
                                                    ),
                                                  )
                                                : TranslatedText(
                                                    controller.orderModel.value.address?.getFullAddress() ?? '',
                                                    style: TextStyle(
                                                      color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey500,
                                                      fontSize: 12,
                                                      fontFamily: AppThemeData.medium,
                                                    ),
                                                  ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (controller.orderModel.value.shiprocketPickupOtp != null) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                      decoration: BoxDecoration(
                                        color: themeChange.getThem()
                                            ? AppThemeData.warning500.withOpacity(0.35)
                                            : AppThemeData.warning50,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: AppThemeData.warning300),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          TranslatedText(
                                            "Pickup OTP",
                                            style: TextStyle(
                                              color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                              fontSize: 12,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            controller.orderModel.value.shiprocketPickupOtp!,
                                            style: TextStyle(
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontSize: 28,
                                              fontFamily: AppThemeData.semiBold,
                                              letterSpacing: 6,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          TranslatedText(
                                            "Share this OTP with the Shiprocket rider at pickup",
                                            style: TextStyle(
                                              color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                                              fontSize: 12,
                                              fontFamily: AppThemeData.regular,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    child: MySeparator(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                                  ),
                                  ListView.builder(
                                    shrinkWrap: true,
                                    padding: EdgeInsets.zero,
                                    itemCount: controller.orderModel.value.products!.length,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemBuilder: (context, index) {
                                      CartProductModel product = controller.orderModel.value.products![index];
                                      return Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisAlignment: MainAxisAlignment.start,
                                                  children: [
                                                    TranslatedText(
                                                      "${product.quantity}x ${product.name}",
                                                      style: TextStyle(
                                                        color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                                        fontSize: 16,
                                                        fontWeight: FontWeight.w500,
                                                        fontFamily: AppThemeData.semiBold,
                                                      ),
                                                    ),
                                                    product.taxSetting?.isEmpty == true || controller.orderTaxAmount.value > 0
                                                        ? SizedBox()
                                                        : TranslatedText(
                                                            "Tax: ${Constant.getTaxDisplayTranslatedText(product.taxSetting)}",
                                                            maxLines: 2,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300,
                                                              fontFamily: AppThemeData.semiBold,
                                                            ),
                                                          ),
                                                  ],
                                                ),
                                              ),
                                              Column(
                                                crossAxisAlignment: CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    double.parse(product.discountPrice ?? "0.0") <= 0
                                                        ? Constant.amountShow(amount: (double.parse(product.price.toString()) * double.parse(product.quantity.toString())).toString())
                                                        : Constant.amountShow(amount: (double.parse(product.discountPrice.toString()) * double.parse(product.quantity.toString())).toString()),
                                                    style: TextStyle(
                                                      color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                                      fontSize: 16,
                                                      fontWeight: FontWeight.w500,
                                                      fontFamily: AppThemeData.semiBold,
                                                    ),
                                                  ),
                                                  InkWell(
                                                    splashColor: Colors.transparent,
                                                    onTap: () {
                                                      Get.to(const ProductRatingViewScreen(), arguments: {"orderModel": controller.orderModel.value, "productId": product.id});
                                                    },
                                                    child: TranslatedText(
                                                      "View Ratings",
                                                      style: TextStyle(
                                                        color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300,
                                                        fontWeight: FontWeight.w500,
                                                        decoration: TextDecoration.underline,
                                                        fontFamily: AppThemeData.semiBold,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          product.variantInfo == null || product.variantInfo!.variantOptions!.isEmpty
                                              ? Container()
                                              : Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      TranslatedText(
                                                        "Variants",
                                                        textAlign: TextAlign.start,
                                                        style: TextStyle(
                                                          fontFamily: AppThemeData.semiBold,
                                                          color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                                                          fontSize: 16,
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                        height: 5,
                                                      ),
                                                      Wrap(
                                                        spacing: 6.0,
                                                        runSpacing: 6.0,
                                                        children: List.generate(
                                                          product.variantInfo!.variantOptions!.length,
                                                          (i) {
                                                            return Container(
                                                              decoration: ShapeDecoration(
                                                                color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
                                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                              ),
                                                              child: Padding(
                                                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                                                                child: TranslatedText(
                                                                  "${product.variantInfo!.variantOptions!.keys.elementAt(i)} : ${product.variantInfo!.variantOptions![product.variantInfo!.variantOptions!.keys.elementAt(i)]}",
                                                                  textAlign: TextAlign.start,
                                                                  style: TextStyle(
                                                                    fontFamily: AppThemeData.medium,
                                                                    color: themeChange.getThem() ? AppThemeData.grey500 : AppThemeData.grey400,
                                                                  ),
                                                                ),
                                                              ),
                                                            );
                                                          },
                                                        ).toList(),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                          product.extras == null || product.extras!.isEmpty
                                              ? const SizedBox()
                                              : Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    const SizedBox(
                                                      height: 10,
                                                    ),
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: TranslatedText(
                                                            "Addons",
                                                            textAlign: TextAlign.start,
                                                            style: TextStyle(
                                                              fontFamily: AppThemeData.semiBold,
                                                              color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                                                              fontSize: 16,
                                                            ),
                                                          ),
                                                        ),
                                                        Text(
                                                          Constant.amountShow(amount: (double.parse(product.extrasPrice.toString()) * double.parse(product.quantity.toString())).toString()),
                                                          textAlign: TextAlign.start,
                                                          style: TextStyle(
                                                            fontFamily: AppThemeData.semiBold,
                                                            color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300,
                                                            fontSize: 16,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Wrap(
                                                      spacing: 6.0,
                                                      runSpacing: 6.0,
                                                      children: List.generate(
                                                        product.extras!.length,
                                                        (i) {
                                                          return Container(
                                                            decoration: ShapeDecoration(
                                                              color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
                                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                            ),
                                                            child: Padding(
                                                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                                                              child: TranslatedText(
                                                                product.extras![i].toString(),
                                                                textAlign: TextAlign.start,
                                                                style: TextStyle(
                                                                  fontFamily: AppThemeData.medium,
                                                                  color: themeChange.getThem() ? AppThemeData.grey500 : AppThemeData.grey400,
                                                                ),
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      ).toList(),
                                                    ),
                                                  ],
                                                ),
                                        ],
                                      );
                                    },
                                  ),
                                  const SizedBox(
                                    height: 10,
                                  ),
                                  controller.orderModel.value.scheduleTime == null
                                      ? const SizedBox()
                                      : Row(
                                          children: [
                                            Expanded(
                                              child: TranslatedText(
                                                "Schedule Time",
                                                style: TextStyle(
                                                  color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w400,
                                                  fontFamily: AppThemeData.regular,
                                                ),
                                              ),
                                            ),
                                            TranslatedText(
                                              Constant.timestampToDateTime(controller.orderModel.value.scheduleTime!),
                                              style: TextStyle(
                                                color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                                fontFamily: AppThemeData.semiBold,
                                              ),
                                            ),
                                          ],
                                        ),
                                  const SizedBox(
                                    height: 5,
                                  ),
                                  controller.orderModel.value.notes == null || controller.orderModel.value.notes!.isEmpty
                                      ? const SizedBox()
                                      : InkWell(
                                          splashColor: Colors.transparent,
                                          onTap: () {
                                            showDialog(
                                              context: context,
                                              builder: (BuildContext context) {
                                                return viewRemarkDialog(controller, themeChange, controller.orderModel.value);
                                              },
                                            );
                                          },
                                          child: TranslatedText(
                                            "View Remarks",
                                            textAlign: TextAlign.start,
                                            style: TextStyle(
                                              fontFamily: AppThemeData.regular,
                                              decoration: TextDecoration.underline,
                                              color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(
                            height: 10,
                          ),
                          Container(
                            width: Responsive.width(100, context),
                            decoration: ShapeDecoration(
                              color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              shadows: const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 52,
                                )
                              ],
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                              child: Column(
                                children: [
                                  /// Item Total
                                  amountRow(
                                    title: "Item totals",
                                    amount: Constant.amountShow(amount: controller.subTotal.value.toString()),
                                    isDark: themeChange.getThem(),
                                  ),

                                  const SizedBox(height: 10),

                                  /// Coupon Discount
                                  amountRow(
                                    title: "Coupon Discount",
                                    amount: "- (${Constant.amountShow(amount: controller.couponAmount.value.toString())})",
                                    isDark: themeChange.getThem(),
                                    amountColor: AppThemeData.danger300,
                                  ),

                                  /// Special Discount
                                  if (controller.orderModel.value.vendor!.specialDiscountEnable == true) ...[
                                    const SizedBox(height: 10),
                                    amountRow(
                                      title: "Special Discount",
                                      amount: "- (${Constant.amountShow(amount: controller.specialDiscountAmount.value.toString())})",
                                      isDark: themeChange.getThem(),
                                      amountColor: AppThemeData.danger300,
                                    ),
                                  ],

                                  const SizedBox(height: 10),

                                  /// Packaging
                                  amountRow(
                                    title: "Packaging charge",
                                    amount: Constant.amountShow(amount: controller.packagingCharge.value.toString()),
                                    isDark: themeChange.getThem(),
                                  ),

                                  sectionDivider(themeChange.getThem()),

                                  /// Tax
                                  // InkWell(
                                  //   onTap: () {
                                  //     showBillBifurcationDialog(context, themeChange.getThem(), controller);
                                  //   },
                                  //   child: amountRow(
                                  //       title: "Tax amount",
                                  //       amount: Constant.amountShow(amount: controller.totalTaxAmount.value.toString()),
                                  //       isDark: themeChange.getThem(),
                                  //       textColour: AppThemeData.secondary300,
                                  //       underline: true),
                                  // ),
                                  //
                                  // sectionDivider(themeChange.getThem()),

                                  /// To Pay
                                  amountRow(
                                    title: "To Pay",
                                    amount: Constant.amountShow(amount: controller.totalAmount.value.toString(), decimalDigits: 3),
                                    amountColor: AppThemeData.primary300,
                                    isDark: themeChange.getThem(),
                                  ),

                                  if (Constant.adminCommission?.isEnabled == true) ...[
                                    const SizedBox(height: 10),
                                    amountRow(
                                      title: "Admin Commissions",
                                      amount: "-${Constant.amountShow(amount: controller.adminComm.value.toString(), decimalDigits: 3)}",
                                      isDark: themeChange.getThem(),
                                      amountColor: AppThemeData.danger300,
                                    ),
                                    const SizedBox(height: 10),
                                    amountRow(
                                      title: "Admin Commission Tax",
                                      amount: "-${Constant.amountShow(amount: controller.adminCommissionTax.value.toString(), decimalDigits: 3)}",
                                      isDark: themeChange.getThem(),
                                      amountColor: AppThemeData.danger300,
                                    ),
                                    const SizedBox(height: 10),
                                    amountRow(
                                      title: controller.hasGstNumber.value ? "TCS" : "TDS",
                                      amount: "-${Constant.amountShow(amount: controller.tdsTcsAmount.value.toString(), decimalDigits: 3)}",
                                      isDark: themeChange.getThem(),
                                      amountColor: AppThemeData.danger300,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          Builder(builder: (context) {
                            final order = controller.orderModel.value;
                            final status = order.status;
                            final showDriverCard = order.takeAway != true &&
                                order.isPosOrder != true &&
                                (order.hasDeliveryPartnerToCall || order.driver != null) &&
                                (status == Constant.orderShipped ||
                                    status == Constant.orderInTransit ||
                                    status == Constant.orderCompleted ||
                                    status == Constant.driverAccepted ||
                                    status == Constant.driverPending ||
                                    order.isShiprocketPartner);
                            if (!showDriverCard) return const SizedBox.shrink();
                            final callPhone = order.deliveryPartnerCallPhone ?? '';
                            final subtitle = order.isShiprocketPartner
                                ? (order.shiprocket?.currentStatus ??
                                    order.shiprocket?.status ??
                                    order.deliveryPartnerCallPhone ??
                                    'Shiprocket')
                                : (order.driver?.email ?? order.deliveryPartnerCallPhone ?? '');
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: MySeparator(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                                ),
                                TranslatedText(
                                  "Delivery Man Information",
                                  style: TextStyle(
                                    color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w400,
                                    fontFamily: AppThemeData.semiBold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    ClipOval(
                                      child: NetworkImageWidget(
                                        imageUrl: order.driver?.profilePictureURL ?? '',
                                        width: 40,
                                        height: 40,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          TranslatedText(
                                            order.deliveryPartnerDisplayName,
                                            style: TextStyle(
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontSize: 14,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          ),
                                          TranslatedText(
                                            subtitle,
                                            style: TextStyle(
                                              color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey500,
                                              fontSize: 12,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (callPhone.isNotEmpty)
                                      InkWell(
                                        splashColor: Colors.transparent,
                                        onTap: () => Constant.makePhoneCall(callPhone),
                                        child: Container(
                                          width: 42,
                                          height: 42,
                                          decoration: ShapeDecoration(
                                            shape: RoundedRectangleBorder(
                                              side: BorderSide(
                                                width: 1,
                                                color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey400,
                                              ),
                                              borderRadius: BorderRadius.circular(120),
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(8.0),
                                            child: SvgPicture.asset(
                                              "assets/icons/ic_phone_call.svg",
                                              color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey400,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            );
                          }),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: RoundedButtonFill(
                              title: "Print Invoice",
                              color: AppThemeData.danger300,
                              textColor: AppThemeData.grey50,
                              height: 5,
                              onPress: () async {
                                controller.printTicket(context);
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: RoundedButtonFill(
                              title: "Customer Bill Copy (PDF)",
                              color: AppThemeData.primary300,
                              textColor: AppThemeData.grey50,
                              height: 5,
                              onPress: () async {
                                InvoiceDownload.share(controller.orderModel.value.id);
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: RoundedButtonFill(
                              title: "Commission Invoice from Tangzo (PDF)",
                              color: AppThemeData.secondary300,
                              textColor: AppThemeData.grey50,
                              height: 5,
                              onPress: () async {
                                InvoiceDownload.share(controller.orderModel.value.id, kind: '/b2b');
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: RoundedButtonFill(
                              title: "Payout Advice / Settlement (PDF)",
                              color: AppThemeData.primary300,
                              textColor: AppThemeData.grey50,
                              height: 5,
                              onPress: () async {
                                InvoiceDownload.share(controller.orderModel.value.id, kind: '/payout');
                              },
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: RoundedButtonFill(
                              title: "3-Page Compliance Packet (PDF)",
                              color: AppThemeData.grey800,
                              textColor: AppThemeData.grey50,
                              height: 5,
                              onPress: () async {
                                InvoiceDownload.share(controller.orderModel.value.id, kind: '/packet');
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          );
        });
  }

  Widget amountRow({
    required String title,
    required String amount,
    required bool isDark,
    Color? textColour,
    Color? amountColor,
    bool? underline,
    Widget? trailing,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TranslatedText(
            title,
            style: TextStyle(
                fontFamily: AppThemeData.regular,
                color: textColour ?? (isDark ? AppThemeData.grey300 : AppThemeData.grey600),
                fontSize: 16,
                decoration: underline == true ? TextDecoration.underline : TextDecoration.none),
          ),
        ),
        trailing ??
            Text(
              amount,
              style: TextStyle(
                fontFamily: AppThemeData.regular,
                color: amountColor ?? (isDark ? AppThemeData.grey50 : AppThemeData.grey900),
                fontSize: 16,
              ),
            ),
      ],
    );
  }

  Widget sectionDivider(bool isDark) {
    return Column(
      children: [
        const SizedBox(height: 10),
        MySeparator(color: isDark ? AppThemeData.grey700 : AppThemeData.grey200),
        const SizedBox(height: 10),
      ],
    );
  }

  void showBillBifurcationDialog(BuildContext context, bool isDark, OrderDetailsController controller) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: isDark ? AppThemeData.grey900 : AppThemeData.grey50,
          insetPadding: const EdgeInsets.symmetric(horizontal: 10), // 🔥 KEY FIX
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: SizedBox(
            width: Responsive.width(100, context), // ✅ 90% width
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 5),
                  TranslatedText(
                    "Tax Details",
                    style: TextStyle(
                      fontFamily: AppThemeData.medium,
                      fontSize: 18,
                      color: isDark ? AppThemeData.grey50 : AppThemeData.grey900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (controller.productTaxAmount.value > 0)
                    amountRow(
                      title: "Tax on item total",
                      amount: Constant.amountShow(
                        amount: controller.productTaxAmount.value.toString(),
                      ),
                      isDark: isDark,
                    ),
                  if (controller.orderTaxAmount.value > 0)
                    amountRow(
                      title: "Tax on Order Total",
                      amount: Constant.amountShow(
                        amount: controller.orderTaxAmount.value.toString(),
                      ),
                      isDark: isDark,
                    ),
                  sectionDivider(isDark),
                  if (controller.packagingTaxAmount.value > 0)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: controller.orderModel.value.packagingTax!.length,
                      itemBuilder: (context, index) {
                        return amountRow(
                          title: "${controller.orderModel.value.packagingTax![index].title} ${'Tax on Packaging Fee'.tr}",
                          amount: Constant.amountShow(
                              amount: Constant.calculateTax(
                            taxModel: controller.orderModel.value.packagingTax![index],
                            amount: controller.packagingCharge.value.toString(),
                          ).toString()),
                          isDark: isDark,
                        );
                      },
                    ),
                  if (controller.packagingTaxAmount.value > 0) const SizedBox(height: 10),
                  if (controller.packagingTaxAmount.value > 0) sectionDivider(isDark),

                  /// To Pay
                  amountRow(
                    title: "Total Tax Amount",
                    amount: Constant.amountShow(amount: controller.totalTaxAmount.value.toString()),
                    amountColor: AppThemeData.primary300,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: TranslatedText("Close"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Dialog viewRemarkDialog(OrderDetailsController controller, themeChange, OrderModel orderModel) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.all(10),
      clipBehavior: Clip.antiAliasWithSaveLayer,
      backgroundColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
      child: SizedBox(
        width: 500,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: TranslatedText(
                  orderModel.notes.toString(),
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    fontFamily: AppThemeData.semiBold,
                    color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                    fontSize: 18,
                  ),
                ),
              ),
              RoundedButtonFill(
                title: "Cancel",
                color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
                textColor: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                onPress: () async {
                  Get.back();
                },
              ),
              const SizedBox(
                height: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
