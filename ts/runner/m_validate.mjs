// validate モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _validate()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function validate({ RuleCheck, TableCheck, ValueCheck }) {
  return {
    'validate.rule.check_rules': ['table', 'int', (a) => RuleCheck.checkRules(a)],
    'validate.rule.check_value': ['string string list:string', 'int', (a, b, c) => RuleCheck.checkValue(a, b, c)],
    'validate.rule.reasons': ['', 'table', () => RuleCheck.reasons()],
    'validate.table.check': ['table table string', 'table', (a, b, c) => TableCheck.check(a, b, c)],
    'validate.table.check_ref': ['table list:string table list:string string', 'table', (a, b, c, d, e) => TableCheck.checkRef(a, b, c, d, e)],
    'validate.table.check_rows': ['table table string', 'table', (a, b, c) => TableCheck.checkRows(a, b, c)],
    'validate.table.check_sum': ['table table string', 'table', (a, b, c) => TableCheck.checkSum(a, b, c)],
    'validate.table.find_duplicates': ['table list:string string', 'table', (a, b, c) => TableCheck.findDuplicates(a, b, c)],
    'validate.table.summary': ['table', 'table', (a) => TableCheck.summary(a)],
    'validate.value.compare_decimal': ['string string', 'int', (a, b) => ValueCheck.compareDecimal(a, b)],
    'validate.value.is_charset': ['string int', 'bool', (a, b) => ValueCheck.isCharset(a, b)],
    'validate.value.is_date': ['string enum', 'bool', (a, b) => ValueCheck.isDate(a, b)],
    'validate.value.is_decimal': ['string int int', 'bool', (a, b, c) => ValueCheck.isDecimal(a, b, c)],
    'validate.value.is_email': ['string enum', 'bool', (a, b) => ValueCheck.isEmail(a, b)],
    'validate.value.is_integer': ['string', 'bool', (a) => ValueCheck.isInteger(a)],
    'validate.value.is_postal': ['string enum', 'bool', (a, b) => ValueCheck.isPostal(a, b)],
    'validate.value.is_time': ['string enum', 'bool', (a, b) => ValueCheck.isTime(a, b)],
    'validate.value.is_year_month': ['string', 'bool', (a) => ValueCheck.isYearMonth(a)],
    'validate.value.matches_mask': ['string string', 'bool', (a, b) => ValueCheck.matchesMask(a, b)],
  };
}
