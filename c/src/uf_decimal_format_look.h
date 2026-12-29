/* decimal_format のエラーの文に足す「（引数 …）」の指定（内部用。公開しない。src/uf_look.h の UF_LOOK に渡す）。tools/gen_error_codes.py で生成。手で編集しない */
#ifndef UF_DECIMAL_FORMAT_LOOK_H
#define UF_DECIMAL_FORMAT_LOOK_H

#define UF_DECIMAL_FORMAT_LOOK_PACKED_ENCODE "value,digits=,signed=,positive_sign=,overflow=|HK-COM-0001=3.4 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
#define UF_DECIMAL_FORMAT_LOOK_PACKED_DECODE "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0"
#define UF_DECIMAL_FORMAT_LOOK_PACKED_IS_VALID "data,style=,signed=|HK-COM-0001=1"
#define UF_DECIMAL_FORMAT_LOOK_ZONED_ENCODE "value,digits=,signed=,style=,positive_sign=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
#define UF_DECIMAL_FORMAT_LOOK_ZONED_DECODE "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0"
#define UF_DECIMAL_FORMAT_LOOK_ZONED_IS_VALID "data,style=,signed=|HK-COM-0001=1"
#define UF_DECIMAL_FORMAT_LOOK_BINARY_SIZE "digits=,table=|HK-COM-0001=1 HK-DEC-0001=0"
#define UF_DECIMAL_FORMAT_LOOK_BINARY_ENCODE "value,digits=,signed=,endian=,table=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
#define UF_DECIMAL_FORMAT_LOOK_BINARY_DECODE "data,digits=,signed=,endian=,table=,check=|HK-COM-0001=3.4 HK-DEC-0001=1 HK-DEC-0008=0"

#endif
