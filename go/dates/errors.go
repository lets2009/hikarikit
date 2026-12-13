package dates

import "errors"

// Kind はエラーの種類。
type Kind int

const (
	// KindRange は対応範囲の外（RANGE）。
	KindRange Kind = iota + 1
	// KindInvalid は存在しない日付・元号の期間外・不正な引数（INVALID）。
	KindInvalid
	// KindParse は文字列を読み取れない（PARSE）。
	KindParse
)

// String は "RANGE"・"INVALID"・"PARSE" を返す。
func (k Kind) String() string {
	switch k {
	case KindRange:
		return "RANGE"
	case KindInvalid:
		return "INVALID"
	case KindParse:
		return "PARSE"
	}
	return "UNKNOWN"
}

// Error は日付モジュールのエラー。
type Error struct {
	Kind    Kind
	Message string
}

// Error はエラーの文を返す。
func (e *Error) Error() string { return e.Message }

// KindName は種類の名前（RANGE・INVALID・PARSE）。dates を import せずに種類を調べる口（テストの部品・実行役が使う）。
func (e *Error) KindName() string { return e.Kind.String() }

func newErr(k Kind, msg string) error { return &Error{Kind: k, Message: msg} }

// KindOf は err の種類を返す。*Error でなければ 0。
func KindOf(err error) Kind {
	var e *Error
	if errors.As(err, &e) {
		return e.Kind
	}
	return 0
}
