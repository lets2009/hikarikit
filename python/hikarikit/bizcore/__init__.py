"""拡充の新しいモジュールが共有する部品（端数処理・muldiv・小数・spec・表・エラー）。

拡充（2026-12 以降）の業務モジュール（time・kintai・allocate・stats・shaho など）は、端数処理・途中が 64 ビットを超える
掛け算と割り算（``muldiv``）・小数の文字列の読み書き・``spec``（``名前=値;…``）の読み取り・表の形の確かめを、すべてここの部品で行う。
モジュールごとに同じ部品を書き散らさない（言語ごとに答えがずれないように。docs/boundary-rules.md §3.3a・docs/porting-guide-4.md）。

浮動小数点は使わない。外部ライブラリは使わない。Python 3.9 以上。
"""

from .errors import ErrorKind, HikariKitError, invalid, parse_error, range_error, shape_error
from .num import (INT32_MAX, INT32_MIN, INT64_MAX, INT64_MIN, HALF_DOWN, HALF_EVEN, HALF_UP, ROUND_DOWN, ROUND_UP,
                  check_i64, check_long_arg, check_round_mode, isqrt, is_ascii_digits, muldiv, parse_ascii_int,
                  round_div)
from .decimal import format_decimal, parse_decimal, parse_decimal_parts
from .spec import parse_spec, spec_int
from .table import need_columns, fullwidth_ascii_to_half

__all__ = [
    "ErrorKind", "HikariKitError", "invalid", "parse_error", "range_error", "shape_error",
    "INT32_MAX", "INT32_MIN", "INT64_MAX", "INT64_MIN", "ROUND_DOWN", "HALF_UP", "ROUND_UP", "HALF_EVEN", "HALF_DOWN",
    "check_i64", "check_long_arg", "check_round_mode", "isqrt", "is_ascii_digits", "muldiv", "parse_ascii_int",
    "round_div",
    "format_decimal", "parse_decimal", "parse_decimal_parts",
    "parse_spec", "spec_int",
    "need_columns", "fullwidth_ascii_to_half",
]
