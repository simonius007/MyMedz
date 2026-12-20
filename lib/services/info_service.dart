import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Abruf öffentlicher Arzneimittel-Informationen (nur auf Knopfdruck).
///
/// - Wikipedia (deutsch): allgemeine Beschreibung des Wirkstoffs
/// - openFDA Drug Label API: US-Beipackzettel-Text (englisch), frei und ohne Schlüssel
/// - Links zu EMA, PharmNet.Bund (BfArM) und Gelbe Liste für deutsche Fach-/Gebrauchsinfos
class InfoService {
  static const _headers = {'User-Agent': 'MyMedz/0.3.0 (Android; medication tracker)'};
  static const _timeout = Duration(seconds: 15);

  /// Entfernt Stärkeangaben wie „400 mg“ aus einem Namen.
  static String searchTerm(String name, String? ingredient) {
    final base = (ingredient?.trim().isNotEmpty ?? false) ? ingredient!.trim() : name.trim();
    return base.replaceAll(RegExp(r'\d+([.,]\d+)?\s*(mg|g|µg|ug|ml|ie|i\.e\.|%)?', caseSensitive: false), '').trim();
  }

  static Future<Map<String, dynamic>?> wikipedia(String term) async {
    final search = Uri.https('de.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'list': 'search',
      'srsearch': term,
      'format': 'json',
      'srlimit': '1',
    });
    final r = await http.get(search, headers: _headers).timeout(_timeout);
    if (r.statusCode != 200) return null;
    final hits = (jsonDecode(r.body)['query']?['search'] as List?) ?? const [];
    if (hits.isEmpty) return null;
    final title = hits.first['title'] as String;
    final s = await http
        .get(
          Uri.https('de.wikipedia.org', '/api/rest_v1/page/summary/${Uri.encodeComponent(title.replaceAll(' ', '_'))}'),
          headers: _headers,
        )
        .timeout(_timeout);
    if (s.statusCode != 200) return null;
    final j = jsonDecode(s.body) as Map<String, dynamic>;
    return {
      'title': j['title'],
      'description': j['description'],
      'extract': j['extract'],
      'url': j['content_urls']?['mobile']?['page'] ?? 'https://de.wikipedia.org/wiki/${Uri.encodeComponent(title)}',
    };
  }

  static const fdaSections = {
    'purpose': 'Zweck',
    'indications_and_usage': 'Anwendungsgebiete',
    'dosage_and_administration': 'Dosierung',
    'contraindications': 'Gegenanzeigen',
    'do_not_use': 'Nicht anwenden',
    'warnings': 'Warnhinweise',
    'drug_interactions': 'Wechselwirkungen',
    'adverse_reactions': 'Nebenwirkungen',
    'stop_use': 'Anwendung beenden, wenn',
    'pregnancy_or_breast_feeding': 'Schwangerschaft/Stillzeit',
    'overdosage': 'Überdosierung',
  };

  /// Sucht einen US-Beipackzettel über openFDA (Wirkstoffname auf Englisch funktioniert am besten).
  static Future<Map<String, dynamic>?> openFda(String term) async {
    final key = term.toLowerCase().trim();
    final candidates = {_toEnglish(key), key};
    for (final t in candidates) {
      for (final field in ['openfda.generic_name', 'openfda.brand_name', 'openfda.substance_name']) {
        final uri = Uri.parse(
          'https://api.fda.gov/drug/label.json?search=$field:"${Uri.encodeQueryComponent(t)}"&limit=1',
        );
        final r = await http.get(uri, headers: _headers).timeout(_timeout);
        if (r.statusCode != 200) continue;
        final results = (jsonDecode(r.body)['results'] as List?) ?? const [];
        if (results.isEmpty) continue;
        final res = results.first as Map<String, dynamic>;
        final sections = <String, String>{};
        for (final e in fdaSections.entries) {
          final v = res[e.key];
          if (v is List && v.isNotEmpty) sections[e.value] = _clean(v.join('\n'));
        }
        final of = res['openfda'] as Map<String, dynamic>? ?? const {};
        return {
          'name': ((of['brand_name'] as List?)?.firstOrNull ?? (of['generic_name'] as List?)?.firstOrNull ?? term)
              .toString(),
          'sections': sections,
        };
      }
    }
    return null;
  }

  static String _clean(String s) {
    var out = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (out.length > 2500) out = '${out.substring(0, 2500)} …';
    return out;
  }

  /// Häufige deutsche → englische Wirkstoffnamen für openFDA.
  static String _toEnglish(String de) {
    const map = {
      'metamizol': 'metamizole',
      'paracetamol': 'acetaminophen',
      'acetylsalicylsäure': 'aspirin',
      'ass': 'aspirin',
      'levothyroxin': 'levothyroxine',
      'amoxicillin': 'amoxicillin',
      'pantoprazol': 'pantoprazole',
      'omeprazol': 'omeprazole',
      'metoprolol': 'metoprolol',
      'ramipril': 'ramipril',
      'simvastatin': 'simvastatin',
      'atorvastatin': 'atorvastatin',
      'amlodipin': 'amlodipine',
      'candesartan': 'candesartan',
      'bisoprolol': 'bisoprolol',
      'cetirizin': 'cetirizine',
      'loratadin': 'loratadine',
      'diclofenac': 'diclofenac',
      'prednisolon': 'prednisolone',
      'cortison': 'cortisone',
      'colecalciferol': 'cholecalciferol',
      'vitamin d': 'cholecalciferol',
      'folsäure': 'folic acid',
      'eisen': 'ferrous sulfate',
      'magnesium': 'magnesium',
      'salbutamol': 'albuterol',
      'sertralin': 'sertraline',
      'citalopram': 'citalopram',
      'escitalopram': 'escitalopram',
      'venlafaxin': 'venlafaxine',
      'insulin': 'insulin',
      'methylphenidat': 'methylphenidate',
      'clarithromycin': 'clarithromycin',
      'cefuroxim': 'cefuroxime',
      'doxycyclin': 'doxycycline',
      'ciprofloxacin': 'ciprofloxacin',
      'methotrexat': 'methotrexate',
      'apixaban': 'apixaban',
      'rivaroxaban': 'rivaroxaban',
      'tilidin': 'tilidine',
    };
    final key = de.toLowerCase().trim();
    if (map.containsKey(key)) return map[key]!;
    // Viele deutsche Wirkstoffnamen enden auf -in/-ol statt -ine/-ole.
    if (RegExp(r'(in|ol|id)$').hasMatch(key)) return '${key}e';
    return key;
  }

  static Uri emaSearch(String term) =>
      Uri.parse('https://www.ema.europa.eu/en/search?search_api_fulltext=${Uri.encodeQueryComponent(term)}');
  static Uri gelbeListe(String term) =>
      Uri.parse('https://www.gelbe-liste.de/suche?term=${Uri.encodeQueryComponent(term)}');
  static Uri pharmnet() => Uri.parse('https://www.pharmnet-bund.de/');
  static Uri webLeaflet(String term) => Uri.parse(
    'https://duckduckgo.com/?q=${Uri.encodeQueryComponent('$term Gebrauchsinformation Beipackzettel pdf')}',
  );

  /// Lädt eine PDF-Datei von einer URL (z. B. Beipackzettel vom Hersteller).
  static Future<Uint8List> downloadPdf(String url) async {
    final r = await http.get(Uri.parse(url.trim()), headers: _headers).timeout(const Duration(seconds: 30));
    if (r.statusCode != 200) throw Exception('Server antwortet mit ${r.statusCode}');
    final b = r.bodyBytes;
    if (b.length < 5 || String.fromCharCodes(b.sublist(0, 4)) != '%PDF') {
      throw Exception('Unter dieser Adresse liegt keine PDF-Datei.');
    }
    return b;
  }
}
