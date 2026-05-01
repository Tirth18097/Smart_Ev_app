import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'api_service.dart';
import 'location_service.dart';

class TripTracker {
  static final TripTracker _instance = TripTracker._();
  factory TripTracker() => _instance;
  TripTracker._();

  bool _isTracking = false;
  double _totalDistanceKm = 0;
  double _totalSpeed = 0;
  int _speedReadings = 0;
  double _harshEvents = 0;
  double _totalReadings = 0;
  double _socStart = 80;
  Position? _lastPosition;
  StreamSubscription<Position>? _posSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  DateTime? _startTime;

  bool get isTracking => _isTracking;
  double get distanceKm => _totalDistanceKm;
  double get currentSpeed => _totalSpeed / (_speedReadings == 0 ? 1 : _speedReadings);
  double get drivingScore {
    if (_totalReadings == 0) return 100;
    return 100 - ((_harshEvents / _totalReadings) * 100).clamp(0, 50);
  }

  void startTrip(double socStart) {
    if (_isTracking) return;
    _isTracking = true;
    _totalDistanceKm = 0;
    _totalSpeed = 0;
    _speedReadings = 0;
    _harshEvents = 0;
    _totalReadings = 0;
    _socStart = socStart;
    _lastPosition = null;
    _startTime = DateTime.now();

    _posSub = LocationService.getPositionStream().listen((pos) {
      if (_lastPosition != null) {
        double d = LocationService.distanceBetween(
          _lastPosition!.latitude, _lastPosition!.longitude,
          pos.latitude, pos.longitude,
        );
        _totalDistanceKm += d;
      }
      _lastPosition = pos;
      double speedKmh = pos.speed * 3.6;
      if (speedKmh > 0) { _totalSpeed += speedKmh; _speedReadings++; }
    });

    _accelSub = accelerometerEventStream().listen((event) {
      _totalReadings++;
      double magnitude = (event.x * event.x + event.y * event.y + event.z * event.z);
      if (magnitude > 120) _harshEvents++;
    });
  }

  Future<Map<String, dynamic>?> stopTrip(double socEnd, double temperature) async {
    if (!_isTracking) return null;
    _isTracking = false;
    await _posSub?.cancel();
    await _accelSub?.cancel();

    if (_totalDistanceKm < 0.1) return null;

    final tripData = {
      'distance_km': double.parse(_totalDistanceKm.toStringAsFixed(2)),
      'avg_speed_kmh': double.parse(currentSpeed.toStringAsFixed(1)),
      'driving_score': double.parse(drivingScore.toStringAsFixed(1)),
      'avg_temperature': temperature,
      'soc_start': _socStart,
      'soc_end': socEnd,
    };

    try {
      await ApiService.logTrip(tripData);
    } catch (_) {}
    return tripData;
  }
}
