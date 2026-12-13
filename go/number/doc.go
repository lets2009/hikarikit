// Package number は、番号の定番処理を提供する（検査用数字・電話番号と郵便番号の整形・公的コード）。
//
// IsValid* は形式の検査だけを行い（実在するかは分からない）、不正な入力は false を返す。
// *CheckDigit は検査用数字を計算し、不正な入力には *Error を返す。
package number
