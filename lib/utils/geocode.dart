import 'dart:async';
import 'dart:convert';

import '../data/catalog.dart';

import 'package:http/http.dart' as http;

/// اسم مكان مقروء من الإحداثيات عن طريق Nominatim (OpenStreetMap).
/// - طلب واحد في المرة، وبفاصل ثانية بينهم زي ما سياسة الاستخدام بتطلب.
/// - النتيجة بتتخزن على الطلب نفسه، فمش بنسأل عن نفس النقطة مرتين.
class Geocoder {
  Geocoder._();

  static final Map<String, String> _cache = <String, String>{};
  static Future<void> _queue = Future<void>.value();
  static DateTime _last = DateTime.fromMillisecondsSinceEpoch(0);

  static String _key(double lat, double lng) =>
      '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';

  /// بيرجع اسم المكان، أو null لو فشل (مفيش نت، أو الخدمة رفضت).
  static Future<String?> reverse(double lat, double lng) {
    final String key = _key(lat, lng);
    final String? cached = _cache[key];
    if (cached != null) {
      return Future<String?>.value(cached);
    }
    final Completer<String?> done = Completer<String?>();
    _queue = _queue.then((_) async {
      try {
        final int wait = 1100 - DateTime.now().difference(_last).inMilliseconds;
        if (wait > 0) {
          await Future<void>.delayed(Duration(milliseconds: wait));
        }
        _last = DateTime.now();
        final Uri uri = Uri.https('nominatim.openstreetmap.org', '/reverse', <String, String>{
          'format': 'jsonv2',
          'lat': lat.toStringAsFixed(6),
          'lon': lng.toStringAsFixed(6),
          'accept-language': 'ar',
          'zoom': '16',
        });
        final http.Response res = await http.get(uri, headers: <String, String>{
          'User-Agent': 'tamreedy/1.5.2 (home nursing app; contact mohammedsalimfahad12@gmail.com)',
          'Accept': 'application/json',
        }).timeout(const Duration(seconds: 8));
        if (res.statusCode != 200) {
          done.complete(null);
          return;
        }
        final Map<String, dynamic> body =
            jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final Map<String, dynamic> address =
            (body['address'] as Map<String, dynamic>?) ?? <String, dynamic>{};
        String pick(List<String> keys) {
          for (final String k in keys) {
            final String? v = address[k]?.toString();
            if (v != null && v.trim().isNotEmpty) {
              return v.trim();
            }
          }
          return '';
        }

        final String area = pick(<String>['suburb', 'neighbourhood', 'quarter', 'city_district', 'town', 'village']);
        final String city = pick(<String>['city', 'town', 'county', 'state_district']);
        final String gov = pick(<String>['state', 'region']);
        final List<String> parts = <String>[];
        for (final String p in <String>[area, city, gov]) {
          if (p.isNotEmpty && !parts.contains(p)) {
            parts.add(p);
          }
        }
        if (parts.isEmpty) {
          final String display = (body['display_name'] ?? '').toString();
          final String first = display.split(',').first.trim();
          if (first.isNotEmpty) {
            parts.add(first);
          }
        }
        final String name = parts.take(2).join('، ');
        if (name.isEmpty) {
          done.complete(null);
          return;
        }
        _cache[key] = name;
        done.complete(name);
      } catch (_) {
        done.complete(null);
      }
    });
    return done.future;
  }
}

/// يحاول يستخرج المحافظة والمركز من اسم مكان راجع من الخريطة.
/// بيرجع null لو مش عارف، عشان المريض يختار بنفسه بدل ما نخمّن.
({String? governorate, String? markaz}) resolvePlace(String? name) {
  if (name == null || name.isEmpty) {
    return (governorate: null, markaz: null);
  }
  String? gov;
  for (final String g in kGovernorates) {
    if (name.contains(g)) {
      gov = g;
      break;
    }
  }
  String? mz;
  if (gov != null) {
    for (final String m in (kMarkazByGovernorate[gov] ?? <String>[])) {
      if (name.contains(m)) {
        mz = m;
        break;
      }
    }
  }
  return (governorate: gov, markaz: mz);
}
