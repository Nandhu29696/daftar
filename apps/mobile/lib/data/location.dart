import 'package:geolocator/geolocator.dart';

/// Where the phone is, roughly (E-022: weather on Home). Only ever asked for when the user taps
/// "Use my location"; afterwards the system remembers their answer. Coarse accuracy only: the
/// server rounds the position to about 1 km and never stores it.
typedef Position2 = ({double lat, double lon});

enum LocationAccess { granted, notAsked, denied, off }

abstract class LocationService {
  Future<LocationAccess> access();

  /// Asks for permission if it hasn't been asked yet. Null when refused or unavailable.
  Future<Position2?> locate({bool ask = false});
}

class DeviceLocationService implements LocationService {
  const DeviceLocationService();

  @override
  Future<LocationAccess> access() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return LocationAccess.off;
      }
      return switch (await Geolocator.checkPermission()) {
        LocationPermission.always ||
        LocationPermission.whileInUse => LocationAccess.granted,
        LocationPermission.denied => LocationAccess.notAsked,
        _ => LocationAccess.denied,
      };
    } on Exception {
      return LocationAccess.off;
    }
  }

  @override
  Future<Position2?> locate({bool ask = false}) async {
    try {
      var state = await access();
      if (state == LocationAccess.notAsked && ask) {
        final answer = await Geolocator.requestPermission();
        state =
            answer == LocationPermission.always ||
                answer == LocationPermission.whileInUse
            ? LocationAccess.granted
            : LocationAccess.denied;
      }
      if (state != LocationAccess.granted) return null;
      final last = await Geolocator.getLastKnownPosition();
      final p =
          last ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 10),
            ),
          );
      return (lat: p.latitude, lon: p.longitude);
    } on Exception {
      return null;
    }
  }
}

/// Tests and builds without location: always Dubai.
class NoLocationService implements LocationService {
  const NoLocationService();

  @override
  Future<LocationAccess> access() async => LocationAccess.off;

  @override
  Future<Position2?> locate({bool ask = false}) async => null;
}
