package tsugo

import (
	"regexp"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

const amountMax = int64(1000000000000000)

var (
	reMax   = regexp.MustCompile(`^[1-9][0-9]{0,2}$`)
	reTolC  = regexp.MustCompile(`^(0|[1-9][0-9]{0,14})$`)
	reLimit = regexp.MustCompile(`^[1-9][0-9]{0,11}$`)
)

// Find は amounts（金額の並び）から、合計が target（±tol）になる組み合わせを 1 つ探し、
// 件番号（1 始まり・昇順）を返す。見つからなければ空。spec は「max=…;tol=…;limit=…」（省略可）。
// spec が不正、金額が 0〜10^15 の外のときは *Error（KindInvalid）。
func Find(amounts []int64, target int64, spec string) ([]int, error) {
	r0, err := findRaw(amounts, target, spec)
	if err != nil {
		err = comcodes.Look(err, lookCombinationFind, amounts, target, spec)
	}
	return r0, err
}

// findRaw は Find の本体（エラーの文に「見る引数」を付ける前）。
func findRaw(amounts []int64, target int64, spec string) ([]int, error) {
	mx, tol, limit := 5, int64(0), int64(1000000)
	if spec != "" {
		seen := map[string]bool{}
		for _, part := range strings.Split(spec, ";") {
			i := strings.IndexByte(part, '=')
			if i < 0 {
				return nil, invalid("spec は 名前=値 を ; でつなぐ", CodeSpecSyntax)
			}
			name, v := part[:i], part[i+1:]
			switch {
			case name == "max" && !seen[name] && reMax.MatchString(v):
				mx, _ = strconv.Atoi(v)
			case name == "tol" && !seen[name] && reTolC.MatchString(v):
				tol, _ = strconv.ParseInt(v, 10, 64)
			case name == "limit" && !seen[name] && reLimit.MatchString(v):
				limit, _ = strconv.ParseInt(v, 10, 64)
			default:
				return nil, invalid("spec が不正です: "+part, CodeBadFindSpec)
			}
			seen[name] = true
		}
		if mx > 100 {
			return nil, invalid("max は 1〜100", CodeMaxTooLarge)
		}
	}
	if target < 0 || target > amountMax {
		return nil, invalid("金額は 0〜10^15", CodeAmountOutOfRange)
	}
	for _, a := range amounts {
		if a < 0 || a > amountMax {
			return nil, invalid("金額は 0〜10^15", CodeAmountOutOfRange)
		}
	}
	n := len(amounts)
	top := mx
	if n < top {
		top = n
	}
	var examined int64
	for k := 1; k <= top; k++ {
		idx := make([]int, k)
		for i := range idx {
			idx[i] = i
		}
		for {
			examined++
			var total int64
			for _, i := range idx {
				total += amounts[i]
			}
			d := total - target
			if d < 0 {
				d = -d
			}
			if d <= tol {
				out := make([]int, k)
				for i, x := range idx {
					out[i] = x + 1
				}
				return out, nil
			}
			if examined >= limit {
				return []int{}, nil
			}
			p := k - 1
			for p >= 0 && idx[p] == n-k+p {
				p--
			}
			if p < 0 {
				break
			}
			idx[p]++
			for q := p + 1; q < k; q++ {
				idx[q] = idx[q-1] + 1
			}
		}
	}
	return []int{}, nil
}
