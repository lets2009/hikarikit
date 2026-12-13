package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.l;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.csv.Cell;
import com.mileagetechno.hikarikit.csv.Line;
import com.mileagetechno.hikarikit.csv.Sheet;
import java.util.ArrayList;
import java.util.List;

/** csv モジュール（hikarikit.csv）の関数。 */
public final class CsvFns {
    private CsvFns() {
    }

    private static List<Object> ints(int[] v) {
        List<Object> out = new ArrayList<Object>(v.length);
        for (int x : v) {
            out.add(Integer.valueOf(x));
        }
        return out;
    }

    public static void register(Reg r) {
        r.add("csv.line.quote_field", "string enum enum", "string", a -> Line.quoteField(s(a, 0), i(a, 1), i(a, 2)));
        r.add("csv.line.neutralize_formula", "string bool", "string", a -> Line.neutralizeFormula(s(a, 0), b(a, 1)));
        r.add("csv.line.parse_record", "string enum", "table", a -> Line.parseRecord(s(a, 0), i(a, 1)));
        r.add("csv.line.format_record", "table enum enum", "string", a -> Line.formatRecord(table(a, 0), i(a, 1), i(a, 2)));
        r.add("csv.sheet.parse", "string enum bool", "table", a -> Sheet.parse(s(a, 0), i(a, 1), b(a, 2)));
        r.add("csv.sheet.format", "table enum enum enum int", "string",
                a -> Sheet.format(table(a, 0), i(a, 1), i(a, 2), i(a, 3), i(a, 4)));
        r.add("csv.sheet.detect_delimiter", "string", "int", a -> Sheet.detectDelimiter(s(a, 0)));
        r.add("csv.sheet.record_count", "string enum", "long", a -> Sheet.recordCount(s(a, 0), i(a, 1)));
        r.add("csv.sheet.column_counts", "string enum", "list:int", a -> {
            List<Object> out = new ArrayList<Object>();
            out.addAll(Sheet.columnCounts(s(a, 0), i(a, 1)));
            return out;
        });
        r.add("csv.sheet.check_columns", "string enum long", "long", a -> Sheet.checkColumns(s(a, 0), i(a, 1), l(a, 2)));
        r.add("csv.sheet.get_cell", "string enum long long", "string", a -> Sheet.getCell(s(a, 0), i(a, 1), l(a, 2), l(a, 3)));
        r.add("csv.cell.column_to_number", "string", "int", a -> Cell.columnToNumber(s(a, 0)));
        r.add("csv.cell.number_to_column", "long", "string", a -> Cell.numberToColumn(l(a, 0)));
        r.add("csv.cell.parse_ref", "string", "list:int", a -> ints(Cell.parseRef(s(a, 0))));
        r.add("csv.cell.format_ref", "long long enum", "string", a -> Cell.formatRef(l(a, 0), l(a, 1), i(a, 2)));
        r.add("csv.cell.parse_range", "string", "list:int", a -> ints(Cell.parseRange(s(a, 0))));
    }
}
