# 時刻（time）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Time::';
return {
    name     => 'time',
    requires => ['HikariKit::Time'],
    funcs    => [
        ['time.clock.parse', 'string', 'string', $P . 'clock_parse'],
        ['time.clock.format', 'string enum', 'string', $P . 'clock_format'],
        ['time.clock.to_minutes', 'string', 'int', $P . 'clock_to_minutes'],
        ['time.clock.from_minutes', 'long', 'string', $P . 'clock_from_minutes'],
        ['time.clock.diff_minutes', 'string string bool', 'int', $P . 'clock_diff_minutes'],
        ['time.clock.add_minutes', 'string long', 'string', $P . 'clock_add_minutes'],
        ['time.clock.overlap_minutes', 'string string string string', 'int', $P . 'clock_overlap_minutes'],
        ['time.duration.parse', 'string', 'int', $P . 'duration_parse'],
        ['time.duration.format', 'long enum', 'string', $P . 'duration_format'],
        ['time.duration.to_decimal', 'long int enum', 'string', $P . 'duration_to_decimal'],
        ['time.duration.from_decimal', 'string enum', 'int', $P . 'duration_from_decimal'],
        ['time.duration.hms_to_seconds', 'string', 'int', $P . 'duration_hms_to_seconds'],
        ['time.duration.seconds_to_hms', 'long', 'string', $P . 'duration_seconds_to_hms'],
        ['time.duration.round_minutes', 'long int enum', 'long', $P . 'duration_round_minutes'],
        ['time.datetime.add_minutes', 'string long', 'string', $P . 'datetime_add_minutes'],
        ['time.datetime.diff_minutes', 'string string', 'long', $P . 'datetime_diff_minutes'],
    ],
};
