// 実行役（runner/runner.dart）が呼ぶ「固定長」モジュールの関数の表。公開 API の一部ではない。
import 'dart:typed_data';

import '../bizcore/runner_support.dart';
import 'fixed.dart';

Map<String, RunnerFn> fixedFunctions() => {
      'fixed.width.byte_length': rf('string enum', 'long', (a) => FixedWidth.byteLength(as_(a[0]), ai(a[1]))),
      'fixed.width.fits': rf('string long enum', 'bool', (a) => FixedWidth.fits(as_(a[0]), ai(a[1]), ai(a[2]))),
      'fixed.width.truncate': rf('string long enum', 'string', (a) => FixedWidth.truncate(as_(a[0]), ai(a[1]), ai(a[2]))),
      'fixed.pad.ljust': rf('string long string enum enum', 'string',
          (a) => FixedPad.ljust(as_(a[0]), ai(a[1]), as_(a[2]), ai(a[3]), ai(a[4]))),
      'fixed.pad.rjust': rf('string long string enum enum', 'string',
          (a) => FixedPad.rjust(as_(a[0]), ai(a[1]), as_(a[2]), ai(a[3]), ai(a[4]))),
      'fixed.pad.zero_pad': rf('long long enum', 'string', (a) => FixedPad.zeroPad(ai(a[0]), ai(a[1]), ai(a[2]))),
      'fixed.record.record_length': rf('string', 'long', (a) => FixedRecord.recordLength(as_(a[0]))),
      'fixed.record.split': rf('string string', 'table', (a) => FixedRecord.split(as_(a[0]), as_(a[1]))),
      'fixed.record.split_hex': rf('bytes string', 'table', (a) => FixedRecord.splitHex(a[0] as Uint8List, as_(a[1]))),
      'fixed.record.join_hex': rf('string table', 'bytes', (a) => FixedRecord.joinHex(as_(a[0]), at(a[1]))),
      'fixed.record.join': rf('string table', 'string', (a) => FixedRecord.join(as_(a[0]), at(a[1]))),
    };
