package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.fixed.Pad
import com.mileagetechno.hikarikit.fixed.Record
import com.mileagetechno.hikarikit.fixed.Width

/** fixed モジュール（hikarikit.fixed）の関数。エラーの表記は bizcore（BizcoreFns）が受け持つ。 */
object FixedFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("fixed.width.byte_length", "string enum", "long") { a -> Width.byteLength(argS(a, 0), argI(a, 1)) }
        r.add("fixed.width.fits", "string long enum", "bool") { a -> Width.fits(argS(a, 0), argL(a, 1), argI(a, 2)) }
        r.add("fixed.width.truncate", "string long enum", "string") { a -> Width.truncate(argS(a, 0), argL(a, 1), argI(a, 2)) }
        r.add("fixed.pad.ljust", "string long string enum enum", "string") { a ->
            Pad.ljust(argS(a, 0), argL(a, 1), argS(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("fixed.pad.rjust", "string long string enum enum", "string") { a ->
            Pad.rjust(argS(a, 0), argL(a, 1), argS(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("fixed.pad.zero_pad", "long long enum", "string") { a -> Pad.zeroPad(argL(a, 0), argL(a, 1), argI(a, 2)) }
        r.add("fixed.record.record_length", "string", "long") { a -> Record.recordLength(argS(a, 0)) }
        r.add("fixed.record.split", "string string", "table") { a -> Record.split(argS(a, 0), argS(a, 1)) }
        r.add("fixed.record.split_hex", "bytes string", "table") { a -> Record.splitHex(argBytes(a, 0), argS(a, 1)) }
        r.add("fixed.record.join_hex", "string table", "bytes") { a -> Record.joinHex(argS(a, 0), argTable(a, 1)) }
        r.add("fixed.record.join", "string table", "string") { a -> Record.join(argS(a, 0), argTable(a, 1)) }
    }
}
