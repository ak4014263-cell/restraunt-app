import 'models/point.dart';

class Geoflutterfire {
  Geoflutterfire();

  GeoFirePoint point({required double latitude, required double longitude}) {
    return GeoFirePoint(latitude, longitude);
  }
}
