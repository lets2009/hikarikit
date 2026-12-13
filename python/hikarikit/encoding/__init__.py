"""文字コードの変換（拡充）: UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。

CP932・EBCDIC の表は ``_cp932_data.py``・``_ebcdic_data.py``（tools/embed_encoding.py の生成物）。実行時に data/ は読まない。
"""

from ._api import Bom, Convert, Cp932, Custom, Ebcdic, Utf8, Utf16

__all__ = ["Bom", "Convert", "Cp932", "Custom", "Ebcdic", "Utf8", "Utf16"]
