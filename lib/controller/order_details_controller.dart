import 'dart:convert';
import 'dart:developer';

import 'package:esc_pos_utils/esc_pos_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/models/cart_product_model.dart';
import 'package:restaurant/models/order_model.dart';
import 'package:restaurant/models/tax_model.dart';
import 'package:restaurant/themes/app_them_data.dart';
import 'package:restaurant/utils/fire_store_utils.dart';

import 'package:restaurant/widget/translated_text.dart';

class OrderDetailsController extends GetxController {
  RxBool isLoading = true.obs;
  Rx<OrderModel> orderModel = OrderModel().obs;

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  Future<void> getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      orderModel.value = argumentData['orderModel'];
      await calculatePrice();
      // for (var element in orderModel.value.products!) {
      //   if (double.parse(element.discountPrice.toString()) <= 0) {
      //     subTotal.value = subTotal.value +
      //         double.parse(element.price.toString()) * double.parse(element.quantity.toString()) +
      //         (double.parse(element.extrasPrice.toString()) * double.parse(element.quantity.toString()));
      //   } else {
      //     subTotal.value = subTotal.value +
      //         double.parse(element.discountPrice.toString()) * double.parse(element.quantity.toString()) +
      //         (double.parse(element.extrasPrice.toString()) * double.parse(element.quantity.toString()));
      //   }
      // }
      //
      // if (orderModel.value.specialDiscount != null && orderModel.value.specialDiscount!['special_discount'] != null) {
      //   specialDiscount.value = double.parse(orderModel.value.specialDiscount!['special_discount'].toString());
      // }
      //
      // if (orderModel.value.taxSetting != null) {
      //   for (var element in orderModel.value.taxSetting!) {
      //     taxAmount.value = taxAmount.value +
      //         Constant.calculateTax(
      //             amount: (subTotal.value - double.parse(orderModel.value.discount.toString()) - specialDiscount.value).toString(),
      //             taxModel: element);
      //   }
      // }
      //
      // totalAmount.value = subTotal.value - double.parse(orderModel.value.discount.toString()) - specialDiscount.value + taxAmount.value;
    }

    isLoading.value = false;
  }

  RxDouble packagingCharge = 0.0.obs;
  RxDouble couponAmount = 0.0.obs;
  RxDouble specialDiscountAmount = 0.0.obs;

  RxDouble productTaxAmount = 0.0.obs;
  RxDouble orderTaxAmount = 0.0.obs;
  RxDouble packagingTaxAmount = 0.0.obs;
  RxDouble totalTaxAmount = 0.0.obs;

  RxDouble adminComm = 0.0.obs;
  RxDouble adminCommissionTax = 0.0.obs;
  RxDouble tdsTcsAmount = 0.0.obs;
  RxBool hasGstNumber = false.obs;
  RxDouble totalAmount = 0.0.obs;
  RxDouble subTotal = 0.0.obs;
  RxDouble totalRejectAmount = 0.0.obs;

  RxDouble driverDeliveryTaxAmount = 0.0.obs;
  RxDouble platformTaxAmount = 0.0.obs;
  RxDouble deliveryCharges = 0.0.obs;
  RxDouble deliveryTips = 0.0.obs;
  RxDouble platformFee = 0.0.obs;

  Future<void> calculatePrice() async {
    isLoading.value = true;

    // Reset
    subTotal.value = 0.0;
    specialDiscountAmount.value = 0.0;
    couponAmount.value = 0.0;

    productTaxAmount.value = 0.0;
    orderTaxAmount.value = 0.0;
    driverDeliveryTaxAmount.value = 0.0;
    packagingTaxAmount.value = 0.0;
    platformTaxAmount.value = 0.0;
    totalTaxAmount.value = 0.0;

    /// ---------------- SUBTOTAL ----------------
    for (var element in orderModel.value.products ?? []) {
      final double disc = double.tryParse(element.discountPrice?.toString() ?? '') ?? 0.0;
      final double reg = double.tryParse(element.price?.toString() ?? '') ?? 0.0;
      final double price = disc > 0 ? disc : reg;

      final double qty = double.tryParse(element.quantity?.toString() ?? '') ?? 0.0;
      final double extras = double.tryParse(element.extrasPrice?.toString() ?? '') ?? 0.0;

      subTotal.value += (price * qty) + (extras * qty);
    }

    /// ---------------- DISCOUNTS ----------------
    couponAmount.value = double.tryParse(orderModel.value.discount?.toString() ?? '') ?? 0.0;

    if (orderModel.value.specialDiscount != null && orderModel.value.specialDiscount!['special_discount'] != null) {
      specialDiscountAmount.value = double.tryParse(orderModel.value.specialDiscount!['special_discount'].toString()) ?? 0.0;
    }

    final double totalDiscount = couponAmount.value + specialDiscountAmount.value;

    /// ---------------- DISCOUNT RATIO ----------------
    double discountRatio = 0.0;
    if (subTotal.value > 0 && totalDiscount > 0) {
      discountRatio = totalDiscount / subTotal.value;
    }

    /// ---------------- PRODUCT TAX (AFTER DISCOUNT) ----------------
    if (orderModel.value.taxScope == "product") {
      for (var element in orderModel.value.products ?? []) {
        final double disc = double.tryParse(element.discountPrice?.toString() ?? '') ?? 0.0;
        final double reg = double.tryParse(element.price?.toString() ?? '') ?? 0.0;
        final double price = disc > 0 ? disc : reg;

        final double qty = double.tryParse(element.quantity?.toString() ?? '') ?? 0.0;
        final double extras = double.tryParse(element.extrasPrice?.toString() ?? '') ?? 0.0;

        final double itemAmount = (price * qty) + (extras * qty);

        final double discountedItemAmount = itemAmount - (itemAmount * discountRatio);

        for (var taxElement in element.taxSetting ?? []) {
          if (taxElement.type == "fix") {
            productTaxAmount.value += Constant.calculateTax(
                  amount: discountedItemAmount.toString(),
                  taxModel: taxElement,
                ) *
                qty;
          } else {
            productTaxAmount.value += Constant.calculateTax(
              amount: discountedItemAmount.toString(),
              taxModel: taxElement,
            );
          }
        }
      }
    }

    /// ---------------- ORDER LEVEL TAX ----------------
    if (orderModel.value.taxScope == "order") {
      for (var taxElement in orderModel.value.taxSetting ?? []) {
        orderTaxAmount.value += Constant.calculateTax(
          amount: (subTotal.value - totalDiscount).toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- OTHER CHARGES ----------------
    deliveryCharges.value = double.tryParse(orderModel.value.deliveryCharge?.toString() ?? '') ?? 0.0;

    deliveryTips.value = double.tryParse(orderModel.value.tipAmount?.toString() ?? '') ?? 0.0;

    packagingCharge.value = double.tryParse(orderModel.value.vendor?.packagingCharge ?? '') ?? 0.0;

    platformFee.value = double.tryParse(orderModel.value.platformFee ?? '') ?? 0.0;

    /// ---------------- DELIVERY TAX ----------------
    if (orderModel.value.takeAway != true && orderModel.value.vendor?.isSelfDelivery != true) {
      for (var taxElement in orderModel.value.driverDeliveryTax ?? []) {
        driverDeliveryTaxAmount.value += Constant.calculateTax(
          amount: deliveryCharges.value.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- PACKAGING TAX ----------------
    if (packagingCharge.value > 0) {
      for (var taxElement in orderModel.value.packagingTax ?? []) {
        packagingTaxAmount.value += Constant.calculateTax(
          amount: packagingCharge.value.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- PLATFORM TAX ----------------
    if (platformFee.value > 0) {
      for (var taxElement in orderModel.value.platformTax ?? []) {
        platformTaxAmount.value += Constant.calculateTax(
          amount: platformFee.value.toString(),
          taxModel: taxElement,
        );
      }
    }

    /// ---------------- TOTAL TAX ----------------
    totalTaxAmount.value = productTaxAmount.value + orderTaxAmount.value + packagingTaxAmount.value;

    /// ---------------- FINAL TOTAL ----------------
    totalAmount.value = (subTotal.value - totalDiscount) + packagingCharge.value;
    // Must match full customer payable (same as wallet debit).
    totalRejectAmount.value = totalAmount.value +
        productTaxAmount.value +
        orderTaxAmount.value +
        packagingTaxAmount.value +
        platformFee.value +
        platformTaxAmount.value +
        driverDeliveryTaxAmount.value +
        (orderModel.value.isFreeDelivery == true ? 0.0 : deliveryCharges.value) +
        deliveryTips.value;

    /// ---------------- ADMIN COMMISSION ----------------
    final double commissionRaw = double.tryParse(orderModel.value.adminCommission ?? '') ?? 0.0;
    if ((orderModel.value.adminCommissionType ?? 'Percent').toLowerCase() == 'percent') {
      final double? orderRate = double.tryParse(orderModel.value.adminCommission ?? '');
      final double rate = (orderRate != null && orderRate > 0)
          ? orderRate
          : (double.tryParse(
                Constant.vendorAdminCommission?.amount ??
                    Constant.adminCommission?.amount ??
                    '15',
              ) ??
              15.0);
      adminComm.value = subTotal.value * ((rate > 0 ? rate : 15.0) / 100);
    } else {
      adminComm.value = commissionRaw;
    }

    /// Admin Commission Tax from admin_commission taxes (excluding TCS/TDS)
    adminCommissionTax.value = Constant.calculateAdminCommissionTax(adminComm.value);

    /// TCS if GST exists, otherwise TDS, using tax collection rates on Total Amount
    String gstNumber = Constant.userModel?.userBankDetails?.gstNumber.trim() ?? '';
    if (gstNumber.isEmpty && orderModel.value.vendor?.author != null && orderModel.value.vendor!.author!.isNotEmpty) {
      final owner = await FireStoreUtils.getUserProfile(orderModel.value.vendor!.author!);
      gstNumber = owner?.userBankDetails?.gstNumber.trim() ?? '';
    }
    hasGstNumber.value = gstNumber.isNotEmpty;
    tdsTcsAmount.value = Constant.calculateTdsOrTcs(totalAmount.value, hasGst: hasGstNumber.value);

    isLoading.value = false;
  }

  Future<void> printTicket(BuildContext context) async {
    bool? isConnected = await PrintBluetoothThermal.connectionStatus;

    if (isConnected == true) {
      List<int> bytes = await getTicket();
      String base64Image = base64Encode(bytes);

      log(base64Image.toString());

      final result = await PrintBluetoothThermal.writeBytes(bytes);
      if (result == true) {
        showDialog(
          context: context,
          builder: (_) {
            final isDarkMode = Theme.of(context).brightness == Brightness.dark;
            final backgroundColor = isDarkMode ? AppThemeData.grey900 : AppThemeData.grey50;
            final textColor = isDarkMode ? AppThemeData.surface : AppThemeData.surfaceDark;

            return AlertDialog(
              backgroundColor: backgroundColor,
              title: TranslatedText(
                "Success",
                style: TextStyle(color: textColor),
              ),
              content: TranslatedText(
                "Invoice printed successfully.",
                style: TextStyle(color: textColor),
              ),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context); // Close dialog
                      },
                      child: TranslatedText('Close'),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      }
    } else {
      getBluetooth();
    }
  }

  RxList availableBluetoothDevices = [].obs;

  Future<void> getBluetooth() async {
    final List bluetooths = await PrintBluetoothThermal.pairedBluetooths;
    availableBluetoothDevices.value = bluetooths;
    showLoadingAlert();
  }

  Future<dynamic> showLoadingAlert() {
    return showDialog(
      context: Get.context!,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: TranslatedText('Connect Bluetooth device'),
          content: SizedBox(
              width: double.maxFinite,
              child: availableBluetoothDevices.isEmpty
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Center(child: TranslatedText("Please connect device from your bluetooth setting.")),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              Navigator.pop(context); // Close dialog
                            },
                            child: TranslatedText('Close'),
                          ),
                        ),
                      ],
                    )
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      ListView.builder(
                        itemCount: availableBluetoothDevices.length,
                        shrinkWrap: true,
                        itemBuilder: (context, index) {
                          BluetoothInfo device = availableBluetoothDevices[index];
                          log(device.name.toString());
                          return ListTile(
                            onTap: () {
                              setConnect(device.macAdress, context);
                              Navigator.pop(context);
                            },
                            title: TranslatedText(device.name),
                            subtitle: TranslatedText("Click to connect"),
                          );
                        },
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.pop(context); // Close dialog
                          },
                          child: TranslatedText('Close'),
                        ),
                      ),
                    ])),
        );
      },
    );
  }

  Future<void> setConnect(String mac, BuildContext context) async {
    final bool result = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
    if (result == true) {
      printTicket(context);
    }
  }

  Future<List<int>> getTicket() async {
    List<int> bytes = [];
    CapabilityProfile profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm80, profile);
    const spaceBetweenColumns = 50;
    const spaceBetweenColumns1 = 10;
    double allTotalProduct = 0.0;
    double totalAddonsPrice = 0.0;

    bytes += generator.text(orderModel.value.vendor!.title.toString(), styles: const PosStyles(align: PosAlign.center, height: PosTextSize.size2, width: PosTextSize.size2, bold: true), linesAfter: 1);
    bytes += generator.text(orderModel.value.vendor!.location.toString(), styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text('Phone: ${orderModel.value.vendor!.phonenumber}', styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text('TIN/VAT No.: xxxxxxxxxxxxx', styles: const PosStyles(align: PosAlign.center));
    generator.text(' ' * spaceBetweenColumns, styles: const PosStyles());
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns, styles: const PosStyles());
    bytes += generator.text(orderModel.value.id.toString(), styles: const PosStyles(align: PosAlign.left, bold: true, width: PosTextSize.size1, height: PosTextSize.size2));

    bytes += generator.text('Date: ${DateFormat('MMM d yyyy, h:mm:ss a').format(DateTime.fromMicrosecondsSinceEpoch(orderModel.value.vendor!.createdAt!.microsecondsSinceEpoch)).toString()} ',
        styles: const PosStyles(align: PosAlign.left));
    bytes += generator.row([
      PosColumn(
        text: 'Type',
        width: 5,
        styles: const PosStyles(
          align: PosAlign.left,
          height: PosTextSize.size1,
          width: PosTextSize.size1,
          bold: true,
        ),
      ),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
        text: orderModel.value.takeAway == false ? 'Deliver to door' : 'Takeaway',
        width: 5,
        styles: const PosStyles(
          align: PosAlign.right,
          height: PosTextSize.size1,
          width: PosTextSize.size1,
          bold: true,
        ),
      ),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.row([
      PosColumn(
        text: 'Item',
        width: 5,
        styles: const PosStyles(
          align: PosAlign.left,
          height: PosTextSize.size1,
          width: PosTextSize.size1,
          bold: true,
        ),
      ),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
        text: 'Price',
        width: 5,
        styles: const PosStyles(
          align: PosAlign.right,
          height: PosTextSize.size1,
          width: PosTextSize.size1,
          bold: true,
        ),
      ),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());

    List<CartProductModel> products = orderModel.value.products!;
    for (int i = 0; i < products.length; i++) {
      allTotalProduct += double.parse(products[i].price.toString()) * double.parse(products[i].quantity.toString());
      bytes += generator.row([
        PosColumn(
            text: products[i].name.toString(),
            width: 5,
            styles: const PosStyles(
              align: PosAlign.left,
              height: PosTextSize.size1,
              width: PosTextSize.size1,
            )),
        PosColumn(
          text: '',
          width: 1, // Spacer column
        ),
        PosColumn(
            text: '${products[i].price} x ${products[i].quantity}',
            width: 5,
            styles: const PosStyles(
              align: PosAlign.right,
              height: PosTextSize.size1,
              width: PosTextSize.size1,
            )),
        PosColumn(
          text: '',
          width: 1, // Spacer column
        ),
      ]);

      double singleProductTotal = double.parse(products[i].price.toString()) * double.parse(products[i].quantity.toString());
      bytes += generator.row([
        PosColumn(
            text: '',
            width: 5,
            styles: const PosStyles(
              align: PosAlign.left,
              height: PosTextSize.size1,
              width: PosTextSize.size1,
            )),
        PosColumn(
          text: '',
          width: 1, // Spacer column
        ),
        PosColumn(
            text: singleProductTotal.toStringAsFixed(Constant.currencyModel!.decimalDigits!),
            width: 5,
            styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
        PosColumn(
          text: '',
          width: 1, // Spacer column
        ),
      ]);

      VariantInfo? variantInfo;
      if (products[i].variantInfo != null) {
        variantInfo = products[i].variantInfo;
      }
      if (variantInfo != null)
        for (int l = 0; l < variantInfo.variantOptions!.length; l++) {
          bytes += generator.row([
            PosColumn(
                text: variantInfo.variantOptions!.isEmpty ? '' : "${variantInfo.variantOptions![variantInfo.variantOptions!.keys.elementAt(l)]}",
                width: 5,
                styles: const PosStyles(
                  align: PosAlign.left,
                  height: PosTextSize.size1,
                  width: PosTextSize.size1,
                )),
            PosColumn(
              text: '',
              width: 1, // Spacer column
            ),
            PosColumn(text: '', width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
            PosColumn(
              text: '',
              width: 1,
            ),
          ]);
        }

      generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
      bytes += generator.hr(ch: '-', len: 32);
      generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());

      List addOnVal = [];
      List addOnValPrice = [];
      if (products[i].extras == null) {
        addOnVal.clear();
      } else {
        if (products[i].extras is String) {
          if (products[i].extras.toString() == '[]') {
            addOnVal.clear();
          } else {
            String extraDecode = products[i].extras.toString().replaceAll("[", "").replaceAll("]", "").replaceAll("\"", "");
            if (extraDecode.contains(",")) {
              addOnVal = extraDecode.split(",");
            } else {
              if (extraDecode.trim().isNotEmpty) {
                addOnVal = [extraDecode];
              }
            }
          }
        }

        if (products[i].extras is List) {
          addOnVal = List.from(products[i].extras!);
        }
      }
      if (products[i].extrasPrice == null) {
        addOnValPrice.clear();
      } else {
        if (products[i].extrasPrice is String) {
          if (products[i].extrasPrice == '[]') {
            addOnValPrice.clear();
          } else {
            String extraDecode = products[i].extrasPrice.toString().replaceAll("[", "").replaceAll("]", "").replaceAll("\"", "");
            if (extraDecode.contains(",")) {
              addOnValPrice = extraDecode.split(",");
            } else {
              if (extraDecode.trim().isNotEmpty) {
                addOnValPrice = [extraDecode];
              }
            }
          }
        }

        if (products[i].extras is List) {
          addOnVal = List.from(products[i].extras ?? []);
        }
        if (products[i].extrasPrice is List) {
          addOnValPrice = List.from(products[i].extras ?? []);
        }
      }
      for (int k = 0; k < addOnVal.length; k++) {
        // Access elements from both lists
        var element = addOnVal[k];
        var element1 = addOnValPrice[k];

        double addonsPrice = double.parse(element1) * double.parse(products[i].quantity.toString());

        bytes += generator.row([
          PosColumn(
              text: element.toString().replaceAll(",", ",\n"),
              width: 5,
              styles: const PosStyles(
                align: PosAlign.left,
                height: PosTextSize.size1,
                width: PosTextSize.size1,
              )),
          PosColumn(
            text: '',
            width: 1, // Spacer column
          ),
          PosColumn(
              text: addonsPrice.toString(),
              width: 5,
              styles: const PosStyles(
                align: PosAlign.right,
                height: PosTextSize.size1,
                width: PosTextSize.size1,
              )),
          PosColumn(
            text: '',
            width: 1, // Spacer column
          ),
        ]);
        bytes += generator.row([
          PosColumn(
              text: "${element1.toString().replaceAll(",", ",\n")} x ${double.parse(products[i].quantity.toString())}",
              width: 5,
              styles: const PosStyles(
                align: PosAlign.left,
                height: PosTextSize.size1,
                width: PosTextSize.size1,
              )),
          PosColumn(
            text: '',
            width: 1, // Spacer column
          ),
          PosColumn(
              text: '',
              width: 5,
              styles: const PosStyles(
                align: PosAlign.right,
                height: PosTextSize.size1,
                width: PosTextSize.size1,
              )),
          PosColumn(
            text: '',
            width: 1, // Spacer column
          ),
        ]);

        generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
        bytes += generator.hr(ch: '-', len: 32);
        generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
      }
    }
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.row([
      PosColumn(
          text: 'Subtotal -> Items:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
            //bold: true,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: "${allTotalProduct + totalAddonsPrice}",
          width: 5,
          styles: const PosStyles(
            align: PosAlign.right,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
            bold: true,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());

    for (int i = 0; i < orderModel.value.taxSetting!.length; i++) {
      TaxModel taxModel = orderModel.value.taxSetting![i];
      bytes += generator.row([
        PosColumn(
            text: taxModel.title.toString(),
            width: 5,
            styles: const PosStyles(
              align: PosAlign.left,
              height: PosTextSize.size1,
              width: PosTextSize.size1,
            )),
        PosColumn(
          text: '',
          width: 1, // Spacer column
        ),
        PosColumn(
            text: Constant.amountShow(
                amount: Constant.calculateTax(
                        amount: ((double.tryParse(subTotal.value.toString()) ?? 0.0) - (double.tryParse(orderModel.value.discount?.toString() ?? '') ?? 0.0) - specialDiscountAmount.value).toString(),
                        taxModel: taxModel)
                    .toString()),
            width: 5,
            styles: const PosStyles(
              align: PosAlign.right,
              height: PosTextSize.size1,
              width: PosTextSize.size1,
            )),
        PosColumn(
          text: '',
          width: 1, // Spacer column
        ),
      ]);
    }
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    double totalTaxAmount = 0;

    if (orderModel.value.taxSetting != null) {
      for (var element in orderModel.value.taxSetting!) {
        totalTaxAmount = (((double.tryParse(subTotal.value.toString()) ?? 0.0) * (double.tryParse(element.tax?.toString() ?? '') ?? 0.0)) / 100);
      }
    }

    bytes += generator.row([
      PosColumn(
          text: 'Subtotal-> Tax:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
            //bold: true,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: totalTaxAmount.toStringAsFixed(Constant.currencyModel?.decimalDigits ?? 2),
          width: 5,
          styles: const PosStyles(
            align: PosAlign.right,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
            bold: true,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);

    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.row([
      PosColumn(
          text: 'Service Charge:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: '0.00',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.right,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: 'Delivery Charge:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: orderModel.value.isFreeDelivery == true
              ? 'Free'
              : orderModel.value.deliveryCharge == null
                  ? "0.0"
                  : (double.tryParse(orderModel.value.deliveryCharge?.toString() ?? '') ?? 0.0).toString(),
          width: 5,
          styles: const PosStyles(
            align: PosAlign.right,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: 'Delivery Man Tip:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: (orderModel.value.tipAmount ?? '').isEmpty ? "0.0" : orderModel.value.tipAmount!,
          width: 5,
          styles: const PosStyles(
            align: PosAlign.right,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.row([
      PosColumn(text: 'Grand Total:', width: 5, styles: const PosStyles(align: PosAlign.left, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: Constant.amountShow(amount: totalAmount.value.toString()), width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: 'Discount:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: (double.tryParse(orderModel.value.discount?.toString() ?? '') ?? 0.0).toStringAsFixed(Constant.currencyModel?.decimalDigits ?? 2),
          width: 5,
          styles: const PosStyles(
            align: PosAlign.right,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
            bold: true,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: 'Total due:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: Constant.amountShow(amount: totalAmount.value.toString()), width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: 'Total payment:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(
          text: Constant.amountShow(amount: totalAmount.value.toString()), width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: 'Change due:',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(text: '0', width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);

    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    generator.text(' ' * spaceBetweenColumns, styles: const PosStyles());
    bytes += generator.row([
      PosColumn(
          text: 'Billing to : Walkin',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(text: '', width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: '${'Bill Address:'.tr} ${orderModel.value.address ?? ''}',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(text: '', width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: '${'Bill By:'.tr} ${orderModel.value.vendor!.authorName}',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(text: '', width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: 'Table: none',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(text: '', width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    bytes += generator.row([
      PosColumn(
          text: '${'Order ID:'.tr} ${orderModel.value.id.toString()}',
          width: 5,
          styles: const PosStyles(
            align: PosAlign.left,
            height: PosTextSize.size1,
            width: PosTextSize.size1,
            bold: true,
          )),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
      PosColumn(text: '', width: 5, styles: const PosStyles(align: PosAlign.right, height: PosTextSize.size1, width: PosTextSize.size1, bold: true)),
      PosColumn(
        text: '',
        width: 1, // Spacer column
      ),
    ]);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns1, styles: const PosStyles());
    bytes += generator.text('Thank you very much', styles: const PosStyles(align: PosAlign.center, bold: true));
    bytes += generator.text('Please do come again!!', styles: const PosStyles(align: PosAlign.center, bold: true));
    generator.text(' ' * spaceBetweenColumns, styles: const PosStyles());
    bytes += generator.hr(ch: '-', len: 32);
    generator.text(' ' * spaceBetweenColumns, styles: const PosStyles());
    bytes += generator.cut();
    return bytes;
  }
}
