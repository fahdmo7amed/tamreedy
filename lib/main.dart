import 'package:flutter/material.dart';

import 'app.dart';
import 'data/local_repository.dart';
import 'data/remote_requests.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // التخزين المحلي + السيرفر المشترك (Supabase) لو الإعدادات متظبطة.
  final AppState state = AppState(LocalRepository(), remote: RemoteRequests());
  await state.boot();

  runApp(TamreedyApp(state: state));
}
