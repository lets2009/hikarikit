package dates

import (
	"fmt"
	"time"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	// HolidayMinYear は祝日を扱える最初の年。
	HolidayMinYear = 1955
	// HolidayMaxYear は祝日を扱える最後の年。
	HolidayMaxYear = 2099
)

var (
	furikaeStart = ymd(1973, 4, 12)
	kokuminStart = ymd(1985, 12, 27)
	law2007      = ymd(2007, 1, 1)
)

// HolidayName は祝日・休日の名称。祝日でなければ空文字列。
// 1955-01-01〜2099-12-31 を扱い、範囲外は RANGE。
//
// 1955 年から内閣府の公表済みの年までは内閣府「国民の祝日」CSV と全日照合済み。
// それより先は現行法と春分・秋分の近似式による予測。
// 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
func HolidayName(date time.Time) (string, error) {
	r0, err := holidayNameRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookHolidaysNameOf, date)
	}
	return r0, err
}

// holidayNameRaw は HolidayName の本体（エラーの文に「見る引数」を付ける前）。
func holidayNameRaw(date time.Time) (string, error) {
	date = day(date)
	if date.Year() < HolidayMinYear || date.Year() > HolidayMaxYear {
		return "", newErr(KindRange, fmt.Sprintf("祝日は %d〜%d 年だけ扱えます",
			HolidayMinYear, HolidayMaxYear), CodeHolidayYearOutOfRange)
	}
	if name := national(date); name != "" {
		return name, nil
	}
	// 振替休日（2007 年以降）
	if !date.Before(plusDays(law2007, 1)) {
		for k := plusDays(date, -1); national(k) != ""; k = plusDays(k, -1) {
			if k.Weekday() == time.Sunday && !k.Before(law2007) {
				return "休日", nil
			}
		}
	}
	// 振替休日（1973〜2006 年）
	prev := plusDays(date, -1)
	if !prev.Before(furikaeStart) && prev.Before(law2007) &&
		prev.Weekday() == time.Sunday && national(prev) != "" {
		return "休日", nil
	}
	// 国民の休日
	if !date.Before(kokuminStart) && national(prev) != "" && national(plusDays(date, 1)) != "" {
		if !date.Before(law2007) || date.Weekday() != time.Sunday {
			return "休日", nil
		}
	}
	return "", nil
}

// IsHoliday は祝日・休日なら true。範囲外は RANGE。
func IsHoliday(date time.Time) (bool, error) {
	r0, err := isHolidayRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookHolidaysIsHoliday, date)
	}
	return r0, err
}

// isHolidayRaw は IsHoliday の本体（エラーの文に「見る引数」を付ける前）。
func isHolidayRaw(date time.Time) (bool, error) {
	name, err := HolidayName(date)
	return name != "", err
}

// nthMonday は y 年 m 月の第 n 月曜日の日。
func nthMonday(y, m, n int) int {
	wd := int(ymd(y, m, 1).Weekday()) // 日曜=0
	return 1 + (1-wd+7)%7 + 7*(n-1)
}

// vernalEquinox は春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。
// 係数を 100 万倍した整数で計算する（浮動小数点は使わない）。
func vernalEquinox(y int) int {
	if y <= 1979 {
		return (20_835_700 + 242_194*(y-1980) - 1_000_000*((y-1983)/4)) / 1_000_000
	}
	return (20_843_100 + 242_194*(y-1980) - 1_000_000*((y-1980)/4)) / 1_000_000
}

// autumnalEquinox は秋分日（vernalEquinox と同じ整数計算）。
func autumnalEquinox(y int) int {
	if y <= 1979 {
		return (23_258_800 + 242_194*(y-1980) - 1_000_000*((y-1983)/4)) / 1_000_000
	}
	return (23_248_800 + 242_194*(y-1980) - 1_000_000*((y-1980)/4)) / 1_000_000
}

// national は国民の祝日（振替休日・国民の休日を除く）。祝日でない日と範囲外の年は空文字列。
func national(date time.Time) string {
	y := date.Year()
	if y < HolidayMinYear || y > HolidayMaxYear {
		return ""
	}
	d := date.Day()
	switch int(date.Month()) {
	case 1:
		if d == 1 {
			return "元日"
		}
		if (y <= 1999 && d == 15) || (y > 1999 && d == nthMonday(y, 1, 2)) {
			return "成人の日"
		}
	case 2:
		if d == 11 && y >= 1967 {
			return "建国記念の日"
		}
		if d == 23 && y >= 2020 {
			return "天皇誕生日"
		}
		if y == 1989 && d == 24 {
			return "大喪の礼"
		}
	case 3:
		if d == vernalEquinox(y) {
			return "春分の日"
		}
	case 4:
		if d == 29 {
			if y <= 1988 {
				return "天皇誕生日"
			} else if y <= 2006 {
				return "みどりの日"
			}
			return "昭和の日"
		}
		if y == 1959 && d == 10 {
			return "結婚の儀"
		}
	case 5:
		if d == 3 {
			return "憲法記念日"
		}
		if d == 4 && y >= 2007 {
			return "みどりの日"
		}
		if d == 5 {
			return "こどもの日"
		}
		if y == 2019 && d == 1 {
			return "休日（祝日扱い）"
		}
	case 6:
		if y == 1993 && d == 9 {
			return "結婚の儀"
		}
	case 7:
		if y == 2020 {
			if d == 23 {
				return "海の日"
			} else if d == 24 {
				return "スポーツの日"
			}
			return ""
		}
		if y == 2021 {
			if d == 22 {
				return "海の日"
			} else if d == 23 {
				return "スポーツの日"
			}
			return ""
		}
		if y >= 1996 && y <= 2002 && d == 20 {
			return "海の日"
		}
		if y >= 2003 && d == nthMonday(y, 7, 3) {
			return "海の日"
		}
	case 8:
		if y == 2020 {
			if d == 10 {
				return "山の日"
			}
			return ""
		}
		if y == 2021 {
			if d == 8 {
				return "山の日"
			}
			return ""
		}
		if y >= 2016 && d == 11 {
			return "山の日"
		}
	case 9:
		if d == autumnalEquinox(y) {
			return "秋分の日"
		}
		if y >= 1966 && y <= 2002 && d == 15 {
			return "敬老の日"
		}
		if y >= 2003 && d == nthMonday(y, 9, 3) {
			return "敬老の日"
		}
	case 10:
		if y == 2020 || y == 2021 {
			break // 五輪の年は 7 月へ移動
		}
		if y >= 1966 && y <= 1999 && d == 10 {
			return "体育の日"
		}
		if y >= 2000 && d == nthMonday(y, 10, 2) {
			if y <= 2018 {
				return "体育の日"
			} else if y == 2019 {
				return "体育の日（スポーツの日）"
			}
			return "スポーツの日"
		}
		if y == 2019 && d == 22 {
			return "休日（祝日扱い）"
		}
	case 11:
		if d == 3 {
			return "文化の日"
		}
		if d == 23 {
			return "勤労感謝の日"
		}
		if y == 1990 && d == 12 {
			return "即位礼正殿の儀"
		}
	default: // 12 月
		if d == 23 && y >= 1989 && y <= 2018 {
			return "天皇誕生日"
		}
	}
	return ""
}
