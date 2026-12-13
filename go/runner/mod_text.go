//go:build hikarikitrunner

package main

import (
	"errors"
	"strconv"

	"mileage-techno.com/hikarikit/text"
)

func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var e *text.Error
		if errors.As(err, &e) {
			return "!INVALID@" + strconv.Itoa(e.Index), true
		}
		return "", false
	})

	add("text.kana.to_hankaku", "string int", "string", func(a args) (any, error) {
		return text.ToHankaku(a.s(0), a.i(1)), nil
	})
	add("text.kana.to_zenkaku", "string int", "string", func(a args) (any, error) {
		return text.ToZenkaku(a.s(0), a.i(1)), nil
	})
	add("text.kana.hiragana_to_katakana", "string", "string", func(a args) (any, error) {
		return text.HiraganaToKatakana(a.s(0)), nil
	})
	add("text.kana.katakana_to_hiragana", "string", "string", func(a args) (any, error) {
		return text.KatakanaToHiragana(a.s(0)), nil
	})
	add("text.zengin.to_zengin", "string bool", "string", func(a args) (any, error) {
		return text.ToZengin(a.s(0), a.b(1))
	})
	add("text.zengin.to_zengin_bytes", "string bool", "bytes", func(a args) (any, error) {
		return text.ToZenginBytes(a.s(0), a.b(1))
	})
	add("text.zengin.account_name", "string bool", "string", func(a args) (any, error) {
		return text.AccountName(a.s(0), a.b(1))
	})
	add("text.cp932.find_non_cp932", "string", "int", func(a args) (any, error) {
		return text.FindNonCp932(a.s(0)), nil
	})
	add("text.cp932.is_cp932", "string", "bool", func(a args) (any, error) { return text.IsCp932(a.s(0)), nil })
	add("text.cp932.to_cp932_safe", "string", "string", func(a args) (any, error) {
		return text.ToCp932Safe(a.s(0)), nil
	})
}
