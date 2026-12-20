import 'dart:math';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/remote_requests.dart';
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

  Future<void> boot() async {
    await remote.init();
    await _repo.init();
    user = await _repo.currentUser();
    await refresh();
    ready = true;
    notifyListeners();
  }

  Future<void> refresh() async {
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
        clientRequests = await _repo.clientRequests(current.id);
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

  Future<void> signOut() async {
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
  }) async {
    final AppUser? current = user;
    if (current == null) {
      throw StateError('مفيش مستخدم مسجل');
    }
    final DateTime now = DateTime.now();
    final ServiceRequest request = ServiceRequest(
      id: 'req-${now.microsecondsSinceEpoch}',
      clientId: current.id,
      clientName: current.name,
      clientPhone: current.phone,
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
      syncError = null;
    } on BackendUnavailable catch (error) {
      syncError = error.message;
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
