package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.csv.Cell
import com.mileagetechno.hikarikit.csv.Line
import com.mileagetechno.hikarikit.csv.Sheet

/** csv モジュール（hikarikit.csv）の関数。エラーの表記は bizcore（BizcoreFns）が受け持つ。 */
object CsvFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("csv.line.quote_field", "string enum enum", "string") { a -> Line.quoteField(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("csv.line.neutralize_formula", "string bool", "string") { a -> Line.neutralizeFormula(argS(a, 0), argB(a, 1)) }
        r.add("csv.line.parse_record", "string enum", "table") { a -> Line.parseRecord(argS(a, 0), argI(a, 1)) }
        r.add("csv.line.format_record", "table enum enum", "string") { a -> Line.formatRecord(argTable(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("csv.sheet.parse", "string enum bool", "table") { a -> Sheet.parse(argS(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("csv.sheet.format", "table enum enum enum int", "string") { a ->
            Sheet.format(argTable(a, 0), argI(a, 1), argI(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("csv.sheet.detect_delimiter", "string", "int") { a -> Sheet.detectDelimiter(argS(a, 0)) }
        r.add("csv.sheet.record_count", "string enum", "long") { a -> Sheet.recordCount(argS(a, 0), argI(a, 1)) }
        r.add("csv.sheet.column_counts", "string enum", "list:int") { a -> Sheet.columnCounts(argS(a, 0), argI(a, 1)) }
        r.add("csv.sheet.check_columns", "string enum long", "long") { a -> Sheet.checkColumns(argS(a, 0), argI(a, 1), argL(a, 2)) }
        r.add("csv.sheet.get_cell", "string enum long long", "string") { a -> Sheet.getCell(argS(a, 0), argI(a, 1), argL(a, 2), argL(a, 3)) }
        r.add("csv.cell.column_to_number", "string", "int") { a -> Cell.columnToNumber(argS(a, 0)) }
        r.add("csv.cell.number_to_column", "long", "string") { a -> Cell.numberToColumn(argL(a, 0)) }
        r.add("csv.cell.parse_ref", "string", "list:int") { a -> Cell.parseRef(argS(a, 0)).toList() }
        r.add("csv.cell.format_ref", "long long enum", "string") { a -> Cell.formatRef(argL(a, 0), argL(a, 1), argI(a, 2)) }
        r.add("csv.cell.parse_range", "string", "list:int") { a -> Cell.parseRange(argS(a, 0)).toList() }
    }
}
