import 'dart:math';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/remote_requests.dart';
import '../data/patient_profile.dart';
import '../data/repository.dart';
import '../utils/format.dart';

/// حالة التطبيق: الحساب الحالي + البيانات المعروضة.
///
/// كل شاشة بتقرأ من هنا، وكل تغيير بيمر على الـ repository وبعدها `refresh()`.
class AppState extends ChangeNotifier {
  AppState(this._repo, {RemoteRequests? remote}) : remote = remote ?? RemoteRequests();

  final AppRepository _repo;

  /// السيرفر المشترك اللي بيوصل طلب المريض لممرض على جهاز تاني.
  final RemoteRequests remote;

  /// آخر رسالة خطأ من السيرفر (عربي)، أو null لو كل حاجة تمام.
  String? syncError;
  final Random _random = Random();

  AppUser? user;
  NurseProfile? nurseProfile;

  List<ServiceRequest> clientRequests = <ServiceRequest>[];
  List<ServiceRequest> pendingRequests = <ServiceRequest>[];
  List<ServiceRequest> nurseActiveRequests = <ServiceRequest>[];
  List<Visit> nurseVisits = <Visit>[];
  List<NurseProfile> nurses = <NurseProfile>[];
  List<Governorate> governorates = <Governorate>[];

  bool ready = false;
  bool busy = false;

  // ---------------------------------------------------------------------------
  // تشغيل وتحديث
  // ---------------------------------------------------------------------------

  final PatientProfileStore profileStore = PatientProfileStore();
  PatientProfile? patientProfile;

  /// إعدادات التطبيق من لوحة التحكم.
  Map<String, bool> settings = <String, bool>{};

  /// هل المفتاح مفتوح؟ (الافتراضي مفتوح لو مش موجود)
  bool on(String key) => settings[key] ?? true;

  Future<void> boot() async {
    await remote.init();
    await _repo.init();
    patientProfile = await profileStore.load();
    await loadSettings();
    user = await _repo.currentUser();
    // جلسة ممرض/مشرف محفوظة محليًا من غير جلسة سيرفر = جلسة قديمة (أو بيانات رجعت
    // من نسخة احتياطية على جهاز تاني). بنمسحها عشان التطبيق يبدأ من اختيار الدور.
    if (user != null && user!.role != UserRole.client && !remote.isSignedIn) {
      await _repo.signOut();
      user = null;
    }
    // الجلسة اللي على السيرفر هي الحقيقة. لو الجهاز فاكر دور تاني
    // (مثلاً جهاز فاكر إنه ممرض وصاحبه داخل بحساب مشرف)، بنصلّح المحلي
    // من ملف الطاقم على السيرفر قبل أي توجيه.
    if (remote.isSignedIn) {
      try {
        final StaffProfile? serverProfile = await remote.currentProfile();
        if (serverProfile != null) {
          if (serverProfile.isAdmin || serverProfile.isSupport) {
            if (user != null) {
              await _repo.signOut();
              user = null;
            }
          } else if (serverProfile.isApproved) {
            if (user == null || user!.role != UserRole.nurse) {
              user = await _repo.signIn(
                phone: serverProfile.phone.isEmpty ? '01000000000' : serverProfile.phone,
                role: UserRole.nurse,
                name: serverProfile.fullName.isEmpty ? 'ممرض' : serverProfile.fullName,
              );
            }
          }
        }
      } catch (_) {
        // الشبكة وقعت: بنكمل باللي على الجهاز.
      }
    }
    // رجع من لينك تأكيد الإيميل: فيه جلسة على السيرفر بس مفيش حساب محلي،
    // فبندخّله كعميل على طول وطلباته تفضل معاه.
    if (user == null && remote.isSignedIn) {
      final authUser = remote.session?.user;
      final Map<String, dynamic> meta = authUser?.userMetadata ?? <String, dynamic>{};
      if ((meta['role'] ?? '') == 'patient') {
        await linkPatientAccount(
          name: (meta['full_name'] ?? '').toString(),
          email: authUser?.email ?? '',
          phone: (meta['phone'] ?? '').toString(),
        );
      }
    }
    await refresh();
    ready = true;
    notifyListeners();
  }

  Future<void> loadSettings() async {
    final Map<String, dynamic> raw = await remote.appSettings();
    settings = <String, bool>{
      for (final MapEntry<String, dynamic> e in raw.entries)
        e.key: e.value == true || e.value == 'true',
    };
    notifyListeners();
  }

  Future<void> refresh() async {
    await loadSettings();
    governorates = await _repo.governorates();
    nurses = await _repo.nurses();
    final AppUser? current = user;
    if (current == null) {
      clientRequests = <ServiceRequest>[];
      pendingRequests = <ServiceRequest>[];
      nurseActiveRequests = <ServiceRequest>[];
      nurseVisits = <Visit>[];
      nurseProfile = null;
      notifyListeners();
      return;
    }
    switch (current.role) {
      case UserRole.client:
        final List<ServiceRequest> local = await _repo.clientRequests(current.id);
        clientRequests = await _withServerOrders(local);
        break;
      case UserRole.nurse:
        nurseProfile = await _repo.nurseById(current.id);
        pendingRequests = await _repo.pendingRequests();
        nurseActiveRequests = await _repo.nurseRequests(current.id);
        nurseVisits = await _repo.visitsForNurse(current.id);
        break;
      case UserRole.admin:
        pendingRequests = await _repo.pendingRequests();
        break;
    }
    notifyListeners();
  }

  /// طلبات المريض من السيرفر + اللي على الجهاز، من غير تكرار.
  /// كده الطلبات بتفضل معاه لو دخل من موبايل تاني.
  Future<List<ServiceRequest>> _withServerOrders(List<ServiceRequest> local) async {
    if (!remote.isSignedIn) {
      return local;
    }
    final List<Map<String, dynamic>> rows = await remote.myOrders();
    if (rows.isEmpty) {
      return local;
    }
    final Set<String> have = local.map((ServiceRequest r) => r.id).toSet();
    final List<ServiceRequest> merged = List<ServiceRequest>.of(local);
    for (final Map<String, dynamic> row in rows) {
      final String id = (row['id'] ?? '').toString();
      if (id.isEmpty || have.contains(id)) {
        continue;
      }
      final DateTime created =
          DateTime.tryParse((row['created_at'] ?? '').toString())?.toLocal() ?? DateTime.now();
      merged.add(ServiceRequest(
        id: id,
        clientId: user?.id ?? '',
        clientName: user?.name ?? '',
        clientPhone: patientProfile?.phone ?? '',
        serviceId: '',
        serviceName: (row['service_type'] ?? '').toString(),
        price: ((row['total_amount'] ?? row['service_price'] ?? 0) as num).round(),
        governorate: (row['governorate'] ?? '').toString(),
        address: (row['address'] ?? '').toString(),
        day: dayIso(created),
        slot: '',
        status: requestStatusFromKey((row['status'] ?? '').toString()),
        nurseId: null,
        nurseName: row['nurse_name']?.toString(),
        arrivalCode: '',
        createdAt: created,
        updatedAt: created,
        notes: (row['notes'] ?? '').toString(),
      ));
    }
    merged.sort((ServiceRequest a, ServiceRequest b) => b.createdAt.compareTo(a.createdAt));
    return merged;
  }

  Future<void> _guard(Future<void> Function() action) async {
    busy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      busy = false;
      await refresh();
    }
  }

  // ---------------------------------------------------------------------------
  // الحساب
  // ---------------------------------------------------------------------------

  Future<AppUser> signIn({
    required String phone,
    required UserRole role,
    required String name,
  }) async {
    final AppUser signed = await _repo.signIn(phone: phone, role: role, name: name);
    user = signed;
    await refresh();
    return signed;
  }

  /// بعد الدخول أو إنشاء الحساب: بنربط جلسة التطبيق المحلية بالحساب.
  Future<AppUser> linkPatientAccount({
    required String name,
    required String email,
    required String phone,
  }) async {
    final AppUser signed = await _repo.signIn(phone: phone, role: UserRole.client, name: name);
    user = signed;
    final PatientProfile? old = patientProfile;
    final PatientProfile profile = PatientProfile(
      deviceId: remote.currentUserId ?? old?.deviceId ?? PatientProfile.newDeviceId(),
      name: name.isEmpty ? (old?.name ?? 'عميل تمريضي') : name,
      phone: phone.isEmpty ? (old?.phone ?? '') : phone,
      governorate: old?.governorate,
      markaz: old?.markaz,
      address: old?.address,
      pinLat: old?.pinLat,
      pinLng: old?.pinLng,
      placeName: old?.placeName,
    );
    patientProfile = profile;
    await profileStore.save(profile);
    await refresh();
    return signed;
  }

  /// تعديل بيانات المريض من «حسابي» (محلي + السيرفر).
  Future<void> savePatientProfile(PatientProfile profile) async {
    patientProfile = profile;
    await profileStore.save(profile);
    await remote.savePatient(profile.toJson());
    notifyListeners();
  }

  Future<void> signOut() async {
    await remote.signOut();
    await _repo.signOut();
    user = null;
    nurseProfile = null;
    clientRequests = <ServiceRequest>[];
    nurseActiveRequests = <ServiceRequest>[];
    nurseVisits = <Visit>[];
    notifyListeners();
  }

  Future<void> saveNurseProfile({
    required String name,
    required String governorate,
    required String specialty,
    required int years,
  }) async {
    final AppUser? current = user;
    if (current == null) {
      return;
    }
    final NurseProfile profile = NurseProfile(
      id: current.id,
      name: name,
      phone: current.phone,
      governorate: governorate,
      specialty: specialty,
      years: years,
      available: false,
      verification: VerificationStatus.pending,
      rating: 0,
      ratingCount: 0,
      balance: 0,
      totalVisits: 0,
    );
    await _repo.saveNurse(profile);
    await refresh();
  }

  Future<void> setAvailability(bool available) async {
    final NurseProfile? profile = nurseProfile;
    if (profile == null) {
      return;
    }
    await _guard(() => _repo.setAvailability(profile.id, available));
  }

  // ---------------------------------------------------------------------------
  // طلبات العميل
  // ---------------------------------------------------------------------------

  /// رقم طلب بصيغة UUID عشان يبقى هو نفسه رقم الطلب على السيرفر.
  static String _newRequestId() {
    final Random rnd = Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final String h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
        '${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<ServiceRequest> createRequest({
    required ServiceItem service,
    required String governorate,
    String? markaz,
    String? placeName,
    required String address,
    required DateTime day,
    required String slot,
    String notes = '',
    double? lat,
    double? lng,
    String preferredGender = 'any',
    String paymentMethod = 'cash',
    List<DraftItem> items = const <DraftItem>[],
    String? contactName,
    String? contactPhone,
  }) async {
    final AppUser? current = user;
    if (current == null) {
      throw StateError('مفيش مستخدم مسجل');
    }
    final DateTime now = DateTime.now();
    final ServiceRequest request = ServiceRequest(
      id: _newRequestId(),
      clientId: current.id,
      clientName: (contactName != null && contactName.trim().isNotEmpty)
          ? contactName.trim()
          : current.name,
      clientPhone: (contactPhone != null && contactPhone.trim().isNotEmpty)
          ? contactPhone.trim()
          : current.phone,
      serviceId: service.id,
      serviceName: service.name,
      price: service.price,
      governorate: governorate,
      address: address,
      day: dayIso(day),
      slot: slot,
      status: RequestStatus.pending,
      nurseId: null,
      nurseName: null,
      arrivalCode: (1000 + _random.nextInt(9000)).toString(),
      createdAt: now,
      updatedAt: now,
      notes: notes,
      paymentMethod: paymentMethod,
    );
    final ServiceRequest saved = await _repo.createRequest(request);

    // نسخة للسيرفر المشترك، عشان الممرض على جهاز تاني يشوفها.
    // لو النت قطع، الطلب بيفضل محفوظ على الجهاز وبنعرض رسالة عربية.
    try {
      await remote.sendRequest(
        id: request.id,
        patientName: request.clientName,
        phone: request.clientPhone,
        address: request.address,
        service: request.serviceName,
        notes: request.notes,
        governorate: request.governorate,
        markaz: markaz,
        placeName: placeName,
        lat: lat,
        lng: lng,
        preferredGender: preferredGender,
        paymentMethod: paymentMethod,
      );
      final List<Map<String, dynamic>> itemRows = items
          .map((DraftItem i) => <String, dynamic>{
                'product_id': i.productId,
                'name': i.name,
                'unit_price': i.unitPrice,
                'quantity': i.quantity,
              })
          .toList(growable: false);
      await remote.sendItems(request.id, itemRows);
      syncError = null;
    } on BackendUnavailable catch (error) {
      syncError = error.message;
    }

    // نحفظ بيانات المريض على الجهاز عشان الطلبات الجاية تتعبى لوحدها.
    if (contactName == null || contactName.trim().isEmpty) {
      final PatientProfile profile = PatientProfile(
        deviceId: patientProfile?.deviceId ?? PatientProfile.newDeviceId(),
        name: saved.clientName,
        phone: saved.clientPhone,
        governorate: governorate,
        markaz: markaz,
        address: address,
        pinLat: lat,
        pinLng: lng,
        placeName: placeName,
      );
      patientProfile = profile;
      await profileStore.save(profile);
      await remote.savePatient(profile.toJson());
    }

    await refresh();
    return saved;
  }

  /// حجز طلب من شاشة «الطلبات»: بيرجع false لو ممرض تاني سبقه.
  Future<bool> claimShared(SharedRequest request, {String? nurseName}) async {
    final String name = nurseName ?? nurseProfile?.name ?? user?.name ?? 'ممرض';
    try {
      final bool won = await remote.claim(request, nurseName: name);
      syncError = null;
      return won;
    } on BackendUnavailable catch (error) {
      syncError = error.message;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future<void> cancelRequest(ServiceRequest request) async {
    await _guard(() async {
      await _repo.updateRequest(request.copyWith(
        status: RequestStatus.cancelled,
        updatedAt: DateTime.now(),
      ));
    });
  }

  // ---------------------------------------------------------------------------
  // طلبات الممرض
  // ---------------------------------------------------------------------------

  Future<void> acceptRequest(ServiceRequest request) async {
    final NurseProfile? profile = nurseProfile;
    if (profile == null) {
      return;
    }
    await _guard(() async {
      await _repo.updateRequest(request.copyWith(
        status: RequestStatus.accepted,
        nurseId: profile.id,
        nurseName: profile.name,
        updatedAt: DateTime.now(),
      ));
    });
  }

  Future<void> markOnTheWay(ServiceRequest request) async {
    await _guard(() async {
      await _repo.updateRequest(request.copyWith(
        status: RequestStatus.onTheWay,
        updatedAt: DateTime.now(),
      ));
    });
  }

  /// بترجع true لو الكود صح.
  Future<bool> confirmArrival(ServiceRequest request, String code) async {
    if (code.trim() != request.arrivalCode) {
      return false;
    }
    final NurseProfile? profile = nurseProfile;
    if (profile == null) {
      return false;
    }
    final DateTime now = DateTime.now();
    await _guard(() async {
      await _repo.updateRequest(request.copyWith(
        status: RequestStatus.arrived,
        updatedAt: now,
      ));
      await _repo.createVisit(Visit(
        id: 'visit-${now.microsecondsSinceEpoch}',
        requestId: request.id,
        nurseId: profile.id,
        clientId: request.clientId,
        serviceName: request.serviceName,
        amount: request.price,
        earnings: request.nurseShare,
        startedAt: now,
        completedAt: null,
      ));
    });
    return true;
  }

  Future<void> finishVisit(ServiceRequest request) async {
    final NurseProfile? profile = nurseProfile;
    if (profile == null) {
      return;
    }
    final DateTime now = DateTime.now();
    await _guard(() async {
      final List<Visit> visits = await _repo.visitsForNurse(profile.id);
      for (final Visit visit in visits) {
        if (visit.requestId == request.id && visit.completedAt == null) {
          await _repo.updateVisit(visit.copyWith(completedAt: now));
          break;
        }
      }
      await _repo.updateRequest(request.copyWith(
        status: RequestStatus.completed,
        updatedAt: now,
      ));
      await _repo.addEarnings(profile.id, request.nurseShare);
    });
  }

  // ---------------------------------------------------------------------------
  // التقييم
  // ---------------------------------------------------------------------------

  Future<void> submitRating({
    required ServiceRequest request,
    required int stars,
    required List<String> tags,
    required String note,
  }) async {
    final AppUser? current = user;
    final String? nurseId = request.nurseId;
    if (current == null || nurseId == null) {
      return;
    }
    final DateTime now = DateTime.now();
    await _guard(() async {
      await _repo.createRating(Rating(
        id: 'rating-${now.microsecondsSinceEpoch}',
        requestId: request.id,
        nurseId: nurseId,
        clientId: current.id,
        stars: stars,
        tags: tags,
        note: note,
        createdAt: now,
      ));
    });
  }

  Future<Rating?> ratingFor(ServiceRequest request) => _repo.ratingForRequest(request.id);

  // ---------------------------------------------------------------------------
  // الإدارة
  // ---------------------------------------------------------------------------

  Future<void> setVerification(String nurseId, VerificationStatus status) async {
    await _guard(() => _repo.setVerification(nurseId, status));
  }

  Future<void> setGovernorateActive(String id, bool active) async {
    await _guard(() => _repo.setGovernorateActive(id, active));
  }

  Future<void> resetDemoData() async {
    await _guard(() => _repo.reset());
    user = await _repo.currentUser();
  }
}

/// توصيل الحالة بالشجرة، من غير أي مكتبة إدارة حالة خارجية.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  /// بيقرأ الحالة ويعيد بناء الشاشة لما تتغير.
  static AppState of(BuildContext context) {
    final AppScope? scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope لازم يكون فوق الشاشة');
    return scope!.notifier!;
  }

  /// بيقرأ الحالة من غير ما يشترك في التغييرات (للأزرار والتنقل).
  static AppState read(BuildContext context) {
    final AppScope? scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope لازم يكون فوق الشاشة');
    return scope!.notifier!;
  }
}
