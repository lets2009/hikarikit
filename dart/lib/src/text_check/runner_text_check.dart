// 実行役（runner/runner.dart）が呼ぶ「文字の検査」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'text_check.dart';

Map<String, RunnerFn> textCheckFunctions() => {
      'text_check.kind.is_zenkaku_kana':
          rf('string int', 'bool', (a) => TextCheckKind.isZenkakuKana(as_(a[0]), ai(a[1]))),
      'text_check.kind.is_hankaku_kana':
          rf('string int', 'bool', (a) => TextCheckKind.isHankakuKana(as_(a[0]), ai(a[1]))),
      'text_check.kind.is_hiragana': rf('string int', 'bool', (a) => TextCheckKind.isHiragana(as_(a[0]), ai(a[1]))),
      'text_check.kind.is_alnum': rf('string enum', 'bool', (a) => TextCheckKind.isAlnum(as_(a[0]), ai(a[1]))),
      'text_check.kind.is_digits': rf('string enum', 'bool', (a) => TextCheckKind.isDigits(as_(a[0]), ai(a[1]))),
      'text_check.kind.find_platform_dependent':
          rf('string', 'long', (a) => TextCheckKind.findPlatformDependent(as_(a[0]))),
      'text_check.kind.jis_level': rf('string', 'int', (a) => TextCheckKind.jisLevel(as_(a[0]))),
      'text_check.kind.is_jis_x0208':
          rf('string int bool', 'bool', (a) => TextCheckKind.isJisX0208(as_(a[0]), ai(a[1]), ab(a[2]))),
      'text_check.kind.find_nonbmp': rf('string', 'long', (a) => TextCheckKind.findNonbmp(as_(a[0]))),
      'text_check.kind.count_nonbmp': rf('string', 'long', (a) => TextCheckKind.countNonbmp(as_(a[0]))),
      'text_check.kind.find_control': rf('string int', 'long', (a) => TextCheckKind.findControl(as_(a[0]), ai(a[1]))),
      'text_check.kind.is_postal_code':
          rf('string enum', 'bool', (a) => TextCheckKind.isPostalCode(as_(a[0]), ai(a[1]))),
      'text_check.kind.format_postal_code':
          rf('string bool', 'string', (a) => TextCheckKind.formatPostalCode(as_(a[0]), ab(a[1]))),
      'text_check.kind.is_email': rf('string bool', 'bool', (a) => TextCheckKind.isEmail(as_(a[0]), ab(a[1]))),
      'text_check.kind.is_kana_name':
          rf('string enum enum', 'bool', (a) => TextCheckKind.isKanaName(as_(a[0]), ai(a[1]), ai(a[2]))),
      'text_check.clean.trim': rf('string enum enum', 'string', (a) => TextCheckClean.trim(as_(a[0]), ai(a[1]), ai(a[2]))),
      'text_check.clean.squeeze_spaces':
          rf('string enum enum', 'string', (a) => TextCheckClean.squeezeSpaces(as_(a[0]), ai(a[1]), ai(a[2]))),
      'text_check.clean.normalize_newline':
          rf('string enum', 'string', (a) => TextCheckClean.normalizeNewline(as_(a[0]), ai(a[1]))),
      'text_check.clean.has_bom': rf('string', 'bool', (a) => TextCheckClean.hasBom(as_(a[0]))),
      'text_check.clean.strip_bom': rf('string', 'string', (a) => TextCheckClean.stripBom(as_(a[0]))),
      'text_check.clean.add_bom': rf('string', 'string', (a) => TextCheckClean.addBom(as_(a[0]))),
      'text_check.clean.remove_control': rf('string int', 'string', (a) => TextCheckClean.removeControl(as_(a[0]), ai(a[1]))),
    };
