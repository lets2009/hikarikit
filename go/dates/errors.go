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
	Code    string
}

// Error はエラーの文を返す。番号があれば、文の先頭に「[HK-DATE-0001] 」が付いている。
func (e *Error) Error() string { return e.Message }

// ErrorCode はエラー番号（`HK-DATE-0001` など。一覧は docs/error-codes.md）。番号が無ければ空文字。
func (e *Error) ErrorCode() string { return e.Code }

// KindName は種類の名前（RANGE・INVALID・PARSE）。dates を import せずに種類を調べる口（テストの部品・実行役が使う）。
func (e *Error) KindName() string { return e.Kind.String() }

// NewError はエラーを作る。code はエラー番号（省略できる）で、文の先頭にも付ける。
func NewError(k Kind, msg string, code ...string) error {
	e := &Error{Kind: k, Message: msg}
	if len(code) > 0 && code[0] != "" {
		e.Code = code[0]
		e.Message = "[" + code[0] + "] " + msg
	}
	return e
}

func newErr(k Kind, msg string, code string) error { return NewError(k, msg, code) }

// KindOf は err の種類を返す。*Error でなければ 0。
func KindOf(err error) Kind {
	var e *Error
	if errors.As(err, &e) {
		return e.Kind
	}
	return 0
}
