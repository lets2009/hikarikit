// Package reconciletotals は移行の照合モジュール（ハッシュ・合計・コントロールトータルの前後の突き合わせ）。
// 列・行・表のハッシュ（SHA-256 ベース）、合計（小数も正確に）、コントロールトータル、前後の突き合わせ。移行・変換モジュール（migrate）の部品を使う。
// 仕様は 説明書_データ移行モジュール.md、手本は Python 版 python/hikarikit/reconcile_totals/。
package reconciletotals
