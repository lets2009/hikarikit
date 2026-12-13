// 実行役（runner/runner.dart）が呼ぶ「名寄せ」モジュールの関数の表。公開 API の一部ではない。
import 'nayose.dart';
import 'hikarikit_nayose_exception.dart';

typedef _F = (String, String, Object? Function(List<Object?>));

_F _f(String types, String ret, Object? Function(List<Object?> a) fn) => (
      types,
      ret,
      (a) {
        try {
          return fn(a);
        } on HikariKitNayoseException catch (e) {
          throw ('!INVALID', e.message);
        }
      }
    );

int _i(Object? o) => o as int;
String _s(Object? o) => o as String;

/// 名寄せモジュールの関数の表（id → 型・戻り値・呼び出し）
Map<String, _F> nayoseFunctions() => {
      'nayose.nayose.normalize_text': _f('string int', 'string', (a) => Nayose.normalizeText(_s(a[0]), _i(a[1]))),
      'nayose.nayose.normalize_company': _f(
          'string int enum', 'string', (a) => Nayose.normalizeCompany(_s(a[0]), _i(a[1]), _i(a[2]))),
      'nayose.nayose.company_parts': _f('string', 'table', (a) {
        final p = Nayose.companyParts(_s(a[0]));
        return <List<Object?>>[
          [p.type, p.position, p.body]
        ];
      }),
      'nayose.nayose.normalize_person': _f('string int', 'string', (a) => Nayose.normalizePerson(_s(a[0]), _i(a[1]))),
      'nayose.nayose.normalize_kana': _f('string int', 'string', (a) => Nayose.normalizeKana(_s(a[0]), _i(a[1]))),
      'nayose.nayose.normalize_address': _f('string int', 'string', (a) => Nayose.normalizeAddress(_s(a[0]), _i(a[1]))),
      'nayose.nayose.standard_kanji': _f('string', 'string', (a) => Nayose.standardKanji(_s(a[0]))),
    };
