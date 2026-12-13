//go:build hikarikitrunner

package main

import (
	"errors"
	"strconv"

	"mileage-techno.com/hikarikit/nayose"
)

func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var e *nayose.Error
		if errors.As(err, &e) {
			return "!" + e.Kind.String(), true
		}
		return "", false
	})

	add("nayose.nayose.normalize_text", "string int", "string", func(a args) (any, error) {
		return nayose.NormalizeText(a.s(0), a.i(1))
	})
	add("nayose.nayose.normalize_company", "string int enum", "string", func(a args) (any, error) {
		return nayose.NormalizeCompany(a.s(0), a.i(1), a.i(2))
	})
	add("nayose.nayose.company_parts", "string", "table", func(a args) (any, error) {
		p := nayose.CompanyPartsOf(a.s(0))
		return [][]string{{strconv.Itoa(p.Type), strconv.Itoa(p.Position), p.Body}}, nil
	})
	add("nayose.nayose.normalize_person", "string int", "string", func(a args) (any, error) {
		return nayose.NormalizePerson(a.s(0), a.i(1))
	})
	add("nayose.nayose.normalize_kana", "string int", "string", func(a args) (any, error) {
		return nayose.NormalizeKana(a.s(0), a.i(1))
	})
	add("nayose.nayose.normalize_address", "string int", "string", func(a args) (any, error) {
		return nayose.NormalizeAddress(a.s(0), a.i(1))
	})
	add("nayose.nayose.standard_kanji", "string", "string", func(a args) (any, error) {
		return nayose.StandardKanji(a.s(0)), nil
	})
}
