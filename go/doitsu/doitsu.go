package doitsu

import (
	"fmt"
	"regexp"
	"sort"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
	"mileage-techno.com/hikarikit/nayose"
)

var kinds = map[string]bool{"exact": true, "company": true, "person": true, "kana": true, "address": true, "phone": true, "postal": true, "similar": true}

const col = `[1-9][0-9]{0,8}`

var (
	reField     = regexp.MustCompile(`^(` + col + `):([a-z]+):([1-9][0-9]{0,3})$`)
	reBlock     = regexp.MustCompile(`^(` + col + `):([a-z]+):([1-9][0-9]?)$`)
	reThreshold = regexp.MustCompile(`^[1-9][0-9]{0,2}$`)
	reMaxPairs  = regexp.MustCompile(`^[1-9][0-9]{0,7}$`)
)

const (
	maxFields        = 100
	maxBlocks        = 10
	maxWeight        = 1000
	maxBlockLen      = 20
	maxPairsLimit    = 10000000
	defaultThreshold = 80
	defaultMaxPairs  = 1000000
)

type field struct {
	col    int
	kind   string
	weight int // block では長さ
}

type spec struct {
	fields    []field
	threshold int
	block     []field
	maxPairs  int
}

func parseSpec(s string, allowed ...string) (*spec, error) {
	seen := map[string]string{}
	for _, part := range strings.Split(s, ";") {
		i := strings.Index(part, "=")
		if i < 0 {
			return nil, invalid("spec は 名前=値 を ; でつなぐ", CodeSpecSyntax)
		}
		name, value := part[:i], part[i+1:]
		ok := false
		for _, a := range allowed {
			if a == name {
				ok = true
			}
		}
		if _, dup := seen[name]; !ok || dup {
			return nil, invalid("spec の名前が不正です: "+name, CodeBadSpecName)
		}
		seen[name] = value
	}
	fv, ok := seen["fields"]
	if !ok {
		return nil, invalid("spec に fields がありません", CodeMissingFields)
	}
	sp := &spec{threshold: defaultThreshold, maxPairs: defaultMaxPairs}
	for _, x := range strings.Split(fv, ",") {
		m := reField.FindStringSubmatch(x)
		if m == nil || !kinds[m[2]] {
			return nil, invalid("fields は 列:種類:重み を , でつなぐ", CodeBadFields)
		}
		c, _ := strconv.Atoi(m[1])
		w, _ := strconv.Atoi(m[3])
		if w > maxWeight {
			return nil, invalid("fields は 列:種類:重み を , でつなぐ", CodeBadFields)
		}
		sp.fields = append(sp.fields, field{c, m[2], w})
	}
	if len(sp.fields) > maxFields {
		return nil, invalid("fields が多すぎます", CodeTooManyFields)
	}
	if v, ok := seen["threshold"]; ok {
		t, _ := strconv.Atoi(v)
		if !reThreshold.MatchString(v) || t > 100 {
			return nil, invalid("threshold は 1〜100", CodeBadThreshold)
		}
		sp.threshold = t
	}
	if v, ok := seen["block"]; ok {
		for _, x := range strings.Split(v, ",") {
			m := reBlock.FindStringSubmatch(x)
			if m == nil || !kinds[m[2]] {
				return nil, invalid("block は 列:種類:長さ を , でつなぐ", CodeBadBlock)
			}
			c, _ := strconv.Atoi(m[1])
			l, _ := strconv.Atoi(m[3])
			if l > maxBlockLen {
				return nil, invalid("block は 列:種類:長さ を , でつなぐ", CodeBadBlock)
			}
			sp.block = append(sp.block, field{c, m[2], l})
		}
		if len(sp.block) > maxBlocks {
			return nil, invalid("block が多すぎます", CodeTooManyBlocks)
		}
	}
	if v, ok := seen["max_pairs"]; ok {
		m, _ := strconv.Atoi(v)
		if !reMaxPairs.MatchString(v) || m > maxPairsLimit {
			return nil, invalid("max_pairs は 1〜10000000", CodeBadMaxPairs)
		}
		sp.maxPairs = m
	}
	return sp, nil
}

func digits(s string) string {
	var b strings.Builder
	for _, c := range s {
		if c >= '０' && c <= '９' {
			c -= 0xFEE0
		}
		if c >= '0' && c <= '9' {
			b.WriteRune(c)
		}
	}
	return b.String()
}

// normalize は種類ごとの正規化。nayose の関数は定数のフラグ（正しい値）で呼ぶので誤りを返さず、誤りは捨てる。
func normalize(kind, v string) string {
	var r string
	switch kind {
	case "exact":
		return v
	case "company":
		r, _ = nayose.NormalizeCompany(v, nayose.Standard, nayose.CorpRemove)
		return r
	case "person":
		r, _ = nayose.NormalizePerson(v, nayose.Standard)
		return r
	case "kana":
		r, _ = nayose.NormalizeKana(v, nayose.Loose)
		return r
	case "address":
		r, _ = nayose.NormalizeAddress(v, nayose.Standard)
		return r
	case "similar":
		r, _ = nayose.NormalizeText(v, nayose.Standard)
		return r
	case "phone":
		d := digits(v)
		t := strings.TrimLeft(v, " 　")
		if (strings.HasPrefix(t, "+") || strings.HasPrefix(t, "＋")) && strings.HasPrefix(d, "81") {
			d = "0" + d[2:]
		}
		return d
	}
	d := digits(v) // postal
	if len(d) == 7 {
		return d
	}
	return ""
}

// lev はレーベンシュタイン距離（コードポイント単位）。
func lev(a, b []rune) int {
	if len(a) < len(b) {
		a, b = b, a
	}
	prev := make([]int, len(b)+1)
	cur := make([]int, len(b)+1)
	for j := range prev {
		prev[j] = j
	}
	for i := 1; i <= len(a); i++ {
		cur[0] = i
		for j := 1; j <= len(b); j++ {
			cost := 1
			if a[i-1] == b[j-1] {
				cost = 0
			}
			m := prev[j] + 1
			if cur[j-1]+1 < m {
				m = cur[j-1] + 1
			}
			if prev[j-1]+cost < m {
				m = prev[j-1] + cost
			}
			cur[j] = m
		}
		prev, cur = cur, prev
	}
	return prev[len(b)]
}

func similar(a, b string) int {
	x, y := []rune(a), []rune(b)
	n := len(x)
	if len(y) > n {
		n = len(y)
	}
	return 100 * (n - lev(x, y)) / n
}

func splitDigit(s string) (string, string) {
	if i := strings.IndexAny(s, "0123456789"); i >= 0 {
		return s[:i], s[i:]
	}
	return s, ""
}

func points(kind, a, b string) int {
	switch kind {
	case "exact":
		if a == b {
			return 100
		}
		return 0
	case "phone":
		if a == b {
			return 100
		}
		if len(a) >= 4 && len(b) >= 4 && a[len(a)-4:] == b[len(b)-4:] {
			return 30
		}
		return 0
	case "postal":
		if a == b {
			return 100
		}
		if a[:3] == b[:3] {
			return 30
		}
		return 0
	case "address":
		if a == b {
			return 100
		}
		pa, ta := splitDigit(a)
		pb, tb := splitDigit(b)
		if (ta == "" && tb == "") || ta == tb {
			return similar(a, b)
		}
		if pa == pb {
			return 50
		}
		return 0
	}
	return similar(a, b)
}

func cell(row []string, c int) string {
	if c <= len(row) {
		return row[c-1]
	}
	return ""
}

func normRow(row []string, fields []field) []string {
	out := make([]string, len(fields))
	for i, f := range fields {
		out[i] = normalize(f.kind, cell(row, f.col))
	}
	return out
}

// score は点数と項目ごとの点（-1 は比べなかった項目）。
func score(na, nb []string, fields []field) (int, []int) {
	total, wsum := 0, 0
	per := make([]int, len(fields))
	for i, f := range fields {
		if na[i] == "" || nb[i] == "" {
			per[i] = -1
			continue
		}
		p := points(f.kind, na[i], nb[i])
		per[i] = p
		total += p * f.weight
		wsum += f.weight
	}
	if wsum == 0 {
		return 0, per
	}
	return total / wsum, per
}

func fmtPer(fields []field, per []int) string {
	parts := make([]string, len(fields))
	for i, f := range fields {
		p := "-"
		if per[i] >= 0 {
			p = strconv.Itoa(per[i])
		}
		parts[i] = strconv.Itoa(f.col) + ":" + p
	}
	return strings.Join(parts, ",")
}

func blockKey(kind, v string, n int) (string, bool) {
	nv := normalize(kind, v)
	if nv == "" {
		return "", false
	}
	if kind == "phone" {
		if len(nv) > n {
			nv = nv[len(nv)-n:]
		}
		return nv, true
	}
	if r := []rune(nv); len(r) > n {
		nv = string(r[:n])
	}
	return nv, true
}

type pairIdx struct{ i, j int }

func candidates(rows [][]string, sp *spec) ([]pairIdx, error) {
	n := len(rows)
	if len(sp.block) == 0 {
		if n*(n-1)/2 > sp.maxPairs {
			return nil, invalid("比べる組の数が max_pairs を超えています", CodeTooManyPairs)
		}
		out := make([]pairIdx, 0, n*(n-1)/2)
		for i := 0; i < n; i++ {
			for j := i + 1; j < n; j++ {
				out = append(out, pairIdx{i, j})
			}
		}
		return out, nil
	}
	seen := map[pairIdx]struct{}{}
	for _, b := range sp.block {
		buckets := map[string][]int{}
		for i, r := range rows {
			k, ok := blockKey(b.kind, cell(r, b.col), b.weight)
			if ok {
				buckets[k] = append(buckets[k], i)
			}
		}
		for _, idx := range buckets {
			for x := 0; x < len(idx); x++ {
				for y := x + 1; y < len(idx); y++ {
					seen[pairIdx{idx[x], idx[y]}] = struct{}{}
					if len(seen) > sp.maxPairs {
						return nil, invalid("比べる組の数が max_pairs を超えています", CodeTooManyPairs)
					}
				}
			}
		}
	}
	out := make([]pairIdx, 0, len(seen))
	for p := range seen {
		out = append(out, p)
	}
	sort.Slice(out, func(a, b int) bool {
		if out[a].i != out[b].i {
			return out[a].i < out[b].i
		}
		return out[a].j < out[b].j
	})
	return out, nil
}

type edge struct {
	i, j, score int
	per         []int
}

func prepare(rows [][]string, s string) (*spec, [][]string, []edge, error) {
	sp, err := parseSpec(s, "fields", "threshold", "block", "max_pairs")
	if err != nil {
		return nil, nil, nil, err
	}
	if len(rows) > 0 {
		w := 0
		for _, r := range rows {
			if len(r) > w {
				w = len(r)
			}
		}
		for _, f := range append(append([]field{}, sp.fields...), sp.block...) {
			if f.col > w {
				return nil, nil, nil, invalid("列の番号が表の幅を超えています", CodeColumnBeyondWidth)
			}
		}
	}
	norms := make([][]string, len(rows))
	for i, r := range rows {
		norms[i] = normRow(r, sp.fields)
	}
	cands, err := candidates(rows, sp)
	if err != nil {
		return nil, nil, nil, err
	}
	var edges []edge
	for _, p := range cands {
		sc, per := score(norms[p.i], norms[p.j], sp.fields)
		if sc >= sp.threshold {
			edges = append(edges, edge{p.i, p.j, sc, per})
		}
	}
	return sp, norms, edges, nil
}

// PairScore は 2 件の点数。
type PairScore struct {
	// Score は 0〜100 の点数。
	Score int
	// Columns は項目ごとの列（spec の fields の順）。
	Columns []int
	// Points は項目ごとの点。比べなかった項目は -1。
	Points []int
}

// Detail は項目ごとの点を「列:点」を , でつないだ文字列にする（比べなかった項目は「列:-」）。
func (p PairScore) Detail() string {
	parts := make([]string, len(p.Columns))
	for i, c := range p.Columns {
		v := "-"
		if p.Points[i] >= 0 {
			v = strconv.Itoa(p.Points[i])
		}
		parts[i] = strconv.Itoa(c) + ":" + v
	}
	return strings.Join(parts, ",")
}

// String は「点数|項目ごとの点」。
func (p PairScore) String() string { return fmt.Sprintf("%d|%s", p.Score, p.Detail()) }

// Pair は 1 件 a・b（文字列の並び）を spec（fields=列:種類:重み,…）で比べる。spec が不正なら *Error（KindInvalid）。
func Pair(a, b []string, s string) (PairScore, error) {
	r0, err := pairRaw(a, b, s)
	if err != nil {
		err = comcodes.Look(err, lookScorePair, a, b, s)
	}
	return r0, err
}

// pairRaw は Pair の本体（エラーの文に「見る引数」を付ける前）。
func pairRaw(a, b []string, s string) (PairScore, error) {
	sp, err := parseSpec(s, "fields")
	if err != nil {
		return PairScore{}, err
	}
	na := normRow(a, sp.fields)
	nb := normRow(b, sp.fields)
	sc, per := score(na, nb, sp.fields)
	cols := make([]int, len(sp.fields))
	for i, f := range sp.fields {
		cols[i] = f.col
	}
	return PairScore{Score: sc, Columns: cols, Points: per}, nil
}

// GroupRow は束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。
type GroupRow struct {
	Index, Cluster, Representative, RepresentativeScore, Partner, PartnerScore int
}

// List は結果の行（文字列の並び）にする。
func (r GroupRow) List() []string {
	v := []int{r.Index, r.Cluster, r.Representative, r.RepresentativeScore, r.Partner, r.PartnerScore}
	out := make([]string, len(v))
	for i, x := range v {
		out[i] = strconv.Itoa(x)
	}
	return out
}

// PairRow はしきい値以上だった組。A < B（件番号。1 始まり）。
type PairRow struct {
	A, B, Score int
	Detail      string
}

// List は結果の行（文字列の並び）にする。
func (r PairRow) List() []string {
	return []string{strconv.Itoa(r.A), strconv.Itoa(r.B), strconv.Itoa(r.Score), r.Detail}
}

// Group は表 rows の各件をまとまりに束ね、件番号の順に返す。spec・列・比べる組の数が不正なら *Error。
func Group(rows [][]string, s string) ([]GroupRow, error) {
	r0, err := groupRaw(rows, s)
	if err != nil {
		err = comcodes.Look(err, lookClusterGroup, rows, s)
	}
	return r0, err
}

// groupRaw は Group の本体（エラーの文に「見る引数」を付ける前）。
func groupRaw(rows [][]string, s string) ([]GroupRow, error) {
	sp, norms, edges, err := prepare(rows, s)
	if err != nil {
		return nil, err
	}
	n := len(rows)
	parent := make([]int, n)
	for i := range parent {
		parent[i] = i
	}
	find := func(x int) int {
		for parent[x] != x {
			parent[x] = parent[parent[x]]
			x = parent[x]
		}
		return x
	}
	type bestT struct{ score, other int }
	best := make([]*bestT, n)
	for _, e := range edges {
		ri, rj := find(e.i), find(e.j)
		if ri != rj {
			if ri < rj {
				parent[rj] = ri
			} else {
				parent[ri] = rj
			}
		}
		for _, ab := range [][2]int{{e.i, e.j}, {e.j, e.i}} {
			a, b := ab[0], ab[1]
			if best[a] == nil || e.score > best[a].score || (e.score == best[a].score && b < best[a].other) {
				best[a] = &bestT{e.score, b}
			}
		}
	}
	out := make([]GroupRow, n)
	for i := 0; i < n; i++ {
		rep := find(i)
		rs := 100
		if rep != i {
			rs, _ = score(norms[i], norms[rep], sp.fields)
		}
		row := GroupRow{i + 1, rep + 1, rep + 1, rs, 0, 0}
		if best[i] != nil {
			row.Partner, row.PartnerScore = best[i].other+1, best[i].score
		}
		out[i] = row
	}
	return out, nil
}

// Pairs は比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に返す。
func Pairs(rows [][]string, s string) ([]PairRow, error) {
	r0, err := pairsRaw(rows, s)
	if err != nil {
		err = comcodes.Look(err, lookClusterPairs, rows, s)
	}
	return r0, err
}

// pairsRaw は Pairs の本体（エラーの文に「見る引数」を付ける前）。
func pairsRaw(rows [][]string, s string) ([]PairRow, error) {
	sp, _, edges, err := prepare(rows, s)
	if err != nil {
		return nil, err
	}
	out := make([]PairRow, len(edges))
	for i, e := range edges {
		out[i] = PairRow{e.i + 1, e.j + 1, e.score, fmtPer(sp.fields, e.per)}
	}
	return out, nil
}
