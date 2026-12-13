// 実行役（runner/runner.dart）が呼ぶ「数の書き方」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'numtext.dart';

Map<String, RunnerFn> numtextFunctions() => {
      'numtext.parse.amount': rf('string enum', 'long', (a) => NumtextParse.amount(as_(a[0]), ai(a[1]))),
      'numtext.parse.fixed': rf('string int enum', 'long', (a) => NumtextParse.fixed(as_(a[0]), ai(a[1]), ai(a[2]))),
      'numtext.kanji.parse': rf('string', 'long', (a) => NumtextKanji.parse(as_(a[0]))),
      'numtext.kanji.to_positional': rf('long', 'string', (a) => NumtextKanji.toPositional(ai(a[0]))),
      'numtext.format.fixed': rf('long int bool', 'string', (a) => NumtextFormat.fixed(ai(a[0]), ai(a[1]), ab(a[2]))),
      'numtext.format.negative': rf('long enum', 'string', (a) => NumtextFormat.negative(ai(a[0]), ai(a[1]))),
      'numtext.format.man_oku': rf('long enum', 'string', (a) => NumtextFormat.manOku(ai(a[0]), ai(a[1]))),
      'numtext.format.to_unit':
          rf('long enum int enum', 'long', (a) => NumtextFormat.toUnit(ai(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'numtext.format.from_unit':
          rf('long int enum enum', 'long', (a) => NumtextFormat.fromUnit(ai(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'numtext.fixed.rescale':
          rf('long int int enum', 'long', (a) => NumtextFixed.rescale(ai(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
    };
