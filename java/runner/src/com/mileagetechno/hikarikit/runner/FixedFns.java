package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.bytes;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.l;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.fixed.Pad;
import com.mileagetechno.hikarikit.fixed.Record;
import com.mileagetechno.hikarikit.fixed.Width;

/** fixed モジュール（hikarikit.fixed）の関数。 */
public final class FixedFns {
    private FixedFns() {
    }

    public static void register(Reg r) {
        r.add("fixed.width.byte_length", "string enum", "long", a -> Width.byteLength(s(a, 0), i(a, 1)));
        r.add("fixed.width.fits", "string long enum", "bool", a -> Width.fits(s(a, 0), l(a, 1), i(a, 2)));
        r.add("fixed.width.truncate", "string long enum", "string", a -> Width.truncate(s(a, 0), l(a, 1), i(a, 2)));
        r.add("fixed.pad.ljust", "string long string enum enum", "string",
                a -> Pad.ljust(s(a, 0), l(a, 1), s(a, 2), i(a, 3), i(a, 4)));
        r.add("fixed.pad.rjust", "string long string enum enum", "string",
                a -> Pad.rjust(s(a, 0), l(a, 1), s(a, 2), i(a, 3), i(a, 4)));
        r.add("fixed.pad.zero_pad", "long long enum", "string", a -> Pad.zeroPad(l(a, 0), l(a, 1), i(a, 2)));
        r.add("fixed.record.record_length", "string", "long", a -> Record.recordLength(s(a, 0)));
        r.add("fixed.record.split", "string string", "table", a -> Record.split(s(a, 0), s(a, 1)));
        r.add("fixed.record.split_hex", "bytes string", "table", a -> Record.splitHex(bytes(a, 0), s(a, 1)));
        r.add("fixed.record.join_hex", "string table", "bytes", a -> Record.joinHex(s(a, 0), table(a, 1)));
        r.add("fixed.record.join", "string table", "string", a -> Record.join(s(a, 0), table(a, 1)));
    }
}
