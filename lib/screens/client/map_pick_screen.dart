import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../data/catalog.dart';
import '../../theme/app_colors.dart';
import '../../utils/location.dart';
import '../../widgets/common.dart';
import '../../widgets/mint_background.dart';

/// شاشة تحديد الموقع على الخريطة: الدبوس في نص الشاشة، المريض بيحرّك
/// الخريطة تحته أو بيضغط على المكان، وبعدها «تأكيد الموقع».
class MapPickScreen extends StatefulWidget {
  const MapPickScreen({super.key, required this.governorate, this.initial});

  final String governorate;
  final LatLng? initial;

  @override
  State<MapPickScreen> createState() => _MapPickScreenState();
}

class _MapPickScreenState extends State<MapPickScreen> {
  final MapController _map = MapController();
  late LatLng _centre;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    final List<double>? gov = kGovernorateCentres[widget.governorate];
    _centre = widget.initial ??
        (gov == null
            ? const LatLng(30.0444, 31.2357)
            : LatLng(gov[0], gov[1]));
    WidgetsBinding.instance.addPostFrameCallback((_) => _useGps(recentre: widget.initial == null));
  }

  /// بيحاول يوسّط الخريطة على موقع المريض. لو الإذن مرفوض، الخريطة بتفضل
  /// على مركز المحافظة والمريض بيحط الدبوس بإيده.
  Future<void> _useGps({required bool recentre}) async {
    if (_locating) {
      return;
    }
    setState(() => _locating = true);
    final FixResult result = await readFix();
    if (!mounted) {
      return;
    }
    setState(() => _locating = false);
    final Fix? fix = result.fix;
    if (fix == null) {
      if (recentre) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('مش قادرين نعرف موقعك. حرّك الخريطة وحط الدبوس على بيتك.'),
          ),
        );
      }
      return;
    }
    final LatLng here = LatLng(fix.lat, fix.lng);
    setState(() => _centre = here);
    _map.move(here, 16);
  }

  @override
  Widget build(BuildContext context) {
    return MintScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('حدد موقعك على الخريطة'),
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                'حرّك الخريطة أو اضغط على المكان اللي تحبه، والدبوس في النص هو موقعك.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Expanded(
              child: Stack(
                children: <Widget>[
                  FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: _centre,
                      initialZoom: 15,
                      minZoom: 4,
                      maxZoom: 18,
                      onPositionChanged: (MapCamera camera, bool hasGesture) {
                        setState(() => _centre = camera.center);
                      },
                      onTap: (TapPosition position, LatLng point) {
                        _map.move(point, _map.camera.zoom);
                        setState(() => _centre = point);
                      },
                    ),
                    children: <Widget>[
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.tamreedy.tamreedy',
                        maxZoom: 19,
                      ),
                    ],
                  ),
                  // الدبوس ثابت في نص الشاشة، والخريطة هي اللي بتتحرك تحته.
                  const IgnorePointer(
                    child: Align(
                      alignment: Alignment.center,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 36),
                        child: Icon(Icons.location_pin, size: 46, color: AppColors.red),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 6,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.86),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '© OpenStreetMap',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 10,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: FloatingActionButton.small(
                      backgroundColor: AppColors.white,
                      foregroundColor: AppColors.navy,
                      onPressed: _locating ? null : () => _useGps(recentre: true),
                      child: _locating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'الإحداثيات: ${_centre.latitude.toStringAsFixed(5)}, ${_centre.longitude.toStringAsFixed(5)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  PrimaryButton(
                    label: 'تأكيد الموقع',
                    onPressed: () => Navigator.of(context).pop<LatLng>(_centre),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
