package dates

import (
	"time"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// Age は基準日 on 時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
// 基準日が生年月日より前なら INVALID。
func Age(birth, on time.Time) (int, error) {
	r0, err := ageRaw(birth, on)
	if err != nil {
		err = comcodes.Look(err, lookAgesAge, birth, on)
	}
	return r0, err
}

// ageRaw は Age の本体（エラーの文に「見る引数」を付ける前）。
func ageRaw(birth, on time.Time) (int, error) {
	birth, on = day(birth), day(on)
	if on.Before(birth) {
		return 0, newErr(KindInvalid, "基準日が生年月日より前です", CodeBaseBeforeBirth)
	}
	age := on.Year() - birth.Year()
	if md(on) < md(birth) {
		age--
	}
	return age, nil
}

// SchoolEntryYear は小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる。
func SchoolEntryYear(birth time.Time) int {
	birth = day(birth)
	if md(birth) <= 401 {
		return birth.Year() + 6
	}
	return birth.Year() + 7
}
