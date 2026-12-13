// Package hktime は時刻モジュール（time）: 時刻（HH:MM。00:00〜47:59）の読み書き・時間（分）の換算・日時の足し引き。
//
// フォルダ名は time（モジュールの id）、パッケージ名は標準の time と紛れないよう hktime。
// 共通部品（bizcore）と日付の計算（dates_calc）に依存する。仕様は docs/time.md・docs/time-design.md、手本は Python 版 python/hikarikit/time/。
package hktime
