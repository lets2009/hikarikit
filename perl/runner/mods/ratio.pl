# ratio の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
return {
    name     => 'ratio',
    requires => ['HikariKit::Ratio'],
    funcs    => [
        ['ratio.rate.percent', 'string string enum int enum', 'string', 'HikariKit::Ratio::percent'],
        ['ratio.rate.share', 'list:string int enum', 'list:string', 'HikariKit::Ratio::share'],
        ['ratio.rate.share_fit', 'list:string int', 'list:string', 'HikariKit::Ratio::share_fit'],
        ['ratio.rate.growth', 'string string int enum', 'string', 'HikariKit::Ratio::growth'],
        ['ratio.rate.achievement', 'string string string int enum', 'string', 'HikariKit::Ratio::achievement'],
        ['ratio.rate.contribution', 'list:string list:string enum int enum', 'list:string', 'HikariKit::Ratio::contribution'],
        ['ratio.rate.series_change', 'table int int enum', 'table', 'HikariKit::Ratio::series_change'],
        ['ratio.series.moving_average', 'list:string int int int enum', 'list:string', 'HikariKit::Ratio::moving_average'],
        ['ratio.series.cumulative', 'list:string', 'list:string', 'HikariKit::Ratio::cumulative'],
        ['ratio.series.cumulative_share', 'list:string int enum', 'list:string', 'HikariKit::Ratio::cumulative_share'],
        ['ratio.series.index', 'list:string int int enum', 'list:string', 'HikariKit::Ratio::index_'],
    ],
};
