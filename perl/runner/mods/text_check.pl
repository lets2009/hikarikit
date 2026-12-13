# 文字の検査（text_check）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::TextCheck::';
return {
    name     => 'text_check',
    requires => ['HikariKit::TextCheck'],
    funcs    => [
        ['text_check.kind.is_zenkaku_kana', 'string int', 'bool', $P . 'kind_is_zenkaku_kana'],
        ['text_check.kind.is_hankaku_kana', 'string int', 'bool', $P . 'kind_is_hankaku_kana'],
        ['text_check.kind.is_hiragana', 'string int', 'bool', $P . 'kind_is_hiragana'],
        ['text_check.kind.is_alnum', 'string enum', 'bool', $P . 'kind_is_alnum'],
        ['text_check.kind.is_digits', 'string enum', 'bool', $P . 'kind_is_digits'],
        ['text_check.kind.find_platform_dependent', 'string', 'long', $P . 'kind_find_platform_dependent'],
        ['text_check.kind.jis_level', 'string', 'int', $P . 'kind_jis_level'],
        ['text_check.kind.is_jis_x0208', 'string int bool', 'bool', $P . 'kind_is_jis_x0208'],
        ['text_check.kind.find_nonbmp', 'string', 'long', $P . 'kind_find_nonbmp'],
        ['text_check.kind.count_nonbmp', 'string', 'long', $P . 'kind_count_nonbmp'],
        ['text_check.kind.find_control', 'string int', 'long', $P . 'kind_find_control'],
        ['text_check.kind.is_postal_code', 'string enum', 'bool', $P . 'kind_is_postal_code'],
        ['text_check.kind.format_postal_code', 'string bool', 'string', $P . 'kind_format_postal_code'],
        ['text_check.kind.is_email', 'string bool', 'bool', $P . 'kind_is_email'],
        ['text_check.kind.is_kana_name', 'string enum enum', 'bool', $P . 'kind_is_kana_name'],
        ['text_check.clean.trim', 'string enum enum', 'string', $P . 'clean_trim'],
        ['text_check.clean.squeeze_spaces', 'string enum enum', 'string', $P . 'clean_squeeze_spaces'],
        ['text_check.clean.normalize_newline', 'string enum', 'string', $P . 'clean_normalize_newline'],
        ['text_check.clean.has_bom', 'string', 'bool', $P . 'clean_has_bom'],
        ['text_check.clean.strip_bom', 'string', 'string', $P . 'clean_strip_bom'],
        ['text_check.clean.add_bom', 'string', 'string', $P . 'clean_add_bom'],
        ['text_check.clean.remove_control', 'string int', 'string', $P . 'clean_remove_control'],
    ],
};
