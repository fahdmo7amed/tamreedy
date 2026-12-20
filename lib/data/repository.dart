import '../data/models.dart';

/// واجهة تخزين البيانات في «تمريضي».
///
/// الشاشات بتتكلم مع الواجهة دي بس، مش مع التخزين نفسه.
/// النهاردة التنفيذ محلي (`LocalRepository` على shared_preferences).
/// لما ييجي سيرفر، بيتكتب تنفيذ تاني (Firestore أو REST) وبيتحط مكانه
/// في `main.dart` من غير ما شاشة تتغير.
abstract class AppRepository {
  /// تحميل التخزين وتجهيز البيانات الأولية.
  Future<void> init();

  /// المستخدم المسجل دلوقتي، أو null.
  Future<AppUser?> currentUser();

  /// تسجيل دخول/إنشاء حساب بالرقم والدور.
  Future<AppUser> signIn({
    required String phone,
    required UserRole role,
    required String name,
  });

  Future<void> updateUserName(String userId, String name);

  Future<void> signOut();

  // المحافظات
  Future<List<Governorate>> governorates();
  Future<void> setGovernorateActive(String id, bool active);

  // الممرضين
  Future<List<NurseProfile>> nurses();
  Future<NurseProfile?> nurseById(String id);
  Future<NurseProfile> saveNurse(NurseProfile nurse);
  Future<void> setAvailability(String nurseId, bool available);
  Future<void> setVerification(String nurseId, VerificationStatus status);
  Future<void> addEarnings(String nurseId, int amount);

  // الطلبات
  Future<List<ServiceRequest>> allRequests();
  Future<List<ServiceRequest>> clientRequests(String clientId);
  Future<List<ServiceRequest>> pendingRequests();
  Future<List<ServiceRequest>> nurseRequests(String nurseId);
  Future<ServiceRequest> createRequest(ServiceRequest request);
  Future<ServiceRequest> updateRequest(ServiceRequest request);

  // الزيارات
  Future<List<Visit>> visitsForNurse(String nurseId);
  Future<Visit> createVisit(Visit visit);
  Future<Visit> updateVisit(Visit visit);

  // التقييمات
  Future<List<Rating>> ratingsForNurse(String nurseId);
  Future<Rating?> ratingForRequest(String requestId);
  Future<Rating> createRating(Rating rating);

  /// مسح كل البيانات المحلية (للاختبار).
  Future<void> reset();
}
