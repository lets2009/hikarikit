// 実行役（runner/runner.dart）が呼ぶ「締め・支払い・契約の期間」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import '../dates_calc/core.dart';
import 'contract.dart';
import 'prorate.dart';
import 'recur.dart';
import 'terms.dart';

Ymd _d(Object? o) => Ymd.parse(o as String);
List<String> _ds(List<Ymd> l) => [for (final x in l) x.toString()];

Map<String, RunnerFn> datesTermsFunctions() => {
      'dates.terms.parse': rf('string', 'string', (a) => Terms.parse(as_(a[0]))),
      'dates.terms.format': rf('string', 'string', (a) => Terms.format(as_(a[0]))),
      'dates.terms.closing_date': rf('date long', 'date', (a) => Terms.closingDate(_d(a[0]), ai(a[1])).toString()),
      'dates.terms.closing_period':
          rf('date long', 'list:date', (a) => _ds(Terms.closingPeriod(_d(a[0]), ai(a[1])))),
      'dates.terms.closing_dates': rf('string string int', 'list:date',
          (a) => _ds(Terms.closingDates(as_(a[0]), as_(a[1]), ai(a[2])))),
      'dates.terms.fiscal_month':
          rf('date int enum', 'string', (a) => Terms.fiscalMonth(_d(a[0]), ai(a[1]), ai(a[2]))),
      'dates.terms.fiscal_month_range': rf('string int enum', 'list:date',
          (a) => _ds(Terms.fiscalMonthRange(as_(a[0]), ai(a[1]), ai(a[2])))),
      'dates.terms.payment_date': rf('date string string enum', 'date',
          (a) => Terms.paymentDate(_d(a[0]), as_(a[1]), as_(a[2]), ai(a[3])).toString()),
      'dates.terms.payment_dates': rf('string string string string enum', 'list:date',
          (a) => _ds(Terms.paymentDates(as_(a[0]), as_(a[1]), as_(a[2]), as_(a[3]), ai(a[4])))),
      'dates.terms.bill_due_date': rf('date string string enum', 'date',
          (a) => Terms.billDueDate(_d(a[0]), as_(a[1]), as_(a[2]), ai(a[3])).toString()),
      'dates.terms.contract_end': rf('date string enum', 'date',
          (a) => Contract.contractEnd(_d(a[0]), as_(a[1]), ai(a[2])).toString()),
      'dates.terms.warranty_end':
          rf('date string', 'date', (a) => Contract.warrantyEnd(_d(a[0]), as_(a[1])).toString()),
      'dates.terms.renewal_end': rf('date string int enum', 'date',
          (a) => Contract.renewalEnd(_d(a[0]), as_(a[1]), ai(a[2]), ai(a[3])).toString()),
      'dates.terms.current_term': rf('date string date enum', 'list:date',
          (a) => _ds(Contract.currentTerm(_d(a[0]), as_(a[1]), _d(a[2]), ai(a[3])))),
      'dates.terms.notice_deadline': rf('date string enum string enum', 'date',
          (a) => Contract.noticeDeadline(_d(a[0]), as_(a[1]), ai(a[2]), as_(a[3]), ai(a[4])).toString()),
      'dates.terms.prorate': rf('long date date enum enum', 'long',
          (a) => Prorate.prorate(ai(a[0]), _d(a[1]), _d(a[2]), ai(a[3]), ai(a[4]))),
      'dates.terms.prorate_business': rf('long date date string enum', 'long',
          (a) => Prorate.prorateBusiness(ai(a[0]), _d(a[1]), _d(a[2]), as_(a[3]), ai(a[4]))),
      'dates.terms.recur_next': rf('string date date int string', 'list:date',
          (a) => _ds(Recur.recurNext(as_(a[0]), _d(a[1]), _d(a[2]), ai(a[3]), as_(a[4])))),
    };
