import 'package:flutter/material.dart';

import '../../data/remote_requests.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// «الممرضين» عند المشرف: اللي مستنيين موافقة + المعتمدين.
class NursesScreen extends StatefulWidget {
  const NursesScreen({super.key});

  @override
  State<NursesScreen> createState() => _NursesScreenState();
}

class _NursesScreenState extends State<NursesScreen> {
  bool _loading = true;
  String? _error;
  List<StaffProfile> _nurses = <StaffProfile>[];
  Map<String, List<num>> _stats = <String, List<num>>{};
  String? _busyId;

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
      final RemoteRequests remote = AppScope.read(context).remote;
      final List<StaffProfile> list = await remote.nurses();
      final Map<String, List<num>> stats = await remote.nurseRatingStats();
      if (!mounted) {
        return;
      }
      setState(() {
        _nurses = list;
        _stats = stats;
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

  Future<void> _setStatus(StaffProfile nurse, String status) async {
    setState(() => _busyId = nurse.userId);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await AppScope.read(context).remote.setNurseStatus(nurse.userId, status);
      messenger.showSnackBar(
        SnackBar(
          content: Text(status == 'approved' ? 'تم قبول ${nurse.fullName}' : 'تم رفض ${nurse.fullName}'),
        ),
      );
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
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('مش قادرين نجيب الممرضين', style: Theme.of(context).textTheme.titleMedium),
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

    final List<StaffProfile> pending =
        _nurses.where((StaffProfile n) => n.isPending).toList(growable: false);
    final List<StaffProfile> approved =
        _nurses.where((StaffProfile n) => n.isApproved).toList(growable: false);
    final List<StaffProfile> rejected =
        _nurses.where((StaffProfile n) => n.isRejected).toList(growable: false);

    return RefreshIndicator(
      color: AppColors.gold,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        children: <Widget>[
          SectionTitle(title: 'مستنيين موافقة (${pending.length})'),
          if (pending.isEmpty)
            const EmptyState(
              icon: Icons.hourglass_empty_rounded,
              title: 'مفيش طلبات انضمام',
              message: 'أول ما ممرض يعمل حساب، هيظهر هنا للموافقة.',
            )
          else
            ...pending.map((StaffProfile nurse) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NurseCard(
                    nurse: nurse,
                    busy: _busyId == nurse.userId,
                    stats: _stats[nurse.userId],
                    onApprove: () => _setStatus(nurse, 'approved'),
                    onReject: () => _setStatus(nurse, 'rejected'),
                  ),
                )),
          const SizedBox(height: 8),
          SectionTitle(title: 'المعتمدين (${approved.length})'),
          if (approved.isEmpty)
            const EmptyState(
              icon: Icons.groups_outlined,
              title: 'مفيش ممرضين معتمدين',
              message: 'الممرض بيظهر هنا بعد ما توافق على حسابه.',
            )
          else
            ...approved.map((StaffProfile nurse) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NurseCard(
                    nurse: nurse,
                    busy: false,
                    stats: _stats[nurse.userId],
                  ),
                )),
          if (rejected.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            SectionTitle(title: 'مرفوضين (${rejected.length})'),
            ...rejected.map((StaffProfile nurse) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NurseCard(
                    nurse: nurse,
                    busy: _busyId == nurse.userId,
                    stats: _stats[nurse.userId],
                    onApprove: () => _setStatus(nurse, 'approved'),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}

class _NurseCard extends StatelessWidget {
  const _NurseCard({
    required this.nurse,
    required this.busy,
    this.stats,
    this.onApprove,
    this.onReject,
  });

  final StaffProfile nurse;
  final bool busy;
  final List<num>? stats;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  Future<void> _showRatings(BuildContext context) async {
    final RemoteRequests remote = AppScope.read(context).remote;
    final List<Map<String, dynamic>> rows = await remote.nurseRecentRatings(nurse.userId);
    if (!context.mounted) {
      return;
    }
    showDialog<void>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text('تقييمات ${nurse.fullName.isEmpty ? nurse.email : nurse.fullName}'),
        content: SizedBox(
          width: double.maxFinite,
          child: rows.isEmpty
              ? const Text('مفيش تقييمات لسه.')
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: rows.length,
                  separatorBuilder: (BuildContext context, int index) => const Divider(),
                  itemBuilder: (BuildContext context, int index) {
                    final Map<String, dynamic> row = rows[index];
                    final String note = (row['rating_note'] ?? '').toString();
                    return ListTile(
                      dense: true,
                      leading: Text(
                        '${row['rating']}★',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w700,
                          color: AppColors.goldDark,
                        ),
                      ),
                      title: Text(
                        '${row['service_type'] ?? ''} · ${row['governorate'] ?? ''}',
                        style: const TextStyle(fontFamily: 'Cairo', fontSize: 12),
                      ),
                      subtitle: note.isEmpty
                          ? null
                          : Text(note, style: const TextStyle(fontFamily: 'Cairo', fontSize: 11.5)),
                    );
                  },
                ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _NurseAvatar(nurse: nurse),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      nurse.fullName.isEmpty ? nurse.email : nurse.fullName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Row(
                      children: <Widget>[
                        const Icon(Icons.star_rounded, size: 15, color: AppColors.gold),
                        const SizedBox(width: 3),
                        Text(
                          (stats == null || (stats![1] as num) == 0)
                              ? 'لسه مفيش تقييم'
                              : '${stats![0]} من ٥ · ${stats![1]} تقييم',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            color: AppColors.muted,
                          ),
                        ),
                        if (stats != null && (stats![1] as num) > 0) ...<Widget>[
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => _showRatings(context),
                            child: const Text(
                              'اعرض التقييمات',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 11,
                                color: AppColors.goldDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: nurse.isApproved
                      ? AppColors.greenSoft
                      : nurse.isRejected
                          ? AppColors.redSoft
                          : AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  nurse.isApproved ? 'معتمد' : (nurse.isRejected ? 'مرفوض' : 'مستني'),
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: nurse.isApproved
                        ? AppColors.green
                        : (nurse.isRejected ? AppColors.red : AppColors.amber),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          InfoRow(label: 'المحافظة', value: nurse.governorate.isEmpty ? '—' : nurse.governorate),
          _NurseDocs(nurse: nurse),
          InfoRow(label: 'التليفون', value: nurse.phone.isEmpty ? '—' : nurse.phone),
          InfoRow(label: 'الإيميل', value: nurse.email),
          InfoRow(label: 'اتسجل', value: dayLabelLong(nurse.createdAt)),
          if (onApprove != null || onReject != null) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                if (onApprove != null)
                  Expanded(
                    child: PrimaryButton(
                      label: 'قبول',
                      loading: busy,
                      onPressed: busy ? null : onApprove,
                    ),
                  ),
                if (onApprove != null && onReject != null) const SizedBox(width: 10),
                if (onReject != null)
                  Expanded(
                    child: SecondaryButton(
                      label: 'رفض',
                      danger: true,
                      onPressed: busy ? null : onReject,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}


/// صور الكارنيه والبطاقة للممرض: بتتجاب بلينك موقّت عند الطلب.
class _NurseDocs extends StatelessWidget {
  const _NurseDocs({required this.nurse});

  final StaffProfile nurse;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _DocTile(
              label: 'كارنيه التمريض',
              path: nurse.idCardPath,
              missingLabel: 'مفيش كارنيه',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _DocTile(
              label: 'بطاقة الرقم القومي',
              path: nurse.nationalIdPath,
              missingLabel: 'مفيش بطاقة',
            ),
          ),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({required this.label, required this.path, required this.missingLabel});

  final String label;
  final String? path;
  final String missingLabel;

  @override
  Widget build(BuildContext context) {
    final String? clean = (path == null || path!.isEmpty) ? null : path;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 4),
        if (clean == null)
          Container(
            height: 84,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.amberSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              missingLabel,
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 11, color: AppColors.amber),
            ),
          )
        else
          FutureBuilder<String?>(
            future: AppScope.read(context).remote.signedUrl(clean),
            builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
              final String? url = snapshot.data;
              if (url == null) {
                return Container(
                  height: 84,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: snapshot.connectionState == ConnectionState.waiting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'مش قادرين نفتح الصورة',
                          style: TextStyle(fontFamily: 'Cairo', fontSize: 10, color: AppColors.muted),
                        ),
                );
              }
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  url,
                  height: 84,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) => Container(
                    height: 84,
                    alignment: Alignment.center,
                    color: AppColors.cream,
                    child: const Text(
                      'الصورة مش ظاهرة',
                      style: TextStyle(fontFamily: 'Cairo', fontSize: 10, color: AppColors.muted),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}


/// صورة الممرض الدائرية في قايمة المشرف.
class _NurseAvatar extends StatelessWidget {
  const _NurseAvatar({required this.nurse});

  final StaffProfile nurse;

  @override
  Widget build(BuildContext context) {
    final String? clean =
        (nurse.avatarPath == null || nurse.avatarPath!.isEmpty) ? null : nurse.avatarPath;
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(color: AppColors.goldSoft, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: clean == null
          ? const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 22)
          : FutureBuilder<String?>(
              future: AppScope.read(context).remote.signedUrl(clean),
              builder: (BuildContext context, AsyncSnapshot<String?> snapshot) {
                final String? url = snapshot.data;
                if (url == null) {
                  return const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 22);
                }
                return Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (BuildContext context, Object error, StackTrace? stack) =>
                      const Icon(Icons.person_rounded, color: AppColors.goldDark, size: 22),
                );
              },
            ),
    );
  }
}
