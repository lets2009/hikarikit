// 実行役（runner/runner.dart）が呼ぶ「文字コード」モジュールの関数の表。公開 API の一部ではない。
import 'dart:typed_data';

import '../bizcore/runner_support.dart';
import 'encoding_api.dart';

Uint8List _b(Object? o) => o as Uint8List;

Map<String, RunnerFn> encodingFunctions() => {
      'encoding.convert.apply_replace_table':
          rf('string string', 'string', (a) => EncodingConvert.applyReplaceTable(as_(a[0]), as_(a[1]))),
      'encoding.utf8.encode': rf('string', 'bytes', (a) => EncodingUtf8.encode(as_(a[0]))),
      'encoding.utf8.decode': rf('bytes', 'string', (a) => EncodingUtf8.decode(_b(a[0]))),
      'encoding.utf8.is_valid': rf('bytes', 'bool', (a) => EncodingUtf8.isValid(_b(a[0]))),
      'encoding.utf16.encode': rf('string enum bool', 'bytes', (a) => EncodingUtf16.encode(as_(a[0]), ai(a[1]), ab(a[2]))),
      'encoding.utf16.decode': rf('bytes enum', 'string', (a) => EncodingUtf16.decode(_b(a[0]), ai(a[1]))),
      'encoding.bom.detect': rf('bytes', 'string', (a) => EncodingBom.detect(_b(a[0]))),
      'encoding.bom.strip': rf('bytes', 'bytes', (a) => EncodingBom.strip(_b(a[0]))),
      'encoding.cp932.encode':
          rf('string enum string', 'bytes', (a) => EncodingCp932.encode(as_(a[0]), ai(a[1]), as_(a[2]))),
      'encoding.cp932.find_unconvertible':
          rf('string string', 'long', (a) => EncodingCp932.findUnconvertible(as_(a[0]), as_(a[1]))),
      'encoding.cp932.decode': rf('bytes enum', 'string', (a) => EncodingCp932.decode(_b(a[0]), ai(a[1]))),
      'encoding.ebcdic.encode':
          rf('string enum enum', 'bytes', (a) => EncodingEbcdic.encode(as_(a[0]), ai(a[1]), ai(a[2]))),
      'encoding.ebcdic.decode':
          rf('bytes enum enum', 'string', (a) => EncodingEbcdic.decode(_b(a[0]), ai(a[1]), ai(a[2]))),
      'encoding.ebcdic.find_unconvertible':
          rf('string enum', 'long', (a) => EncodingEbcdic.findUnconvertible(as_(a[0]), ai(a[1]))),
      'encoding.ebcdic.is_valid': rf('bytes enum', 'bool', (a) => EncodingEbcdic.isValid(_b(a[0]), ai(a[1]))),
      'encoding.custom.check_table': rf('string', 'long', (a) => EncodingCustom.checkTable(as_(a[0]))),
      'encoding.custom.encode':
          rf('string string enum', 'bytes', (a) => EncodingCustom.encode(as_(a[0]), as_(a[1]), ai(a[2]))),
      'encoding.custom.decode':
          rf('bytes string enum', 'string', (a) => EncodingCustom.decode(_b(a[0]), as_(a[1]), ai(a[2]))),
    };
