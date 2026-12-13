//go:build hikarikitrunner

package main

import (
	tc "mileage-techno.com/hikarikit/text_check"
)

// 文字の検査モジュール（text_check）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("text_check.kind.is_zenkaku_kana", "string int", "bool", func(a args) (any, error) { return tc.KindIsZenkakuKana(a.s(0), a.i(1)) })
	addX("text_check.kind.is_hankaku_kana", "string int", "bool", func(a args) (any, error) { return tc.KindIsHankakuKana(a.s(0), a.i(1)) })
	addX("text_check.kind.is_hiragana", "string int", "bool", func(a args) (any, error) { return tc.KindIsHiragana(a.s(0), a.i(1)) })
	addX("text_check.kind.is_alnum", "string enum", "bool", func(a args) (any, error) { return tc.KindIsAlnum(a.s(0), a.i(1)) })
	addX("text_check.kind.is_digits", "string enum", "bool", func(a args) (any, error) { return tc.KindIsDigits(a.s(0), a.i(1)) })
	addX("text_check.kind.find_platform_dependent", "string", "long", func(a args) (any, error) { return tc.KindFindPlatformDependent(a.s(0)) })
	addX("text_check.kind.jis_level", "string", "int", func(a args) (any, error) { return tc.KindJisLevel(a.s(0)) })
	addX("text_check.kind.is_jis_x0208", "string int bool", "bool", func(a args) (any, error) { return tc.KindIsJisX0208(a.s(0), a.i(1), a.b(2)) })
	addX("text_check.kind.find_nonbmp", "string", "long", func(a args) (any, error) { return tc.KindFindNonbmp(a.s(0)) })
	addX("text_check.kind.count_nonbmp", "string", "long", func(a args) (any, error) { return tc.KindCountNonbmp(a.s(0)) })
	addX("text_check.kind.find_control", "string int", "long", func(a args) (any, error) { return tc.KindFindControl(a.s(0), a.i(1)) })
	addX("text_check.kind.is_postal_code", "string enum", "bool", func(a args) (any, error) { return tc.KindIsPostalCode(a.s(0), a.i(1)) })
	addX("text_check.kind.format_postal_code", "string bool", "string", func(a args) (any, error) { return tc.KindFormatPostalCode(a.s(0), a.b(1)) })
	addX("text_check.kind.is_email", "string bool", "bool", func(a args) (any, error) { return tc.KindIsEmail(a.s(0), a.b(1)) })
	addX("text_check.kind.is_kana_name", "string enum enum", "bool", func(a args) (any, error) { return tc.KindIsKanaName(a.s(0), a.i(1), a.i(2)) })
	addX("text_check.clean.trim", "string enum enum", "string", func(a args) (any, error) { return tc.CleanTrim(a.s(0), a.i(1), a.i(2)) })
	addX("text_check.clean.squeeze_spaces", "string enum enum", "string", func(a args) (any, error) { return tc.CleanSqueezeSpaces(a.s(0), a.i(1), a.i(2)) })
	addX("text_check.clean.normalize_newline", "string enum", "string", func(a args) (any, error) { return tc.CleanNormalizeNewline(a.s(0), a.i(1)) })
	addX("text_check.clean.has_bom", "string", "bool", func(a args) (any, error) { return tc.CleanHasBom(a.s(0)) })
	addX("text_check.clean.strip_bom", "string", "string", func(a args) (any, error) { return tc.CleanStripBom(a.s(0)) })
	addX("text_check.clean.add_bom", "string", "string", func(a args) (any, error) { return tc.CleanAddBom(a.s(0)) })
	addX("text_check.clean.remove_control", "string int", "string", func(a args) (any, error) { return tc.CleanRemoveControl(a.s(0), a.i(1)) })
}
