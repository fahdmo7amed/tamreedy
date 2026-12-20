import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tamreedy/data/catalog.dart';
import 'package:tamreedy/data/local_repository.dart';
import 'package:tamreedy/data/models.dart';
import 'package:tamreedy/state/app_state.dart';

/// اختبار كامل للمسار: عميل يطلب → ممرض يقبل ويوصل بالكود ويخلّص → العميل يقيّم.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('دورة الزيارة كاملة بين العميل والممرض', () async {
    final AppState state = AppState(LocalRepository());
    await state.boot();

    // بيانات البداية موجودة.
    expect(state.nurses.length, greaterThanOrEqualTo(5));
    expect(state.governorates.length, 27);

    // --- العميل يطلب ---
    await state.signIn(phone: '01000000001', role: UserRole.client, name: 'فهد محمد');
    final ServiceItem service =
        kServices.firstWhere((ServiceItem s) => s.id == 'dressing');

    final ServiceRequest request = await state.createRequest(
      service: service,
      governorate: 'الجيزة',
      address: '٦ شارع الهرم، الجيزة',
      day: DateTime.now(),
      slot: '3 - 5 م',
      notes: 'الدور الرابع',
    );

    expect(request.price, 180, reason: 'السعر بيتبع الخدمة المختارة');
    expect(request.status, RequestStatus.pending);
    expect(request.arrivalCode.length, 4);
    expect(state.clientRequests.any((ServiceRequest r) => r.id == request.id), isTrue);

    // --- الممرض يسجل ---
    await state.signOut();
    await state.signIn(phone: '01000000002', role: UserRole.nurse, name: 'سارة تجربة');
    await state.saveNurseProfile(
      name: 'سارة تجربة',
      governorate: 'الجيزة',
      specialty: 'تمريض عام',
      years: 4,
    );
    await state.setAvailability(true);

    expect(state.nurseProfile!.verification, VerificationStatus.pending);
    expect(
      state.pendingRequests.any((ServiceRequest r) => r.id == request.id),
      isTrue,
      reason: 'الطلب بيوصل للممرض المتاح في نفس المحافظة',
    );

    // الحساب لازم يتوثق قبل القبول.
    await state.setVerification(state.user!.id, VerificationStatus.approved);
    expect(state.nurseProfile!.verification, VerificationStatus.approved);

    final ServiceRequest toAccept =
        state.pendingRequests.firstWhere((ServiceRequest r) => r.id == request.id);
    await state.acceptRequest(toAccept);

    final ServiceRequest accepted =
        state.nurseActiveRequests.firstWhere((ServiceRequest r) => r.id == request.id);
    expect(accepted.status, RequestStatus.accepted);
    expect(accepted.nurseName, 'سارة تجربة');

    await state.markOnTheWay(accepted);
    final ServiceRequest onTheWay =
        state.nurseActiveRequests.firstWhere((ServiceRequest r) => r.id == request.id);
    expect(onTheWay.status, RequestStatus.onTheWay);

    // كود غلط مبيوصلش.
    final bool wrong = await state.confirmArrival(onTheWay, '0000');
    expect(wrong, isFalse, reason: 'الكود الغلط مش بيعدي');

    // الكود الصح بيوصل.
    final bool right = await state.confirmArrival(onTheWay, onTheWay.arrivalCode);
    expect(right, isTrue);

    final ServiceRequest arrived =
        state.nurseActiveRequests.firstWhere((ServiceRequest r) => r.id == request.id);
    expect(arrived.status, RequestStatus.arrived);
    expect(state.nurseVisits.any((Visit v) => v.requestId == request.id), isTrue);

    // إنهاء الزيارة بيضيف ٨٥٪ على رصيد الممرض.
    await state.finishVisit(arrived);
    expect(state.nurseProfile!.balance, 153);
    expect(state.nurseProfile!.totalVisits, 1);

    // --- العميل يقيّم ---
    await state.signOut();
    await state.signIn(phone: '01000000001', role: UserRole.client, name: 'فهد محمد');
    final ServiceRequest completed =
        state.clientRequests.firstWhere((ServiceRequest r) => r.id == request.id);
    expect(completed.status, RequestStatus.completed);

    await state.submitRating(
      request: completed,
      stars: 5,
      tags: <String>['وصل في الميعاد'],
      note: 'تمام',
    );
    final Rating? rating = await state.ratingFor(completed);
    expect(rating, isNotNull);
    expect(rating!.stars, 5);

    // --- البيانات بتتحفظ على الجهاز ---
    final LocalRepository reopened = LocalRepository();
    await reopened.init();
    final List<ServiceRequest> saved = await reopened.allRequests();
    expect(saved.any((ServiceRequest r) => r.id == request.id), isTrue,
        reason: 'الطلب لسه موجود بعد ما التطبيق اتقفل واتفتح');
    final AppUser? sessionUser = await reopened.currentUser();
    expect(sessionUser?.phone, '01000000001');
  });
}
