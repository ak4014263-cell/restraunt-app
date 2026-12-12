import 'package:restaurant/utils/timestamp.dart';

class StoryModel {
  String? id;
  String? videoThumbnail;
  List<dynamic> videoUrl = [];
  String? vendorID;
  Timestamp? createdAt;

  StoryModel({this.id, this.videoThumbnail, this.videoUrl = const [], this.vendorID, this.createdAt});

  StoryModel.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
    videoThumbnail = json['videoThumbnail'] ?? '';
    videoUrl = json['videoUrl'] ?? json['videoUrls'] ?? [];
    vendorID = (json['vendorID'] ?? json['vendorId'] ?? '').toString();
    createdAt = Timestamp.parse(json['createdAt']) ?? Timestamp.now();
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (id != null) data['id'] = id;
    data['videoThumbnail'] = videoThumbnail;
    data['videoUrl'] = videoUrl;
    data['vendorID'] = vendorID;
    data['createdAt'] = createdAt;
    return data;
  }
}
