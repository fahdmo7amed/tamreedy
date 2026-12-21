import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// شاشة خدمة العملاء: كل الطلبات ببيانات التواصل + ملاحظة متابعة.
class SupportRequestsScreen extends StatefulWidget {
  const SupportRequestsScreen({super.key});

  @override
  State<SupportRequestsScreen> createState() => _SupportRequestsScreenState();
}

class _SupportRequestsScreenState extends State<SupportRequestsScreen> {
  bool _loading = true;
  String? _error;
  String _status = '';
  String _search = '';
  List<Map<String, dynamic>> _rows = <Map<String, dynamic>>[];
  String? _busyId;

  static const Map<String, String> _statusLabels = <String, String>{
    'pending': 'مستني ممرض',
    'accepted': 'اتاخد',
    'completed': 'خلص',
    'cancelled': 'ملغي',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) {
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<Map<String, dynamic>> rows =
          await AppScope.read(context).remote.supportRequests();
      if (!mounted) {
        return;
      }
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } on BackendUnavailable catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    final String q = _search.trim();
    return _rows.where((Map<String, dynamic> r) {
      if (_status.isNotEmpty && (r['status'] ?? '').toString() != _status) {
        return false;
      }
      if (q.isEmpty) {
        return true;
      }
      final String hay = <String>[
        (r['patient_name'] ?? '').toString(),
        (r['phone'] ?? '').toString(),
        (r['address'] ?? '').toString(),
        (r['service_type'] ?? '').toString(),
        (r['governorate'] ?? '').toString(),
      ].join(' ');
      return hay.contains(q);
    }).toList(growable: false);
  }

  Future<void> _call(String phone) async {
    if (phone.trim().isEmpty) {
      return;
    }
    final Uri uri = Uri(scheme: 'tel', path: phone.trim());
    try {
      await launchUrl(uri);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('مش قادرين نفتح الاتصال.')));
      }
    }
  }

  Future<void> _addNote(Map<String, dynamic> row) async {
    final TextEditingController note = TextEditingController();
    final String patient = (row['patient_name'] ?? 'مريض').toString();
    final bool? save = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text('متابعة $patient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text(
              'الملاحظة داخلية — المريض والممرض مش بيشوفوها.',
              style: TextStyle(fontFamily: 'Cairo', fontSize: 11.5, color: AppColors.muted),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: note,
              maxLines: 4,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'كلمت مين؟ وإيه اللي اتحصل؟',
                hintText: 'مثال: كلمت المريض، الزيارة تمام والممرض في الطريق',
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('حفظ')),
        ],
      ),
    );
    if (save != true) {
      return;
    }
    final String text = note.text.trim();
    if (text.isEmpty) {
      return;
    }
    setState(() => _busyId = (row['id'] ?? '').toString());
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.read(context).remote.supportAddNote((row['id'] ?? '').toString(), text);
      messenger.showSnackBar(const SnackBar(content: Text('الملاحظة اتسجلت')));
      await _load();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  Future<void> _toggleDone(Map<String, dynamic> row) async {
    final bool done = row['followup_done_at'] == null;
    setState(() => _busyId = (row['id'] ?? '').toString());
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final bool ok =
          await AppScope.read(context).remote.supportSetFollowup((row['id'] ?? '').toString(), done);
      messenger.showSnackBar(SnackBar(
        content: Text(ok
            ? (done ? 'المتابعة اتعلّمت خلصت' : 'المتابعة رجعت مفتوحة')
            : 'مفيش ملاحظة متابعة على الطلب ده'),
      ));
      await _load();
    } on BackendUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) {
        setState(() => _busyId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('مش قادرين نحمّل الطلبات', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(_error!, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                SecondaryButton(label: 'حاول تاني', onPressed: _load),
              ],
            ),
          ),
        ],
      );
    }

    final List<Map<String, dynamic>> rows = _filtered;

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: <Widget>[
          TextField(
            onChanged: (String value) => setState(() => _search = value),
            decoration: const InputDecoration(
              hintText: 'دوّر باسم المريض أو التليفون',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _StatusChipButton(
                  label: 'الكل',
                  active: _status.isEmpty,
                  onTap: () => setState(() => _status = ''),
                ),
                ..._statusLabels.entries.map((MapEntry<String, String> e) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _StatusChipButton(
                        label: e.value,
                        active: _status == e.key,
                        onTap: () => setState(() => _status = e.key),
                      ),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionTitle(title: 'الطلبات (${rows.length})'),
          if (rows.isEmpty)
            const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'مفيش طلبات بالفلتر ده',
              message: 'غيّر الفلتر أو اسحب لتحت للتحديث.',
            )
          else
            ...rows.map((Map<String, dynamic> row) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _RequestCard(
                    row: row,
                    busy: _busyId == (row['id'] ?? '').toString(),
                    statusLabel: _statusLabels[(row['status'] ?? '').toString()] ??
                        (row['status'] ?? '').toString(),
                    onCall: () => _call((row['phone'] ?? '').toString()),
                    onCallNurse: () => _call((row['nurse_phone'] ?? '').toString()),
                    onNote: () => _addNote(row),
                    onToggleDone: () => _toggleDone(row),
                  ),
                )),
        ],
      ),
    );
  }
}

class _StatusChipButton extends StatelessWidget {
  const _StatusChipButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.navy : AppColors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: active ? AppColors.navy : AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? AppColors.white : AppColors.navy,
          ),
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.row,
    required this.busy,
    required this.statusLabel,
    required this.onCall,
    required this.onCallNurse,
    required this.onNote,
    required this.onToggleDone,
  });

  final Map<String, dynamic> row;
  final bool busy;
  final String statusLabel;
  final VoidCallback onCall;
  final VoidCallback onCallNurse;
  final VoidCallback onNote;
  final VoidCallback onToggleDone;

  @override
  Widget build(BuildContext context) {
    final String patient = (row['patient_name'] ?? '').toString().isEmpty
        ? 'مريض'
        : row['patient_name'].toString();
    final String phone = (row['phone'] ?? '').toString();
    final String nurse = (row['nurse_name'] ?? '').toString();
    final String nursePhone = (row['nurse_phone'] ?? '').toString();
    final String place = <String>[
      (row['governorate'] ?? '').toString(),
      (row['markaz'] ?? '').toString(),
    ].where((String s) => s.isNotEmpty).join(' · ');
    final DateTime? created =
        DateTime.tryParse((row['created_at'] ?? '').toString())?.toLocal();
    final String note = (row['followup_note'] ?? '').toString();
    final bool done = row['followup_done_at'] != null;
    final String status = (row['status'] ?? '').toString();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(patient, style: Theme.of(context).textTheme.titleMedium),
              ),
              StatusChip(status: requestStatusFromKey(status)),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${(row['service_type'] ?? '').toString()} · $statusLabel',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          _Line(
            icon: Icons.phone_outlined,
            text: phone.isEmpty ? 'مفيش تليفون' : phone,
            action: phone.isEmpty ? null : onCall,
            actionLabel: 'اتصل',
          ),
          if (place.isNotEmpty)
            _Line(icon: Icons.place_outlined, text: place),
          if ((row['address'] ?? '').toString().isNotEmpty)
            _Line(icon: Icons.home_outlined, text: (row['address'] ?? '').toString()),
          if (nurse.isNotEmpty)
            _Line(
              icon: Icons.medical_services_outlined,
              text: nursePhone.isEmpty ? nurse : '$nurse · $nursePhone',
              action: nursePhone.isEmpty ? null : onCallNurse,
              actionLabel: 'اتصل',
            ),
          if (created != null)
            _Line(
              icon: Icons.schedule_rounded,
              text: '${relativeDayLabel(dayIso(created))} · ${clockLabel(created)}',
            ),
          const Divider(height: 18),
          if (note.isEmpty)
            Text(
              'مفيش ملاحظة متابعة لسه.',
              style: Theme.of(context).textTheme.bodySmall,
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: done ? AppColors.greenSoft : AppColors.amberSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    done ? 'المتابعة خلصت' : 'متابعة مفتوحة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: done ? AppColors.green : AppColors.amber,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    note,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 12.5,
                      height: 1.5,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: SecondaryButton(
                  label: note.isEmpty ? 'ملاحظة متابعة' : 'ملاحظة جديدة',
                  icon: Icons.edit_note_rounded,
                  onPressed: busy ? null : onNote,
                ),
              ),
              if (note.isNotEmpty) ...<Widget>[
                const SizedBox(width: 8),
                Expanded(
                  child: SecondaryButton(
                    label: done ? 'رجّعها مفتوحة' : 'خلصت',
                    icon: done ? Icons.undo_rounded : Icons.check_rounded,
                    onPressed: busy ? null : onToggleDone,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.text,
    this.action,
    this.actionLabel,
  });

  final IconData icon;
  final String text;
  final VoidCallback? action;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 15, color: AppColors.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: action,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel ?? 'اتصل',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.goldDark,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
