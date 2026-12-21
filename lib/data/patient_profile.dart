import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// بيانات المريض على الجهاز: بتتسجل مرة واحدة وبتتستخدم في كل طلب.
class PatientProfile {
  const PatientProfile({
    required this.deviceId,
    required this.name,
    required this.phone,
    this.governorate,
    this.markaz,
    this.address,
    this.pinLat,
    this.pinLng,
    this.placeName,
  });

  final String deviceId;
  final String name;
  final String phone;
  final String? governorate;
  final String? markaz;
  final String? address;
  final double? pinLat;
  final double? pinLng;
  final String? placeName;

  PatientProfile copyWith({
    String? name,
    String? phone,
    String? governorate,
    String? markaz,
    String? address,
    double? pinLat,
    double? pinLng,
    String? placeName,
  }) =>
      PatientProfile(
        deviceId: deviceId,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        governorate: governorate ?? this.governorate,
        markaz: markaz ?? this.markaz,
        address: address ?? this.address,
        pinLat: pinLat ?? this.pinLat,
        pinLng: pinLng ?? this.pinLng,
        placeName: placeName ?? this.placeName,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'device_id': deviceId,
        'name': name,
        'phone': phone,
        'governorate': governorate,
        'markaz': markaz,
        'address': address,
        'pin_lat': pinLat,
        'pin_lng': pinLng,
        'place_name': placeName,
      };

  factory PatientProfile.fromJson(Map<String, dynamic> json) => PatientProfile(
        deviceId: (json['device_id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        governorate: json['governorate']?.toString(),
        markaz: json['markaz']?.toString(),
        address: json['address']?.toString(),
        pinLat: (json['pin_lat'] as num?)?.toDouble(),
        pinLng: (json['pin_lng'] as num?)?.toDouble(),
        placeName: json['place_name']?.toString(),
      );

  static String newDeviceId() {
    final Random rnd = Random.secure();
    final List<int> b = List<int>.generate(16, (_) => rnd.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    String h(int v) => v.toRadixString(16).padLeft(2, '0');
    final String s = b.map(h).join();
    return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-'
        '${s.substring(16, 20)}-${s.substring(20)}';
  }
}

/// تخزين بيانات المريض محليًا (بيبقى موجود بعد التحديثات).
class PatientProfileStore {
  static const String _key = 'patient_profile_v1';

  Future<PatientProfile?> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Map<String, dynamic> json =
          Map<String, dynamic>.from(jsonDecode(raw) as Map<String, dynamic>);
      final PatientProfile profile = PatientProfile.fromJson(json);
      if (profile.name.isEmpty && profile.phone.isEmpty) {
        return null;
      }
      return profile;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(PatientProfile profile) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(profile.toJson()));
  }
}
