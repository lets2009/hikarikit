//go:build hikarikitrunner

package main

import (
	"errors"

	"mileage-techno.com/hikarikit/doitsu"
)

func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var e *doitsu.Error
		if errors.As(err, &e) {
			return "!" + e.Kind.String(), true
		}
		return "", false
	})

	strs := func(v any) []string {
		var out []string
		for _, x := range v.([]any) {
			out = append(out, x.(string))
		}
		return out
	}
	add("doitsu.score.pair", "list:string list:string string", "string", func(a args) (any, error) {
		p, err := doitsu.Pair(strs(a[0]), strs(a[1]), a.s(2))
		if err != nil {
			return nil, err
		}
		return p.String(), nil
	})
	add("doitsu.cluster.group", "table string", "table", func(a args) (any, error) {
		rows, err := doitsu.Group(a.t(0), a.s(1))
		if err != nil {
			return nil, err
		}
		out := make([][]string, len(rows))
		for i, r := range rows {
			out[i] = r.List()
		}
		return out, nil
	})
	add("doitsu.cluster.pairs", "table string", "table", func(a args) (any, error) {
		rows, err := doitsu.Pairs(a.t(0), a.s(1))
		if err != nil {
			return nil, err
		}
		out := make([][]string, len(rows))
		for i, r := range rows {
			out[i] = r.List()
		}
		return out, nil
	})
}
