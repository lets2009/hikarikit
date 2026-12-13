// 実行役（runner/runner.dart）が呼ぶ「データ移行の変換」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'convert.dart';
import 'value.dart';

Map<String, RunnerFn> migrateFunctions() => {
      'migrate.convert.apply':
          rf('table table string', 'table', (a) => MigrateConvert.apply(at(a[0]), at(a[1]), as_(a[2]))),
      'migrate.convert.apply_column': rf('table int string list:string string', 'table',
          (a) => MigrateConvert.applyColumn(at(a[0]), ai(a[1]), as_(a[2]), aS(a[3]), as_(a[4]))),
      'migrate.convert.check_defs': rf('table int', 'int', (a) => MigrateConvert.checkDefs(at(a[0]), ai(a[1]))),
      'migrate.convert.errors':
          rf('table table string', 'table', (a) => MigrateConvert.errors(at(a[0]), at(a[1]), as_(a[2]))),
      'migrate.convert.find_overflow':
          rf('table table string', 'table', (a) => MigrateConvert.findOverflow(at(a[0]), at(a[1]), as_(a[2]))),
      'migrate.convert.kinds': rf('', 'list:string', (a) => MigrateConvert.kinds()),
      'migrate.convert.value':
          rf('string string list:string', 'string', (a) => MigrateConvert.value(as_(a[0]), as_(a[1]), aS(a[2]))),
      'migrate.value.fit_decimal': rf('string int int enum', 'string',
          (a) => MigrateValue.fitDecimal(as_(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'migrate.value.fit_int':
          rf('string int bool', 'string', (a) => MigrateValue.fitInt(as_(a[0]), ai(a[1]), ab(a[2]))),
      'migrate.value.fit_text': rf('string int enum enum', 'string',
          (a) => MigrateValue.fitText(as_(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'migrate.value.is_blank': rf('string', 'bool', (a) => MigrateValue.isBlankText(as_(a[0]))),
      'migrate.value.length': rf('string enum', 'int', (a) => MigrateValue.length(as_(a[0]), ai(a[1]))),
      'migrate.value.pad':
          rf('string int string enum', 'string', (a) => MigrateValue.pad(as_(a[0]), ai(a[1]), as_(a[2]), ai(a[3]))),
      'migrate.value.parse_bool': rf('string', 'bool', (a) => MigrateValue.parseBoolText(as_(a[0]))),
      'migrate.value.parse_number': rf('string enum', 'string', (a) => MigrateValue.parseNumber(as_(a[0]), ai(a[1]))),
      'migrate.value.set_scale':
          rf('string int enum', 'string', (a) => MigrateValue.setScale(as_(a[0]), ai(a[1]), ai(a[2]))),
      'migrate.value.split_part':
          rf('string string int', 'string', (a) => MigrateValue.splitPart(as_(a[0]), as_(a[1]), ai(a[2]))),
      'migrate.value.substr': rf('string int int', 'string', (a) => MigrateValue.substr(as_(a[0]), ai(a[1]), ai(a[2]))),
    };
