import 'package:restaurant/models/permission_model.dart';

class EmployeeRoleModel {
  String? id;
  String? title;
  List<PermissionModel>? permissions;
  String? vendorId;
  bool? isEnable;

  EmployeeRoleModel({
    this.id,
    this.title,
    this.permissions,
    this.vendorId,
    this.isEnable,
  });

  factory EmployeeRoleModel.fromJson(Map<String, dynamic> json) {
    List<PermissionModel>? perms;
    final rawPerms = json['permissions'];
    if (rawPerms is List) {
      perms = rawPerms.whereType<Map>().map((e) => PermissionModel.fromJson(Map<String, dynamic>.from(e))).toList();
    } else if (rawPerms is Map) {
      perms = rawPerms.entries
          .map((e) => PermissionModel(title: e.key.toString(), isActive: e.value == true))
          .toList();
    }
    return EmployeeRoleModel(
      id: json['id']?.toString(),
      title: json['title'],
      permissions: perms,
      vendorId: json['vendorId']?.toString(),
      isEnable: json['isEnable'] ?? json['isEnabled'],
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, bool> permMap = {
      for (final p in permissions ?? const <PermissionModel>[])
        if ((p.title ?? '').isNotEmpty) p.title!: p.isActive == true,
    };
    return {
      if (id != null && id!.isNotEmpty) 'id': id,
      'title': title ?? '',
      'permissions': permMap,
      if (vendorId != null) 'vendorId': vendorId,
      'isEnabled': isEnable ?? true,
    };
  }
}
