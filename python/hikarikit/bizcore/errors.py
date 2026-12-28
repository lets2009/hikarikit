"""拡充の新しいモジュールのエラー。種類は RANGE・INVALID・PARSE（と表の形の PROTOCOL）。場所（where）を持てる。"""

import enum


class ErrorKind(enum.Enum):
    """エラーの種類。値は実行役の書き方（``!`` の後ろ）。"""

    #: 扱える範囲の外（金額・件数・日付など）
    RANGE = "RANGE"
    #: 値として意味をなさない（列挙の番号・負の人数・spec の誤り・表の欄の中身など）
    INVALID = "INVALID"
    #: 文字列を読み取れない（書き方の誤り。時刻・数の文字の読み取りなど）
    PARSE = "PARSE"
    #: 表（table）の引数の行の列の数が、関数の決まった形と違う（実行役の取り決めでは !PROTOCOL。docs/boundary-rules.md §2.1）
    PROTOCOL = "PROTOCOL"


class HikariKitError(ValueError):
    """拡充の新しいモジュールの例外。

    ``kind`` が種類、``where`` が場所（無ければ None）。実行役の取り決めでは ``!INVALID@where`` と書く
    （where が空文字でも ``@`` は付ける。None と空を区別する）。
    """

    def __init__(self, kind, message="", where=None, error_code=None):
        text = message or kind.value
        ValueError.__init__(self, "[%s] %s" % (error_code, text) if error_code else text)
        self.kind = kind
        self.where = where
        #: エラー番号（``HK-CSV-0001`` など。一覧は docs/error-codes.md）
        self.error_code = error_code

    @property
    def code(self):
        """実行役の書き方（``!RANGE``・``!INVALID@spec`` など）。"""
        return "!" + self.kind.value + ("@" + self.where if self.where is not None else "")


def range_error(message="範囲の外です", code=None):
    """範囲の外。**場所は付けない**（場所 @ は !INVALID だけ。docs/boundary-rules.md §1.2）。"""
    return HikariKitError(ErrorKind.RANGE, message, None, code)


def invalid(where=None, message="不正な値です", code=None):
    return HikariKitError(ErrorKind.INVALID, message + ("（%s）" % where if where else ""), where, code)


def parse_error(message="読み取れません", where=None, code=None):
    return HikariKitError(ErrorKind.PARSE, message, where, code)


def shape_error(message="表の列の数が違います"):
    return HikariKitError(ErrorKind.PROTOCOL, message)
