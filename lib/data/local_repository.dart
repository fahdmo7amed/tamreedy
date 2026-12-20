import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/format.dart';
import 'catalog.dart';
import 'models.dart';
import 'repository.dart';

/// تخزين محلي على الجهاز (shared_preferences) — بدون سيرفر.
///
/// كل البيانات بتتحفظ كـ JSON واحد تحت مفتاح واحد، فالتطبيق شغال من أول
/// تشغيل: حسابات، طلبات، زيارات، تقييمات، أرباح.
class LocalRepository implements AppRepository {
  LocalRepository();

  static const String storageKey = 'tamreedy.db.v1';

  final Map<String, dynamic> _db = <String, dynamic>{};
  final Random _random = Random();
  SharedPreferences? _prefs;

  // ---------------------------------------------------------------------------
  // تهيئة
  // ---------------------------------------------------------------------------

  @override
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final String? raw = _prefs!.getString(storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final Object? decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _db.addAll(decoded);
        }
      } catch (_) {
        // بيانات قديمة أو تالفة: نبدأ من جديد بدل ما التطبيق يقع.
        _db.clear();
      }
    }
    _ensureShape();
    if (_governorates.isEmpty) {
      _seedGovernorates();
    }
    if (_nurses.isEmpty) {
      _seedNurses();
      _seedDemoVisits();
    }
    await _persist();
  }

  void _ensureShape() {
    _db['users'] ??= <dynamic>[];
    _db['nurses'] ??= <dynamic>[];
    _db['requests'] ??= <dynamic>[];
    _db['visits'] ??= <dynamic>[];
    _db['ratings'] ??= <dynamic>[];
    _db['governorates'] ??= <dynamic>[];
    _db.putIfAbsent('sessionUserId', () => null);
  }

  List<Map<String, dynamic>> get _users => _rows('users');
  List<Map<String, dynamic>> get _nurses => _rows('nurses');
  List<Map<String, dynamic>> get _requests => _rows('requests');
  List<Map<String, dynamic>> get _visits => _rows('visits');
  List<Map<String, dynamic>> get _ratings => _rows('ratings');
  List<Map<String, dynamic>> get _governorates => _rows('governorates');

  /// بترجع القايمة الحقيقية اللي في `_db` (مش نسخة)، عشان أي إضافة أو تعديل
  /// يتكتب على التخزين نفسه.
  List<Map<String, dynamic>> _rows(String table) {
    final Object? value = _db[table];
    if (value is List<Map<String, dynamic>>) {
      return value;
    }
    final List<Map<String, dynamic>> rows = <Map<String, dynamic>>[];
    if (value is List) {
      for (final Object? item in value) {
        if (item is Map<String, dynamic>) {
          rows.add(item);
        }
      }
    }
    _db[table] = rows;
    return rows;
  }

  Future<void> _persist() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) {
      return;
    }
    await prefs.setString(storageKey, jsonEncode(_db));
  }

  String _id(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(9999)}';

  String newArrivalCode() =>
      (1000 + _random.nextInt(9000)).toString();

  // ---------------------------------------------------------------------------
  // الحساب
  // ---------------------------------------------------------------------------

  @override
  Future<AppUser?> currentUser() async {
    final Object? id = _db['sessionUserId'];
    if (id is! String || id.isEmpty) {
      return null;
    }
    for (final Map<String, dynamic> row in _users) {
      if (row['id'] == id) {
        return AppUser.fromJson(row);
      }
    }
    return null;
  }

  @override
  Future<AppUser> signIn({
    required String phone,
    required UserRole role,
    required String name,
  }) async {
    for (final Map<String, dynamic> row in _users) {
      if (row['phone'] == phone && row['role'] == role.name) {
        if (name.isNotEmpty && row['name'] != name) {
          row['name'] = name;
        }
        _db['sessionUserId'] = row['id'];
        await _persist();
        return AppUser.fromJson(row);
      }
    }
    final AppUser user = AppUser(
      id: _id('user'),
      name: name.isEmpty ? 'مستخدم تمريضي' : name,
      phone: phone,
      role: role,
      createdAt: DateTime.now(),
    );
    _users.add(user.toJson());
    _db['sessionUserId'] = user.id;
    await _persist();
    return user;
  }

  @override
  Future<void> updateUserName(String userId, String name) async {
    for (final Map<String, dynamic> row in _users) {
      if (row['id'] == userId) {
        row['name'] = name;
      }
    }
    await _persist();
  }

  @override
  Future<void> signOut() async {
    _db['sessionUserId'] = null;
    await _persist();
  }

  // ---------------------------------------------------------------------------
  // المحافظات
  // ---------------------------------------------------------------------------

  @override
  Future<List<Governorate>> governorates() async =>
      _governorates.map(Governorate.fromJson).toList();

  @override
  Future<void> setGovernorateActive(String id, bool active) async {
    for (final Map<String, dynamic> row in _governorates) {
      if (row['id'] == id) {
        row['active'] = active;
      }
    }
    await _persist();
  }

  void _seedGovernorates() {
    for (final String name in kGovernorates) {
      _governorates.add(<String, dynamic>{
        'id': 'gov-${kGovernorates.indexOf(name)}',
        'name': name,
        'active': true,
      });
    }
  }

  // ---------------------------------------------------------------------------
  // الممرضين
  // ---------------------------------------------------------------------------

  @override
  Future<List<NurseProfile>> nurses() async =>
      _nurses.map(NurseProfile.fromJson).toList();

  @override
  Future<NurseProfile?> nurseById(String id) async {
    for (final Map<String, dynamic> row in _nurses) {
      if (row['id'] == id) {
        return NurseProfile.fromJson(row);
      }
    }
    return null;
  }

  @override
  Future<NurseProfile> saveNurse(NurseProfile nurse) async {
    final int index = _nurses.indexWhere((Map<String, dynamic> row) => row['id'] == nurse.id);
    if (index >= 0) {
      _nurses[index] = nurse.toJson();
    } else {
      _nurses.add(nurse.toJson());
    }
    await _persist();
    return nurse;
  }

  @override
  Future<void> setAvailability(String nurseId, bool available) async {
    for (final Map<String, dynamic> row in _nurses) {
      if (row['id'] == nurseId) {
        row['available'] = available;
      }
    }
    await _persist();
  }

  @override
  Future<void> setVerification(String nurseId, VerificationStatus status) async {
    for (final Map<String, dynamic> row in _nurses) {
      if (row['id'] == nurseId) {
        row['verification'] = status.name;
      }
    }
    await _persist();
  }

  @override
  Future<void> addEarnings(String nurseId, int amount) async {
    for (final Map<String, dynamic> row in _nurses) {
      if (row['id'] == nurseId) {
        final int balance = (row['balance'] as num?)?.toInt() ?? 0;
        final int visits = (row['totalVisits'] as num?)?.toInt() ?? 0;
        row['balance'] = balance + amount;
        row['totalVisits'] = visits + 1;
      }
    }
    await _persist();
  }

  // ---------------------------------------------------------------------------
  // الطلبات
  // ---------------------------------------------------------------------------

  @override
  Future<List<ServiceRequest>> allRequests() async {
    final List<ServiceRequest> list = _requests.map(ServiceRequest.fromJson).toList();
    list.sort((ServiceRequest a, ServiceRequest b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<List<ServiceRequest>> clientRequests(String clientId) async {
    final List<ServiceRequest> list = _requests
        .map(ServiceRequest.fromJson)
        .where((ServiceRequest r) => r.clientId == clientId)
        .toList();
    list.sort((ServiceRequest a, ServiceRequest b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<List<ServiceRequest>> pendingRequests() async {
    final List<ServiceRequest> list = _requests
        .map(ServiceRequest.fromJson)
        .where((ServiceRequest r) => r.status == RequestStatus.pending)
        .toList();
    list.sort((ServiceRequest a, ServiceRequest b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Future<List<ServiceRequest>> nurseRequests(String nurseId) async {
    final List<ServiceRequest> list = _requests
        .map(ServiceRequest.fromJson)
        .where((ServiceRequest r) =>
            r.nurseId == nurseId &&
            r.status != RequestStatus.completed &&
            r.status != RequestStatus.cancelled)
        .toList();
    list.sort((ServiceRequest a, ServiceRequest b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  @override
  Future<ServiceRequest> createRequest(ServiceRequest request) async {
    _requests.add(request.toJson());
    await _persist();
    return request;
  }

  @override
  Future<ServiceRequest> updateRequest(ServiceRequest request) async {
    final int index =
        _requests.indexWhere((Map<String, dynamic> row) => row['id'] == request.id);
    if (index >= 0) {
      _requests[index] = request.toJson();
    } else {
      _requests.add(request.toJson());
    }
    await _persist();
    return request;
  }

  // ---------------------------------------------------------------------------
  // الزيارات
  // ---------------------------------------------------------------------------

  @override
  Future<List<Visit>> visitsForNurse(String nurseId) async {
    final List<Visit> list = _visits
        .map(Visit.fromJson)
        .where((Visit v) => v.nurseId == nurseId)
        .toList();
    list.sort((Visit a, Visit b) => b.startedAt.compareTo(a.startedAt));
    return list;
  }

  @override
  Future<Visit> createVisit(Visit visit) async {
    _visits.add(visit.toJson());
    await _persist();
    return visit;
  }

  @override
  Future<Visit> updateVisit(Visit visit) async {
    final int index = _visits.indexWhere((Map<String, dynamic> row) => row['id'] == visit.id);
    if (index >= 0) {
      _visits[index] = visit.toJson();
    } else {
      _visits.add(visit.toJson());
    }
    await _persist();
    return visit;
  }

  // ---------------------------------------------------------------------------
  // التقييمات
  // ---------------------------------------------------------------------------

  @override
  Future<List<Rating>> ratingsForNurse(String nurseId) async {
    final List<Rating> list = _ratings
        .map(Rating.fromJson)
        .where((Rating r) => r.nurseId == nurseId)
        .toList();
    list.sort((Rating a, Rating b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<Rating?> ratingForRequest(String requestId) async {
    for (final Map<String, dynamic> row in _ratings) {
      if (row['requestId'] == requestId) {
        return Rating.fromJson(row);
      }
    }
    return null;
  }

  @override
  Future<Rating> createRating(Rating rating) async {
    _ratings.add(rating.toJson());
    for (final Map<String, dynamic> row in _nurses) {
      if (row['id'] == rating.nurseId) {
        final double old = (row['rating'] as num?)?.toDouble() ?? 0;
        final int count = (row['ratingCount'] as num?)?.toInt() ?? 0;
        final double next = ((old * count) + rating.stars) / (count + 1);
        row['rating'] = double.parse(next.toStringAsFixed(2));
        row['ratingCount'] = count + 1;
      }
    }
    await _persist();
    return rating;
  }

  @override
  Future<void> reset() async {
    _db.clear();
    _ensureShape();
    _seedGovernorates();
    _seedNurses();
    _seedDemoVisits();
    await _persist();
  }

  // ---------------------------------------------------------------------------
  // بيانات البداية
  // ---------------------------------------------------------------------------

  void _seedNurses() {
    final List<NurseProfile> demo = <NurseProfile>[
      const NurseProfile(
        id: 'nurse-demo-1',
        name: 'محمود سيد',
        phone: '01001234567',
        governorate: 'الجيزة',
        specialty: 'تمريض عام',
        years: 8,
        available: true,
        verification: VerificationStatus.approved,
        rating: 4.9,
        ratingCount: 132,
        balance: 4250,
        totalVisits: 64,
      ),
      const NurseProfile(
        id: 'nurse-demo-2',
        name: 'سارة عبد الله',
        phone: '01007654321',
        governorate: 'القاهرة',
        specialty: 'حقن ومحاليل',
        years: 5,
        available: true,
        verification: VerificationStatus.approved,
        rating: 4.8,
        ratingCount: 88,
        balance: 2100,
        totalVisits: 41,
      ),
      const NurseProfile(
        id: 'nurse-demo-3',
        name: 'كريم فؤاد',
        phone: '01109876543',
        governorate: 'الإسكندرية',
        specialty: 'غيار جروح',
        years: 11,
        available: false,
        verification: VerificationStatus.approved,
        rating: 4.7,
        ratingCount: 210,
        balance: 5120,
        totalVisits: 103,
      ),
      const NurseProfile(
        id: 'nurse-demo-4',
        name: 'هدى مصطفى',
        phone: '01201112223',
        governorate: 'الجيزة',
        specialty: 'رعاية كبار السن',
        years: 6,
        available: false,
        verification: VerificationStatus.pending,
        rating: 0,
        ratingCount: 0,
        balance: 0,
        totalVisits: 0,
      ),
      const NurseProfile(
        id: 'nurse-demo-5',
        name: 'أحمد رجب',
        phone: '01203334445',
        governorate: 'القاهرة',
        specialty: 'تحاليل وعينات',
        years: 3,
        available: false,
        verification: VerificationStatus.pending,
        rating: 0,
        ratingCount: 0,
        balance: 0,
        totalVisits: 0,
      ),
    ];
    for (final NurseProfile nurse in demo) {
      _nurses.add(nurse.toJson());
    }
  }

  /// زيارتان خلصتا + تقييم، عشان شاشة الأرباح ولوحة الإدارة يبقى فيهم محتوى.
  void _seedDemoVisits() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    final ServiceRequest first = ServiceRequest(
      id: 'req-demo-1',
      clientId: 'client-demo-1',
      clientName: 'منى إبراهيم',
      clientPhone: '01005556667',
      serviceId: 'dressing',
      serviceName: 'غيار جروح',
      price: 180,
      governorate: 'الجيزة',
      address: '٦ شارع الهرم، الجيزة',
      day: dayIso(today.subtract(const Duration(days: 2))),
      slot: '3 - 5 م',
      status: RequestStatus.completed,
      nurseId: 'nurse-demo-1',
      nurseName: 'محمود سيد',
      arrivalCode: '4127',
      createdAt: today.subtract(const Duration(days: 2, hours: 3)),
      updatedAt: today.subtract(const Duration(days: 2, hours: 1)),
      notes: '',
    );

    final ServiceRequest second = ServiceRequest(
      id: 'req-demo-2',
      clientId: 'client-demo-2',
      clientName: 'طارق سامي',
      clientPhone: '01008889990',
      serviceId: 'injection',
      serviceName: 'حقن ومحاليل',
      price: 150,
      governorate: 'القاهرة',
      address: '١٢ شارع الجلاء، الدقي',
      day: dayIso(today.subtract(const Duration(days: 1))),
      slot: '11 - 1 م',
      status: RequestStatus.completed,
      nurseId: 'nurse-demo-1',
      nurseName: 'محمود سيد',
      arrivalCode: '8034',
      createdAt: today.subtract(const Duration(days: 1, hours: 5)),
      updatedAt: today.subtract(const Duration(days: 1, hours: 3)),
      notes: '',
    );

    _requests.add(first.toJson());
    _requests.add(second.toJson());

    _visits.add(Visit(
      id: 'visit-demo-1',
      requestId: first.id,
      nurseId: 'nurse-demo-1',
      clientId: first.clientId,
      serviceName: first.serviceName,
      amount: first.price,
      earnings: first.nurseShare,
      startedAt: today.subtract(const Duration(days: 2, hours: 2)),
      completedAt: today.subtract(const Duration(days: 2, hours: 1)),
    ).toJson());

    _visits.add(Visit(
      id: 'visit-demo-2',
      requestId: second.id,
      nurseId: 'nurse-demo-1',
      clientId: second.clientId,
      serviceName: second.serviceName,
      amount: second.price,
      earnings: second.nurseShare,
      startedAt: today.subtract(const Duration(days: 1, hours: 4)),
      completedAt: today.subtract(const Duration(days: 1, hours: 3)),
    ).toJson());

    _ratings.add(Rating(
      id: 'rating-demo-1',
      requestId: first.id,
      nurseId: 'nurse-demo-1',
      clientId: first.clientId,
      stars: 5,
      tags: const <String>['وصل في الميعاد', 'شغل نظيف'],
      note: 'شكرًا يا دكتور، تعامل محترم.',
      createdAt: today.subtract(const Duration(days: 2)),
    ).toJson());
  }
}
