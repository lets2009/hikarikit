package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.encoding.Bom
import com.mileagetechno.hikarikit.encoding.Convert
import com.mileagetechno.hikarikit.encoding.Cp932
import com.mileagetechno.hikarikit.encoding.Custom
import com.mileagetechno.hikarikit.encoding.Ebcdic
import com.mileagetechno.hikarikit.encoding.Utf16
import com.mileagetechno.hikarikit.encoding.Utf8

/** encoding モジュール（hikarikit.encoding）の関数。エラーの表記は bizcore（BizcoreFns）が受け持つ。 */
object EncodingFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("encoding.convert.apply_replace_table", "string string", "string") { a -> Convert.applyReplaceTable(argS(a, 0), argS(a, 1)) }
        r.add("encoding.utf8.encode", "string", "bytes") { a -> Utf8.encode(argS(a, 0)) }
        r.add("encoding.utf8.decode", "bytes", "string") { a -> Utf8.decode(argBytes(a, 0)) }
        r.add("encoding.utf8.is_valid", "bytes", "bool") { a -> Utf8.isValid(argBytes(a, 0)) }
        r.add("encoding.utf16.encode", "string enum bool", "bytes") { a -> Utf16.encode(argS(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("encoding.utf16.decode", "bytes enum", "string") { a -> Utf16.decode(argBytes(a, 0), argI(a, 1)) }
        r.add("encoding.bom.detect", "bytes", "string") { a -> Bom.detect(argBytes(a, 0)) }
        r.add("encoding.bom.strip", "bytes", "bytes") { a -> Bom.strip(argBytes(a, 0)) }
        r.add("encoding.cp932.encode", "string enum string", "bytes") { a -> Cp932.encode(argS(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("encoding.cp932.find_unconvertible", "string string", "long") { a -> Cp932.findUnconvertible(argS(a, 0), argS(a, 1)) }
        r.add("encoding.cp932.decode", "bytes enum", "string") { a -> Cp932.decode(argBytes(a, 0), argI(a, 1)) }
        r.add("encoding.ebcdic.encode", "string enum enum", "bytes") { a -> Ebcdic.encode(argS(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("encoding.ebcdic.decode", "bytes enum enum", "string") { a -> Ebcdic.decode(argBytes(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("encoding.ebcdic.find_unconvertible", "string enum", "long") { a -> Ebcdic.findUnconvertible(argS(a, 0), argI(a, 1)) }
        r.add("encoding.ebcdic.is_valid", "bytes enum", "bool") { a -> Ebcdic.isValid(argBytes(a, 0), argI(a, 1)) }
        r.add("encoding.custom.check_table", "string", "long") { a -> Custom.checkTable(argS(a, 0)) }
        r.add("encoding.custom.encode", "string string enum", "bytes") { a -> Custom.encode(argS(a, 0), argS(a, 1), argI(a, 2)) }
        r.add("encoding.custom.decode", "bytes string enum", "string") { a -> Custom.decode(argBytes(a, 0), argS(a, 1), argI(a, 2)) }
    }
}
