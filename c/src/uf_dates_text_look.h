/* dates_text のエラーの文に足す「（引数 …）」の指定（内部用。公開しない。src/uf_look.h の UF_LOOK に渡す）。tools/gen_error_codes.py で生成。手で編集しない */
#ifndef UF_DATES_TEXT_LOOK_H
#define UF_DATES_TEXT_LOOK_H

#define UF_DATES_TEXT_LOOK_TEXT_PARSE_DATE "text|HK-COM-0002=0 HK-DTEXT-0001=0"
#define UF_DATES_TEXT_LOOK_TEXT_FORMAT_DATE "date,pattern|HK-COM-0002=0 HK-DATE-0003=0"
#define UF_DATES_TEXT_LOOK_TEXT_FORMAT_RANGE "from,to,style=|HK-CALC-0007=0.1 HK-COM-0001=2 HK-COM-0002=0.1 HK-DATE-0003=0.1"
#define UF_DATES_TEXT_LOOK_TEXT_PARSE_YEAR_MONTH "text|HK-DTEXT-0001=0"
#define UF_DATES_TEXT_LOOK_TEXT_FORMAT_YEAR_MONTH "ym,style=|HK-CALC-0002=0 HK-COM-0001=1"

#endif
