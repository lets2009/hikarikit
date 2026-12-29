/* csv のエラーの文に足す「（引数 …）」の指定（内部用。公開しない。src/uf_look.h の UF_LOOK に渡す）。tools/gen_error_codes.py で生成。手で編集しない */
#ifndef UF_CSV_LOOK_H
#define UF_CSV_LOOK_H

#define UF_CSV_LOOK_LINE_QUOTE_FIELD "input,delim=,mode=|HK-COM-0001=1.2"
#define UF_CSV_LOOK_LINE_PARSE_RECORD "text,delim=|HK-COM-0001=1 HK-CSV-0001=0 HK-CSV-0004=0"
#define UF_CSV_LOOK_LINE_FORMAT_RECORD "fields,delim=,mode=|HK-COM-0001=1.2 HK-CSV-0005=0"
#define UF_CSV_LOOK_SHEET_PARSE "text,delim=,bom=|HK-COM-0001=1"
#define UF_CSV_LOOK_SHEET_FORMAT "table,delim=,newline=,mode=,flags=|HK-COM-0001=1.2.3 HK-CSV-0006=4"
#define UF_CSV_LOOK_SHEET_RECORD_COUNT "text,delim=|HK-COM-0001=1 HK-CSV-0002=0"
#define UF_CSV_LOOK_SHEET_COLUMN_COUNTS "text,delim=|HK-COM-0001=1"
#define UF_CSV_LOOK_SHEET_CHECK_COLUMNS "text,delim=,expected|HK-COM-0001=1 HK-COM-0005=2 HK-CSV-0007=2"
#define UF_CSV_LOOK_SHEET_GET_CELL "text,delim=,row,col|HK-COM-0001=1 HK-COM-0005=2.3 HK-CSV-0008=2.3"
#define UF_CSV_LOOK_CELL_COLUMN_TO_NUMBER "name|HK-CSV-0009=0 HK-CSV-0010=0"
#define UF_CSV_LOOK_CELL_NUMBER_TO_COLUMN "n|HK-COM-0005=0 HK-CSV-0009=0 HK-CSV-0011=0"
#define UF_CSV_LOOK_CELL_PARSE_REF "ref|HK-CSV-0010=0 HK-CSV-0012=0"
#define UF_CSV_LOOK_CELL_FORMAT_REF "col,row,absolute=|HK-COM-0001=2 HK-COM-0005=0.1 HK-CSV-0009=0 HK-CSV-0011=0 HK-CSV-0012=1 HK-CSV-0013=1"
#define UF_CSV_LOOK_CELL_PARSE_RANGE "range|HK-CSV-0010=0 HK-CSV-0012=0 HK-CSV-0014=0"

#endif
