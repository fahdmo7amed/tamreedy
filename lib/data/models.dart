/// نماذج البيانات في «تمريضي».
///
/// كل نموذج ليه `toJson` و `fromJson`، والتخزين بيحفظهم كـ JSON،
/// فلو الحفظ اتنقل لسيرفر (Firestore أو API) النماذج تفضل زي ما هي.
library;

enum UserRole { client, nurse, admin }

UserRole roleFromKey(String? key) {
  switch (key) {
    case 'nurse':
      return UserRole.nurse;
    case 'admin':
      return UserRole.admin;
    default:
      return UserRole.client;
  }
}

String roleLabel(UserRole role) {
  switch (role) {
    case UserRole.client:
      return 'عميل';
    case UserRole.nurse:
      return 'ممرض';
    case UserRole.admin:
      return 'الإدارة';
  }
}

enum RequestStatus { pending, accepted, onTheWay, arrived, completed, cancelled }

RequestStatus requestStatusFromKey(String? key) {
  for (final RequestStatus s in RequestStatus.values) {
    if (s.name == key) {
      return s;
    }
  }
  return RequestStatus.pending;
}

String requestStatusLabel(RequestStatus status) {
  switch (status) {
    case RequestStatus.pending:
      return 'مستني ممرض';
    case RequestStatus.accepted:
      return 'تم القبول';
    case RequestStatus.onTheWay:
      return 'الممرض في الطريق';
    case RequestStatus.arrived:
      return 'الممرض وصل';
    case RequestStatus.completed:
      return 'خلصت';
    case RequestStatus.cancelled:
      return 'ملغية';
  }
}

enum VerificationStatus { pending, approved, rejected }

VerificationStatus verificationFromKey(String? key) {
  for (final VerificationStatus s in VerificationStatus.values) {
    if (s.name == key) {
      return s;
    }
  }
  return VerificationStatus.pending;
}

String verificationLabel(VerificationStatus status) {
  switch (status) {
    case VerificationStatus.pending:
      return 'مستني مراجعة';
    case VerificationStatus.approved:
      return 'موثّق';
    case VerificationStatus.rejected:
      return 'مرفوض';
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String phone;
  final UserRole role;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'phone': phone,
        'role': role.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        phone: (json['phone'] as String?) ?? '',
        role: roleFromKey(json['role'] as String?),
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
      );
}

class NurseProfile {
  const NurseProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.governorate,
    required this.specialty,
    required this.years,
    required this.available,
    required this.verification,
    required this.rating,
    required this.ratingCount,
    required this.balance,
    required this.totalVisits,
  });

  final String id;
  final String name;
  final String phone;
  final String governorate;
  final String specialty;
  final int years;
  final bool available;
  final VerificationStatus verification;
  final double rating;
  final int ratingCount;
  final int balance;
  final int totalVisits;

  NurseProfile copyWith({
    String? name,
    String? governorate,
    String? specialty,
    int? years,
    bool? available,
    VerificationStatus? verification,
    double? rating,
    int? ratingCount,
    int? balance,
    int? totalVisits,
  }) {
    return NurseProfile(
      id: id,
      name: name ?? this.name,
      phone: phone,
      governorate: governorate ?? this.governorate,
      specialty: specialty ?? this.specialty,
      years: years ?? this.years,
      available: available ?? this.available,
      verification: verification ?? this.verification,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      balance: balance ?? this.balance,
      totalVisits: totalVisits ?? this.totalVisits,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'phone': phone,
        'governorate': governorate,
        'specialty': specialty,
        'years': years,
        'available': available,
        'verification': verification.name,
        'rating': rating,
        'ratingCount': ratingCount,
        'balance': balance,
        'totalVisits': totalVisits,
      };

  factory NurseProfile.fromJson(Map<String, dynamic> json) => NurseProfile(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        phone: (json['phone'] as String?) ?? '',
        governorate: (json['governorate'] as String?) ?? '',
        specialty: (json['specialty'] as String?) ?? 'تمريض عام',
        years: (json['years'] as num?)?.toInt() ?? 0,
        available: (json['available'] as bool?) ?? false,
        verification: verificationFromKey(json['verification'] as String?),
        rating: (json['rating'] as num?)?.toDouble() ?? 0,
        ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
        balance: (json['balance'] as num?)?.toInt() ?? 0,
        totalVisits: (json['totalVisits'] as num?)?.toInt() ?? 0,
      );
}

class ServiceRequest {
  const ServiceRequest({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    required this.serviceId,
    required this.serviceName,
    required this.price,
    required this.governorate,
    required this.address,
    required this.day,
    required this.slot,
    required this.status,
    required this.nurseId,
    required this.nurseName,
    required this.arrivalCode,
    required this.createdAt,
    required this.updatedAt,
    required this.notes,
    this.paymentMethod = 'cash',
    this.itemsTotal = 0,
  });

  final String id;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final String serviceId;
  final String serviceName;
  final int price;
  final String governorate;
  final String address;

  /// يوم الزيارة بصيغة yyyy-MM-dd.
  final String day;
  final String slot;
  final RequestStatus status;
  final String? nurseId;
  final String? nurseName;

  /// كود وصول ٤ أرقام: العميل بيشوفه والممرض بيكتبه عند الباب.
  final String arrivalCode;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String notes;

  /// طريقة الدفع المسجلة على الطلب (تسجيل بس، مفيش بوابة دفع).
  final String paymentMethod;

  /// إجمالي الأدوية والمستلزمات.
  final double itemsTotal;

  double get grandTotal => price + itemsTotal;

  String get paymentMethodLabel => switch (paymentMethod) {
        'wallet' => 'محفظة موبايل',
        'instapay' => 'إنستا باي',
        'visa' => 'فيزا',
        _ => 'كاش عند الزيارة',
      };

  bool get needsAdminCollection => paymentMethod != 'cash';

  bool get isOpen => status != RequestStatus.completed && status != RequestStatus.cancelled;

  int get nurseShare => (price * 85) ~/ 100;

  ServiceRequest copyWith({
    RequestStatus? status,
    String? nurseId,
    String? nurseName,
    DateTime? updatedAt,
    String? notes,
  }) {
    return ServiceRequest(
      id: id,
      clientId: clientId,
      clientName: clientName,
      clientPhone: clientPhone,
      serviceId: serviceId,
      serviceName: serviceName,
      price: price,
      governorate: governorate,
      address: address,
      day: day,
      slot: slot,
      status: status ?? this.status,
      nurseId: nurseId ?? this.nurseId,
      nurseName: nurseName ?? this.nurseName,
      arrivalCode: arrivalCode,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notes: notes ?? this.notes,
      paymentMethod: paymentMethod,
      itemsTotal: itemsTotal,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'clientId': clientId,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'serviceId': serviceId,
        'serviceName': serviceName,
        'price': price,
        'governorate': governorate,
        'address': address,
        'day': day,
        'slot': slot,
        'status': status.name,
        'nurseId': nurseId,
        'nurseName': nurseName,
        'arrivalCode': arrivalCode,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'notes': notes,
        'paymentMethod': paymentMethod,
        'itemsTotal': itemsTotal,
      };

  factory ServiceRequest.fromJson(Map<String, dynamic> json) => ServiceRequest(
        id: json['id'] as String,
        clientId: (json['clientId'] as String?) ?? '',
        clientName: (json['clientName'] as String?) ?? '',
        clientPhone: (json['clientPhone'] as String?) ?? '',
        serviceId: (json['serviceId'] as String?) ?? '',
        serviceName: (json['serviceName'] as String?) ?? '',
        price: (json['price'] as num?)?.toInt() ?? 0,
        governorate: (json['governorate'] as String?) ?? '',
        address: (json['address'] as String?) ?? '',
        day: (json['day'] as String?) ?? '',
        slot: (json['slot'] as String?) ?? '',
        status: requestStatusFromKey(json['status'] as String?),
        nurseId: json['nurseId'] as String?,
        nurseName: json['nurseName'] as String?,
        arrivalCode: (json['arrivalCode'] as String?) ?? '',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? DateTime.now(),
        notes: (json['notes'] as String?) ?? '',
        paymentMethod: (json['paymentMethod'] as String?) ?? 'cash',
        itemsTotal: (json['itemsTotal'] as num?)?.toDouble() ?? 0,
      );
}

class Visit {
  const Visit({
    required this.id,
    required this.requestId,
    required this.nurseId,
    required this.clientId,
    required this.serviceName,
    required this.amount,
    required this.earnings,
    required this.startedAt,
    required this.completedAt,
  });

  final String id;
  final String requestId;
  final String nurseId;
  final String clientId;
  final String serviceName;
  final int amount;
  final int earnings;
  final DateTime startedAt;
  final DateTime? completedAt;

  Visit copyWith({DateTime? completedAt}) => Visit(
        id: id,
        requestId: requestId,
        nurseId: nurseId,
        clientId: clientId,
        serviceName: serviceName,
        amount: amount,
        earnings: earnings,
        startedAt: startedAt,
        completedAt: completedAt ?? this.completedAt,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'requestId': requestId,
        'nurseId': nurseId,
        'clientId': clientId,
        'serviceName': serviceName,
        'amount': amount,
        'earnings': earnings,
        'startedAt': startedAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
      };

  factory Visit.fromJson(Map<String, dynamic> json) => Visit(
        id: json['id'] as String,
        requestId: (json['requestId'] as String?) ?? '',
        nurseId: (json['nurseId'] as String?) ?? '',
        clientId: (json['clientId'] as String?) ?? '',
        serviceName: (json['serviceName'] as String?) ?? '',
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        earnings: (json['earnings'] as num?)?.toInt() ?? 0,
        startedAt: DateTime.tryParse((json['startedAt'] as String?) ?? '') ?? DateTime.now(),
        completedAt: DateTime.tryParse((json['completedAt'] as String?) ?? ''),
      );
}

class Rating {
  const Rating({
    required this.id,
    required this.requestId,
    required this.nurseId,
    required this.clientId,
    required this.stars,
    required this.tags,
    required this.note,
    required this.createdAt,
  });

  final String id;
  final String requestId;
  final String nurseId;
  final String clientId;
  final int stars;
  final List<String> tags;
  final String note;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'requestId': requestId,
        'nurseId': nurseId,
        'clientId': clientId,
        'stars': stars,
        'tags': tags,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Rating.fromJson(Map<String, dynamic> json) => Rating(
        id: json['id'] as String,
        requestId: (json['requestId'] as String?) ?? '',
        nurseId: (json['nurseId'] as String?) ?? '',
        clientId: (json['clientId'] as String?) ?? '',
        stars: (json['stars'] as num?)?.toInt() ?? 0,
        tags: (json['tags'] as List<dynamic>? ?? <dynamic>[]).map((dynamic e) => e.toString()).toList(),
        note: (json['note'] as String?) ?? '',
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ?? DateTime.now(),
      );
}

class Governorate {
  const Governorate({required this.id, required this.name, required this.active});

  final String id;
  final String name;
  final bool active;

  Governorate copyWith({bool? active}) =>
      Governorate(id: id, name: name, active: active ?? this.active);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'active': active,
      };

  factory Governorate.fromJson(Map<String, dynamic> json) => Governorate(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? '',
        active: (json['active'] as bool?) ?? true,
      );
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
