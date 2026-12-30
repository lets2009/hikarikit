"""CSV・TSV・Excel のセル番地（説明書_CSVモジュール.md）。標準ライブラリの csv モジュールも浮動小数点も使わない。

表は「行 × 文字列の列」のリスト。区切り delim: 0 ``,``・1 タブ・2 ``;``・3 ``|``。
エラーは ``hikarikit.bizcore.HikariKitError``。
"""

from .. import com_error_codes as com
from ..bizcore import invalid, parse_error, range_error
from . import error_codes as ec
from . import error_codes as ek
from ..com_error_detail import look

DELIMS = {0: ",", 1: "\t", 2: ";", 3: "|"}
MAX_COL = 16384          # Excel の列の数（XFD）
MAX_ROW = 1048576        # Excel の行の数
MAX_RECORDS = 1000000
NEWLINES = {0: "\r\n", 1: "\n", 2: "\r"}
BOM = "﻿"


def _delim(d):
    if d not in DELIMS:
        raise invalid(message="区切りの番号が不正です", code=com.BAD_ENUM)
    return DELIMS[d]


def _digits(t):
    return t != "" and all("0" <= c <= "9" for c in t)


def _is_plain_number(s):
    t = s[1:] if s[:1] == "-" else s
    if t == "":
        return False
    if "." in t:
        a, _, b = t.partition(".")
        return _digits(a) and _digits(b)
    return _digits(t)


def _quote(s, d, mode):
    if mode not in (0, 1, 2):
        raise invalid(message="引用の番号が不正です", code=com.BAD_ENUM)
    need = d in s or '"' in s or "\r" in s or "\n" in s
    if mode == 1:
        need = True
    elif mode == 2:
        need = need or not (s == "" or _is_plain_number(s))
    return '"' + s.replace('"', '""') + '"' if need else s


def _parse_records(text, d):
    """text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字。"""
    recs = []
    i, n = 0, len(text)
    while i < n:
        row = []
        while True:
            if i < n and text[i] == '"':
                i += 1
                buf = []
                while True:
                    if i >= n:
                        raise parse_error("引用符が閉じていません", code=ec.UNCLOSED_QUOTE)
                    c = text[i]
                    if c == '"':
                        if i + 1 < n and text[i + 1] == '"':
                            buf.append('"')
                            i += 2
                            continue
                        i += 1
                        break
                    buf.append(c)
                    i += 1
                row.append("".join(buf))
                if i < n and text[i] not in (d, "\r", "\n"):
                    raise parse_error("閉じ引用符のあとに余計な文字があります", code=ec.TEXT_AFTER_QUOTE)
            else:
                j = i
                while j < n and text[j] != d and text[j] != "\r" and text[j] != "\n":
                    j += 1
                row.append(text[i:j])
                i = j
            if i < n and text[i] == d:
                i += 1
                if i >= n:
                    row.append("")
                    break
                continue
            break
        recs.append(row)
        if len(recs) > MAX_RECORDS:
            raise range_error("行が多すぎます", ec.TOO_MANY_RECORDS)
        if i < n:
            if text[i] == "\r":
                i += 2 if text[i + 1:i + 2] == "\n" else 1
            else:
                i += 1
    return recs


def _sheet_parse(text, delim, bom):
    d = _delim(delim)
    if bom and text[:1] == BOM:
        text = text[1:]
    return _parse_records(text, d)


class Line:
    """項目と 1 件（1 行）の読み書き。quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む。"""

    @staticmethod
    @look(ek.LOOK_LINE_QUOTE_FIELD)
    def quote_field(s, delim, mode):
        """項目を書く（区切り・``"``・CR・LF を含むときは ``"`` で囲み、中の ``"`` は 2 つにする）。"""
        return _quote(s, _delim(delim), mode)

    @staticmethod
    def neutralize_formula(s, allow_numbers):
        """表計算で式として実行されうる先頭（``= + - @`` タブ CR）の前に ``'`` を付ける。allow_numbers なら ``-12.5`` のような数はそのまま。"""
        if s != "" and s[0] in "=+-@\t\r":
            if allow_numbers and _is_plain_number(s):
                return s
            return "'" + s
        return s

    @staticmethod
    @look(ek.LOOK_LINE_PARSE_RECORD)
    def parse_record(text, delim):
        """1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE。"""
        d = _delim(delim)
        recs = _parse_records(text, d)
        if len(recs) != 1:
            raise parse_error("1 件ではありません", code=ec.NOT_ONE_RECORD)
        return recs

    @staticmethod
    @look(ek.LOOK_LINE_FORMAT_RECORD)
    def format_record(table, delim, mode):
        """1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）。"""
        d = _delim(delim)
        if len(table) != 1:
            raise invalid(message="1 行ではありません", code=ec.NOT_ONE_ROW)
        return d.join(_quote(c, d, mode) for c in table[0])


class Sheet:
    """CSV 全体の読み書き。"""

    @staticmethod
    @look(ek.LOOK_SHEET_PARSE)
    def parse(text, delim, bom):
        """CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE。"""
        return _sheet_parse(text, delim, bom)

    @staticmethod
    @look(ek.LOOK_SHEET_FORMAT)
    def format(table, delim, newline, mode, flags):
        """表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）。"""
        d = _delim(delim)
        if newline not in NEWLINES:
            raise invalid(message="改行の番号が不正です", code=com.BAD_ENUM)
        if flags < 0 or flags > 3:
            raise invalid(message="flags が不正です", code=ec.BAD_FLAGS)
        nl = NEWLINES[newline]
        body = nl.join(d.join(_quote(c, d, mode) for c in row) for row in table)
        if flags & 2 and table:
            body += nl
        return (BOM if flags & 1 else "") + body

    @staticmethod
    def detect_delimiter(text):
        """区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）。"""
        if text[:1] == BOM:
            text = text[1:]
        counts = {0: 0, 1: 0, 2: 0, 3: 0}
        inq = False
        i = 0
        while i < len(text):
            c = text[i]
            if c == '"':
                if inq and text[i + 1:i + 2] == '"':
                    i += 2
                    continue
                inq = not inq
            elif not inq:
                if c in "\r\n":
                    if any(counts.values()):
                        break
                else:
                    for k, dc in DELIMS.items():
                        if c == dc:
                            counts[k] += 1
            i += 1
        best, bc = 0, counts[0]
        for k in (1, 2, 3):
            if counts[k] > bc:
                best, bc = k, counts[k]
        return best

    @staticmethod
    @look(ek.LOOK_SHEET_RECORD_COUNT)
    def record_count(text, delim):
        """件数（BOM は読み飛ばす）。"""
        return len(_sheet_parse(text, delim, True))

    @staticmethod
    @look(ek.LOOK_SHEET_COLUMN_COUNTS)
    def column_counts(text, delim):
        """各行の項目の数。"""
        return [len(r) for r in _sheet_parse(text, delim, True)]

    @staticmethod
    @look(ek.LOOK_SHEET_CHECK_COLUMNS)
    def check_columns(text, delim, expected):
        """項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID。"""
        if expected < 0:
            raise invalid(message="項目の数が負です", code=ec.NEGATIVE_COLUMN_COUNT)
        counts = Sheet.column_counts(text, delim)
        if not counts:
            return 0
        want = counts[0] if expected == 0 else expected
        for i, c in enumerate(counts, 1):
            if c != want:
                return i
        return 0

    @staticmethod
    @look(ek.LOOK_SHEET_GET_CELL)
    def get_cell(text, delim, row, col):
        """row 行目（1 始まり）・col 列目の項目。範囲の外は None。row・col が 1 未満は !INVALID。"""
        if row < 1 or col < 1:
            raise invalid(message="行・列は 1 以上です", code=ec.ROW_COL_TOO_SMALL)
        recs = _sheet_parse(text, delim, True)
        if row > len(recs) or col > len(recs[row - 1]):
            return None
        return recs[row - 1][col - 1]


# ---------------------------------------------------------------- Excel の列名・セル番地
def _col_num(letters):
    v = 0
    for c in letters:
        v = v * 26 + (ord(c.upper()) - 64)
        if v > MAX_COL:
            raise range_error("列が XFD を超えています", ec.COLUMN_BEYOND_XFD)
    return v


def _is_letters(s):
    return s != "" and all(("A" <= c <= "Z") or ("a" <= c <= "z") for c in s)


def _col_name(n):
    if n < 1:
        raise invalid(message="列番号は 1 以上です", code=ec.COLUMN_NUMBER_TOO_SMALL)
    if n > MAX_COL:
        raise range_error("列番号が 16384 を超えています", ec.COLUMN_BEYOND_XFD)
    out = []
    while n > 0:
        n, r = divmod(n - 1, 26)
        out.append(chr(65 + r))
    return "".join(reversed(out))


def _parse_ref(s):
    i = 0
    if s[:1] == "$":
        i = 1
    j = i
    while j < len(s) and ("A" <= s[j] <= "Z" or "a" <= s[j] <= "z"):
        j += 1
    letters = s[i:j]
    if letters == "":
        raise invalid(message="列の英字がありません", code=ec.BAD_COLUMN_NAME)
    if s[j:j + 1] == "$":
        j += 1
    digits = s[j:]
    if digits == "" or not all("0" <= c <= "9" for c in digits) or digits[0] == "0":
        raise invalid(message="行番号が不正です", code=ec.BAD_ROW_NUMBER)
    col = _col_num(letters)
    if len(digits) > 7 or int(digits) > MAX_ROW:
        raise range_error("行が 1048576 を超えています", ec.ROW_BEYOND_LIMIT)
    return col, int(digits)


class Cell:
    """Excel の列名（A〜XFD）・セル番地（``B2``・``$B$2``）・範囲（``A1:C3``）。"""

    @staticmethod
    @look(ek.LOOK_CELL_COLUMN_TO_NUMBER)
    def column_to_number(letters):
        """列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE。"""
        if not _is_letters(letters):
            raise invalid(message="列名ではありません", code=ec.BAD_COLUMN_NAME)
        return _col_num(letters)

    @staticmethod
    @look(ek.LOOK_CELL_NUMBER_TO_COLUMN)
    def number_to_column(n):
        """列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE。"""
        return _col_name(n)

    @staticmethod
    @look(ek.LOOK_CELL_PARSE_REF)
    def parse_ref(ref):
        """セル番地（``B2``・``$B$2``・``$B2``・``B$2``）→ [列番号, 行番号]。"""
        return list(_parse_ref(ref))

    @staticmethod
    @look(ek.LOOK_CELL_FORMAT_REF)
    def format_ref(col, row, absolute):
        """列番号・行番号 → セル番地。absolute 0 ``B2``・1 ``$B$2``・2 ``$B2``・3 ``B$2``。"""
        if absolute not in (0, 1, 2, 3):
            raise invalid(message="絶対参照の番号が不正です", code=com.BAD_ENUM)
        name = _col_name(col)
        if row < 1:
            raise invalid(message="行番号は 1 以上です", code=ec.BAD_ROW_NUMBER)
        if row > MAX_ROW:
            raise range_error("行が 1048576 を超えています", ec.ROW_BEYOND_LIMIT)
        ca = "$" if absolute in (1, 2) else ""
        ra = "$" if absolute in (1, 3) else ""
        return "%s%s%s%d" % (ca, name, ra, row)

    @staticmethod
    @look(ek.LOOK_CELL_PARSE_RANGE)
    def parse_range(ref):
        """範囲（``A1:C3``・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行]。"""
        if ref.count(":") > 1:
            raise invalid(message="範囲の書き方が不正です", code=ec.BAD_RANGE)
        if ":" in ref:
            a, b = ref.split(":")
        else:
            a = b = ref
        c1, r1 = _parse_ref(a)
        c2, r2 = _parse_ref(b)
        return [min(c1, c2), min(r1, r2), max(c1, c2), max(r1, r2)]
