# aggregate の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
return {
    name     => 'aggregate',
    requires => ['HikariKit::Aggregate'],
    funcs    => [
        ['aggregate.period.period_of', 'string enum string', 'string', 'HikariKit::Aggregate::period_of'],
        ['aggregate.period.list_periods', 'string string enum string', 'list:string', 'HikariKit::Aggregate::list_periods'],
        ['aggregate.period.by_period', 'table enum string', 'table', 'HikariKit::Aggregate::by_period'],
        ['aggregate.age.age_band', 'int int int', 'string', 'HikariKit::Aggregate::age_band'],
        ['aggregate.age.by_age_band', 'list:string string int int', 'table', 'HikariKit::Aggregate::by_age_band'],
        ['aggregate.histogram.bins', 'list:string string', 'table', 'HikariKit::Aggregate::bins'],
        ['aggregate.histogram.class_of', 'string string string int', 'list:string', 'HikariKit::Aggregate::class_of'],
        ['aggregate.cross.crosstab', 'table string', 'table', 'HikariKit::Aggregate::crosstab'],
        ['aggregate.group.group_by', 'table string', 'table', 'HikariKit::Aggregate::group_by'],
    ],
};
