package dates

import (
	"fmt"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// Adjust は休みの日を営業日に寄せる方法。
type Adjust int

const (
	// AdjustNone は寄せない。
	AdjustNone Adjust = iota
	// AdjustFollowing は翌営業日。
	AdjustFollowing
	// AdjustPreceding は前営業日。
	AdjustPreceding
	// AdjustModifiedFollowing は翌営業日。ただし月をまたぐなら前営業日。
	AdjustModifiedFollowing
	// AdjustModifiedPreceding は前営業日。ただし月をまたぐなら翌営業日。
	AdjustModifiedPreceding
)

// AdjustOfCode は C 版などの番号（0〜4）から寄せ方を得る。範囲外は INVALID。
func AdjustOfCode(code int) (Adjust, error) {
	if code < 0 || code > int(AdjustModifiedPreceding) {
		return AdjustNone, newErr(KindInvalid, fmt.Sprintf("寄せ方の番号が不正です: %d", code), comcodes.CodeBadEnum)
	}
	return Adjust(code), nil
}
