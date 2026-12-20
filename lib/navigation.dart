import 'package:flutter/material.dart';

import '../data/models.dart';
import 'screens/client/client_shell.dart';
import 'screens/staff/staff_gate_screen.dart';

/// يفتح الشاشة الرئيسية حسب دور المستخدم.
Future<void> openHome(BuildContext context, UserRole role) async {
  Widget target;
  switch (role) {
    case UserRole.client:
      target = const ClientShell();
      break;
    case UserRole.nurse:
      target = const StaffGateScreen();
      break;
    case UserRole.admin:
      target = const StaffGateScreen(adminOnly: true);
      break;
  }
  await Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (BuildContext context) => target),
    (Route<dynamic> route) => false,
  );
}
