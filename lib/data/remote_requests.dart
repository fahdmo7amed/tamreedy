import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// صف واحد من جدول `requests` على السيرفر المشترك.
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

  bool get isPending => status == 'pending';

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
    );
  }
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
    } on AuthException {
      throw const BackendUnavailable('الإيميل أو كلمة السر مش صح. جرب تاني.');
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
    required String patientName,
    required String phone,
    required String address,
    required String service,
    required String notes,
  }) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      await _db.from('requests').insert(<String, dynamic>{
        'patient_name': patientName,
        'phone': phone,
        'address': address,
        'service_type': service,
        'notes': notes,
        'status': 'pending',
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

  /// قبول طلب: بيتحول لحالة accepted وباسم الممرض.
  Future<void> acceptRequest(String id, String nurseName) async {
    if (!_ready) {
      throw const BackendUnavailable(_notConfiguredMessage);
    }
    try {
      await _db.from('requests').update(<String, dynamic>{
        'status': 'accepted',
        'nurse_name': nurseName,
        'accepted_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', id);
    } catch (_) {
      throw const BackendUnavailable(_offlineMessage);
    }
  }
}
