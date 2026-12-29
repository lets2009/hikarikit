package tree

import (
	"math/big"
	"sort"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// outlineChars は dfs_order の番号の長さの合計の上限（深い木で番号が 2 乗に増えるのを防ぐ）。
const outlineChars = 10000000

type node struct {
	k   string
	dep int
	num string
}

func sortedKids(t *Loaded, sortMode int) ([]string, map[string][]string) {
	if sortMode == 0 {
		return t.Roots, t.Kids
	}
	roots := append([]string(nil), t.Roots...)
	sort.Strings(roots)
	kids := make(map[string][]string, len(t.Kids))
	for k, v := range t.Kids {
		c := append([]string(nil), v...)
		sort.Strings(c)
		kids[k] = c
	}
	return roots, kids
}

// preorder は (id, 深さ（根が 1）, 番号 1.2.3) を深さ優先（先に親）で返す。nums が false なら番号は作らない。
func preorder(t *Loaded, sortMode int, nums bool) []node {
	roots, kids := sortedKids(t, sortMode)
	var out []node
	var stack []node
	used := 0
	for i := len(roots) - 1; i >= 0; i-- {
		n := node{roots[i], 1, ""}
		if nums {
			n.num = strconv.Itoa(i + 1)
		}
		stack = append(stack, n)
	}
	for len(stack) > 0 {
		cur := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		out = append(out, cur)
		ch := kids[cur.k]
		for i := len(ch) - 1; i >= 0; i-- {
			nn := ""
			if nums {
				nn = cur.num + "." + strconv.Itoa(i+1)
				used += len(nn)
				if used > outlineChars {
					panic(bz.RangeErr("番号が長すぎます", CodeOutlineTooLong))
				}
			}
			stack = append(stack, node{ch[i], cur.dep + 1, nn})
		}
	}
	return out
}

func need(t *Loaded, k string) {
	if _, ok := t.Row[k]; !ok {
		panic(bz.Invalid("表に無い id です", CodeUnknownId))
	}
}

func load(table [][]string) *Loaded {
	bz.NeedRows(len(table), bz.NMax)
	return Load(table, false)
}

// descend は k の子孫（k を含まない）を深さ優先で。
func descend(t *Loaded, k string) []string {
	out := []string{}
	var stack []string
	kids := t.Kids[k]
	for i := len(kids) - 1; i >= 0; i-- {
		stack = append(stack, kids[i])
	}
	for len(stack) > 0 {
		u := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		out = append(out, u)
		ch := t.Kids[u]
		for i := len(ch) - 1; i >= 0; i-- {
			stack = append(stack, ch[i])
		}
	}
	return out
}

func up(t *Loaded, k string) []string {
	out := []string{}
	p := t.Par[k]
	for p != "" {
		out = append(out, p)
		p = t.Par[p]
	}
	return out
}

func need01(v int) int {
	if v < 0 || v > 1 {
		panic(bz.Invalid("0 か 1 です", comcodes.CodeBadEnum))
	}
	return v
}

func contains(xs []string, s string) bool {
	for _, x := range xs {
		if x == s {
			return true
		}
	}
	return false
}

// Check は表の診断（DUPLICATE・ORPHAN・CYCLE の行。種類|id|詳細）。
func Check(table [][]string) (res [][]string, err error) {
	res, err = checkRaw(table)
	if err != nil {
		err = comcodes.Look(err, lookTreeCheck, table)
	}
	return
}

// checkRaw は Check の本体（エラーの文に「見る引数」を付ける前）。
func checkRaw(table [][]string) (res [][]string, err error) {
	defer bz.Catch(&err)
	bz.NeedRows(len(table), bz.NMax)
	t := Load(table, true)
	out := [][]string{}
	for _, k := range t.IDs {
		if c, ok := t.Dups[k]; ok {
			out = append(out, []string{"DUPLICATE", k, strconv.Itoa(c)})
		}
	}
	for _, k := range t.Orphans {
		out = append(out, []string{"ORPHAN", k, t.RawPar[k]})
	}
	for _, k := range t.IDs {
		if t.Cyc[k] {
			out = append(out, []string{"CYCLE", k, ""})
		}
	}
	return out, nil
}

// HasCycle は循環があるか。
func HasCycle(table [][]string) (res bool, err error) {
	res, err = hasCycleRaw(table)
	if err != nil {
		err = comcodes.Look(err, lookTreeHasCycle, table)
	}
	return
}

// hasCycleRaw は HasCycle の本体（エラーの文に「見る引数」を付ける前）。
func hasCycleRaw(table [][]string) (res bool, err error) {
	defer bz.Catch(&err)
	bz.NeedRows(len(table), bz.NMax)
	return len(Load(table, true).Cyc) > 0, nil
}

// CycleMembers は循環に含まれる id（表の順）。
func CycleMembers(table [][]string) (res []string, err error) {
	res, err = cycleMembersRaw(table)
	if err != nil {
		err = comcodes.Look(err, lookTreeCycleMembers, table)
	}
	return
}

// cycleMembersRaw は CycleMembers の本体（エラーの文に「見る引数」を付ける前）。
func cycleMembersRaw(table [][]string) (res []string, err error) {
	defer bz.Catch(&err)
	bz.NeedRows(len(table), bz.NMax)
	t := Load(table, true)
	out := []string{}
	for _, k := range t.IDs {
		if t.Cyc[k] {
			out = append(out, k)
		}
	}
	return out, nil
}

// Roots は根の id。
func Roots(table [][]string) (res []string, err error) {
	res, err = rootsRaw(table)
	if err != nil {
		err = comcodes.Look(err, lookTreeRoots, table)
	}
	return
}

// rootsRaw は Roots の本体（エラーの文に「見る引数」を付ける前）。
func rootsRaw(table [][]string) (res []string, err error) {
	defer bz.Catch(&err)
	return append([]string{}, load(table).Roots...), nil
}

// Orphans は親が表に無い行の id。
func Orphans(table [][]string) (res []string, err error) {
	res, err = orphansRaw(table)
	if err != nil {
		err = comcodes.Look(err, lookTreeOrphans, table)
	}
	return
}

// orphansRaw は Orphans の本体（エラーの文に「見る引数」を付ける前）。
func orphansRaw(table [][]string) (res []string, err error) {
	defer bz.Catch(&err)
	return append([]string{}, load(table).Orphans...), nil
}

// Children は直下の子。
func Children(table [][]string, id string) (res []string, err error) {
	res, err = childrenRaw(table, id)
	if err != nil {
		err = comcodes.Look(err, lookTreeChildren, table, id)
	}
	return
}

// childrenRaw は Children の本体（エラーの文に「見る引数」を付ける前）。
func childrenRaw(table [][]string, id string) (res []string, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, id)
	return append([]string{}, t.Kids[id]...), nil
}

// Descendants は子孫（深さ優先）。includeSelf なら自分を先頭に含める。
func Descendants(table [][]string, id string, includeSelf bool) (res []string, err error) {
	res, err = descendantsRaw(table, id, includeSelf)
	if err != nil {
		err = comcodes.Look(err, lookTreeDescendants, table, id, includeSelf)
	}
	return
}

// descendantsRaw は Descendants の本体（エラーの文に「見る引数」を付ける前）。
func descendantsRaw(table [][]string, id string, includeSelf bool) (res []string, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, id)
	out := []string{}
	if includeSelf {
		out = append(out, id)
	}
	return append(out, descend(t, id)...), nil
}

// Ancestors は祖先（親から根へ）。
func Ancestors(table [][]string, id string) (res []string, err error) {
	res, err = ancestorsRaw(table, id)
	if err != nil {
		err = comcodes.Look(err, lookTreeAncestors, table, id)
	}
	return
}

// ancestorsRaw は Ancestors の本体（エラーの文に「見る引数」を付ける前）。
func ancestorsRaw(table [][]string, id string) (res []string, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, id)
	return up(t, id), nil
}

// Path は根から id までの道（3 列目があれば表示名）を sep でつないだ文字列。
func Path(table [][]string, id, sep string) (res string, err error) {
	res, err = pathRaw(table, id, sep)
	if err != nil {
		err = comcodes.Look(err, lookTreePath, table, id, sep)
	}
	return
}

// pathRaw は Path の本体（エラーの文に「見る引数」を付ける前）。
func pathRaw(table [][]string, id, sep string) (res string, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, id)
	chain := append([]string{id}, up(t, id)...)
	labels := make([]string, 0, len(chain))
	for i := len(chain) - 1; i >= 0; i-- {
		r := t.Row[chain[i]]
		if len(r) >= 3 && r[2] != "" {
			labels = append(labels, r[2])
		} else {
			labels = append(labels, chain[i])
		}
	}
	return strings.Join(labels, sep), nil
}

// Depth は深さ（base 0 なら根が 0・1 なら根が 1）。
func Depth(table [][]string, id string, base int) (res int, err error) {
	res, err = depthRaw(table, id, base)
	if err != nil {
		err = comcodes.Look(err, lookTreeDepth, table, id, base)
	}
	return
}

// depthRaw は Depth の本体（エラーの文に「見る引数」を付ける前）。
func depthRaw(table [][]string, id string, base int) (res int, err error) {
	defer bz.Catch(&err)
	t := load(table)
	b := need01(base)
	need(t, id)
	return len(up(t, id)) + b, nil
}

// IsLeaf は葉か。
func IsLeaf(table [][]string, id string) (res bool, err error) {
	res, err = isLeafRaw(table, id)
	if err != nil {
		err = comcodes.Look(err, lookTreeIsLeaf, table, id)
	}
	return
}

// isLeafRaw は IsLeaf の本体（エラーの文に「見る引数」を付ける前）。
func isLeafRaw(table [][]string, id string) (res bool, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, id)
	return len(t.Kids[id]) == 0, nil
}

// Leaves は葉（深さ優先の順）。
func Leaves(table [][]string) (res []string, err error) {
	res, err = leavesRaw(table)
	if err != nil {
		err = comcodes.Look(err, lookTreeLeaves, table)
	}
	return
}

// leavesRaw は Leaves の本体（エラーの文に「見る引数」を付ける前）。
func leavesRaw(table [][]string) (res []string, err error) {
	defer bz.Catch(&err)
	t := load(table)
	out := []string{}
	for _, n := range preorder(t, 0, false) {
		if len(t.Kids[n.k]) == 0 {
			out = append(out, n.k)
		}
	}
	return out, nil
}

// SubtreeSize は自分を含む部分木の大きさ。
func SubtreeSize(table [][]string, id string) (res int, err error) {
	res, err = subtreeSizeRaw(table, id)
	if err != nil {
		err = comcodes.Look(err, lookTreeSubtreeSize, table, id)
	}
	return
}

// subtreeSizeRaw は SubtreeSize の本体（エラーの文に「見る引数」を付ける前）。
func subtreeSizeRaw(table [][]string, id string) (res int, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, id)
	return 1 + len(descend(t, id)), nil
}

// IsDescendant は id が ancestor の子孫か。
func IsDescendant(table [][]string, id, ancestor string) (res bool, err error) {
	res, err = isDescendantRaw(table, id, ancestor)
	if err != nil {
		err = comcodes.Look(err, lookTreeIsDescendant, table, id, ancestor)
	}
	return
}

// isDescendantRaw は IsDescendant の本体（エラーの文に「見る引数」を付ける前）。
func isDescendantRaw(table [][]string, id, ancestor string) (res bool, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, id)
	need(t, ancestor)
	return contains(up(t, id), ancestor), nil
}

// LowestCommonAncestor は最小共通祖先（自分自身を含む）。無ければ (空文字, false, nil)。
func LowestCommonAncestor(table [][]string, a, b string) (res string, ok bool, err error) {
	res, ok, err = lowestCommonAncestorRaw(table, a, b)
	if err != nil {
		err = comcodes.Look(err, lookTreeLowestCommonAncestor, table, a, b)
	}
	return
}

// lowestCommonAncestorRaw は LowestCommonAncestor の本体（エラーの文に「見る引数」を付ける前）。
func lowestCommonAncestorRaw(table [][]string, a, b string) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, a)
	need(t, b)
	sa := map[string]bool{a: true}
	for _, k := range up(t, a) {
		sa[k] = true
	}
	for _, k := range append([]string{b}, up(t, b)...) {
		if sa[k] {
			return k, true, nil
		}
	}
	return "", false, nil
}

// WouldCycle は id の親を newParent（空なら根）にすると循環になるか。
func WouldCycle(table [][]string, id, newParent string) (res bool, err error) {
	res, err = wouldCycleRaw(table, id, newParent)
	if err != nil {
		err = comcodes.Look(err, lookTreeWouldCycle, table, id, newParent)
	}
	return
}

// wouldCycleRaw は WouldCycle の本体（エラーの文に「見る引数」を付ける前）。
func wouldCycleRaw(table [][]string, id, newParent string) (res bool, err error) {
	defer bz.Catch(&err)
	t := load(table)
	need(t, id)
	if newParent == "" {
		return false, nil
	}
	need(t, newParent)
	return newParent == id || contains(up(t, newParent), id), nil
}

// DfsOrder は深さ優先の順の 番号|id|深さ（sort 1 なら兄弟を id の昇順に）。
func DfsOrder(table [][]string, sortMode int) (res [][]string, err error) {
	res, err = dfsOrderRaw(table, sortMode)
	if err != nil {
		err = comcodes.Look(err, lookTreeDfsOrder, table, sortMode)
	}
	return
}

// dfsOrderRaw は DfsOrder の本体（エラーの文に「見る引数」を付ける前）。
func dfsOrderRaw(table [][]string, sortMode int) (res [][]string, err error) {
	defer bz.Catch(&err)
	t := load(table)
	s := need01(sortMode)
	out := [][]string{}
	for _, n := range preorder(t, s, true) {
		out = append(out, []string{n.num, n.k, strconv.Itoa(n.dep)})
	}
	return out, nil
}

// Rollup は子の値を親へ集計する（3 列目が値。agg 0 合計・1 件数・2 最大・3 最小）。結果は id|自分の値|集計 の行。
func Rollup(table [][]string, agg int) (res [][]string, err error) {
	res, err = rollupRaw(table, agg)
	if err != nil {
		err = comcodes.Look(err, lookTreeRollup, table, agg)
	}
	return
}

// rollupRaw は Rollup の本体（エラーの文に「見る引数」を付ける前）。
func rollupRaw(table [][]string, agg int) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	if agg < 0 || agg > 3 {
		panic(bz.Invalid("集計は 0〜3 です", comcodes.CodeBadEnum))
	}
	t := Load(rows, false)
	type pv struct {
		k  string
		m  int64
		sc int
	}
	var ps []pv
	for _, k := range t.IDs {
		r := t.Row[k]
		if len(r) >= 3 && r[2] != "" {
			m, sc := bz.ParseDec(r[2])
			ps = append(ps, pv{k, m, sc})
		}
	}
	s := 0
	for _, p := range ps {
		if p.sc > s {
			s = p.sc
		}
	}
	vals := map[string]int64{}
	for _, p := range ps {
		vals[p.k] = bz.Rescale(p.m, p.sc, s)
	}
	order := preorder(t, 0, false)
	cnt := map[string]int{}
	tot := map[string]*big.Int{}
	mx := map[string]*int64{}
	mn := map[string]*int64{}
	for _, k := range t.IDs {
		c := 0
		v := big.NewInt(0)
		var mxv, mnv *int64
		if x, ok := vals[k]; ok {
			c = 1
			v = big.NewInt(x)
			x1, x2 := x, x
			mxv, mnv = &x1, &x2
		}
		cnt[k], tot[k], mx[k], mn[k] = c, v, mxv, mnv
	}
	for i := len(order) - 1; i >= 0; i-- {
		k := order[i].k
		p := t.Par[k]
		if p == "" {
			continue
		}
		cnt[p] += cnt[k]
		tot[p].Add(tot[p], tot[k])
		if mx[k] != nil && (mx[p] == nil || *mx[k] > *mx[p]) {
			v := *mx[k]
			mx[p] = &v
		}
		if mn[k] != nil && (mn[p] == nil || *mn[k] < *mn[p]) {
			v := *mn[k]
			mn[p] = &v
		}
	}
	out := [][]string{}
	for _, n := range order {
		k := n.k
		own := ""
		if x, ok := vals[k]; ok {
			own = bz.FmtDec(x, s)
		}
		var tv string
		switch agg {
		case 0:
			tv = bz.FmtDec(bz.CkBig(tot[k]), s)
		case 1:
			tv = strconv.Itoa(cnt[k])
		case 2:
			if mx[k] != nil {
				tv = bz.FmtDec(*mx[k], s)
			}
		default:
			if mn[k] != nil {
				tv = bz.FmtDec(*mn[k], s)
			}
		}
		out = append(out, []string{k, own, tv})
	}
	return out, nil
}
