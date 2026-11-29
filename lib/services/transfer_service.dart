import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:http/http.dart' as http;

import '../data/db.dart';
import '../ui/theme.dart' show appVersion;

/// Verschlüsselte Übertragung der Daten auf ein anderes Handy.
///
/// 1) Backup-Datei (.mymedz), mit Passwort verschlüsselt (PBKDF2 + AES-256-GCM)
/// 2) Direktübertragung im selben WLAN: Sender zeigt QR-Code mit Adresse + Einmal-Schlüssel,
///    Empfänger scannt und lädt die (mit diesem Schlüssel verschlüsselten) Daten.
class TransferService {
  TransferService(this.db);
  final AppDatabase db;

  static final _aes = AesGcm.with256bits();
  static final _kdf = Pbkdf2(macAlgorithm: Hmac.sha256(), iterations: 60000, bits: 256);

  Future<Map<String, dynamic>> _payload() async => {
    'app': 'mymedz',
    'version': appVersion,
    'exportedAt': DateTime.now().toIso8601String(),
    'db': await db.exportAll(),
  };

  static Uint8List _random(int n) {
    final r = Random.secure();
    return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
  }

  static Future<Map<String, dynamic>> _encrypt(List<int> plain, SecretKey key) async {
    final box = await _aes.encrypt(plain, secretKey: key, nonce: _aes.newNonce());
    return {'nonce': base64Encode(box.nonce), 'mac': base64Encode(box.mac.bytes), 'data': base64Encode(box.cipherText)};
  }

  static Future<List<int>> _decrypt(Map<String, dynamic> j, SecretKey key) async {
    final box = SecretBox(
      base64Decode(j['data'] as String),
      nonce: base64Decode(j['nonce'] as String),
      mac: Mac(base64Decode(j['mac'] as String)),
    );
    return _aes.decrypt(box, secretKey: key);
  }

  // ---------- Backup-Datei ----------
  Future<File> exportFile(String password) async {
    final salt = _random(16);
    final key = await _kdf.deriveKeyFromPassword(password: password, nonce: salt);
    final plain = gzip.encode(utf8.encode(jsonEncode(await _payload())));
    final enc = await _encrypt(plain, key);
    final out = {'format': 'mymedz-backup', 'v': 1, 'salt': base64Encode(salt), ...enc};
    final now = DateTime.now();
    final name =
        'MyMedz-Backup-${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}.mymedz';
    final file = File('${Directory.systemTemp.path}/$name');
    await file.writeAsString(jsonEncode(out));
    return file;
  }

  /// Entschlüsselt eine Backup-Datei. Wirft [FormatException] bei falschem Passwort/Format.
  static Future<Map<String, dynamic>> decryptFile(String content, String password) async {
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(content) as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('Keine gültige MyMedz-Datei.');
    }
    if (j['format'] != 'mymedz-backup') throw const FormatException('Keine gültige MyMedz-Datei.');
    final key = await _kdf.deriveKeyFromPassword(password: password, nonce: base64Decode(j['salt'] as String));
    try {
      final plain = await _decrypt(j, key);
      return jsonDecode(utf8.decode(gzip.decode(plain))) as Map<String, dynamic>;
    } on SecretBoxAuthenticationError {
      throw const FormatException('Falsches Passwort.');
    }
  }

  Future<void> import(Map<String, dynamic> payload, {required bool replace}) =>
      db.importAll(Map<String, dynamic>.from(payload['db'] as Map), replace: replace);

  // ---------- Direktübertragung (WLAN) ----------
  HttpServer? _server;

  /// Startet einen kleinen Server. Gibt den Inhalt für den QR-Code zurück.
  /// [onServed] wird aufgerufen, sobald das andere Gerät die Daten geladen hat.
  Future<String> startSending({required void Function() onServed}) async {
    await stopSending();
    final keyBytes = _random(32);
    final token = base64Url.encode(_random(12));
    final key = SecretKey(keyBytes);
    final enc = jsonEncode(await _encrypt(gzip.encode(utf8.encode(jsonEncode(await _payload()))), key));

    final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    _server = server;
    server.listen((req) async {
      if (req.uri.path == '/$token') {
        req.response
          ..headers.contentType = ContentType.json
          ..write(enc);
        await req.response.close();
        onServed();
      } else {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      }
    });

    final hosts = <String>[];
    for (final ni in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
      for (final a in ni.addresses) {
        if (!a.isLoopback) {
          // WLAN-Adressen zuerst
          if (ni.name.startsWith('wlan') || ni.name.startsWith('ap') || ni.name.startsWith('swlan')) {
            hosts.insert(0, a.address);
          } else {
            hosts.add(a.address);
          }
        }
      }
    }
    if (hosts.isEmpty) {
      await stopSending();
      throw const SocketException('Keine Netzwerkverbindung. Bitte mit WLAN verbinden.');
    }
    return jsonEncode({'mymedz': 1, 'h': hosts, 'p': server.port, 't': token, 'k': base64Encode(keyBytes)});
  }

  Future<void> stopSending() async {
    await _server?.close(force: true);
    _server = null;
  }

  /// Lädt die Daten anhand des gescannten QR-Inhalts.
  static Future<Map<String, dynamic>> receive(String qr) async {
    final Map<String, dynamic> j;
    try {
      j = jsonDecode(qr) as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('Das ist kein MyMedz-QR-Code.');
    }
    if (j['mymedz'] != 1) throw const FormatException('Das ist kein MyMedz-QR-Code.');
    final key = SecretKey(base64Decode(j['k'] as String));
    Object? lastError;
    for (final h in (j['h'] as List).cast<String>()) {
      try {
        final r = await http.get(Uri.parse('http://$h:${j['p']}/${j['t']}')).timeout(const Duration(seconds: 6));
        if (r.statusCode != 200) continue;
        final plain = await _decrypt(jsonDecode(r.body) as Map<String, dynamic>, key);
        return jsonDecode(utf8.decode(gzip.decode(plain))) as Map<String, dynamic>;
      } catch (e) {
        lastError = e;
      }
    }
    throw SocketException('Verbindung fehlgeschlagen. Sind beide Handys im selben WLAN? ($lastError)');
  }
}
