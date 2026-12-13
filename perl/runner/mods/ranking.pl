# ranking の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
return {
    name     => 'ranking',
    requires => ['HikariKit::Ranking'],
    funcs    => [
        ['ranking.rank.rank', 'list:string enum enum', 'list:string', 'HikariKit::Ranking::rank'],
        ['ranking.rank.rank_table', 'table enum enum', 'table', 'HikariKit::Ranking::rank_table'],
        ['ranking.rank.top_n', 'table int enum bool', 'table', 'HikariKit::Ranking::top_n'],
        ['ranking.rank.percent_rank', 'list:string string int enum', 'string', 'HikariKit::Ranking::percent_rank'],
        ['ranking.rank.deviation_score', 'list:string int enum', 'list:string', 'HikariKit::Ranking::deviation_score'],
        ['ranking.abc.classify', 'table string', 'table', 'HikariKit::Ranking::classify'],
        ['ranking.abc.summary', 'table int enum', 'table', 'HikariKit::Ranking::summary'],
        ['ranking.abc.pareto_count', 'list:string string', 'int', 'HikariKit::Ranking::pareto_count'],
    ],
};
