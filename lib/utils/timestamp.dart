/// Drop-in replacement for cloud_firestore's Timestamp.
class Timestamp implements Comparable<Timestamp> {
  final int seconds;
  final int nanoseconds;

  const Timestamp(this.seconds, this.nanoseconds);

  factory Timestamp.now() {
    return Timestamp.fromDate(DateTime.now());
  }

  factory Timestamp.fromDate(DateTime date) {
    return Timestamp.fromMicrosecondsSinceEpoch(date.microsecondsSinceEpoch);
  }

  factory Timestamp.fromMillisecondsSinceEpoch(int milliseconds) {
    final int seconds = (milliseconds / 1000).floor();
    final int nanoseconds = (milliseconds - seconds * 1000) * 1000000;
    return Timestamp(seconds, nanoseconds);
  }

  factory Timestamp.fromMicrosecondsSinceEpoch(int microseconds) {
    final int seconds = (microseconds / 1000000).floor();
    final int nanoseconds = (microseconds - seconds * 1000000) * 1000;
    return Timestamp(seconds, nanoseconds);
  }

  int get millisecondsSinceEpoch => seconds * 1000 + (nanoseconds ~/ 1000000);

  int get microsecondsSinceEpoch => seconds * 1000000 + (nanoseconds ~/ 1000);

  DateTime toDate() {
    return DateTime.fromMicrosecondsSinceEpoch(microsecondsSinceEpoch);
  }

  String toJson() => toDate().toUtc().toIso8601String();

  @override
  int compareTo(Timestamp other) {
    if (seconds != other.seconds) {
      return seconds.compareTo(other.seconds);
    }
    return nanoseconds.compareTo(other.nanoseconds);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Timestamp &&
            runtimeType == other.runtimeType &&
            seconds == other.seconds &&
            nanoseconds == other.nanoseconds;
  }

  @override
  int get hashCode => Object.hash(seconds, nanoseconds);

  @override
  String toString() => 'Timestamp(seconds=$seconds, nanoseconds=$nanoseconds)';

  static Timestamp? parse(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value;
    if (value is DateTime) return Timestamp.fromDate(value);
    if (value is String) {
      final dt = DateTime.tryParse(value);
      return dt != null ? Timestamp.fromDate(dt) : null;
    }
    if (value is num) {
      return Timestamp.fromMillisecondsSinceEpoch(value.toInt());
    }
    if (value is Map) {
      if (value['__type'] == 'datetime' && value['iso'] != null) {
        final dt = DateTime.tryParse(value['iso'].toString());
        return dt != null ? Timestamp.fromDate(dt) : null;
      }
      final secs = value['seconds'] ?? value['_seconds'];
      final nanos = value['nanoseconds'] ?? value['_nanoseconds'] ?? 0;
      if (secs is num) {
        return Timestamp(secs.toInt(), (nanos is num) ? nanos.toInt() : 0);
      }
    }
    return null;
  }
}

/// Drop-in replacement for cloud_firestore's GeoPoint.
class GeoPoint {
  final double latitude;
  final double longitude;

  const GeoPoint(this.latitude, this.longitude);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GeoPoint &&
            runtimeType == other.runtimeType &&
            latitude == other.latitude &&
            longitude == other.longitude;
  }

  @override
  int get hashCode => Object.hash(latitude, longitude);

  @override
  String toString() => 'GeoPoint(latitude: $latitude, longitude: $longitude)';
}
