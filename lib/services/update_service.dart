import 'dart:convert';
import 'dart:io' show Platform;

import 'package:http/http.dart' as http;

import '../ui/theme.dart' show appVersion;

/// Eine auf GitHub gefundene neuere Version.
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.downloadUrl,
    required this.pageUrl,
    required this.notes,
    this.assetName,
    this.sizeBytes,
  });

  final String version;

  /// Direkter Link zur APK (bevorzugt arm64), sonst die Release-Seite.
  final String downloadUrl;
  final String pageUrl;
  final String notes;
  final String? assetName;
  final int? sizeBytes;
}

enum UpdateCheckResult { upToDate, unreachable }

/// Sucht auf GitHub nach einer neueren Release (Tag z. B. `v0.2.2`).
///
/// Funktioniert ohne Anmeldung nur, wenn das Repository bzw. seine Releases öffentlich
/// erreichbar sind. Bei einem privaten Repo antwortet GitHub mit 404 – dann passiert nichts.
class UpdateService {
  static const owner = 'simonius007';
  static const repo = 'MyMedz';
  static const _headers = {'Accept': 'application/vnd.github+json', 'User-Agent': 'MyMedz-Update-Check'};

  /// Gibt [UpdateInfo] zurück, wenn es eine neuere Version gibt,
  /// sonst [UpdateCheckResult.upToDate] oder [UpdateCheckResult.unreachable].
  static Future<Object> check() async {
    try {
      final r = await http
          .get(Uri.https('api.github.com', '/repos/$owner/$repo/releases/latest'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      if (r.statusCode != 200) return UpdateCheckResult.unreachable;
      final j = jsonDecode(r.body) as Map<String, dynamic>;
      final tag = (j['tag_name'] as String?) ?? '';
      if (!isNewer(tag, appVersion)) return UpdateCheckResult.upToDate;

      final assets = ((j['assets'] as List?) ?? const []).cast<Map<String, dynamic>>();
      final apks = assets.where((a) => (a['name'] as String? ?? '').toLowerCase().endsWith('.apk')).toList();
      // Passende Prozessor-Variante fürs Handy, sonst Universal-APK.
      Map<String, dynamic>? pick;
      for (final pref in [deviceAbi(), 'universal']) {
        if (pref == null) continue;
        pick ??= apks.where((a) => (a['name'] as String).toLowerCase().contains(pref)).firstOrNull;
      }
      pick ??= apks
          .where((a) => !RegExp(r'arm64|armeabi|x86').hasMatch((a['name'] as String).toLowerCase()))
          .firstOrNull;
      pick ??= apks.firstOrNull;
      final page = (j['html_url'] as String?) ?? 'https://github.com/$owner/$repo/releases/latest';
      return UpdateInfo(
        version: tag,
        downloadUrl: (pick?['browser_download_url'] as String?) ?? page,
        pageUrl: page,
        notes: plainNotes((j['body'] as String?) ?? ''),
        assetName: pick?['name'] as String?,
        sizeBytes: (pick?['size'] as num?)?.toInt(),
      );
    } catch (_) {
      return UpdateCheckResult.unreachable;
    }
  }

  /// Prozessor-Variante dieser App-Installation als Teil des APK-Namens
  /// (`arm64-v8a`, `armeabi-v7a`, `x86_64`), abgeleitet aus der Dart-Laufzeit.
  static String? deviceAbi() {
    final v = Platform.version;
    if (v.contains('android_arm64')) return 'arm64-v8a';
    if (v.contains('android_arm')) return 'armeabi-v7a';
    if (v.contains('android_x64')) return 'x86_64';
    return null;
  }

  /// Release-Notizen (Markdown) als einfacher Text fürs Popup.
  static String plainNotes(String md) {
    final lines = <String>[];
    for (var l in md.replaceAll('\r', '').split('\n')) {
      l = l.trimRight();
      final heading = RegExp(r'^\s*#{1,6}\s+').hasMatch(l);
      l = l.replaceFirst(RegExp(r'^\s*#{1,6}\s+'), '');
      l = l.replaceFirstMapped(RegExp(r'^(\s*)[-*+]\s+'), (m) => '${m[1]}• ');
      l = l
          .replaceAll(RegExp(r'\*\*|__'), '')
          .replaceAll(RegExp(r'`'), '')
          .replaceAllMapped(RegExp(r'\[([^\]]+)\]\([^)]+\)'), (m) => m[1]!);
      if (heading && lines.isNotEmpty && lines.last.isNotEmpty) lines.add('');
      lines.add(l);
    }
    return lines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  /// Vergleicht Versionen wie `v0.2.10` > `0.2.9`. Unbekanntes Format zählt nicht als neuer.
  static bool isNewer(String candidate, String current) {
    final a = _parse(candidate);
    final b = _parse(current);
    if (a == null || b == null) return false;
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }

  static List<int>? _parse(String v) {
    final m = RegExp(r'(\d+)\.(\d+)(?:\.(\d+))?').firstMatch(v);
    if (m == null) return null;
    return [int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3) ?? '0')];
  }
}
