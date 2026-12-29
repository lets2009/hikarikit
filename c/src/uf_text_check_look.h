/* text_check のエラーの文に足す「（引数 …）」の指定（内部用。公開しない。src/uf_look.h の UF_LOOK に渡す）。tools/gen_error_codes.py で生成。手で編集しない */
#ifndef UF_TEXT_CHECK_LOOK_H
#define UF_TEXT_CHECK_LOOK_H

#define UF_TEXT_CHECK_LOOK_KIND_IS_ZENKAKU_KANA "input,flags=|HK-TCHK-0001=1"
#define UF_TEXT_CHECK_LOOK_KIND_IS_HANKAKU_KANA "input,flags=|HK-TCHK-0001=1"
#define UF_TEXT_CHECK_LOOK_KIND_IS_HIRAGANA "input,flags=|HK-TCHK-0001=1"
#define UF_TEXT_CHECK_LOOK_KIND_IS_ALNUM "input,width=|HK-COM-0001=1"
#define UF_TEXT_CHECK_LOOK_KIND_IS_DIGITS "input,width=|HK-COM-0001=1"
#define UF_TEXT_CHECK_LOOK_KIND_JIS_LEVEL "char|HK-TCHK-0002=0"
#define UF_TEXT_CHECK_LOOK_KIND_IS_JIS_X0208 "input,max_level=,single_byte=|HK-TCHK-0003=1"
#define UF_TEXT_CHECK_LOOK_KIND_FIND_CONTROL "input,flags=|HK-TCHK-0001=1"
#define UF_TEXT_CHECK_LOOK_KIND_IS_POSTAL_CODE "input,style=|HK-COM-0001=1"
#define UF_TEXT_CHECK_LOOK_KIND_FORMAT_POSTAL_CODE "input,hyphen=|HK-TCHK-0004=0"
#define UF_TEXT_CHECK_LOOK_KIND_IS_KANA_NAME "input,kind=,sep=|HK-COM-0001=1.2"
#define UF_TEXT_CHECK_LOOK_CLEAN_TRIM "input,scope=,mode=|HK-COM-0001=1.2"
#define UF_TEXT_CHECK_LOOK_CLEAN_SQUEEZE_SPACES "input,scope=,keep=|HK-COM-0001=1.2"
#define UF_TEXT_CHECK_LOOK_CLEAN_NORMALIZE_NEWLINE "input,style=|HK-COM-0001=1"
#define UF_TEXT_CHECK_LOOK_CLEAN_REMOVE_CONTROL "input,flags=|HK-TCHK-0001=1"

#endif
