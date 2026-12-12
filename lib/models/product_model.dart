import 'package:restaurant/utils/timestamp.dart';
import 'package:restaurant/models/tax_model.dart';

class ProductModel {
  int? fats;
  String? vendorID;
  bool? veg;
  bool? publish;
  List<dynamic>? addOnsTitle;
  int? calories;
  int? proteins;
  List<dynamic>? addOnsPrice;
  num? reviewsSum;
  bool? takeawayOption;
  String? name;
  Map<String, dynamic>? reviewAttributes;
  Map<String, dynamic>? productSpecification;
  ItemAttribute? itemAttribute;
  String? id;
  int? quantity;
  int? grams;
  num? reviewsCount;
  String? disPrice;
  List<dynamic>? photos;
  bool? nonveg;
  String? photo;
  String? price;
  String? categoryID;
  String? description;
  Timestamp? createdAt;
  List<TaxModel>? taxSetting;

  ProductModel(
      {this.fats,
      this.vendorID,
      this.veg,
      this.publish,
      this.addOnsTitle,
      this.calories,
      this.proteins,
      this.addOnsPrice,
      this.reviewsSum,
      this.takeawayOption,
      this.name,
      this.reviewAttributes,
      this.productSpecification,
      this.itemAttribute,
      this.id,
      this.quantity,
      this.grams,
      this.reviewsCount,
      this.disPrice,
      this.photos,
      this.nonveg,
      this.photo,
      this.price,
      this.categoryID,
      this.description,
      this.createdAt,
      this.taxSetting});

  ProductModel.fromJson(Map<String, dynamic> json) {
    fats = json['fats'] is int ? json['fats'] : int.tryParse(json['fats']?.toString() ?? '');
    vendorID = (json['vendorID'] ?? json['vendorId'])?.toString();
    veg = json['veg'];
    publish = json['publish'];
    if (json['addOnsTitle'] is List) {
      addOnsTitle = json['addOnsTitle'];
      addOnsPrice = json['addOnsPrice'];
    } else if (json['addOns'] is List) {
      addOnsTitle = (json['addOns'] as List).map((e) => e is Map ? (e['title'] ?? '').toString() : '').toList();
      addOnsPrice = (json['addOns'] as List).map((e) => e is Map ? (e['price'] ?? '0').toString() : '0').toList();
    } else {
      addOnsTitle = json['addOnsTitle'];
      addOnsPrice = json['addOnsPrice'];
    }
    calories = json['calories'] is int ? json['calories'] : int.tryParse(json['calories']?.toString() ?? '');
    proteins = json['proteins'] is int ? json['proteins'] : int.tryParse(json['proteins']?.toString() ?? '');
    reviewsSum = num.tryParse('${json['reviewsSum'] ?? 0}') ?? 0.0;
    takeawayOption = json['takeawayOption'];
    name = json['name'];
    reviewAttributes = json['reviewAttributes'] is Map ? Map<String, dynamic>.from(json['reviewAttributes']) : null;
    final rawSpec = json['product_specification'] ?? json['specification'];
    productSpecification = rawSpec is Map ? Map<String, dynamic>.from(rawSpec) : null;
    final rawAttr = json['item_attribute'] ?? json['itemAttribute'];
    itemAttribute = rawAttr is Map ? ItemAttribute.fromJson(Map<String, dynamic>.from(rawAttr)) : null;
    id = json['id']?.toString();
    quantity = json['quantity'] is int ? json['quantity'] : int.tryParse(json['quantity']?.toString() ?? '');
    grams = json['grams'] is int ? json['grams'] : int.tryParse(json['grams']?.toString() ?? '');
    reviewsCount = num.tryParse('${json['reviewsCount'] ?? 0}') ?? 0;
    disPrice = (json['disPrice'] ?? json['discountPrice'] ?? "0").toString();
    photos = json['photos'] is List ? json['photos'] : [];
    nonveg = json['nonveg'];
    photo = json['photo'];
    price = (json['price'] ?? "0").toString();
    categoryID = (json['categoryID'] ?? json['categoryId'])?.toString();
    description = json['description'];
    createdAt = Timestamp.parse(json['createdAt']);
    if (json['taxSetting'] is List) {
      taxSetting = <TaxModel>[];
      for (final v in json['taxSetting']) {
        if (v is Map) {
          taxSetting!.add(TaxModel.fromJson(Map<String, dynamic>.from(v)));
        }
      }
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (id != null && id!.isNotEmpty) {
      data['id'] = id;
    }
    data['fats'] = fats ?? 0;
    data['vendorID'] = vendorID;
    data['veg'] = veg ?? true;
    data['nonveg'] = nonveg ?? false;
    data['publish'] = publish ?? true;
    data['takeawayOption'] = takeawayOption ?? false;
    data['calories'] = calories ?? 0;
    data['proteins'] = proteins ?? 0;
    data['grams'] = grams ?? 0;
    data['quantity'] = quantity ?? -1;
    data['name'] = name ?? '';
    data['description'] = description ?? '';
    data['categoryId'] = categoryID;
    data['price'] = double.tryParse(price ?? '0') ?? 0;
    final parsedDiscount = double.tryParse(disPrice ?? '');
    if (parsedDiscount != null && parsedDiscount > 0) {
      data['discountPrice'] = parsedDiscount;
    } else {
      data['discountPrice'] = null;
    }
    data['photo'] = photo ?? '';
    data['photos'] = (photos ?? []).map((e) => e.toString()).toList();

    final titles = addOnsTitle ?? [];
    final prices = addOnsPrice ?? [];
    final List<Map<String, dynamic>> addOns = [];
    for (int i = 0; i < titles.length; i++) {
      final title = titles[i]?.toString().trim() ?? '';
      if (title.isEmpty) continue;
      final addOnPrice = i < prices.length
          ? (double.tryParse(prices[i]?.toString() ?? '0') ?? 0)
          : 0;
      addOns.add({'title': title, 'price': addOnPrice});
    }
    data['addOns'] = addOns;

    if (productSpecification != null) {
      data['specification'] = productSpecification!.map(
        (key, value) => MapEntry(key, value?.toString() ?? ''),
      );
    }
    if (itemAttribute != null) {
      data['itemAttribute'] = itemAttribute!.toJson();
    }
    if (createdAt != null) {
      data['createdAt'] = createdAt!.toJson();
    }
    if (taxSetting != null) {
      data['taxSetting'] = taxSetting!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class ItemAttribute {
  List<Attributes>? attributes;
  List<Variants>? variants;

  ItemAttribute({this.attributes, this.variants});

  ItemAttribute.fromJson(Map<String, dynamic> json) {
    if (json['attributes'] != null) {
      attributes = <Attributes>[];
      json['attributes'].forEach((v) {
        attributes!.add(Attributes.fromJson(v));
      });
    }
    if (json['variants'] != null) {
      variants = <Variants>[];
      json['variants'].forEach((v) {
        variants!.add(Variants.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (attributes != null) {
      data['attributes'] = attributes!.map((v) => v.toJson()).toList();
    }
    data['variants'] = variants?.map((v) => v.toJson()).toList() ?? [];
    return data;
  }
}

class Attributes {
  String? attributeId;
  List<String>? attributeOptions;

  Attributes({this.attributeId, this.attributeOptions});

  Attributes.fromJson(Map<String, dynamic> json) {
    attributeId = (json['attribute_id'] ?? json['attributeId'])?.toString();
    final opts = json['attribute_options'] ?? json['attributeOptions'];
    attributeOptions = opts is List ? opts.map((e) => e.toString()).toList() : [];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['attributeId'] = attributeId ?? '';
    data['attributeOptions'] = attributeOptions ?? <String>[];
    return data;
  }
}

class Variants {
  String? variantId;
  String? variantImage;
  String? variantPrice;
  String? variantQuantity;
  String? variantSku;

  Variants({this.variantId, this.variantImage, this.variantPrice, this.variantQuantity, this.variantSku});

  Variants.fromJson(Map<String, dynamic> json) {
    variantId = (json['variant_id'] ?? json['variantId'])?.toString();
    variantImage = (json['variant_image'] ?? json['variantImage'])?.toString();
    variantPrice = (json['variant_price'] ?? json['variantPrice'] ?? '0').toString();
    variantQuantity = (json['variant_quantity'] ?? json['variantQuantity'] ?? '0').toString();
    variantSku = (json['variant_sku'] ?? json['variantSku'])?.toString();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['variantId'] = variantId ?? '';
    if (variantImage != null && variantImage!.isNotEmpty) {
      data['variantImage'] = variantImage;
    }
    data['variantPrice'] = double.tryParse(variantPrice ?? '0') ?? 0;
    data['variantQuantity'] = int.tryParse(variantQuantity ?? '-1') ?? -1;
    data['variantSku'] = variantSku ?? '';
    return data;
  }
}

class ProductSpecificationModel {
  String? lable;
  String? value;

  ProductSpecificationModel({this.lable, this.value});

  ProductSpecificationModel.fromJson(Map<String, dynamic> json) {
    lable = json['lable'];
    value = json['value'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['lable'] = lable;
    data['value'] = value;
    return data;
  }
}
