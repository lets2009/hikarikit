# report の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
return {
    name     => 'report',
    requires => ['HikariKit::Report'],
    funcs    => [
        ['report.break.insert_totals', 'table string', 'table', 'HikariKit::Report::insert_totals'],
        ['report.break.break_levels', 'table string', 'list:int', 'HikariKit::Report::break_levels'],
        ['report.break.running_total', 'table string', 'list:string', 'HikariKit::Report::running_total'],
        ['report.page.breaks', 'list:string int string', 'list:int', 'HikariKit::Report::breaks'],
        ['report.page.numbers', 'list:string int string', 'list:int', 'HikariKit::Report::numbers'],
        ['report.page.carry', 'list:string list:int', 'table', 'HikariKit::Report::carry'],
        ['report.format.blank_repeats', 'table string', 'table', 'HikariKit::Report::blank_repeats'],
        ['report.format.display_width', 'string', 'int', 'HikariKit::Report::display_width'],
        ['report.format.fit', 'string int enum enum', 'string', 'HikariKit::Report::fit'],
        ['report.format.amount', 'string int enum bool bool', 'string', 'HikariKit::Report::amount'],
    ],
};
