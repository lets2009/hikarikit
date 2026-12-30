// Package validate は値の検査（クレンジング）モジュール: 値の形・検査の定義による表の検査・重複・参照・列の間・合計の照合。
//
// 依存は bizcore・migrate（数のゆれの読み取りなどの部品）・dates_text・dates_calc・既存の number。仕様は 説明書_入力の検査モジュール.md、
// 手本は Python 版 python/hikarikit/validate/。
package validate
