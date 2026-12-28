package bizcore

import "errors"

// Kind はエラーの種類。
type Kind int

const (
	// KindRange は扱える範囲の外（金額・件数・日付など）。
	KindRange Kind = iota + 1
	// KindInvalid は値として意味をなさない（列挙の番号・負の人数・spec の誤り・表の欄の中身など）。
	KindInvalid
	// KindParse は文字列を読み取れない（時刻・数の書き方など）。
	KindParse
	// KindProtocol は表の引数の行の列の数が、関数の決まった形と違う（実行役では !PROTOCOL）。
	KindProtocol
)

// String は "RANGE"・"INVALID"・"PARSE"・"PROTOCOL"。
func (k Kind) String() string {
	switch k {
	case KindRange:
		return "RANGE"
	case KindInvalid:
		return "INVALID"
	case KindParse:
		return "PARSE"
	case KindProtocol:
		return "PROTOCOL"
	}
	return "UNKNOWN"
}

// Error は拡充の新しいモジュールのエラー。Where が場所（nil なら無し。空文字と区別する）。
// 実行役の書き方は Code（!INVALID@spec など）。エラー番号は ErrorCode（Code は実行役の書き方なので、フィールドは ErrCode）。
type Error struct {
	Kind    Kind
	Message string
	Where   *string
	ErrCode string
}

// Error はエラーの文を返す。番号があれば、文の先頭に「[HK-CSV-0001] 」が付いている。
func (e *Error) Error() string { return e.Message }

// ErrorCode はエラー番号（`HK-CSV-0001` など。一覧は docs/error-codes.md）。番号が無ければ空文字。
func (e *Error) ErrorCode() string { return e.ErrCode }

// newError はエラーを作る。番号（code の先頭。省略なら無し）は、文の先頭にも付ける。
func newError(kind Kind, where *string, msg string, code []string) error {
	e := &Error{Kind: kind, Message: msg, Where: where}
	if len(code) > 0 && code[0] != "" {
		e.ErrCode = code[0]
		e.Message = "[" + code[0] + "] " + msg
	}
	return e
}

// Code は実行役の書き方（!RANGE・!INVALID@場所 など）。
func (e *Error) Code() string {
	if e.Where != nil {
		return "!" + e.Kind.String() + "@" + *e.Where
	}
	return "!" + e.Kind.String()
}

// W は場所（文字列）へのポインタを返す。
func W(s string) *string { return &s }

// RangeErr は範囲の外（場所は付けない）。code はエラー番号（省略できる）。
func RangeErr(msg string, code ...string) error { return newError(KindRange, nil, msg, code) }

// Range は既定の文の範囲の外。
func Range(code ...string) error { return RangeErr("範囲の外です", code...) }

// Invalid は場所なしの INVALID。code はエラー番号（省略できる）。
func Invalid(msg string, code ...string) error { return newError(KindInvalid, nil, msg, code) }

// InvalidAt は場所つきの INVALID（where が nil なら場所なし）。code はエラー番号（省略できる）。
func InvalidAt(where *string, msg string, code ...string) error {
	if where != nil && *where != "" {
		msg += "（" + *where + "）"
	}
	return newError(KindInvalid, where, msg, code)
}

// InvalidW は場所つき（文字列）の INVALID。code はエラー番号（省略できる）。
func InvalidW(where, msg string, code ...string) error { return InvalidAt(&where, msg, code...) }

// ParseErr は読み取れない（PARSE。場所は付けない）。code はエラー番号（省略できる）。
func ParseErr(msg string, code ...string) error { return newError(KindParse, nil, msg, code) }

// ShapeErr は表の列の数の誤り（PROTOCOL。番号は付けない）。
func ShapeErr(msg string) error { return &Error{Kind: KindProtocol, Message: msg} }

// AsError は err が *Error ならそれを返す。
func AsError(err error) (*Error, bool) {
	var e *Error
	if errors.As(err, &e) {
		return e, true
	}
	return nil, false
}

// KindOf は err の種類（*Error でなければ 0）。
func KindOf(err error) Kind {
	if e, ok := AsError(err); ok {
		return e.Kind
	}
	return 0
}

// CodeOf は err が *Error なら実行役の書き方を返す。
func CodeOf(err error) (string, bool) {
	if e, ok := AsError(err); ok {
		return e.Code(), true
	}
	return "", false
}
