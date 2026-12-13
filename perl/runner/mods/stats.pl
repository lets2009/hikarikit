# stats の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
return {
    name     => 'stats',
    requires => ['HikariKit::Stats'],
    funcs    => [
        ['stats.basic.count', 'list:string', 'int', 'HikariKit::Stats::count'],
        ['stats.basic.sum', 'list:string', 'string', 'HikariKit::Stats::sum'],
        ['stats.basic.min', 'list:string', 'string', 'HikariKit::Stats::min'],
        ['stats.basic.max', 'list:string', 'string', 'HikariKit::Stats::max'],
        ['stats.basic.range', 'list:string', 'string', 'HikariKit::Stats::range'],
        ['stats.basic.mean', 'list:string int enum', 'string', 'HikariKit::Stats::mean'],
        ['stats.basic.median', 'list:string int enum', 'string', 'HikariKit::Stats::median'],
        ['stats.basic.mode', 'list:string enum', 'string', 'HikariKit::Stats::mode'],
        ['stats.basic.modes', 'list:string', 'list:string', 'HikariKit::Stats::modes'],
        ['stats.basic.quantile', 'list:string string enum int enum', 'string', 'HikariKit::Stats::quantile'],
        ['stats.basic.iqr', 'list:string enum int enum', 'string', 'HikariKit::Stats::iqr'],
        ['stats.basic.variance', 'list:string enum int enum', 'string', 'HikariKit::Stats::variance'],
        ['stats.basic.stddev', 'list:string enum int enum', 'string', 'HikariKit::Stats::stddev'],
        ['stats.basic.covariance', 'list:string list:string enum int enum', 'string', 'HikariKit::Stats::covariance'],
        ['stats.basic.weighted_mean', 'list:string list:string int enum', 'string', 'HikariKit::Stats::weighted_mean'],
        ['stats.basic.sqrt', 'string int enum', 'string', 'HikariKit::Stats::sqrt'],
        ['stats.basic.round', 'string int enum', 'string', 'HikariKit::Stats::round'],
    ],
};
