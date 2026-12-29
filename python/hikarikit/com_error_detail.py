"""エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用）。

公開の関数の出入口に付ける。エラー番号から見る引数を選び、``（引数 taxable_income: 負の数）`` を文の末尾に足す。
金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。区分の番号・日数・桁数・年などは値を書く。
指定の書き方は ``tools/error_look.py``、書く形は ``docs/error-detail.md``。
"""

import functools
import inspect


def shape(value, show):
    """値の書き方。show が真なら値、偽なら形だけ。"""
    if value is None:
        return "値なし"
    if isinstance(value, bool):
        return ("true" if value else "false") if show else "値"
    if isinstance(value, int):
        return str(value) if show else "負の数" if value < 0 else "0" if value == 0 else "%d 桁の数" % len(str(value))
    if isinstance(value, str):
        return "%d 文字" % len(value) if value else "空の文字列"
    if isinstance(value, (bytes, bytearray)):
        return "%d バイト" % len(value)
    if hasattr(value, "year"):
        return "日付"
    return "%d 件" % len(value) if hasattr(value, "__len__") else "値"


def detail(spec, code, args, where=None):
    """足す文（見る引数が分からなければ空文字）。候補が 2 つ以上でも、エラーの場所が引数の名前（``table:3`` など）ならその 1 つにする。"""
    head, _, tail = spec.partition("|")
    at = dict(x.split("=") for x in tail.split(" ")).get(code)
    if at is None:
        return ""
    names, out, idx = head.split(","), [], [int(x) for x in at.split(".")]
    if isinstance(where, str):
        idx = [i for i in idx if names[i].rstrip("=-") == where.split(":")[0]] or idx
    for i in idx:
        n = names[i]
        out.append(n[:-1] if n[-1] == "-" else "%s: %s" % (n.rstrip("="), shape(args[i], n[-1] == "=")))
    return "（引数 %s）" % "、".join(out)


def look(spec):
    """公開の関数に付ける。中で別の公開の関数を呼んでいても、いちばん外側（利用者が呼んだ関数）の引数で書き直す。"""
    def deco(fn):
        @functools.wraps(fn)
        def call(*args, **kwargs):
            try:
                return fn(*args, **kwargs)
            except ValueError as e:
                code = getattr(e, "error_code", None)
                if code and e.args and isinstance(e.args[0], str):
                    b = inspect.signature(fn).bind(*args, **kwargs)
                    b.apply_defaults()
                    vals = [v for k, v in b.arguments.items() if k != "self"]
                    e.args = (e.args[0].split("（引数 ")[0] + detail(spec, code, vals, getattr(e, "where", None)),) + e.args[1:]
                raise
        return call
    return deco
