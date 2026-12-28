"""spec（``名前=値;名前=値``）の読み取り。拡充の新しいモジュールはすべてこの決まりで読む（docs/porting-guide-4.md §3）。

決まり:
  - 空の文字列は空の指定。要素は ``;`` で区切る。空の要素（``;;``・末尾の ``;``）は読み飛ばす。空白は取り除かない（値の一部）。
  - ``=`` の無い要素・名前が空の要素は ``!INVALID@spec``。
  - 知らない名前・同じ名前が 2 回は ``!INVALID@名前``。
  - 値の誤り（数の形・範囲）・必須の名前が無いときは ``!INVALID@名前``。
  - 数は ASCII の数字だけ（``-?[0-9]+``・18 桁まで。小数は ``-?[0-9]+(\\.[0-9]+)?``）。
"""

from . import error_codes as ec
from .errors import invalid
from .num import parse_ascii_int

_MISSING = object()


def parse_spec(text, allowed, required=(), where="spec"):
    """spec を {名前: 値の文字列} にする（名前の並びは書いた順）。"""
    out = {}
    if text:
        for part in text.split(";"):
            if part == "":
                continue
            name, eq, value = part.partition("=")
            if not eq or name == "":
                raise invalid(where, "spec の書き方が不正です", ec.SPEC_SYNTAX)
            if name not in allowed or name in out:
                raise invalid(name, "spec の名前が不正です", ec.SPEC_UNKNOWN_NAME)
            out[name] = value
    for name in required:
        if name not in out:
            raise invalid(name, "spec に必要な名前がありません", ec.SPEC_MISSING_NAME)
    return out


def spec_int(spec, name, lo=None, hi=None, default=_MISSING, range_is_error=False):
    """spec の整数。無ければ default（default が無ければ !INVALID@名前）。形・範囲の誤りは !INVALID@名前
    （range_is_error なら hi を超えたときだけ !RANGE）。"""
    if name not in spec:
        if default is _MISSING:
            raise invalid(name, "spec に必要な名前がありません", ec.SPEC_MISSING_NAME)
        return default
    return parse_ascii_int(spec[name], lo, hi, where=name, range_is_error=range_is_error)
