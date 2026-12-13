package money

import "errors"

// Kind はエラーの種類。
type Kind int

const (
	// KindInvalid は範囲外の金額・不正な税率や端数処理の指定（INVALID）。
	KindInvalid Kind = iota + 1
)

// String は "INVALID" を返す。
func (k Kind) String() string {
	if k == KindInvalid {
		return "INVALID"
	}
	return "UNKNOWN"
}

// Error は金額モジュールのエラー。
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
