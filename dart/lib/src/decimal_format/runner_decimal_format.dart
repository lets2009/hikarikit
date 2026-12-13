// 実行役（runner/runner.dart）が呼ぶ「10 進の形式」モジュールの関数の表。公開 API の一部ではない。
import 'dart:typed_data';

import '../bizcore/runner_support.dart';
import 'decimal_format.dart';

Uint8List _b(Object? o) => o as Uint8List;

Map<String, RunnerFn> decimalFormatFunctions() => {
      'decimal_format.packed.encode': rf('long int bool enum enum', 'bytes',
          (a) => DecimalFormatPacked.encode(ai(a[0]), ai(a[1]), ab(a[2]), ai(a[3]), ai(a[4]))),
      'decimal_format.packed.decode':
          rf('bytes enum bool', 'long', (a) => DecimalFormatPacked.decode(_b(a[0]), ai(a[1]), ab(a[2]))),
      'decimal_format.packed.is_valid':
          rf('bytes enum bool', 'bool', (a) => DecimalFormatPacked.isValid(_b(a[0]), ai(a[1]), ab(a[2]))),
      'decimal_format.zoned.encode': rf('long int bool enum enum enum', 'bytes',
          (a) => DecimalFormatZoned.encode(ai(a[0]), ai(a[1]), ab(a[2]), ai(a[3]), ai(a[4]), ai(a[5]))),
      'decimal_format.zoned.decode':
          rf('bytes enum bool', 'long', (a) => DecimalFormatZoned.decode(_b(a[0]), ai(a[1]), ab(a[2]))),
      'decimal_format.zoned.is_valid':
          rf('bytes enum bool', 'bool', (a) => DecimalFormatZoned.isValid(_b(a[0]), ai(a[1]), ab(a[2]))),
      'decimal_format.binary.size': rf('int enum', 'int', (a) => DecimalFormatBinary.size(ai(a[0]), ai(a[1]))),
      'decimal_format.binary.encode': rf('long int bool enum enum enum', 'bytes',
          (a) => DecimalFormatBinary.encode(ai(a[0]), ai(a[1]), ab(a[2]), ai(a[3]), ai(a[4]), ai(a[5]))),
      'decimal_format.binary.decode': rf('bytes int bool enum enum bool', 'long',
          (a) => DecimalFormatBinary.decode(_b(a[0]), ai(a[1]), ab(a[2]), ai(a[3]), ai(a[4]), ab(a[5]))),
    };
