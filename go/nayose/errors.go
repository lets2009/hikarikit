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
}

// Error はエラーの文を返す。
func (e *Error) Error() string { return e.Message }

func invalid(msg string) error { return &Error{Kind: KindInvalid, Message: msg} }

// KindOf は err の種類を返す。*Error でなければ 0。
func KindOf(err error) Kind {
	var e *Error
	if errors.As(err, &e) {
		return e.Kind
	}
	return 0
}
