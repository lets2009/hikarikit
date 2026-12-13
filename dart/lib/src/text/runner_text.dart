// 実行役（runner/runner.dart）が呼ぶ「文字」モジュールの関数の表。公開 API の一部ではない。
import 'cp932.dart';
import 'kana.dart';
import 'hikarikit_text_exception.dart';
import 'zengin.dart';

typedef _F = (String, String, Object? Function(List<Object?>));

_F _f(String types, String ret, Object? Function(List<Object?> a) fn) => (
      types,
      ret,
      (a) {
        try {
          return fn(a);
        } on HikariKitTextException catch (e) {
          throw ('!INVALID@${e.index}', e.message);
        }
      }
    );

Map<String, _F> textFunctions() => {
      'text.kana.to_hankaku': _f('string int', 'string', (a) => Kana.toHankaku(a[0] as String, a[1] as int)),
      'text.kana.to_zenkaku': _f('string int', 'string', (a) => Kana.toZenkaku(a[0] as String, a[1] as int)),
      'text.kana.hiragana_to_katakana': _f('string', 'string', (a) => Kana.hiraganaToKatakana(a[0] as String)),
      'text.kana.katakana_to_hiragana': _f('string', 'string', (a) => Kana.katakanaToHiragana(a[0] as String)),
      'text.zengin.to_zengin':
          _f('string bool', 'string', (a) => Zengin.toZengin(a[0] as String, ext: a[1] as bool)),
      'text.zengin.to_zengin_bytes':
          _f('string bool', 'bytes', (a) => Zengin.toZenginBytes(a[0] as String, ext: a[1] as bool)),
      'text.zengin.account_name':
          _f('string bool', 'string', (a) => Zengin.accountName(a[0] as String, ext: a[1] as bool)),
      'text.cp932.find_non_cp932': _f('string', 'int', (a) => Cp932.findNonCp932(a[0] as String)),
      'text.cp932.is_cp932': _f('string', 'bool', (a) => Cp932.isCp932(a[0] as String)),
      'text.cp932.to_cp932_safe': _f('string', 'string', (a) => Cp932.toCp932Safe(a[0] as String)),
    };
