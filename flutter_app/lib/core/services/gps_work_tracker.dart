import 'dart:async';
import 'package:geolocator/geolocator.dart';

/// Section 8.4: Active-Session-Only GPS Distance Tracker
/// GPS must ONLY be used for the relevant active work session.
/// Never tracks Baiya when he is not actively working on an order.
class GpsWorkTrackerService {
  StreamSubscription<Position>? _positionSub;
  Position? _lastPosition;
  double _accumulatedMeters = 0.0;
  DateTime? _workStartTime;

  bool get isTracking => _positionSub != null;
  double get distanceKm => double.parse((_accumulatedMeters / 1000.0).toStringAsFixed(2));

  int get elapsedMinutes {
    if (_workStartTime == null) return 0;
    final diff = DateTime.now().difference(_workStartTime!).inMinutes;
    return diff < 1 ? 1 : diff;
  }

  Future<bool> startActiveWorkSession() async {
    _workStartTime = DateTime.now();
    _accumulatedMeters = 0.0;
    _lastPosition = null;

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return false;
    }

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position pos) {
      if (_lastPosition != null) {
        final delta = Geolocator.distanceBetween(
          _lastPosition!.latitude,
          _lastPosition!.longitude,
          pos.latitude,
          pos.longitude,
        );
        if (delta >= 5.0) {
          _accumulatedMeters += delta;
        }
      }
      _lastPosition = pos;
    });

    return true;
  }

  Future<Map<String, dynamic>> stopActiveWorkSession() async {
    await _positionSub?.cancel();
    _positionSub = null;
    _lastPosition = null;

    return {
      'durationMinutes': elapsedMinutes,
      'distanceKm': distanceKm,
      'gpsUsed': _accumulatedMeters > 0,
    };
  }
}
