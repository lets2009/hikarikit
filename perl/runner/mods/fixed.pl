# 固定長（fixed）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Fixed::';
return {
    name     => 'fixed',
    requires => ['HikariKit::Fixed'],
    funcs    => [
        ['fixed.width.byte_length', 'string enum', 'long', $P . 'width_byte_length'],
        ['fixed.width.fits', 'string long enum', 'bool', $P . 'width_fits'],
        ['fixed.width.truncate', 'string long enum', 'string', $P . 'width_truncate'],
        ['fixed.pad.ljust', 'string long string enum enum', 'string', $P . 'pad_ljust'],
        ['fixed.pad.rjust', 'string long string enum enum', 'string', $P . 'pad_rjust'],
        ['fixed.pad.zero_pad', 'long long enum', 'string', $P . 'pad_zero_pad'],
        ['fixed.record.record_length', 'string', 'long', $P . 'record_record_length'],
        ['fixed.record.split', 'string string', 'table', $P . 'record_split'],
        ['fixed.record.split_hex', 'bytes string', 'table', $P . 'record_split_hex'],
        ['fixed.record.join_hex', 'string table', 'bytes', $P . 'record_join_hex'],
        ['fixed.record.join', 'string table', 'string', $P . 'record_join'],
    ],
};
