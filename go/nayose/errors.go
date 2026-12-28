package nayose

import "errors"

// Kind はエラーの種類。
type Kind int

const (
	// KindInvalid は flags・corpMode が範囲外のとき（INVALID）。
	KindInvalid Kind = iota + 1
)

// String は "INVALID" を返す。
func (k Kind) String() string {
	if k == KindInvalid {
		return "INVALID"
	}
	return "UNKNOWN"
}

// Error は名寄せモジュールのエラー。
type Error struct {
	Kind    Kind
	Message string
	Code    string
}

// Error はエラーの文を返す。番号があれば、文の先頭に「[HK-LAW-0012] 」が付いている。
func (e *Error) Error() string { return e.Message }

// ErrorCode はエラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。番号が無ければ空文字。
func (e *Error) ErrorCode() string { return e.Code }

// invalid は不正な値のエラー。code はエラー番号で、文の先頭にも付ける。
func invalid(msg, code string) error {
	if code != "" {
		msg = "[" + code + "] " + msg
	}
	return &Error{Kind: KindInvalid, Message: msg, Code: code}
}

// KindOf は err の種類を返す。*Error でなければ 0。
func KindOf(err error) Kind {
	var e *Error
	if errors.As(err, &e) {
		return e.Kind
	}
	return 0
}
