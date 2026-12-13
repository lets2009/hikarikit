// 締め・支払い・契約モジュールのテスト（全言語共通の正解表 dates_terms_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/dates_terms/runner_dates_terms.dart';
import 'package:hikarikit/src/dates_terms/terms.dart';
import 'package:hikarikit/src/dates_terms/contract.dart';
import 'package:hikarikit/src/dates_terms/terms_util.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = datesTermsFunctions();
    expect(fns.length, 18);
    final n = checkWire([
      'dates_terms_closing.tsv',
      'dates_terms_contract.tsv',
      'dates_terms_payment.tsv',
      'dates_terms_prorate.tsv',
      'dates_terms_recur.tsv',
      'dates_terms_terms.tsv',
    ], fns);
    expect(n > 1000, isTrue);
  });

  test('締めと支払いの書き方', () {
    expect(Terms.parse('20日締め翌月10日払い'), 'close=20;after=1;pay=10');
    expect(Terms.format('close=0;after=1;pay=0'), '月末締め翌月末払い');
  });

  test('契約の満了日', () {
    expect(Contract.contractEnd(Ymd(2026, 4, 1), '1年', 0).toString(), '2027-03-31');
  });
}
