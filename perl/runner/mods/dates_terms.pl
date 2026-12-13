# 締め・支払い・契約（dates_terms）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::DatesTerms::';
return {
    name     => 'dates_terms',
    requires => ['HikariKit::DatesTerms'],
    funcs    => [
        ['dates.terms.parse', 'string', 'string', $P . 'terms_parse'],
        ['dates.terms.format', 'string', 'string', $P . 'terms_format'],
        ['dates.terms.closing_date', 'date long', 'date', $P . 'terms_closing_date'],
        ['dates.terms.closing_period', 'date long', 'list:date', $P . 'terms_closing_period'],
        ['dates.terms.closing_dates', 'string string int', 'list:date', $P . 'terms_closing_dates'],
        ['dates.terms.fiscal_month', 'date int enum', 'string', $P . 'terms_fiscal_month'],
        ['dates.terms.fiscal_month_range', 'string int enum', 'list:date', $P . 'terms_fiscal_month_range'],
        ['dates.terms.payment_date', 'date string string enum', 'date', $P . 'terms_payment_date'],
        ['dates.terms.payment_dates', 'string string string string enum', 'list:date', $P . 'terms_payment_dates'],
        ['dates.terms.bill_due_date', 'date string string enum', 'date', $P . 'terms_bill_due_date'],
        ['dates.terms.contract_end', 'date string enum', 'date', $P . 'contract_end'],
        ['dates.terms.warranty_end', 'date string', 'date', $P . 'contract_warranty_end'],
        ['dates.terms.renewal_end', 'date string int enum', 'date', $P . 'contract_renewal_end'],
        ['dates.terms.current_term', 'date string date enum', 'list:date', $P . 'contract_current_term'],
        ['dates.terms.notice_deadline', 'date string enum string enum', 'date', $P . 'contract_notice_deadline'],
        ['dates.terms.prorate', 'long date date enum enum', 'long', $P . 'prorate'],
        ['dates.terms.prorate_business', 'long date date string enum', 'long', $P . 'prorate_business'],
        ['dates.terms.recur_next', 'string date date int string', 'list:date', $P . 'recur_next'],
    ],
};
