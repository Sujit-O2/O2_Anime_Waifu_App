import 'dart:async';

class Accelerometer {
  static Stream<AccelerometerEvent> get events => const Stream.empty();
}
class Gyroscope {
  static Stream<GyroscopeEvent> get events => const Stream.empty();
}
class Magnetometer {
  static Stream<MagnetometerEvent> get events => const Stream.empty();
}
class UserAccelerometer {
  static Stream<UserAccelerometerEvent> get events => const Stream.empty();
}
class AccelerometerEvent { final double x, y, z; const AccelerometerEvent(this.x, this.y, this.z); }
class GyroscopeEvent { final double x, y, z; const GyroscopeEvent(this.x, this.y, this.z); }
class MagnetometerEvent { final double x, y, z; const MagnetometerEvent(this.x, this.y, this.z); }
class UserAccelerometerEvent { final double x, y, z; const UserAccelerometerEvent(this.x, this.y, this.z); }

Stream<AccelerometerEvent> accelerometerEventStream({Duration samplingPeriod = const Duration(milliseconds: 100)}) => const Stream.empty();
Stream<GyroscopeEvent> gyroscopeEventStream({Duration samplingPeriod = const Duration(milliseconds: 100)}) => const Stream.empty();
Stream<MagnetometerEvent> magnetometerEventStream({Duration samplingPeriod = const Duration(milliseconds: 100)}) => const Stream.empty();
