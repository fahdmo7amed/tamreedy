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

  /// تفضيل المريض: أي حد / ممرض / ممرضة.
  String preferredGender = 'any';

  /// طريقة الدفع (تسجيل بس).
  String paymentMethod = 'cash';

  /// أدوية ومستلزمات اختارها المريض مع الزيارة.
  List<DraftItem> items = <DraftItem>[];

  double get itemsTotal =>
      items.fold<double>(0, (double sum, DraftItem i) => sum + i.lineTotal);

  /// الموقع اللي المريض أكده على الخريطة في خطوة العنوان.
  LatLng? pin;
  String? placeName;
}

/// بند في الطلب: منتج بكمية.
class DraftItem {
  DraftItem({
    required this.productId,
    required this.name,
    required this.unitPrice,
    this.quantity = 1,
  });

  final String? productId;
  final String name;
  final double unitPrice;
  int quantity;

  double get lineTotal => unitPrice * quantity;
}
