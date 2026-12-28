package tree

import (
	"mileage-techno.com/hikarikit/bizcore/bz"
)

// Loaded は読み込んだ親子の表（tree と hiercode が使う）。IDs は出てきた順の id（重複は最初の行だけ）、
// Par は親（根なら空文字。id は空にならない）、Kids は子（表の順）。
type Loaded struct {
	IDs     []string
	Row     map[string][]string
	Dups    map[string]int // id → 出てきた回数（2 以上）
	RawPar  map[string]string
	Par     map[string]string
	Orphans []string
	Cyc     map[string]bool
	Kids    map[string][]string
	Roots   []string
}

// Load は親子の表 子|親|… を読む。tolerant なら重複・循環があっても読む（診断用）。
// 重複した id は最初の行を採る。親が表に無い行（親なし扱い）は Orphans に入れ、根として扱う。
// tolerant でなくて重複・循環があれば !INVALID。
func Load(rows [][]string, tolerant bool) *Loaded {
	t := &Loaded{Row: map[string][]string{}, Dups: map[string]int{}, RawPar: map[string]string{}, Par: map[string]string{}}
	for _, r := range rows {
		if len(r) < 2 || r[0] == "" {
			panic(bz.Invalid("行の形が不正です（子|親|…）", CodeBadRow))
		}
	}
	for _, r := range rows {
		k := r[0]
		if _, ok := t.Row[k]; ok {
			c, had := t.Dups[k]
			if !had {
				c = 1
			}
			t.Dups[k] = c + 1
			continue
		}
		t.Row[k] = r
		t.IDs = append(t.IDs, k)
		t.RawPar[k] = r[1]
	}
	for _, k := range t.IDs {
		p := t.RawPar[k]
		if p == "" {
			t.Par[k] = ""
		} else if _, ok := t.Row[p]; ok {
			t.Par[k] = p
		} else {
			t.Par[k] = ""
			t.Orphans = append(t.Orphans, k)
		}
	}
	t.Cyc = CycleSet(t.IDs, t.Par)
	if !tolerant && (len(t.Dups) > 0 || len(t.Cyc) > 0) {
		panic(bz.Invalid("id の重複か循環があります", CodeDupOrCycle))
	}
	t.Kids = make(map[string][]string, len(t.IDs))
	for _, k := range t.IDs {
		t.Kids[k] = []string{}
	}
	for _, k := range t.IDs {
		if p := t.Par[k]; p == "" {
			t.Roots = append(t.Roots, k)
		} else {
			t.Kids[p] = append(t.Kids[p], k)
		}
	}
	return t
}

// CycleSet は親をたどる辺でできる循環に含まれる id の集合（par の空文字は親なし）。
func CycleSet(ids []string, par map[string]string) map[string]bool {
	state := map[string]int{}
	cyc := map[string]bool{}
	for _, s := range ids {
		if _, ok := state[s]; ok {
			continue
		}
		var path []string
		u := s
		for u != "" {
			if _, seen := state[u]; seen {
				break
			}
			state[u] = 1
			path = append(path, u)
			u = par[u]
		}
		if u != "" && state[u] == 1 {
			j := 0
			for i, v := range path {
				if v == u {
					j = i
					break
				}
			}
			for _, v := range path[j:] {
				cyc[v] = true
			}
		}
		for _, v := range path {
			state[v] = 2
		}
	}
	return cyc
}
