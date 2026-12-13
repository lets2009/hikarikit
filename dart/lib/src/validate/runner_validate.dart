// 実行役（runner/runner.dart）が呼ぶ「入力の検査」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'rules.dart';
import 'table_check.dart';
import 'value_check.dart';

Map<String, RunnerFn> validateFunctions() => {
      'validate.rule.check_rules': rf('table', 'int', (a) => RuleCheck.checkRules(at(a[0]))),
      'validate.rule.check_value':
          rf('string string list:string', 'int', (a) => RuleCheck.checkValue(as_(a[0]), as_(a[1]), aS(a[2]))),
      'validate.rule.reasons': rf('', 'table', (a) => RuleCheck.reasonList()),
      'validate.table.check': rf('table table string', 'table', (a) => TableCheck.check(at(a[0]), at(a[1]), as_(a[2]))),
      'validate.table.check_ref': rf('table list:string table list:string string', 'table',
          (a) => TableCheck.checkRef(at(a[0]), aS(a[1]), at(a[2]), aS(a[3]), as_(a[4]))),
      'validate.table.check_rows':
          rf('table table string', 'table', (a) => TableCheck.checkRows(at(a[0]), at(a[1]), as_(a[2]))),
      'validate.table.check_sum':
          rf('table table string', 'table', (a) => TableCheck.checkSum(at(a[0]), at(a[1]), as_(a[2]))),
      'validate.table.find_duplicates':
          rf('table list:string string', 'table', (a) => TableCheck.findDuplicates(at(a[0]), aS(a[1]), as_(a[2]))),
      'validate.table.summary': rf('table', 'table', (a) => TableCheck.summary(at(a[0]))),
      'validate.value.compare_decimal': rf('string string', 'int', (a) => ValueCheck.compareDecimal(as_(a[0]), as_(a[1]))),
      'validate.value.is_charset': rf('string int', 'bool', (a) => ValueCheck.isCharset(as_(a[0]), ai(a[1]))),
      'validate.value.is_date': rf('string enum', 'bool', (a) => ValueCheck.isDate(as_(a[0]), ai(a[1]))),
      'validate.value.is_decimal':
          rf('string int int', 'bool', (a) => ValueCheck.isDecimal(as_(a[0]), ai(a[1]), ai(a[2]))),
      'validate.value.is_email': rf('string enum', 'bool', (a) => ValueCheck.isEmail(as_(a[0]), ai(a[1]))),
      'validate.value.is_integer': rf('string', 'bool', (a) => ValueCheck.isInteger(as_(a[0]))),
      'validate.value.is_postal': rf('string enum', 'bool', (a) => ValueCheck.isPostal(as_(a[0]), ai(a[1]))),
      'validate.value.is_time': rf('string enum', 'bool', (a) => ValueCheck.isTime(as_(a[0]), ai(a[1]))),
      'validate.value.is_year_month': rf('string', 'bool', (a) => ValueCheck.isYearMonth(as_(a[0]))),
      'validate.value.matches_mask': rf('string string', 'bool', (a) => ValueCheck.matchesMask(as_(a[0]), as_(a[1]))),
    };
