/* nayose のエラーの文に足す「（引数 …）」の指定（内部用。公開しない。src/uf_look.h の UF_LOOK に渡す）。tools/gen_error_codes.py で生成。手で編集しない */
#ifndef UF_NAYOSE_LOOK_H
#define UF_NAYOSE_LOOK_H

#define UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_TEXT "input,flags=|HK-NAYOSE-0001=1"
#define UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_COMPANY "input,flags=,corp_mode=|HK-COM-0001=2 HK-NAYOSE-0001=1"
#define UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_PERSON "input,flags=|HK-NAYOSE-0001=1"
#define UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_KANA "input,flags=|HK-NAYOSE-0001=1"
#define UF_NAYOSE_LOOK_NAYOSE_NORMALIZE_ADDRESS "input,flags=|HK-NAYOSE-0001=1"

#endif
