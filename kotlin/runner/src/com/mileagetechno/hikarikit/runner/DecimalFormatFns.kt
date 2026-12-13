package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.decimalformat.Binary
import com.mileagetechno.hikarikit.decimalformat.Packed
import com.mileagetechno.hikarikit.decimalformat.Zoned

/** decimal_format モジュール（hikarikit.decimalformat）の関数。 */
object DecimalFormatFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("decimal_format.packed.encode", "long int bool enum enum", "bytes") { a ->
            Packed.encode(argL(a, 0), argI(a, 1), argB(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("decimal_format.packed.decode", "bytes enum bool", "long") { a -> Packed.decode(argBytes(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("decimal_format.packed.is_valid", "bytes enum bool", "bool") { a -> Packed.isValid(argBytes(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("decimal_format.zoned.encode", "long int bool enum enum enum", "bytes") { a ->
            Zoned.encode(argL(a, 0), argI(a, 1), argB(a, 2), argI(a, 3), argI(a, 4), argI(a, 5))
        }
        r.add("decimal_format.zoned.decode", "bytes enum bool", "long") { a -> Zoned.decode(argBytes(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("decimal_format.zoned.is_valid", "bytes enum bool", "bool") { a -> Zoned.isValid(argBytes(a, 0), argI(a, 1), argB(a, 2)) }
        r.add("decimal_format.binary.size", "int enum", "int") { a -> Binary.size(argI(a, 0), argI(a, 1)) }
        r.add("decimal_format.binary.encode", "long int bool enum enum enum", "bytes") { a ->
            Binary.encode(argL(a, 0), argI(a, 1), argB(a, 2), argI(a, 3), argI(a, 4), argI(a, 5))
        }
        r.add("decimal_format.binary.decode", "bytes int bool enum enum bool", "long") { a ->
            Binary.decode(argBytes(a, 0), argI(a, 1), argB(a, 2), argI(a, 3), argI(a, 4), argB(a, 5))
        }
    }
}
