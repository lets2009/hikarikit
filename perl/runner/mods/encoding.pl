# 文字コード（encoding）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Encoding::';
return {
    name     => 'encoding',
    requires => ['HikariKit::Encoding'],
    funcs    => [
        ['encoding.convert.apply_replace_table', 'string string', 'string', $P . 'convert_apply_replace_table'],
        ['encoding.utf8.encode', 'string', 'bytes', $P . 'utf8_encode'],
        ['encoding.utf8.decode', 'bytes', 'string', $P . 'utf8_decode'],
        ['encoding.utf8.is_valid', 'bytes', 'bool', $P . 'utf8_is_valid'],
        ['encoding.utf16.encode', 'string enum bool', 'bytes', $P . 'utf16_encode'],
        ['encoding.utf16.decode', 'bytes enum', 'string', $P . 'utf16_decode'],
        ['encoding.bom.detect', 'bytes', 'string', $P . 'bom_detect'],
        ['encoding.bom.strip', 'bytes', 'bytes', $P . 'bom_strip'],
        ['encoding.cp932.encode', 'string enum string', 'bytes', $P . 'cp932_encode'],
        ['encoding.cp932.find_unconvertible', 'string string', 'long', $P . 'cp932_find_unconvertible'],
        ['encoding.cp932.decode', 'bytes enum', 'string', $P . 'cp932_decode'],
        ['encoding.ebcdic.encode', 'string enum enum', 'bytes', $P . 'ebcdic_encode'],
        ['encoding.ebcdic.decode', 'bytes enum enum', 'string', $P . 'ebcdic_decode'],
        ['encoding.ebcdic.find_unconvertible', 'string enum', 'long', $P . 'ebcdic_find_unconvertible'],
        ['encoding.ebcdic.is_valid', 'bytes enum', 'bool', $P . 'ebcdic_is_valid'],
        ['encoding.custom.check_table', 'string', 'long', $P . 'custom_check_table'],
        ['encoding.custom.encode', 'string string enum', 'bytes', $P . 'custom_encode'],
        ['encoding.custom.decode', 'bytes string enum', 'string', $P . 'custom_decode'],
    ],
};
