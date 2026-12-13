package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.bytes;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.encoding.Bom;
import com.mileagetechno.hikarikit.encoding.Convert;
import com.mileagetechno.hikarikit.encoding.Cp932;
import com.mileagetechno.hikarikit.encoding.Custom;
import com.mileagetechno.hikarikit.encoding.Ebcdic;
import com.mileagetechno.hikarikit.encoding.Utf16;
import com.mileagetechno.hikarikit.encoding.Utf8;

/** encoding モジュール（hikarikit.encoding）の関数。 */
public final class EncodingFns {
    private EncodingFns() {
    }

    public static void register(Reg r) {
        r.add("encoding.convert.apply_replace_table", "string string", "string",
                a -> Convert.applyReplaceTable(s(a, 0), s(a, 1)));
        r.add("encoding.utf8.encode", "string", "bytes", a -> Utf8.encode(s(a, 0)));
        r.add("encoding.utf8.decode", "bytes", "string", a -> Utf8.decode(bytes(a, 0)));
        r.add("encoding.utf8.is_valid", "bytes", "bool", a -> Utf8.isValid(bytes(a, 0)));
        r.add("encoding.utf16.encode", "string enum bool", "bytes", a -> Utf16.encode(s(a, 0), i(a, 1), b(a, 2)));
        r.add("encoding.utf16.decode", "bytes enum", "string", a -> Utf16.decode(bytes(a, 0), i(a, 1)));
        r.add("encoding.bom.detect", "bytes", "string", a -> Bom.detect(bytes(a, 0)));
        r.add("encoding.bom.strip", "bytes", "bytes", a -> Bom.strip(bytes(a, 0)));
        r.add("encoding.cp932.encode", "string enum string", "bytes", a -> Cp932.encode(s(a, 0), i(a, 1), s(a, 2)));
        r.add("encoding.cp932.find_unconvertible", "string string", "long",
                a -> Cp932.findUnconvertible(s(a, 0), s(a, 1)));
        r.add("encoding.cp932.decode", "bytes enum", "string", a -> Cp932.decode(bytes(a, 0), i(a, 1)));
        r.add("encoding.ebcdic.encode", "string enum enum", "bytes", a -> Ebcdic.encode(s(a, 0), i(a, 1), i(a, 2)));
        r.add("encoding.ebcdic.decode", "bytes enum enum", "string", a -> Ebcdic.decode(bytes(a, 0), i(a, 1), i(a, 2)));
        r.add("encoding.ebcdic.find_unconvertible", "string enum", "long", a -> Ebcdic.findUnconvertible(s(a, 0), i(a, 1)));
        r.add("encoding.ebcdic.is_valid", "bytes enum", "bool", a -> Ebcdic.isValid(bytes(a, 0), i(a, 1)));
        r.add("encoding.custom.check_table", "string", "long", a -> Custom.checkTable(s(a, 0)));
        r.add("encoding.custom.encode", "string string enum", "bytes", a -> Custom.encode(s(a, 0), s(a, 1), i(a, 2)));
        r.add("encoding.custom.decode", "bytes string enum", "string", a -> Custom.decode(bytes(a, 0), s(a, 1), i(a, 2)));
    }
}
