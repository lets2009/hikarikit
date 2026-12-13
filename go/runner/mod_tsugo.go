//go:build hikarikitrunner

package main

import (
	"errors"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/tsugo"
)

func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var e *tsugo.Error
		if errors.As(err, &e) {
			return "!" + e.Kind.String(), true
		}
		return "", false
	})

	add("tsugo.match.reconcile", "table table string", "table", func(a args) (any, error) {
		rows, err := tsugo.Reconcile(a.t(0), a.t(1), a.s(2))
		if err != nil {
			return nil, err
		}
		out := make([][]string, len(rows))
		for i, r := range rows {
			out[i] = r.List()
		}
		return out, nil
	})
	add("tsugo.match.summary", "table", "string", func(a args) (any, error) {
		var st []string
		for _, r := range a.t(0) {
			st = append(st, r[0])
		}
		return tsugo.Summary(st)
	})
	add("tsugo.combination.find", "list:long long string", "string", func(a args) (any, error) {
		var amounts []int64
		for _, x := range a[0].([]any) {
			amounts = append(amounts, x.(int64))
		}
		idx, err := tsugo.Find(amounts, a.l(1), a.s(2))
		if err != nil {
			return nil, err
		}
		parts := make([]string, len(idx))
		for i, x := range idx {
			parts[i] = strconv.Itoa(x)
		}
		return strings.Join(parts, "|"), nil
	})
}
