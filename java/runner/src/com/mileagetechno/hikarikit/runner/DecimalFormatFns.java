package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.bytes;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.l;

import com.mileagetechno.hikarikit.decimalformat.Binary;
import com.mileagetechno.hikarikit.decimalformat.Packed;
import com.mileagetechno.hikarikit.decimalformat.Zoned;

/** decimal_format モジュール（hikarikit.decimalformat）の関数。 */
public final class DecimalFormatFns {
    private DecimalFormatFns() {
    }

    public static void register(Reg r) {
        r.add("decimal_format.packed.encode", "long int bool enum enum", "bytes",
                a -> Packed.encode(l(a, 0), i(a, 1), b(a, 2), i(a, 3), i(a, 4)));
        r.add("decimal_format.packed.decode", "bytes enum bool", "long", a -> Packed.decode(bytes(a, 0), i(a, 1), b(a, 2)));
        r.add("decimal_format.packed.is_valid", "bytes enum bool", "bool",
                a -> Packed.isValid(bytes(a, 0), i(a, 1), b(a, 2)));
        r.add("decimal_format.zoned.encode", "long int bool enum enum enum", "bytes",
                a -> Zoned.encode(l(a, 0), i(a, 1), b(a, 2), i(a, 3), i(a, 4), i(a, 5)));
        r.add("decimal_format.zoned.decode", "bytes enum bool", "long", a -> Zoned.decode(bytes(a, 0), i(a, 1), b(a, 2)));
        r.add("decimal_format.zoned.is_valid", "bytes enum bool", "bool", a -> Zoned.isValid(bytes(a, 0), i(a, 1), b(a, 2)));
        r.add("decimal_format.binary.size", "int enum", "int", a -> Binary.size(i(a, 0), i(a, 1)));
        r.add("decimal_format.binary.encode", "long int bool enum enum enum", "bytes",
                a -> Binary.encode(l(a, 0), i(a, 1), b(a, 2), i(a, 3), i(a, 4), i(a, 5)));
        r.add("decimal_format.binary.decode", "bytes int bool enum enum bool", "long",
                a -> Binary.decode(bytes(a, 0), i(a, 1), b(a, 2), i(a, 3), i(a, 4), b(a, 5)));
    }
}
