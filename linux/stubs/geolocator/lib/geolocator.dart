class Geolocator {
  static Future<bool> isLocationServiceEnabled() async => false;
  static Future<LocationPermission> checkPermission() async => LocationPermission.denied;
  static Future<LocationPermission> requestPermission() async => LocationPermission.denied;
  static Future<Position?> getCurrentPosition({LocationSettings? locationSettings, bool locationPermission = true, LocationAccuracy? desiredAccuracy, Duration? timeLimit}) async => null;
  static Stream<Position> getPositionStream({LocationSettings? locationSettings}) => const Stream.empty();
  static double distanceBetween(double startLatitude, double startLongitude, double endLatitude, double endLongitude) => 0;
  static double bearingBetween(double startLatitude, double startLongitude, double endLatitude, double endLongitude) => 0;
  static Future< LocationAccuracyStatus> getServiceStatus() async => LocationAccuracyStatus.unknown;
}

class Position {
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double? accuracy;
  final double? altitude;
  final double? heading;
  final double? speed;
  final double? speedAccuracy;
  final bool? isMocked;
  const Position({required this.latitude, required this.longitude, required this.timestamp, this.accuracy, this.altitude, this.heading, this.speed, this.speedAccuracy, this.isMocked});
}

enum LocationPermission { denied, deniedForever, whileInUse, always, unknown }
enum LocationAccuracyStatus { unknown, precise, reduced }

class LocationSettings {
  final LocationAccuracy? accuracy;
  final int? distanceFilter;
  final Duration? timeLimit;
  const LocationSettings({this.accuracy, this.distanceFilter, this.timeLimit});
}

enum LocationAccuracy { low, medium, high, best, bestForNavigation, reduced, balanced }
