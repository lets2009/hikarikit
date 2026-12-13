// Package datescalendar は会社のカレンダー（ディレクトリは dates_calendar）。
//
// 文字で書いた定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす／営業時間で期限を求める／
// 祝日の一覧。定義の誤りは場所つきの INVALID（*CalendarError の Where。実行役では !INVALID@場所）。
// 祝日を使う定義（holiday=jp・base が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。
// 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
// 日付は time.Time（年月日だけ）、日時は "YYYY-MM-DD HH:MM" の文字列。依存は dates_calc だけ。
package datescalendar
