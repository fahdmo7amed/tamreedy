import 'package:flutter/material.dart';

import 'app.dart';
import 'data/local_repository.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // التخزين المحلي. لو اتحول لسيرفر بعدين، بيتغير السطر ده بس.
  final AppState state = AppState(LocalRepository());
  await state.boot();

  runApp(TamreedyApp(state: state));
}
