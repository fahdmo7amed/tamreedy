import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

/// موقع بإحداثيات بسيطة (بدون أي بيانات تانية).
class Fix {
  const Fix(this.lat, this.lng);

  final double lat;
  final double lng;
}

/// نتيجة محاولة قراءة الموقع.
class FixResult {
  const FixResult({this.fix, this.reason});

  final Fix? fix;

  /// سبب عدم وجود موقع: 'service' | 'denied' | 'deniedForever' | 'error'
  final String? reason;

  bool get ok => fix != null;
}

/// بيقرأ موقع الجهاز مرة واحدة. لو الإذن مرفوض بيرجع سبب عربي واضح
/// بدل ما يرمي exception، عشان الشاشة متقعش أبدًا.
Future<FixResult> readFix() async {
  try {
    final bool serviceOn = await Geolocator.isLocationServiceEnabled();
    if (!serviceOn) {
      return const FixResult(reason: 'service');
    }
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      return const FixResult(reason: 'denied');
    }
    if (permission == LocationPermission.deniedForever) {
      return const FixResult(reason: 'deniedForever');
    }
    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    ).timeout(
      const Duration(seconds: 15),
      onTimeout: () => Geolocator.getLastKnownPosition().then(
            (Position? last) => last ?? (throw StateError('no fix')),
          ),
    );
    return FixResult(fix: Fix(position.latitude, position.longitude));
  } catch (_) {
    return const FixResult(reason: 'error');
  }
}

/// المسافة بالكيلومتر بين نقطتين (هافرساين).
double distanceKm(double lat1, double lng1, double lat2, double lng2) {
  const double earth = 6371.0;
  final double dLat = _rad(lat2 - lat1);
  final double dLng = _rad(lng2 - lng1);
  final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return earth * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _rad(double deg) => deg * math.pi / 180.0;

/// «٣٫٤ كم» برقم عشري واحد.
String kmLabel(double km) {
  if (km < 1) {
    final int meters = (km * 1000).round();
    return '$meters متر';
  }
  final String text = km.toStringAsFixed(1);
  return '$text كم';
}

/// بيفتح إعدادات الموقع (أو إعدادات التطبيق) عشان المستخدم يسمح بالإذن.
Future<void> openLocationSettingsFor(String? reason) async {
  try {
    if (reason == 'service') {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  } catch (_) {
    // مفيش إعدادات نفتحها، مش مشكلة.
  }
}
