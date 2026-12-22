import 'dart:async';

import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// صف واحد من جدول `requests` على السيرفر المشترك.
/// طلب متاح للممرض قبل ما ياخده: بيانات عامة بس.
class PendingItem {
  const PendingItem({
    required this.id,
    required this.governorate,
    required this.markaz,
    required this.placeName,
    required this.service,
    required this.createdAt,
    required this.hasLocation,
    required this.distanceKm,
  });

  final String id;
  final String governorate;
  final String? markaz;
  final String? placeName;
  final String service;
  final DateTime createdAt;
  final bool hasLocation;
  final double? distanceKm;

  factory PendingItem.fromRow(Map<String, dynamic> row) {
    return PendingItem(
      id: (row['id'] ?? '').toString(),
      governorate: (row['governorate'] ?? '').toString(),
      markaz: row['markaz']?.toString(),
      placeName: row['place_name']?.toString(),
      service: (row['service_type'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString())?.toLocal() ?? DateTime.now(),
      hasLocation: row['has_location'] == true,
      distanceKm: (row['distance_km'] as num?)?.toDouble(),
    );
  }
}

class SharedRequest {
  const SharedRequest({
    required this.id,
    required this.patientName,
    required this.phone,
    required this.address,
    required this.service,
    required this.notes,
    required this.status,
    required this.nurseName,
    required this.createdAt,
    required this.governorate,
    required this.nurseId,
    required this.acceptedAt,
    this.markaz,
    this.placeName,
    this.updatedAt,
    this.lat,
    this.lng,
    this.preferredGender,
    this.paymentMethod,
    this.suppliesNote,
    this.itemsTotal,
    this.servicePrice,
    this.items,
  });

  final String id;
  final String patientName;
  final String phone;
  final String address;
  final String service;
  final String notes;
  final String status;
  final String? nurseName;
  final DateTime createdAt;
  final String governorate;
  final String? markaz;
  final String? placeName;
  final DateTime? updatedAt;
  final String? nurseId;
  final DateTime? acceptedAt;

  bool get isEdited => updatedAt != null;
  final double? lat;
  final double? lng;

  bool get hasFix => lat != null && lng != null;

  bool get isPending => status == 'pending';

  final String? preferredGender;
  final String? paymentMethod;
  final String? suppliesNote;
  final double? itemsTotal;
  final double? servicePrice;

  /// بنود الطلب (أدوية ومستلزمات) لما تتجاب من السيرفر.
  final List<Map<String, dynamic>>? items;

  String get paymentMethodLabel => switch (paymentMethod) {
        'wallet' => 'محفظة موبايل',
        'instapay' => 'إنستا باي',
        'visa' => 'فيزا',
        _ => 'كاش عند الزيارة',
      };

  String get preferredGenderLabel => switch (preferredGender) {
        'male' => 'ممرض',
        'female' => 'ممرضة',
        _ => 'أي حد',
      };

  factory SharedRequest.fromRow(Map<String, dynamic> row) {
    return SharedRequest(
      id: (row['id'] ?? '').toString(),
      patientName: (row['patient_name'] ?? '').toString(),
      phone: (row['phone'] ?? '').toString(),
      address: (row['address'] ?? '').toString(),
      service: (row['service_type'] ?? '').toString(),
      notes: (row['notes'] ?? '').toString(),
      status: (row['status'] ?? 'pending').toString(),
      nurseName: row['nurse_name']?.toString(),
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString())?.toLocal() ?? DateTime.now(),
      governorate: (row['governorate'] ?? '').toString(),
      markaz: row['markaz']?.toString(),
      placeName: row['place_name']?.toString(),
      updatedAt: DateTime.tryParse((row['updated_at'] ?? '').toString())?.toLocal(),
      nurseId: row['nurse_id']?.toString(),
      acceptedAt: DateTime.tryParse((row['accepted_at'] ?? '').toString())?.toLocal(),
      lat: (row['lat'] as num?)?.toDouble(),
      lng: (row['lng'] as num?)?.toDouble(),
      preferredGender: row['preferred_gender']?.toString(),
      paymentMethod: row['payment_method']?.toString(),
      suppliesNote: row['supplies_note']?.toString(),
      itemsTotal: (row['items_total'] as num?)?.toDouble(),
      servicePrice: (row['service_price'] as num?)?.toDouble(),
    );
  }
}

/// حساب من حسابات الطاقم (مشرف أو ممرض).
class StaffProfile {
  const StaffProfile({
    required this.userId,
    required this.email,
    required this.role,
    required this.status,
    required this.fullName,
    required this.phone,
    required this.governorate,
    required this.createdAt,
    this.markaz,
    this.idCardPath,
    this.nationalIdPath,
    this.avatarPath,
    this.cvPath,
    this.gender,
    this.suspendedReason,
  });

  final String userId;
  final String email;
  final String role;
  final String status;
  final String fullName;
  final String phone;
  final String governorate;
  final String? markaz;
  final DateTime createdAt;
  final String? idCardPath;
  final String? nationalIdPath;
  final String? avatarPath;
  final String? cvPath;
  final String? gender;

  /// سبب الإيقاف لو الحساب موقوف (مثلاً «مستحقات متأخرة»).
  final String? suspendedReason;

  String get genderLabel => gender == 'female' ? 'ممرضة' : (gender == 'male' ? 'ممرض' : 'غير محدد');

  bool get hasIdCard => idCardPath != null && idCardPath!.isNotEmpty;
  bool get hasNationalId => nationalIdPath != null && nationalIdPath!.isNotEmpty;
  bool get hasCv => cvPath != null && cvPath!.isNotEmpty;

  bool get isAdmin => role == 'admin';
  bool get isSupport => role == 'support';

  /// اسم الدور بالعربي زي ما بيظهر للمشرف.
  String get roleLabel => switch (role) {
        'admin' => 'مشرف',
        'support' => 'خدمة العملاء',
        _ => 'ممرض',
      };

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';
  bool get isSuspended => status == 'suspended';

  factory StaffProfile.fromRow(Map<String, dynamic> row) => StaffProfile(
        userId: (row['user_id'] ?? '').toString(),
        email: (row['email'] ?? '').toString(),
        role: (row['role'] ?? 'nurse').toString(),
        status: (row['status'] ?? 'pending').toString(),
        fullName: (row['full_name'] ?? '').toString(),
        phone: (row['phone'] ?? '').toString(),
        governorate: (row['governorate'] ?? '').toString(),
        createdAt:
            DateTime.tryParse((row['created_at'] ?? '').toString())?.toLocal() ?? DateTime.now(),
        markaz: row['markaz']?.toString(),
        idCardPath: row['id_card_path']?.toString(),
        nationalIdPath: row['national_id_path']?.toString(),
        avatarPath: row['avatar_path']?.toString(),
        cvPath: row['cv_path']?.toString(),
        gender: row['gender']?.toString(),
        suspendedReason: row['suspended_reason']?.toString(),
      );
}

/// المشكلة اللي بتظهر بالعربي لما السيرفر ميكنش متاح.
class BackendUnavailable implements Exception {
  const BackendUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

/// الاتصال بالسيرفر المشترك.
///
/// كل الدوال بترمي [BackendUnavailable] برسالة عربية واضحة بدل ما التطبيق يقع.
class RemoteRequests {
  bool _ready = false;

  bool get isConfigured => SupabaseConfig.isConfigured;
  bool get isReady => _ready;

  static const String _offlineMessage =
      'مش قادرين نوصل للسيرفر دلوقتي. اتأكد من النت وحاول تاني.';
  static const String _notConfiguredMessage =
      'السيرفر المشترك مش متظبط على النسخة دي. الطلبات بتتسجل على الجهاز بس.';

  /// بيتنادى مرة واحدة عند تشغيل التطبيق.
  Future<void> init() async {
    if (!SupabaseConfig.isConfigured) {
      _ready = false;
      return;
    }
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  SupabaseClient get _db => Supabase.instance.client;

  /// لينك تأكيد الإيميل/استعادة الباسورد بيرجع على التطبيق نفسه.
  static const String emailRedirect = 'com.tamreedy.tamreedy://confirm';

  // ---------------------------------------------------------------------------
  // دخول الطاقم (مشرف/ممرض). المريض مش محتاج حساب.
  // ---------------------------------------------------------------------------

  Session? get session => _ready ? Supabase.instance.client.auth.currentSession : null;

  bool get isSignedIn => session != null;

  Stream<AuthState> get authChanges => _ready
      ? Supabase.instance.client.auth.onAuthStateChange
      : const Stream<AuthState>.empty();

  Future<void> signIn({required String email, required String password}) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      await _db.auth.signInWithPassword(email: email.trim(), password: password);
    } on AuthException catch (error) {
      throw BackendUnavailable(_authMessage(error.message));
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  // ---------------------------------------------------------------------------
  // حساب المريض: إيميل وباسورد على Supabase Auth.
  // ---------------------------------------------------------------------------

  /// إنشاء حساب مريض. بيرجع true لو الجلسة اتفتحت على طول،
  /// وfalse لو السيرفر بيطلب تأكيد الإيميل.
  Future<bool> signUpPatient({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String governorate,
    String? markaz,
  }) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      final AuthResponse response = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{
          'full_name': fullName.trim(),
          'phone': phone.trim(),
          'role': 'patient',
        },
        emailRedirectTo: emailRedirect,
      );
      if (response.session != null) {
        return true;
      }
      return false;
    } on AuthException catch (error) {
      throw BackendUnavailable(_authMessage(error.message));
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  Future<void> signInPatient({required String email, required String password}) async {
    await signIn(email: email, password: password);
  }

  /// تأكيد الكود اللي وصّل على الإيميل (٦ أرقام). بيرجع true لو الجلسة اتفتحت.
  Future<bool> verifyEmailCode({
    required String email,
    required String token,
    OtpType type = OtpType.signup,
  }) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      final AuthResponse response = await _db.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: type,
      );
      return response.session != null;
    } on AuthException catch (error) {
      final String m = error.message.toLowerCase();
      if (m.contains('expired')) {
        throw const BackendUnavailable('الكود انتهت صلاحيته. ابعت كود جديد.');
      }
      if (m.contains('invalid') || m.contains('token')) {
        throw const BackendUnavailable('الكود غلط. اتأكد منه وجرب تاني.');
      }
      throw BackendUnavailable(_authMessage(error.message));
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  /// «نسيت الباسورد»: بيبعت كود ٦ أرقام على الإيميل.
  Future<void> requestPasswordReset(String email) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      await _db.auth.resetPasswordForEmail(email.trim(), redirectTo: emailRedirect);
    } on AuthException catch (error) {
      throw BackendUnavailable(_authMessage(error.message));
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نبعت الكود دلوقتي. جرب تاني.');
    }
  }

  /// بعد تأكيد كود الاستعادة: باسورد جديد.
  Future<void> updatePassword(String newPassword) async {
    try {
      await _db.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (error) {
      throw BackendUnavailable(_authMessage(error.message));
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نحفظ كلمة السر. جرب تاني.');
    }
  }

  /// إعادة إرسال كود التفعيل (أو كود الاستعادة).
  Future<void> resendConfirmation(String email, {OtpType type = OtpType.signup}) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      await _db.auth.resend(type: type, email: email.trim(), emailRedirectTo: emailRedirect);
    } on AuthException catch (error) {
      throw BackendUnavailable(_authMessage(error.message));
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نبعت الرسالة دلوقتي. جرب تاني.');
    }
  }

  /// طلبات المريض من السيرفر (بتشتغل على أي جهاز بعد الدخول).
  Future<List<Map<String, dynamic>>> myOrders() async {
    if (!_ready || session == null) {
      return const <Map<String, dynamic>>[];
    }
    try {
      final dynamic res = await _db.rpc('my_orders');
      if (res is List) {
        return res
            .map((dynamic r) => Map<String, dynamic>.from(r as Map))
            .toList(growable: false);
      }
      return const <Map<String, dynamic>>[];
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  /// تسجيل ممرض جديد: بيفتح حساب ويحط بروفايل بحالة pending.
  String? get currentUserId => session?.user.id;

  /// بيرفع صورة في فولدر الممرض نفسه (كارنيه أو بطاقة) ويرجع مسارها.
  Future<String> uploadNurseImage({
    required String userId,
    required String kind,
    required Uint8List bytes,
    String extension = 'jpg',
    String contentType = 'image/jpeg',
  }) async {
    final String path = '$userId/$kind.$extension';
    try {
      await _db.storage.from('nurse-ids').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentType, upsert: true),
          );
      return path;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نرفع الصورة. جرب تاني والنت أحسن.');
    }
  }

  /// بيسجل مسار الصور على البروفايل من غير ما يقدر يغيّر حالته.
  Future<void> setMyIds({
    String? idCardPath,
    String? nationalIdPath,
    String? avatarPath,
    String? cvPath,
  }) async {
    try {
      await _db.rpc('set_my_ids', params: <String, dynamic>{
        'p_id_card': idCardPath,
        'p_national_id': nationalIdPath,
        'p_avatar': avatarPath,
        'p_cv': cvPath,
      });
    } catch (_) {
      throw const BackendUnavailable('الحساب اتعمل بس الصور ما اتسجلتش. جرب ترفعها تاني.');
    }
  }

  /// لينك موقّت لصورة في المخزن الخاص (٥ دقايق).
  Future<String?> signedUrl(String path, {int seconds = 300}) async {
    try {
      return await _db.storage.from('nurse-ids').createSignedUrl(path, seconds);
    } catch (_) {
      return null;
    }
  }

  /// الخدمات وأسعارها.
  Future<List<Map<String, dynamic>>> services() async {
    try {
      final dynamic rows = await _db
          .from('services')
          .select()
          .order('name', ascending: true);
      return (rows as List<dynamic>)
          .map((dynamic r) => Map<String, dynamic>.from(r as Map))
          .toList(growable: false);
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  Future<bool> adminUpsertService({
    String? id,
    required String name,
    required double price,
    required String shareType,
    required double shareValue,
    required bool active,
    String kind = 'nursing',
    String? section,
  }) async {
    try {
      final dynamic res = await _db.rpc('admin_upsert_service', params: <String, dynamic>{
        'p_id': id,
        'p_name': name,
        'p_price': price,
        'p_share_type': shareType,
        'p_share_value': shareValue,
        'p_active': active,
        'p_kind': kind,
        'p_section': section,
      });
      return res != null;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نحفظ الخدمة. جرب تاني.');
    }
  }

  Future<bool> markCollected(String id, bool value) async {
    final dynamic ok = await _db.rpc('admin_mark_collected',
        params: <String, dynamic>{'p_id': id, 'p_value': value});
    return ok == true;
  }

  Future<bool> markPaid(String id, bool value) async {
    final dynamic ok = await _db
        .rpc('admin_mark_paid', params: <String, dynamic>{'p_id': id, 'p_value': value});
    return ok == true;
  }

  /// مستحقات الممرضة.
  Future<Map<String, dynamic>?> myEarnings() async {
    try {
      final dynamic res = await _db.rpc('my_earnings');
      return res is Map ? Map<String, dynamic>.from(res) : null;
    } catch (_) {
      return null;
    }
  }

  /// مستحقات المنصة على الممرضة (نصيب المنصة على زياراتها المكتملة)
  /// وحالة الإيقاف. بتتنادى عند الدخول وفتح لوحة الممرض.
  Future<Map<String, dynamic>?> nurseDues() async {
    try {
      final dynamic res = await _db.rpc('nurse_dues_check');
      return res is Map ? Map<String, dynamic>.from(res) : null;
    } catch (_) {
      return null;
    }
  }

  /// المشرف: مستحقات ممرضة معيّنة.
  Future<Map<String, dynamic>?> adminNurseDues(String userId) async {
    try {
      final dynamic res =
          await _db.rpc('admin_nurse_dues', params: <String, dynamic>{'p_user_id': userId});
      return res is Map ? Map<String, dynamic>.from(res) : null;
    } catch (_) {
      return null;
    }
  }

  /// المشرف: «تم السداد» — بيسجّل المستحقات مدفوعة وبيرجّع الحساب معتمد.
  Future<Map<String, dynamic>?> adminSettleNurseDues(String userId) async {
    try {
      final dynamic res = await _db
          .rpc('admin_settle_nurse_dues', params: <String, dynamic>{'p_user_id': userId});
      return res is Map ? Map<String, dynamic>.from(res) : null;
    } catch (_) {
      return null;
    }
  }

  /// لوحة الحسابات للمشرف.
  Future<Map<String, dynamic>?> adminAccounts() async {
    try {
      final dynamic res = await _db.rpc('admin_accounts');
      return res is Map ? Map<String, dynamic>.from(res) : null;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نجيب الحسابات. جرب تاني.');
    }
  }

  /// لوحة تحكم المشرف: كل الأرقام في نداء واحد.
  Future<Map<String, dynamic>?> adminDashboard() async {
    try {
      final dynamic res = await _db.rpc('admin_dashboard');
      if (res is Map) {
        return Map<String, dynamic>.from(res);
      }
      return null;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نجيب أرقام اللوحة. جرب تاني.');
    }
  }

  // ---------------------------------------------------------------------------
  // خدمة العملاء: متابعة الطلبات (قراءة + ملاحظة متابعة).
  // ---------------------------------------------------------------------------

  /// قايمة كل الطلبات لخدمة العملاء: بيانات التواصل + آخر ملاحظة متابعة.
  /// السيرفر بيرفض النداء لو الدور مش خدمة عملاء (بيرجع null).
  Future<List<Map<String, dynamic>>> supportRequests({String? status}) async {
    try {
      final dynamic res = await _db.rpc('support_requests', params: <String, dynamic>{
        'p_status': status,
      });
      if (res is List) {
        return res
            .map((dynamic r) => Map<String, dynamic>.from(r as Map))
            .toList(growable: false);
      }
      throw const BackendUnavailable('الحساب ده مش مسموح له يشوف الطلبات.');
    } on BackendUnavailable {
      rethrow;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نجيب الطلبات دلوقتي. جرب تاني.');
    }
  }

  /// ملاحظة متابعة على طلب (بتتسجل باسم اللي كتبها).
  Future<bool> supportAddNote(String requestId, String note) async {
    try {
      final dynamic id = await _db.rpc('support_add_note', params: <String, dynamic>{
        'p_id': requestId,
        'p_note': note,
      });
      return id != null;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نحفظ الملاحظة. جرب تاني.');
    }
  }

  /// تعليم المتابعة خلصت أو رجوعها.
  Future<bool> supportSetFollowup(String requestId, bool done) async {
    try {
      final dynamic ok = await _db.rpc('support_set_followup', params: <String, dynamic>{
        'p_id': requestId,
        'p_done': done,
      });
      return ok == true;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نحدّث المتابعة. جرب تاني.');
    }
  }

  /// المشرف: تغيير حالة ممرض / حذف / حذف طلب / إعادة فتح / تعديل.
  Future<bool> setNurseStatus(String userId, String status) async {
    final dynamic ok = await _db.rpc('set_nurse_status',
        params: <String, dynamic>{'p_user_id': userId, 'p_status': status});
    return ok == true;
  }

  /// المشرف: إنشاء حساب ممرض جاهز ومعتمد من غير تسجيل.
  /// الباسورد ومفتاح الخدمة مش بيعدّوا من التطبيق: النداء بيروح لدالة سيرفر متأمّنة.
  Future<Map<String, dynamic>> adminCreateNurse({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String governorate,
    String? markaz,
    String? gender,
  }) async {
    return adminCreateStaff(
      role: 'nurse',
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
      governorate: governorate,
      markaz: markaz,
      gender: gender,
    );
  }

  /// المشرف: إنشاء حساب خدمة عملاء (من غير محافظة ولا نوع).
  Future<Map<String, dynamic>> adminCreateSupport({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    return adminCreateStaff(
      role: 'support',
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
    );
  }

  /// المشرف: إنشاء حساب طاقم. الدور بيحدده السيرفر في دالة admin-nurse.
  Future<Map<String, dynamic>> adminCreateStaff({
    required String role,
    required String email,
    required String password,
    required String fullName,
    required String phone,
    String? governorate,
    String? markaz,
    String? gender,
  }) async {
    return _nurseFn(<String, dynamic>{
      'action': 'create',
      'role': role,
      'email': email,
      'password': password,
      'full_name': fullName,
      'phone': phone,
      'governorate': governorate ?? '',
      'markaz': markaz ?? '',
      'gender': gender ?? '',
    });
  }

  /// المشرف: باسورد جديد لممرضة من كارتّها.
  Future<Map<String, dynamic>> adminResetNursePassword(String userId, String password) async {
    return _nurseFn(<String, dynamic>{
      'action': 'reset',
      'user_id': userId,
      'password': password,
    });
  }

  Future<Map<String, dynamic>> _nurseFn(Map<String, dynamic> body) async {
    try {
      final FunctionResponse res = await _db.functions.invoke('admin-nurse', body: body);
      final dynamic data = res.data;
      if (data is Map) {
        return Map<String, dynamic>.from(data);
      }
      return <String, dynamic>{'ok': false, 'code': 'bad_response'};
    } catch (error) {
      return <String, dynamic>{'ok': false, 'code': 'network', 'message': error.toString()};
    }
  }

  Future<bool> deleteNurse(String userId) async {
    final dynamic ok = await _db
        .rpc('delete_nurse', params: <String, dynamic>{'p_user_id': userId});
    return ok == true;
  }

  Future<bool> deleteRequest(String id) async {
    final dynamic ok =
        await _db.rpc('delete_request', params: <String, dynamic>{'p_id': id});
    return ok == true;
  }

  Future<bool> reopenRequest(String id) async {
    final dynamic ok =
        await _db.rpc('reopen_request', params: <String, dynamic>{'p_id': id});
    return ok == true;
  }

  Future<bool> adminUpdateRequest({
    required String id,
    String? patientName,
    String? phone,
    String? address,
    String? governorate,
    String? markaz,
    String? serviceType,
    String? notes,
    double? lat,
    double? lng,
    String? status,
    String? preferredGender,
    String? paymentMethod,
  }) async {
    final dynamic ok = await _db.rpc('admin_update_request', params: <String, dynamic>{
      'p_id': id,
      'p_patient_name': patientName,
      'p_phone': phone,
      'p_address': address,
      'p_governorate': governorate,
      'p_markaz': markaz,
      'p_service_type': serviceType,
      'p_notes': notes,
      'p_lat': lat,
      'p_lng': lng,
      'p_status': status,
    });
    return ok == true;
  }

  Future<bool> adminUpdateNurse({
    required String userId,
    String? fullName,
    String? phone,
    String? governorate,
    String? markaz,
    String? status,
    String? gender,
  }) async {
    final dynamic ok = await _db.rpc('admin_update_nurse', params: <String, dynamic>{
      'p_user_id': userId,
      'p_full_name': fullName,
      'p_phone': phone,
      'p_governorate': governorate,
      'p_markaz': markaz,
      'p_status': status,
      'p_gender': gender,
    });
    return ok == true;
  }

  Future<bool> updateMyProfile({
    String? fullName,
    String? phone,
    String? governorate,
    String? markaz,
    String? gender,
  }) async {
    try {
      final dynamic ok = await _db.rpc('update_my_profile', params: <String, dynamic>{
        'p_full_name': fullName,
        'p_phone': phone,
        'p_governorate': governorate,
        'p_markaz': markaz,
        'p_gender': gender,
      });
      return ok == true;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نحفظ بياناتك. جرب تاني.');
    }
  }

  /// تغيير كلمة السر: بنتأكد من القديمة بالدخول بيها الأول، وبعدها بنحدّثها.
  Future<bool> changePassword({required String oldPassword, required String newPassword}) async {
    final Session? active = session;
    final String? email = active?.user.email;
    if (email == null) {
      throw const BackendUnavailable('سجّل دخول الأول.');
    }
    try {
      await _db.auth.signInWithPassword(email: email, password: oldPassword);
      await _db.auth.updateUser(UserAttributes(password: newPassword));
      return true;
    } on AuthException catch (error) {
      throw BackendUnavailable(_authMessage(error.message));
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نغير كلمة السر. جرب تاني.');
    }
  }

  /// الممرض (أو المشرف) بيعلّم إن الزيارة خلصت.
  Future<bool> completeRequest(String id) async {
    try {
      final dynamic ok =
          await _db.rpc('complete_request', params: <String, dynamic>{'p_id': id});
      return ok == true;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نسجل إن الزيارة خلصت. جرب تاني.');
    }
  }

  /// حالة الطلب وتقييمه — لجهاز المريض اللي معاه الـ id بس.
  Future<Map<String, dynamic>?> requestStatus(String id) async {
    try {
      final dynamic rows =
          await _db.rpc('request_status', params: <String, dynamic>{'p_id': id});
      if (rows is List && rows.isNotEmpty) {
        return Map<String, dynamic>.from(rows.first as Map);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// إعدادات التطبيق (تتحكم فيها لوحة التحكم من غير بناء جديد).
  Future<Map<String, dynamic>> appSettings() async {
    try {
      final dynamic res = await _db.rpc('app_settings_public');
      if (res is Map) {
        return Map<String, dynamic>.from(res);
      }
      return <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  /// إضافة/تعديل بند في كتالوج الأدوية.
  Future<String?> adminUpsertProduct({
    String? id,
    required String name,
    required String category,
    required double price,
    required bool active,
  }) async {
    try {
      final dynamic res = await _db.rpc('admin_upsert_product', params: <String, dynamic>{
        'p_id': id,
        'p_name': name,
        'p_category': category,
        'p_price': price,
        'p_active': active,
      });
      return res?.toString();
    } catch (_) {
      return null;
    }
  }

  /// كل المفاتيح للمشرف.
  Future<List<Map<String, dynamic>>> adminSettings() async {
    try {
      final dynamic rows = await _db.from('app_settings').select();
      return (rows as List<dynamic>)
          .map((dynamic r) => Map<String, dynamic>.from(r as Map))
          .toList(growable: false);
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  Future<bool> adminSetSetting(String key, bool value) async {
    try {
      final dynamic ok = await _db.rpc('admin_set_setting',
          params: <String, dynamic>{'p_key': key, 'p_value': value});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  /// صف المريض في الداتابيز (بيتعمل من الجهاز، من غير باسورد ولا SMS).
  Future<void> savePatient(Map<String, dynamic> profile) async {
    try {
      await _db.rpc('save_patient', params: <String, dynamic>{
        'p_device_id': profile['device_id'],
        'p_name': profile['name'],
        'p_phone': profile['phone'],
        'p_governorate': profile['governorate'],
        'p_markaz': profile['markaz'],
        'p_address': profile['address'],
        'p_email': profile['email'],
      });
    } catch (_) {
      // أوفلاين: البيانات محفوظة على الجهاز وهتترفع مع أول طلب ناجح.
    }
  }

  /// كتالوج الأدوية والمستلزمات.
  Future<List<Map<String, dynamic>>> products() async {
    try {
      final dynamic rows = await _db
          .from('products')
          .select()
          .eq('active', true)
          .order('category', ascending: true);
      return (rows as List<dynamic>)
          .map((dynamic r) => Map<String, dynamic>.from(r as Map))
          .toList(growable: false);
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  /// بنود الطلب (أدوية ومستلزمات).
  Future<void> sendItems(String requestId, List<Map<String, dynamic>> items) async {
    if (items.isEmpty) {
      return;
    }
    final List<Map<String, dynamic>> rows = items
        .map((Map<String, dynamic> i) => <String, dynamic>{
              'request_id': requestId,
              'product_id': i['product_id'],
              'name': i['name'],
              'unit_price': i['unit_price'],
              'quantity': i['quantity'],
            })
        .toList(growable: false);
    await _db.from('request_items').insert(rows);
  }

  Future<List<Map<String, dynamic>>> requestItems(String requestId) async {
    try {
      final dynamic rows = await _db
          .rpc('request_items_list', params: <String, dynamic>{'p_id': requestId});
      if (rows is List) {
        return rows
            .map((dynamic r) => Map<String, dynamic>.from(r as Map))
            .toList(growable: false);
      }
      return const <Map<String, dynamic>>[];
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  /// ملاحظة المستلزمات اللي المريض بيجيبها (الممرض بيكتبها على طلبه).
  Future<bool> setSupplies(String id, String note) async {
    try {
      final dynamic ok = await _db.rpc('nurse_set_supplies',
          params: <String, dynamic>{'p_id': id, 'p_note': note});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  /// تقييم الزيارة: مرة واحدة، وبعد ما تخلص.
  Future<bool> rateRequest(String id, int rating, String? note) async {
    try {
      final dynamic ok = await _db.rpc('rate_request', params: <String, dynamic>{
        'p_id': id,
        'p_rating': rating,
        'p_note': note,
      });
      return ok == true;
    } catch (_) {
      throw const BackendUnavailable('مش قادرين نحفظ التقييم. جرب تاني.');
    }
  }

  /// متوسط التقييم لكل ممرض: user_id → [المتوسط, عدد التقييمات].
  Future<Map<String, List<num>>> nurseRatingStats() async {
    try {
      final dynamic rows = await _db.rpc('nurse_ratings');
      final Map<String, List<num>> out = <String, List<num>>{};
      for (final dynamic row in (rows as List<dynamic>)) {
        final Map<String, dynamic> m = Map<String, dynamic>.from(row as Map);
        out[(m['user_id'] ?? '').toString()] = <num>[
          (m['avg_rating'] as num?) ?? 0,
          (m['ratings_count'] as num?) ?? 0,
        ];
      }
      return out;
    } catch (_) {
      return <String, List<num>>{};
    }
  }

  Future<List<Map<String, dynamic>>> nurseRecentRatings(String userId) async {
    try {
      final dynamic rows = await _db
          .rpc('nurse_recent_ratings', params: <String, dynamic>{'p_user_id': userId});
      return (rows as List<dynamic>)
          .map((dynamic r) => Map<String, dynamic>.from(r as Map))
          .toList(growable: false);
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  /// تسجيل طاقم: بيفتح حساب Auth بس. الملف بيتكتب بعد تأكيد الكود.
  Future<void> signUpStaffAuth({
    required String email,
    required String password,
    required String fullName,
  }) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{'full_name': fullName.trim()},
      );
    } on AuthException catch (error) {
      throw BackendUnavailable(_authMessage(error.message));
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  /// ملف الطاقم بعد ما الإيميل يتأكد (الجلسة موجودة وقتها).
  Future<void> insertStaffProfile({
    required String fullName,
    required String phone,
    String? governorate,
    String? markaz,
    String? gender,
    String role = 'nurse',
  }) async {
    final String? uid = currentUserId;
    final String? email = session?.user.email;
    if (uid == null) {
      throw const BackendUnavailable('سجّل دخول الأول.');
    }
    try {
      await _db.from('profiles').insert(<String, dynamic>{
        'user_id': uid,
        'email': email,
        'role': role,
        'status': 'pending',
        if (gender != null) 'gender': gender,
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        if (governorate != null && governorate.isNotEmpty) 'governorate': governorate,
        if (markaz != null && markaz.isNotEmpty) 'markaz': markaz,
      });
    } catch (_) {
      throw const BackendUnavailable('الحساب اتأكد بس الملف ما اتسجلش. جرب تدخل تاني.');
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    String? governorate,
    String? markaz,
    String? gender,
    String role = 'nurse',
  }) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      final AuthResponse response =
          await _db.auth.signUp(email: email.trim(), password: password);
      final User? user = response.user;
      if (user == null) {
        throw const BackendUnavailable('مش قادرين نعمل الحساب دلوقتي. جرب تاني.');
      }
      await _db.from('profiles').insert(<String, dynamic>{
        'user_id': user.id,
        'email': email.trim(),
        'role': role,
        'status': 'pending',
        if (gender != null) 'gender': gender,
        'full_name': fullName.trim(),
        'phone': phone.trim(),
        if (governorate != null && governorate.isNotEmpty) 'governorate': governorate,
        if (markaz != null && markaz.isNotEmpty) 'markaz': markaz,
      });
    } on AuthException catch (error) {
      throw BackendUnavailable(_authMessage(error.message));
    } on BackendUnavailable {
      rethrow;
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  String _authMessage(String raw) {
    final String m = raw.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) {
      return 'الإيميل أو كلمة السر مش صح. جرب تاني.';
    }
    if (m.contains('already registered') || m.contains('already exists')) {
      return 'الإيميل ده متسجل قبل كده. سجل دخول بدل ما تعمل حساب جديد.';
    }
    if (m.contains('password')) {
      return 'كلمة السر قصيرة أو ضعيفة. خليها ٦ حروف على الأقل.';
    }
    if (m.contains('email')) {
      return 'الإيميل مش مظبوط. اتأكد منه وجرب تاني.';
    }
    return 'مش قادرين نكمل العملية. جرب تاني.';
  }

  /// بروفايل المستخدم الحالي (دور + حالة + محافظة).
  Future<StaffProfile?> currentProfile() async {
    final Session? active = session;
    if (!_ready || active == null) {
      return null;
    }
    try {
      final Map<String, dynamic>? row = await _db
          .from('profiles')
          .select()
          .eq('user_id', active.user.id)
          .maybeSingle();
      return row == null ? null : StaffProfile.fromRow(row);
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  /// قايمة الممرضين (أو خدمة العملاء) للمشرف.
  Future<List<StaffProfile>> nurses({String? status, String role = 'nurse'}) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      dynamic query = _db.from('profiles').select().eq('role', role);
      if (status != null) {
        query = query.eq('status', status);
      }
      final List<dynamic> rows =
          await query.order('created_at', ascending: false) as List<dynamic>;
      return rows
          .whereType<Map<String, dynamic>>()
          .map(StaffProfile.fromRow)
          .toList(growable: false);
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  /// حجز الطلب: أول ممرض بس هو اللي بينجح.
  Future<bool> claim(SharedRequest request, {required String nurseName}) async {
    final Session? active = session;
    if (!_ready || active == null) {
      throw const BackendUnavailable('سجّل دخول الأول.');
    }
    return claimById(request.id);
  }

  /// الحجز بيحصل على السيرفر (claim_request): أول واحد بيكسب، والتاني بيرجع فاضي.
  Future<bool> claimById(String id) async {
    if (!_ready || session == null) {
      throw const BackendUnavailable('سجّل دخول الأول.');
    }
    try {
      final dynamic rows =
          await _db.rpc('claim_request', params: <String, dynamic>{'p_id': id});
      return (rows as List<dynamic>).isNotEmpty;
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  /// قايمة الطلبات المتاحة للممرض: من غير اسم ولا تليفون ولا عنوان ولا إحداثيات.
  /// المسافة بترجع محسوبة من السيرفر.
  Future<List<PendingItem>> pendingForNurse({
    double? lat,
    double? lng,
    bool wide = false,
  }) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    if (!isSignedIn) {
      throw const BackendUnavailable('سجّل دخول الأول عشان تشوف الطلبات.');
    }
    try {
      final dynamic rows = await _db.rpc(
        'nurse_pending',
        params: <String, dynamic>{'p_lat': lat, 'p_lng': lng, 'p_wide': wide},
      );
      return (rows as List<dynamic>)
          .map((dynamic row) => PendingItem.fromRow(Map<String, dynamic>.from(row as Map)))
          .toList(growable: false);
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  Future<void> signOut() async {
    if (!_ready) {
      return;
    }
    try {
      await _db.auth.signOut();
    } catch (_) {
      // مفيش نت؟ الجلسة المحلية بتتمسح برضه في المرة الجاية.
    }
  }

  /// دور المستخدم الحالي: admin أو nurse، أو فاضي لو مفيش بروفايل.
  Future<String> currentRole() async {
    final Session? active = session;
    if (!_ready || active == null) {
      return '';
    }
    try {
      final Map<String, dynamic>? row = await _db
          .from('profiles')
          .select('role')
          .eq('id', active.user.id)
          .maybeSingle();
      return (row?['role'] ?? '').toString();
    } catch (_) {
      return '';
    }
  }

  /// إرسال طلب جديد عشان الممرض يشوفه على أي جهاز تاني.
  Future<void> sendRequest({
    required String id,
    required String patientName,
    required String phone,
    required String address,
    required String service,
    required String notes,
    required String governorate,
    String? markaz,
    String? placeName,
    double? lat,
    double? lng,
    String preferredGender = 'any',
    String paymentMethod = 'cash',
  }) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      await _db.from('requests').insert(<String, dynamic>{
        'id': id,
        'patient_name': patientName,
        'phone': phone,
        'address': address,
        'service_type': service,
        'notes': notes,
        'status': 'pending',
        'governorate': governorate,
        'preferred_gender': preferredGender,
        'payment_method': paymentMethod,
        if (markaz != null && markaz.isNotEmpty) 'markaz': markaz,
        if (placeName != null && placeName.isNotEmpty) 'place_name': placeName,
        if (lat != null && lng != null) 'lat': lat,
        if (lat != null && lng != null) 'lng': lng,
      });
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }

  /// قايمة الطلبات بتتحدث لوحدها (live) من الأحدث للأقدم.
  Stream<List<SharedRequest>> watchRequests() {
    if (!_ready) {
      return Stream<List<SharedRequest>>.error(
        const BackendUnavailable(_notConfiguredMessage),
      );
    }
    if (!isSignedIn) {
      return Stream<List<SharedRequest>>.error(
        const BackendUnavailable('سجّل دخول الأول عشان تشوف الطلبات.'),
      );
    }
    return _db
        .from('requests')
        .stream(primaryKey: <String>['id'])
        .order('created_at', ascending: false)
        .map((List<Map<String, dynamic>> rows) =>
            rows.map(SharedRequest.fromRow).toList(growable: false));
  }


}
