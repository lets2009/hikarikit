# 10 進の形式（decimal_format）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::DecimalFormat::';
return {
    name     => 'decimal_format',
    requires => ['HikariKit::DecimalFormat'],
    funcs    => [
        ['decimal_format.packed.encode', 'long int bool enum enum', 'bytes', $P . 'packed_encode'],
        ['decimal_format.packed.decode', 'bytes enum bool', 'long', $P . 'packed_decode'],
        ['decimal_format.packed.is_valid', 'bytes enum bool', 'bool', $P . 'packed_is_valid'],
        ['decimal_format.zoned.encode', 'long int bool enum enum enum', 'bytes', $P . 'zoned_encode'],
        ['decimal_format.zoned.decode', 'bytes enum bool', 'long', $P . 'zoned_decode'],
        ['decimal_format.zoned.is_valid', 'bytes enum bool', 'bool', $P . 'zoned_is_valid'],
        ['decimal_format.binary.size', 'int enum', 'int', $P . 'binary_size'],
        ['decimal_format.binary.encode', 'long int bool enum enum enum', 'bytes', $P . 'binary_encode'],
        ['decimal_format.binary.decode', 'bytes int bool enum enum bool', 'long', $P . 'binary_decode'],
    ],
};
