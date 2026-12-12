import 'package:flutter/foundation.dart';
import 'package:restaurant/models/product_model.dart';
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/services/api_service.dart';
import 'package:restaurant/utils/preferences.dart';
import 'package:restaurant/utils/timestamp.dart';

/// Backend owner menu API.
/// Includes unpublished products.
class MenuApi {
  MenuApi._();

  /// Full restaurant catalog for the signed-in owner/employee.
  static Future<List<ProductModel>?> getOwnerMenu({
    required String vendorId,
    bool forceRefresh = false,
  }) async {
    if (vendorId.isEmpty) {
      return <ProductModel>[];
    }

    try {
      final token = Preferences.getString(Preferences.accessToken);
      if (token.isEmpty) {
        return null;
      }

      final api = ApiService();
      final response = await api.get(
        ApiConfig.vendorMenu(vendorId),
        queryParams: forceRefresh ? {'forceRefresh': 'true'} : null,
      );

      if (!api.isSuccess(response)) {
        if (kDebugMode) {
          debugPrint('[MenuApi] HTTP ${response.statusCode}: ${response.body}');
        }
        return null;
      }

      final decoded = api.parseResponse(response);
      final productsRaw = decoded['products'] ?? decoded['data'] ?? decoded;
      final list = <ProductModel>[];
      if (productsRaw is List) {
        for (final item in productsRaw) {
          if (item is Map) {
            list.add(
              ProductModel.fromJson(
                _deserializeProductMap(Map<String, dynamic>.from(item)),
              ),
            );
          }
        }
      }
      return list;
    } catch (e, s) {
      if (kDebugMode) {
        debugPrint('[MenuApi] getOwnerMenu failed: $e\n$s');
      }
      return null;
    }
  }

  static Map<String, dynamic> _deserializeProductMap(Map<String, dynamic> map) {
    final out = <String, dynamic>{};
    map.forEach((key, value) {
      out[key] = _decodeValue(value);
    });
    return out;
  }

  static dynamic _decodeValue(dynamic value) {
    if (value is Map) {
      final type = value['__type'];
      if (type == 'timestamp') {
        return Timestamp(
          value['seconds'] as int? ?? 0,
          value['nanoseconds'] as int? ?? 0,
        );
      }
      if (type == 'datetime') {
        return Timestamp.fromDate(
          DateTime.tryParse(value['iso']?.toString() ?? '') ?? DateTime.now(),
        );
      }
      return value.map((k, v) => MapEntry(k.toString(), _decodeValue(v)));
    }
    if (value is List) {
      return value.map(_decodeValue).toList();
    }
    return value;
  }
}
