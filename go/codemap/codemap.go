package codemap

import (
	"sort"
	"strconv"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
	m "mileage-techno.com/hikarikit/migrate"
)

var reasons = map[int]string{1: "旧コードが空です", 2: "新コードが空です", 3: "同じ行が重複しています",
	4: "同じ旧コードに別の新コードがあります（1対多）", 5: "旧コードと新コードが同じです",
	6: "循環しています", 7: "連鎖しています（新コードがさらに別のコードに変わります）"}

type opts struct {
	missing, dup, fold, header, blank, unmatched int
	def                                          string
	hasDef                                       bool
}

func mapOpts(options string, allowed ...string) opts {
	o := m.ParseOpts(options, allowed)
	r := opts{}
	r.missing = m.OptInt(o, "missing", 0, 3, 0)
	r.dup = m.OptInt(o, "dup", 0, 2, 0)
	r.fold = m.OptInt(o, "fold", 0, 7, 0)
	r.header = m.OptInt(o, "header", 0, 1, 0)
	r.blank = m.OptInt(o, "blank", 0, 1, 0)
	r.unmatched = m.OptInt(o, "unmatched", 0, 2, 0)
	r.def, r.hasDef = o["default"]
	if r.missing == 3 && !r.hasDef {
		panic(bz.InvalidW("default", "", CodeMissingDefault))
	}
	return r
}

type entry struct {
	i        int
	old, new string
}

func loadMap(table [][]string, header int, label string) []entry {
	m.CheckTable(table)
	out := make([]entry, 0, len(table))
	for idx, r := range table {
		i := idx + 1
		if header == 1 && i == 1 {
			continue
		}
		if len(r) < 2 {
			panic(bz.InvalidW(label+":"+strconv.Itoa(i), "", CodeShortMapRow))
		}
		out = append(out, entry{i, r[0], r[1]})
	}
	return out
}

func index(entries []entry, fold int) map[string][]string {
	idx := map[string][]string{}
	for _, e := range entries {
		k := m.FoldKey(e.old, fold)
		idx[k] = append(idx[k], e.new)
	}
	return idx
}

func uniq(xs []string) int {
	s := map[string]bool{}
	for _, x := range xs {
		s[x] = true
	}
	return len(s)
}

func lookup(code string, idx map[string][]string, o opts) string {
	if o.blank == 1 && m.Strip(code) == "" {
		return code
	}
	key := m.FoldKey(code, o.fold)
	news, ok := idx[key]
	if !ok {
		switch o.missing {
		case 0:
			panic(bz.Invalid("不正な値です", CodeCodeNotFound))
		case 1:
			return code
		case 2:
			return ""
		}
		return o.def
	}
	if uniq(news) > 1 {
		if o.dup == 0 {
			panic(bz.Invalid("不正な値です", CodeConflictingMapping))
		}
		if o.dup == 1 {
			return news[0]
		}
		return news[len(news)-1]
	}
	return news[0]
}

type edge struct {
	i    int
	a, b string
}

// graph は辺 旧→新（空・自分自身は除く）。
func graph(entries []entry, fold int) []edge {
	var out []edge
	for _, e := range entries {
		a, b := m.FoldKey(e.old, fold), m.FoldKey(e.new, fold)
		if m.Strip(e.old) != "" && m.Strip(e.new) != "" && a != b {
			out = append(out, edge{e.i, a, b})
		}
	}
	return out
}

// scc は強連結成分（Tarjan・再帰なし）。ノード → 成分番号 と 成分ごとの要素数。comp の挿入順（成分に入った順）も返す。
func scc(edges []edge) (map[string]int, map[int]int, []string) {
	adj := map[string][]string{}
	for _, e := range edges {
		adj[e.a] = append(adj[e.a], e.b)
		if _, ok := adj[e.b]; !ok {
			adj[e.b] = []string{}
		}
	}
	index := map[string]int{}
	low := map[string]int{}
	onst := map[string]bool{}
	comp := map[string]int{}
	var stack []string
	counter, ncomp := 0, 0
	sizes := map[int]int{}
	var order []string
	roots := make([]string, 0, len(adj))
	for k := range adj {
		roots = append(roots, k)
	}
	sort.Strings(roots)
	type frame struct {
		v  string
		pi int
	}
	for _, root := range roots {
		if _, ok := index[root]; ok {
			continue
		}
		work := []frame{{root, 0}}
		index[root], low[root] = counter, counter
		counter++
		stack = append(stack, root)
		onst[root] = true
		for len(work) > 0 {
			f := work[len(work)-1]
			v, pi := f.v, f.pi
			if pi < len(adj[v]) {
				work[len(work)-1] = frame{v, pi + 1}
				w := adj[v][pi]
				if _, ok := index[w]; !ok {
					index[w], low[w] = counter, counter
					counter++
					stack = append(stack, w)
					onst[w] = true
					work = append(work, frame{w, 0})
				} else if onst[w] {
					if index[w] < low[v] {
						low[v] = index[w]
					}
				}
			} else {
				work = work[:len(work)-1]
				if len(work) > 0 {
					u := work[len(work)-1].v
					if low[v] < low[u] {
						low[u] = low[v]
					}
				}
				if low[v] == index[v] {
					n := 0
					for {
						w := stack[len(stack)-1]
						stack = stack[:len(stack)-1]
						delete(onst, w)
						comp[w] = ncomp
						order = append(order, w)
						n++
						if w == v {
							break
						}
					}
					sizes[ncomp] = n
					ncomp++
				}
			}
		}
	}
	return comp, sizes, order
}

// NormalizeKey は変換表のキーのゆれをそろえる。
func NormalizeKey(code string, fold int) (r string, err error) {
	r, err = normalizeKeyRaw(code, fold)
	if err != nil {
		err = comcodes.Look(err, lookMapNormalizeKey, code, fold)
	}
	return
}

// normalizeKeyRaw は NormalizeKey の本体（エラーの文に「見る引数」を付ける前）。
func normalizeKeyRaw(code string, fold int) (r string, err error) {
	defer bz.Catch(&err)
	if fold < 0 || fold > 7 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	return m.FoldKey(code, fold), nil
}

var applyAllowed = []string{"missing", "default", "dup", "fold", "header", "blank"}

// MapApply は旧コードを新コードに変える（見つからないときの扱いを選ぶ）。
func MapApply(code string, mp [][]string, options string) (r string, err error) {
	r, err = mapApplyRaw(code, mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapApply, code, mp, options)
	}
	return
}

// mapApplyRaw は MapApply の本体（エラーの文に「見る引数」を付ける前）。
func mapApplyRaw(code string, mp [][]string, options string) (r string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, applyAllowed...)
	return lookup(code, index(loadMap(mp, o.header, "map"), o.fold), o), nil
}

// MapApplyAll はコードの一覧をまとめて変える。
func MapApplyAll(codes []string, mp [][]string, options string) (r []string, err error) {
	r, err = mapApplyAllRaw(codes, mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapApplyAll, codes, mp, options)
	}
	return
}

// mapApplyAllRaw は MapApplyAll の本体（エラーの文に「見る引数」を付ける前）。
func mapApplyAllRaw(codes []string, mp [][]string, options string) (r []string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, applyAllowed...)
	if len(codes) > m.MaxList {
		panic(bz.RangeErr("範囲の外です", CodeListTooLong))
	}
	idx := index(loadMap(mp, o.header, "map"), o.fold)
	out := make([]string, 0, len(codes))
	for i, c := range codes {
		var v string
		if e := m.Try(func() { v = lookup(c, idx, o) }); e != nil {
			panic(m.At(e, strconv.Itoa(i+1)))
		}
		out = append(out, v)
	}
	return out, nil
}

// MapApplyColumn は表の 1 列のコードを変える。
func MapApplyColumn(table [][]string, col int, mp [][]string, options string) (r [][]string, err error) {
	r, err = mapApplyColumnRaw(table, col, mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapApplyColumn, table, col, mp, options)
	}
	return
}

// mapApplyColumnRaw は MapApplyColumn の本体（エラーの文に「見る引数」を付ける前）。
func mapApplyColumnRaw(table [][]string, col int, mp [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, applyAllowed...)
	m.NeedCol(col)
	idx := index(loadMap(mp, 0, "map"), o.fold) // 変換表には header を付けない（header オプションはデータ表の見出し行）
	m.CheckTable(table)
	out := make([][]string, 0, len(table))
	for ri0, src := range table {
		ri := ri0 + 1
		row := append([]string(nil), src...)
		if !(o.header == 1 && ri == 1) {
			var v string
			if e := m.Try(func() { v = lookup(m.Cell(row, col), idx, o) }); e != nil {
				panic(m.At(e, strconv.Itoa(ri)+":"+strconv.Itoa(col)))
			}
			for len(row) < col {
				row = append(row, "")
			}
			row[col-1] = v
		}
		out = append(out, row)
	}
	return out, nil
}

type problem struct {
	i, c     int
	old, new string
}

// MapCheck は変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）。
func MapCheck(mp [][]string, options string) (r [][]string, err error) {
	r, err = mapCheckRaw(mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapCheck, mp, options)
	}
	return
}

// mapCheckRaw は MapCheck の本体（エラーの文に「見る引数」を付ける前）。
func mapCheckRaw(mp [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, "fold", "header")
	ent := loadMap(mp, o.header, "map")
	fold := o.fold
	var problems []problem
	seen := map[[2]string]int{}
	newsOf := map[string]map[string]bool{}
	for _, e := range ent {
		k := m.FoldKey(e.old, fold)
		if newsOf[k] == nil {
			newsOf[k] = map[string]bool{}
		}
		newsOf[k][m.FoldKey(e.new, fold)] = true
	}
	edges := graph(ent, fold)
	comp, sizes, _ := scc(edges)
	outgoing := map[string]bool{}
	for _, e := range edges {
		outgoing[e.a] = true
	}
	for _, e := range ent {
		ko, kn := m.FoldKey(e.old, fold), m.FoldKey(e.new, fold)
		blankO, blankN := m.Strip(e.old) == "", m.Strip(e.new) == ""
		if blankO {
			problems = append(problems, problem{e.i, 1, e.old, e.new})
		}
		if blankN {
			problems = append(problems, problem{e.i, 2, e.old, e.new})
		}
		if !blankO {
			key := [2]string{ko, kn}
			if _, ok := seen[key]; ok {
				problems = append(problems, problem{e.i, 3, e.old, e.new})
			} else {
				seen[key] = e.i
			}
			if len(newsOf[ko]) > 1 {
				problems = append(problems, problem{e.i, 4, e.old, e.new})
			}
		}
		if !blankO && !blankN && ko == kn {
			problems = append(problems, problem{e.i, 5, e.old, e.new})
		}
		if !blankO && !blankN && ko != kn {
			if sizes[comp[ko]] >= 2 && comp[ko] == comp[kn] {
				problems = append(problems, problem{e.i, 6, e.old, e.new})
			} else if outgoing[kn] {
				problems = append(problems, problem{e.i, 7, e.old, e.new})
			}
		}
	}
	sort.SliceStable(problems, func(a, b int) bool {
		if problems[a].i != problems[b].i {
			return problems[a].i < problems[b].i
		}
		return problems[a].c < problems[b].c
	})
	out := make([][]string, 0, len(problems))
	for _, p := range problems {
		out = append(out, []string{strconv.Itoa(p.i), p.old, p.new, strconv.Itoa(p.c), reasons[p.c]})
	}
	return out, nil
}

// MapFindCycles は変換表の循環を見つける。
func MapFindCycles(mp [][]string, options string) (r [][]string, err error) {
	r, err = mapFindCyclesRaw(mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapFindCycles, mp, options)
	}
	return
}

// mapFindCyclesRaw は MapFindCycles の本体（エラーの文に「見る引数」を付ける前）。
func mapFindCyclesRaw(mp [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, "fold", "header")
	edges := graph(loadMap(mp, o.header, "map"), o.fold)
	comp, sizes, order := scc(edges)
	groups := map[int][]string{}
	for _, node := range order {
		c := comp[node]
		if sizes[c] >= 2 {
			groups[c] = append(groups[c], node)
		}
	}
	ordered := make([][]string, 0, len(groups))
	for _, g := range groups {
		sort.Strings(g)
		ordered = append(ordered, g)
	}
	sort.SliceStable(ordered, func(a, b int) bool { return ordered[a][0] < ordered[b][0] })
	out := [][]string{}
	for n, mem := range ordered {
		for _, x := range mem {
			out = append(out, []string{strconv.Itoa(n + 1), x})
		}
	}
	return out, nil
}

func sortedKeys(m map[string]map[string]bool) []string {
	ks := make([]string, 0, len(m))
	for k := range m {
		ks = append(ks, k)
	}
	sort.Strings(ks)
	return ks
}

func sortedSet(s map[string]bool) []string {
	ks := make([]string, 0, len(s))
	for k := range s {
		ks = append(ks, k)
	}
	sort.Strings(ks)
	return ks
}

func addTo(mm map[string]map[string]bool, k, v string) {
	if mm[k] == nil {
		mm[k] = map[string]bool{}
	}
	mm[k][v] = true
}

// MapManyToOne は多対 1（別の旧コードが同じ新コードになる）を見つける。
func MapManyToOne(mp [][]string, options string) (r [][]string, err error) {
	r, err = mapManyToOneRaw(mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapManyToOne, mp, options)
	}
	return
}

// mapManyToOneRaw は MapManyToOne の本体（エラーの文に「見る引数」を付ける前）。
func mapManyToOneRaw(mp [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, "fold", "header")
	byNew := map[string]map[string]bool{}
	for _, e := range loadMap(mp, o.header, "map") {
		addTo(byNew, e.new, m.FoldKey(e.old, o.fold))
	}
	out := [][]string{}
	for _, n := range sortedKeys(byNew) {
		if len(byNew[n]) >= 2 {
			for _, old := range sortedSet(byNew[n]) {
				out = append(out, []string{n, old})
			}
		}
	}
	return out, nil
}

// MapOneToMany は 1 対多（同じ旧コードに別の新コードがある）を見つける。
func MapOneToMany(mp [][]string, options string) (r [][]string, err error) {
	r, err = mapOneToManyRaw(mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapOneToMany, mp, options)
	}
	return
}

// mapOneToManyRaw は MapOneToMany の本体（エラーの文に「見る引数」を付ける前）。
func mapOneToManyRaw(mp [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, "fold", "header")
	byOld := map[string]map[string]bool{}
	for _, e := range loadMap(mp, o.header, "map") {
		addTo(byOld, m.FoldKey(e.old, o.fold), e.new)
	}
	out := [][]string{}
	for _, k := range sortedKeys(byOld) {
		if len(byOld[k]) >= 2 {
			for _, n := range sortedSet(byOld[k]) {
				out = append(out, []string{k, n})
			}
		}
	}
	return out, nil
}

// MapInvert は新から旧への表にひっくり返す。
func MapInvert(mp [][]string, options string) (r [][]string, err error) {
	r, err = mapInvertRaw(mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapInvert, mp, options)
	}
	return
}

// mapInvertRaw は MapInvert の本体（エラーの文に「見る引数」を付ける前）。
func mapInvertRaw(mp [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, "dup", "header")
	var order []string
	olds := map[string][]string{}
	for _, e := range loadMap(mp, o.header, "map") {
		if m.Strip(e.old) == "" || m.Strip(e.new) == "" {
			panic(bz.InvalidW("map:"+strconv.Itoa(e.i), "", CodeBlankCodeInMap))
		}
		if _, ok := olds[e.new]; !ok {
			olds[e.new] = []string{}
			order = append(order, e.new)
		}
		found := false
		for _, x := range olds[e.new] {
			if x == e.old {
				found = true
			}
		}
		if !found {
			olds[e.new] = append(olds[e.new], e.old)
			if len(olds[e.new]) > 1 && o.dup == 0 {
				panic(bz.InvalidW("map:"+strconv.Itoa(e.i), "", CodeConflictingMapping))
			}
		}
	}
	out := [][]string{}
	for _, n := range order {
		v := olds[n][0]
		if o.dup == 2 {
			v = olds[n][len(olds[n])-1]
		}
		out = append(out, []string{n, v})
	}
	return out, nil
}

// MapUnmapped は変換表に無いコード（抜け）を探す。
func MapUnmapped(codes []string, mp [][]string, options string) (r []string, err error) {
	r, err = mapUnmappedRaw(codes, mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapUnmapped, codes, mp, options)
	}
	return
}

// mapUnmappedRaw は MapUnmapped の本体（エラーの文に「見る引数」を付ける前）。
func mapUnmappedRaw(codes []string, mp [][]string, options string) (r []string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, "fold", "header")
	if len(codes) > m.MaxList {
		panic(bz.RangeErr("範囲の外です", CodeListTooLong))
	}
	keys := map[string]bool{}
	for _, e := range loadMap(mp, o.header, "map") {
		keys[m.FoldKey(e.old, o.fold)] = true
	}
	out := []string{}
	seen := map[string]bool{}
	for _, c := range codes {
		k := m.FoldKey(c, o.fold)
		if !keys[k] && !seen[k] {
			seen[k] = true
			out = append(out, k)
		}
	}
	return out, nil
}

// MapUnused は使われていない旧コードを探す。
func MapUnused(codes []string, mp [][]string, options string) (r []string, err error) {
	r, err = mapUnusedRaw(codes, mp, options)
	if err != nil {
		err = comcodes.Look(err, lookMapUnused, codes, mp, options)
	}
	return
}

// mapUnusedRaw は MapUnused の本体（エラーの文に「見る引数」を付ける前）。
func mapUnusedRaw(codes []string, mp [][]string, options string) (r []string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, "fold", "header")
	if len(codes) > m.MaxList {
		panic(bz.RangeErr("範囲の外です", CodeListTooLong))
	}
	used := map[string]bool{}
	for _, c := range codes {
		used[m.FoldKey(c, o.fold)] = true
	}
	out := []string{}
	seen := map[string]bool{}
	for _, e := range loadMap(mp, o.header, "map") {
		k := m.FoldKey(e.old, o.fold)
		if !used[k] && !seen[k] {
			seen[k] = true
			out = append(out, k)
		}
	}
	return out, nil
}

// MapCompose は 2 つの変換表をつなぐ（旧→中間→新）。
func MapCompose(a, b [][]string, options string) (r [][]string, err error) {
	r, err = mapComposeRaw(a, b, options)
	if err != nil {
		err = comcodes.Look(err, lookMapCompose, a, b, options)
	}
	return
}

// mapComposeRaw は MapCompose の本体（エラーの文に「見る引数」を付ける前）。
func mapComposeRaw(a, b [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := mapOpts(options, "unmatched", "dup", "fold")
	idx := index(loadMap(b, 0, "b"), o.fold)
	out := [][]string{}
	for _, e := range loadMap(a, 0, "a") {
		news, ok := idx[m.FoldKey(e.new, o.fold)]
		if !ok {
			switch o.unmatched {
			case 0:
				continue
			case 1:
				out = append(out, []string{e.old, e.new})
				continue
			}
			panic(bz.InvalidW("a:"+strconv.Itoa(e.i), "", CodeUnmatchedMiddle))
		}
		if uniq(news) > 1 {
			if o.dup == 0 {
				panic(bz.InvalidW("a:"+strconv.Itoa(e.i), "", CodeConflictingMapping))
			}
			v := news[len(news)-1]
			if o.dup == 1 {
				v = news[0]
			}
			out = append(out, []string{e.old, v})
		} else {
			out = append(out, []string{e.old, news[0]})
		}
	}
	return out, nil
}
