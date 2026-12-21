import 'package:latlong2/latlong.dart';

import '../../data/catalog.dart';
import '../../data/models.dart';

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

  /// الموقع اتحدّث لأن الجهاز في مكان مختلف عن آخر عنوان.
  bool locationUpdated = false;
  LatLng? previousPin;
  String? previousPlace;
  String previousAddress = '';
  String? previousGovernorate;
  String? previousMarkaz;

  /// الوجهة اتأكدت مرة واحدة (عنوان + موقع متطابقين).
  bool destinationConfirmed = false;

  /// العنوان اللي اتأكد فعلاً — هو اللي بيتبعت للممرض.
  String confirmedAddress = '';

  /// «طلب لشخص تاني»: اسم وتليفون مختلفين للطلب ده بس.
  bool forSomeoneElse = false;
  String contactName = '';
  String contactPhone = '';

  /// أدوية ومستلزمات اختارها المريض مع الزيارة.
  List<DraftItem> items = <DraftItem>[];

  double get itemsTotal =>
      items.fold<double>(0, (double sum, DraftItem i) => sum + i.lineTotal);

  /// الموقع اللي المريض أكده على الخريطة في خطوة العنوان.
  LatLng? pin;
  String? placeName;
}
