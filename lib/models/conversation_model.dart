import 'package:restaurant/utils/timestamp.dart';

class ConversationModel {
  String? id;
  String? senderId;
  String? receiverId;
  String? orderId;
  String? message;
  String? messageType;
  String? videoThumbnail;
  Url? url;
  Timestamp? createdAt;
  bool? seen;
  int? recordingTimer;

  ConversationModel({
    this.id,
    this.senderId,
    this.receiverId,
    this.orderId,
    this.message,
    this.messageType,
    this.videoThumbnail,
    this.url,
    this.createdAt,
    this.seen,
    this.recordingTimer,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> parsedJson) {
    final rawUrl = parsedJson['url'];
    Url? parsedUrl;
    if (rawUrl is Map) {
      parsedUrl = Url.fromJson(rawUrl);
    } else if (rawUrl is String && rawUrl.isNotEmpty) {
      parsedUrl = Url(url: rawUrl, mime: parsedJson['mime']?.toString() ?? '');
    } else if (!parsedJson.containsKey('url')) {
      parsedUrl = Url();
    }
    return ConversationModel(
      id: parsedJson['id']?.toString() ?? '',
      senderId: parsedJson['senderId']?.toString() ?? '',
      receiverId: parsedJson['receiverId']?.toString() ?? '',
      orderId: (parsedJson['orderId'] ?? parsedJson['threadId'])?.toString() ?? '',
      message: parsedJson['message'] ?? '',
      messageType: parsedJson['messageType'] ?? '',
      videoThumbnail: parsedJson['videoThumbnail'] ?? '',
      url: parsedUrl,
      createdAt: Timestamp.parse(parsedJson['createdAt']) ?? Timestamp.now(),
      seen: parsedJson['seen'],
      recordingTimer: parsedJson['recordingTimer'] is int
          ? parsedJson['recordingTimer']
          : int.tryParse(parsedJson['recordingTimer']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'receiverId': receiverId,
      if (orderId != null && orderId != '') 'orderId': orderId,
      'message': message,
      'messageType': messageType,
      'videoThumbnail': videoThumbnail,
      'url': url?.toJson(),
      'createdAt': createdAt,
      if (seen != null) 'seen': seen,
      'recordingTimer': recordingTimer,
    };
  }
}

class Url {
  String mime;

  String url;

  Url({this.mime = '', this.url = ''});

  factory Url.fromJson(Map<dynamic, dynamic> parsedJson) {
    return Url(mime: parsedJson['mime'] ?? '', url: parsedJson['url'] ?? '');
  }

  Map<String, dynamic> toJson() {
    return {'mime': mime, 'url': url};
  }
}
