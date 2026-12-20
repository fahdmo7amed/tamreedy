import 'package:latlong2/latlong.dart';

import '../../data/catalog.dart';

/// المسودة اللي بتتبني خطوة بخطوة في مسار طلب الزيارة.
class RequestDraft {
  ServiceItem? service;
  String? governorate;
  String? markaz;
  String address = '';
  DateTime? day;
  String? slot;
  String notes = '';

  /// الموقع اللي المريض أكده على الخريطة في خطوة العنوان.
  LatLng? pin;
  String? placeName;
}
