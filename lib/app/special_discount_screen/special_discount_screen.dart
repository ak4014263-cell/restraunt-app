import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:restaurant/constant/constant.dart';
import 'package:restaurant/constant/show_toast_dialog.dart';
import 'package:restaurant/controller/special_discount_controller.dart';
import 'package:restaurant/themes/app_them_data.dart';
import 'package:restaurant/themes/round_button_fill.dart';
import 'package:restaurant/utils/dark_theme_provider.dart';
import 'package:restaurant/utils/translation_notifier.dart';

import 'package:restaurant/widget/my_separator.dart';
import 'package:restaurant/widget/translated_text.dart';

class SpecialDiscountScreen extends StatelessWidget {
  const SpecialDiscountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
        init: SpecialDiscountController(),
        builder: (controller) {
          return Scaffold(
            backgroundColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
            appBar: AppBar(
              backgroundColor: AppThemeData.secondary300,
              centerTitle: false,
              iconTheme: IconThemeData(color: AppThemeData.grey50, size: 20),
              title: TranslatedText(
                "Special Discounts",
                style: TextStyle(color: AppThemeData.grey50, fontSize: 18, fontFamily: AppThemeData.medium),
              ),
            ),
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TranslatedText(
                          "Special Discount amount",
                          style: TextStyle(
                            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                            fontSize: 18,
                            fontFamily: AppThemeData.medium,
                          ),
                        ),
                      ),
                      Transform.scale(
                        scale: 0.8,
                        child: CupertinoSwitch(
                          activeTrackColor: AppThemeData.secondary300,
                          value: controller.isSpecialSwitched.value,
                          onChanged: (value) {
                            controller.isSpecialSwitched.value = value;
                          },
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 5),
                  Expanded(
                    child: Container(
                      decoration: ShapeDecoration(
                        color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: controller.specialDiscount.length,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: TranslatedText(
                                        "${controller.specialDiscount[index].day}",
                                        style: TextStyle(
                                          color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                          fontSize: 18,
                                          fontFamily: AppThemeData.medium,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                        splashColor: Colors.transparent,
                                        onTap: () {
                                          controller.addValue(index);
                                        },
                                        child: SvgPicture.asset("assets/icons/ic_add_one.svg"))
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    itemCount: controller.specialDiscount[index].timeslot!.length,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemBuilder: (context, indexTimeSlot) {
                                      return Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Column(
                                          children: [
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Expanded(
                                                    child: InkWell(
                                                  splashColor: Colors.transparent,
                                                  onTap: () async {
                                                    TimeOfDay? startTime = await _selectTime(context);
                                                    if (startTime != null) {
                                                      controller.specialDiscount[index].timeslot![indexTimeSlot].from =
                                                          DateFormat('HH:mm').format(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, startTime.hour, startTime.minute));
                                                    }
                                                  },
                                                  child: Container(
                                                    decoration: ShapeDecoration(
                                                      color: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius: BorderRadius.circular(12),
                                                      ),
                                                    ),
                                                    child: Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                      child: Padding(
                                                        padding: const EdgeInsets.all(8.0),
                                                        child: TranslatedText(
                                                          controller.specialDiscount[index].timeslot![indexTimeSlot].from!.isEmpty
                                                              ? 'Start Time'.tr
                                                              : controller.specialDiscount[index].timeslot![indexTimeSlot].from.toString(),
                                                          style: TextStyle(
                                                              color: controller.specialDiscount[index].timeslot![indexTimeSlot].to!.isEmpty
                                                                  ? themeChange.getThem()
                                                                      ? AppThemeData.grey600
                                                                      : AppThemeData.grey400
                                                                  : themeChange.getThem()
                                                                      ? AppThemeData.grey100
                                                                      : AppThemeData.grey900),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                )),
                                                const SizedBox(
                                                  width: 10,
                                                ),
                                                Expanded(
                                                    child: InkWell(
                                                  splashColor: Colors.transparent,
                                                  onTap: () async {
                                                    TimeOfDay? endTimeOfDay = await _selectTime(context);

                                                    if (endTimeOfDay != null) {
                                                      final fromStr = controller.specialDiscount[index].timeslot?[indexTimeSlot].from ?? '';
                                                      if (fromStr.isEmpty) {
                                                        ShowToastDialog.showToast("Please select Start Time first");
                                                        return;
                                                      }
                                                      DateTime time;
                                                      try {
                                                        time = DateFormat("HH:mm").parse(fromStr);
                                                      } catch (_) {
                                                        ShowToastDialog.showToast("Please select Valid Time");
                                                        return;
                                                      }
                                                      DateTime endTime = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, endTimeOfDay.hour, endTimeOfDay.minute);
                                                      DateTime startTime = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, time.hour, time.minute);

                                                      if (startTime.isAfter(endTime)) {
                                                        ShowToastDialog.showToast("Please select Valid Time");
                                                      } else {
                                                        if (endTimeOfDay.format(context).toString() == "12:00 AM") {
                                                          controller.specialDiscount[index].timeslot![indexTimeSlot].to =
                                                              DateFormat('HH:mm').format(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, 23, 59));
                                                        } else {
                                                          controller.specialDiscount[index].timeslot![indexTimeSlot].to = DateFormat('HH:mm')
                                                              .format(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, endTimeOfDay.hour, endTimeOfDay.minute));
                                                        }
                                                      }
                                                    }
                                                  },
                                                  child: Container(
                                                    decoration: ShapeDecoration(
                                                      color: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius: BorderRadius.circular(12),
                                                      ),
                                                    ),
                                                    child: Padding(
                                                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                                                      child: Padding(
                                                        padding: const EdgeInsets.all(8.0),
                                                        child: TranslatedText(
                                                          controller.specialDiscount[index].timeslot![indexTimeSlot].to!.isEmpty
                                                              ? 'End Time'.tr
                                                              : controller.specialDiscount[index].timeslot![indexTimeSlot].to.toString(),
                                                          style: TextStyle(
                                                              color: controller.specialDiscount[index].timeslot![indexTimeSlot].to!.isEmpty
                                                                  ? themeChange.getThem()
                                                                      ? AppThemeData.grey600
                                                                      : AppThemeData.grey400
                                                                  : themeChange.getThem()
                                                                      ? AppThemeData.grey100
                                                                      : AppThemeData.grey800),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                )),
                                                const SizedBox(
                                                  width: 10,
                                                ),
                                                Expanded(
                                                    child: ValueListenableBuilder(
                                                        valueListenable: TranslationNotifier.refresh,
                                                        builder: (_, __, ___) {
                                                          return TextFormField(
                                                              textAlignVertical: TextAlignVertical.center,
                                                              textInputAction: TextInputAction.next,
                                                              initialValue: controller.specialDiscount[index].timeslot![indexTimeSlot].discount,
                                                              onChanged: (text) {
                                                                controller.specialDiscount[index].timeslot![indexTimeSlot].discount = text;
                                                              },
                                                              keyboardType: TextInputType.number,
                                                              decoration: InputDecoration(
                                                                contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                                                                hintText: 'Discount'.tr,
                                                                filled: true,
                                                                isDense: true,
                                                                fillColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
                                                                disabledBorder: UnderlineInputBorder(
                                                                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                                  borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                                ),
                                                                focusedBorder: OutlineInputBorder(
                                                                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                                  borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300, width: 1),
                                                                ),
                                                                enabledBorder: OutlineInputBorder(
                                                                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                                  borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                                ),
                                                                errorBorder: OutlineInputBorder(
                                                                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                                  borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                                ),
                                                                border: OutlineInputBorder(
                                                                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                                  borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                                ),
                                                                hintStyle: TextStyle(
                                                                  fontSize: 14,
                                                                  color: themeChange.getThem() ? AppThemeData.grey600 : AppThemeData.grey400,
                                                                  fontFamily: AppThemeData.regular,
                                                                ),
                                                                suffix: Padding(
                                                                  padding: const EdgeInsets.symmetric(horizontal: 5),
                                                                  child: TranslatedText(
                                                                    controller.specialDiscount[index].timeslot![indexTimeSlot].type == "percentage" ? "%" : "${Constant.currencyModel!.symbol}",
                                                                    style: TextStyle(
                                                                        color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.semiBold, fontSize: 14),
                                                                  ),
                                                                ),
                                                              ));
                                                        }))
                                              ],
                                            ),
                                            const SizedBox(
                                              height: 10,
                                            ),
                                            Row(
                                              children: [
                                                Expanded(
                                                  flex: 4,
                                                  child: DropdownButtonFormField<String>(
                                                      isExpanded: true,
                                                      hint: TranslatedText(
                                                        'Select Type',
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey700,
                                                          fontFamily: AppThemeData.regular,
                                                        ),
                                                      ),
                                                      icon: const Icon(Icons.keyboard_arrow_down_outlined),
                                                      decoration: InputDecoration(
                                                        errorStyle: const TextStyle(color: Colors.red),
                                                        isDense: true,
                                                        filled: true,
                                                        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                                                        fillColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
                                                        disabledBorder: UnderlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                        ),
                                                        focusedBorder: OutlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300, width: 1),
                                                        ),
                                                        enabledBorder: OutlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                        ),
                                                        errorBorder: OutlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                        ),
                                                        border: OutlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                        ),
                                                      ),
                                                      initialValue: controller.specialDiscount[index].timeslot![indexTimeSlot].discountType == "dinein" ? "Dine-In Discount" : "Delivery Discount",
                                                      onChanged: (value) {
                                                        if (value == "Dine-In Discount") {
                                                          controller.specialDiscount[index].timeslot![indexTimeSlot].discountType = "dinein";
                                                        } else {
                                                          controller.specialDiscount[index].timeslot![indexTimeSlot].discountType = "delivery";
                                                        }
                                                        controller.update();
                                                      },
                                                      style: TextStyle(fontSize: 14, color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.medium),
                                                      items: controller.discountType.map((item) {
                                                        return DropdownMenuItem<String>(
                                                          value: item,
                                                          child: TranslatedText(item.toString()),
                                                        );
                                                      }).toList()),
                                                ),
                                                const SizedBox(
                                                  width: 10,
                                                ),
                                                Expanded(
                                                  flex: 3,
                                                  child: DropdownButtonFormField<String>(
                                                      isExpanded: true,
                                                      hint: TranslatedText(
                                                        'Select Type',
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey700,
                                                          fontFamily: AppThemeData.regular,
                                                        ),
                                                      ),
                                                      icon: const Icon(Icons.keyboard_arrow_down_outlined),
                                                      decoration: InputDecoration(
                                                        errorStyle: const TextStyle(color: Colors.red),
                                                        isDense: true,
                                                        filled: true,
                                                        contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                                                        fillColor: themeChange.getThem() ? AppThemeData.surfaceDark : AppThemeData.surface,
                                                        disabledBorder: UnderlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                        ),
                                                        focusedBorder: OutlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300, width: 1),
                                                        ),
                                                        enabledBorder: OutlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                        ),
                                                        errorBorder: OutlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                        ),
                                                        border: OutlineInputBorder(
                                                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                                                          borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50, width: 1),
                                                        ),
                                                      ),
                                                      initialValue: controller.specialDiscount[index].timeslot![indexTimeSlot].type == "amount" ? Constant.currencyModel!.symbol : "%",
                                                      onChanged: (value) {
                                                        controller.changeValue(index, indexTimeSlot, value == Constant.currencyModel!.symbol! ? "amount" : "percentage");
                                                        // if (value == Constant.currencyModel!.symbol!) {
                                                        //   controller.specialDiscount[index].timeslot![indexTimeSlot].type = "amount";
                                                        // } else {
                                                        //   controller.specialDiscount[index].timeslot![indexTimeSlot].type = "percentage";
                                                        // }
                                                        controller.update();
                                                      },
                                                      style: TextStyle(fontSize: 14, color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.medium),
                                                      items: controller.type.map((item) {
                                                        return DropdownMenuItem<String>(
                                                          value: item,
                                                          child: TranslatedText(item.tr.toString()),
                                                        );
                                                      }).toList()),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(
                                              height: 10,
                                            ),
                                            InkWell(
                                              splashColor: Colors.transparent,
                                              onTap: () {
                                                controller.remove(index, indexTimeSlot);
                                              },
                                              child: TranslatedText(
                                                "Remove Discount",
                                                style: TextStyle(color: themeChange.getThem() ? AppThemeData.danger300 : AppThemeData.danger300, fontSize: 16, fontFamily: AppThemeData.medium),
                                              ),
                                            )
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                )
                              ],
                            ),
                          );
                        },
                        separatorBuilder: (BuildContext context, int index) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: MySeparator(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                          );
                        },
                      ),
                    ),
                  )
                ],
              ),
            ),
            bottomNavigationBar: Container(
              color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: RoundedButtonFill(
                  title: "Save Details",
                  height: 5.5,
                  color: themeChange.getThem() ? AppThemeData.secondary300 : AppThemeData.secondary300,
                  textColor: AppThemeData.grey50,
                  fontSizes: 16,
                  onPress: () async {
                    bool isEmptyField = false;
                    for (var element in controller.specialDiscount) {
                      var emptyList = element.timeslot!.where(
                          (element) => element.discount!.isEmpty || element.from!.isEmpty || element.to!.isEmpty || (element.type == "percentage" && double.parse(element.discount.toString()) > 100));
                      if (element.timeslot!.isNotEmpty && emptyList.isNotEmpty && !isEmptyField) {
                        ShowToastDialog.showToast("Please enter valid details");
                        isEmptyField = true;
                        continue;
                      }
                    }

                    if (!isEmptyField) {
                      controller.saveSpecialOffer();
                    }
                  },
                ),
              ),
            ),
          );
        });
  }

  Future<TimeOfDay?> _selectTime(BuildContext context) async {
    FocusScope.of(context).requestFocus(FocusNode()); //remove focus
    final TimeOfDay? newTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (newTime != null) {
      return newTime;
    }
    return null;
  }
}
