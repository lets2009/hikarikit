# CSV（csv）の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
my $P = 'HikariKit::Csv::';
return {
    name     => 'csv',
    requires => ['HikariKit::Csv'],
    funcs    => [
        ['csv.line.quote_field', 'string enum enum', 'string', $P . 'line_quote_field'],
        ['csv.line.neutralize_formula', 'string bool', 'string', $P . 'line_neutralize_formula'],
        ['csv.line.parse_record', 'string enum', 'table', $P . 'line_parse_record'],
        ['csv.line.format_record', 'table enum enum', 'string', $P . 'line_format_record'],
        ['csv.sheet.parse', 'string enum bool', 'table', $P . 'sheet_parse'],
        ['csv.sheet.format', 'table enum enum enum int', 'string', $P . 'sheet_format'],
        ['csv.sheet.detect_delimiter', 'string', 'int', $P . 'sheet_detect_delimiter'],
        ['csv.sheet.record_count', 'string enum', 'long', $P . 'sheet_record_count'],
        ['csv.sheet.column_counts', 'string enum', 'list:int', $P . 'sheet_column_counts'],
        ['csv.sheet.check_columns', 'string enum long', 'long', $P . 'sheet_check_columns'],
        ['csv.sheet.get_cell', 'string enum long long', 'string', $P . 'sheet_get_cell'],
        ['csv.cell.column_to_number', 'string', 'int', $P . 'cell_column_to_number'],
        ['csv.cell.number_to_column', 'long', 'string', $P . 'cell_number_to_column'],
        ['csv.cell.parse_ref', 'string', 'list:int', $P . 'cell_parse_ref'],
        ['csv.cell.format_ref', 'long long enum', 'string', $P . 'cell_format_ref'],
        ['csv.cell.parse_range', 'string', 'list:int', $P . 'cell_parse_range'],
    ],
};
