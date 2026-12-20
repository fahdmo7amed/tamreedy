import '../../data/catalog.dart';

/// المسودة اللي بتتبني خطوة بخطوة في مسار طلب الزيارة.
class RequestDraft {
  ServiceItem? service;
  String? governorate;
  String address = '';
  DateTime? day;
  String? slot;
  String notes = '';
}
