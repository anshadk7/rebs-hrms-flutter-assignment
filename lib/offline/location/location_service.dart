import 'package:geolocator/geolocator.dart';

import '../../data/model/employee_model.dart';

enum LocationFailure { denied, permanentlyDenied, unavailable }

class LocationResult {
  const LocationResult.ok(this.latitude, this.longitude) : failure = null;
  const LocationResult.fail(this.failure)
      : latitude = null,
        longitude = null;

  final double? latitude;
  final double? longitude;
  final LocationFailure? failure;

  bool get isOk => failure == null;
}

abstract class LocationService {
  Future<LocationResult> current();
}

class DeviceLocationService implements LocationService {
  @override
  Future<LocationResult> current() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      return const LocationResult.fail(LocationFailure.unavailable);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const LocationResult.fail(LocationFailure.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      return const LocationResult.fail(LocationFailure.permanentlyDenied);
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return LocationResult.ok(position.latitude, position.longitude);
    } catch (_) {
      return const LocationResult.fail(LocationFailure.unavailable);
    }
  }
}

/// Reviewer helper. When a simulation is selected, GPS is not used.
class SimulatedLocationService implements LocationService {
  SimulatedLocationService(this._device);

  final LocationService _device;
  String mode = 'device';

  double officeLatitude = 12.9716;
  double officeLongitude = 77.5946;

  void setOffice({required double latitude, required double longitude}) {
    officeLatitude = latitude;
    officeLongitude = longitude;
  }

  OfficeConfig configuredOffice(OfficeConfig fallback) {
    return OfficeConfig(
      name: fallback.name,
      latitude: officeLatitude,
      longitude: officeLongitude,
      radiusMeters: fallback.radiusMeters,
    );
  }

  // About 350 m north of the configured office.
  double get outsideLatitude => officeLatitude + 0.0032;
  double get outsideLongitude => officeLongitude;

  @override
  Future<LocationResult> current() {
    switch (mode) {
      case 'office':
        return Future.value(
          LocationResult.ok(officeLatitude, officeLongitude),
        );
      case 'outside':
        return Future.value(
          LocationResult.ok(outsideLatitude, outsideLongitude),
        );
      case 'denied':
        return Future.value(const LocationResult.fail(LocationFailure.denied));
      case 'permanentlyDenied':
        return Future.value(
          const LocationResult.fail(LocationFailure.permanentlyDenied),
        );
      case 'unavailable':
        return Future.value(
          const LocationResult.fail(LocationFailure.unavailable),
        );
      default:
        return _device.current();
    }
  }
}

String locationMessage(LocationFailure failure) {
  switch (failure) {
    case LocationFailure.denied:
      return 'Location permission was denied. Allow location to mark attendance.';
    case LocationFailure.permanentlyDenied:
      return 'Location permission is permanently denied. Enable it in system settings.';
    case LocationFailure.unavailable:
      return 'Current location is unavailable. Turn on GPS and try again.';
  }
}
