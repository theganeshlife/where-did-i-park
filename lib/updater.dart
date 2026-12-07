import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

class UpdateInfo {
  const UpdateInfo({required this.version, required this.build, required this.code, required this.apkUrl, required this.notes});

  final String version;
  final String build;
  final int code;
  final String apkUrl;
  final String notes;
}

enum UpdateStatus { idle, checking, upToDate, available, failed }

/// Checks the latest GitHub release. Each release carries `version.json`
/// ({"version","build","code","apk"}) next to the signed APK. Installing the
/// downloaded APK updates the app in place; saved spots stay because every
/// release is signed with the same key.
class Updater extends ChangeNotifier {
  Updater(this._prefs);

  final SharedPreferences _prefs;

  UpdateStatus status = UpdateStatus.idle;
  UpdateInfo? latest;

  bool get hasUpdate => status == UpdateStatus.available && latest != null;

  /// Checks at most twice a day unless [force] is set.
  Future<void> check({bool force = false}) async {
    if (kIsWeb || status == UpdateStatus.checking) return;
    final last = _prefs.getInt('updateCheckedAt') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - last < const Duration(hours: 12).inMilliseconds && status != UpdateStatus.idle) return;

    status = UpdateStatus.checking;
    notifyListeners();
    try {
      final rel = await http
          .get(Uri.parse(AppConfig.releasesApi), headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 12));
      if (rel.statusCode != 200) throw Exception('HTTP ${rel.statusCode}');
      final release = jsonDecode(rel.body) as Map<String, dynamic>;
      final assets = (release['assets'] as List).cast<Map<String, dynamic>>();
      String? urlOf(bool Function(String) match) {
        for (final a in assets) {
          if (match(a['name'] as String)) return a['browser_download_url'] as String;
        }
        return null;
      }

      final infoUrl = urlOf((n) => n == 'version.json');
      final apkUrl = urlOf((n) => n.endsWith('.apk'));
      if (infoUrl == null || apkUrl == null) throw Exception('Release has no APK');
      final infoRes = await http.get(Uri.parse(infoUrl)).timeout(const Duration(seconds: 12));
      if (infoRes.statusCode != 200) throw Exception('HTTP ${infoRes.statusCode}');
      final info = jsonDecode(infoRes.body) as Map<String, dynamic>;
      latest = UpdateInfo(
        version: info['version'] as String,
        build: info['build'] as String,
        code: (info['code'] as num).toInt(),
        apkUrl: apkUrl,
        notes: (release['body'] as String?) ?? '',
      );
      status = latest!.code > AppConfig.buildCode ? UpdateStatus.available : UpdateStatus.upToDate;
      _prefs.setInt('updateCheckedAt', now);
    } catch (e) {
      debugPrint('Update check failed: $e');
      status = UpdateStatus.failed;
    }
    notifyListeners();
  }

  /// "Later": hide the banner for this version.
  void dismiss() {
    if (latest != null) _prefs.setInt('updateDismissed', latest!.code);
    notifyListeners();
  }

  bool get bannerVisible => hasUpdate && (_prefs.getInt('updateDismissed') ?? 0) < latest!.code;
}
