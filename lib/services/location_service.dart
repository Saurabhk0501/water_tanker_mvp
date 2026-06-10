import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocationService {
  StreamSubscription<Position>? _sub;

  Future<bool> requestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.always || permission == LocationPermission.whileInUse;
  }

  Future<Position?> currentLocation() async {
    final ok = await requestPermission();
    if (!ok) return null;
    return Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  Future<void> startTracking(void Function(Position p) onLocation) async {
    final ok = await requestPermission();
    if (!ok) return;

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 20,
    );

    _sub = Geolocator.getPositionStream(locationSettings: settings).listen(onLocation);
  }

  Future<void> stopTracking() async {
    await _sub?.cancel();
    _sub = null;
  }
}
