// 実行役（runner/runner.dart）が呼ぶ「CSV・TSV」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'csv.dart';

Map<String, RunnerFn> csvFunctions() => {
      'csv.line.quote_field': rf('string enum enum', 'string', (a) => CsvLine.quoteField(as_(a[0]), ai(a[1]), ai(a[2]))),
      'csv.line.neutralize_formula': rf('string bool', 'string', (a) => CsvLine.neutralizeFormula(as_(a[0]), ab(a[1]))),
      'csv.line.parse_record': rf('string enum', 'table', (a) => CsvLine.parseRecord(as_(a[0]), ai(a[1]))),
      'csv.line.format_record': rf('table enum enum', 'string', (a) => CsvLine.formatRecord(at(a[0]), ai(a[1]), ai(a[2]))),
      'csv.sheet.parse': rf('string enum bool', 'table', (a) => CsvSheet.parse(as_(a[0]), ai(a[1]), ab(a[2]))),
      'csv.sheet.format': rf('table enum enum enum int', 'string',
          (a) => CsvSheet.format(at(a[0]), ai(a[1]), ai(a[2]), ai(a[3]), ai(a[4]))),
      'csv.sheet.detect_delimiter': rf('string', 'int', (a) => CsvSheet.detectDelimiter(as_(a[0]))),
      'csv.sheet.record_count': rf('string enum', 'long', (a) => CsvSheet.recordCount(as_(a[0]), ai(a[1]))),
      'csv.sheet.column_counts': rf('string enum', 'list:int', (a) => CsvSheet.columnCounts(as_(a[0]), ai(a[1]))),
      'csv.sheet.check_columns':
          rf('string enum long', 'long', (a) => CsvSheet.checkColumns(as_(a[0]), ai(a[1]), ai(a[2]))),
      'csv.sheet.get_cell':
          rf('string enum long long', 'string', (a) => CsvSheet.getCell(as_(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'csv.cell.column_to_number': rf('string', 'int', (a) => CsvCell.columnToNumber(as_(a[0]))),
      'csv.cell.number_to_column': rf('long', 'string', (a) => CsvCell.numberToColumn(ai(a[0]))),
      'csv.cell.parse_ref': rf('string', 'list:int', (a) => CsvCell.parseRef(as_(a[0]))),
      'csv.cell.format_ref': rf('long long enum', 'string', (a) => CsvCell.formatRef(ai(a[0]), ai(a[1]), ai(a[2]))),
      'csv.cell.parse_range': rf('string', 'list:int', (a) => CsvCell.parseRange(as_(a[0]))),
    };
