package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.time.Clock
import com.mileagetechno.hikarikit.time.DateTime
import com.mileagetechno.hikarikit.time.Duration

/** time モジュール（hikarikit.time）の関数。 */
object TimeFns {
    @JvmStatic
    fun register(r: Reg) {
        // 日付の部品の誤りの種類（日時の日付の部分）
        r.addErrMap { e -> if (e is HikariKitDateException) "!" + e.kind.name else null }
        r.add("time.clock.parse", "string", "string") { a -> Clock.parse(argS(a, 0)) }
        r.add("time.clock.format", "string enum", "string") { a -> Clock.format(argS(a, 0), argI(a, 1)) }
        r.add("time.clock.to_minutes", "string", "int") { a -> Clock.toMinutes(argS(a, 0)) }
        r.add("time.clock.from_minutes", "long", "string") { a -> Clock.fromMinutes(argL(a, 0)) }
        r.add("time.clock.diff_minutes", "string string bool", "int") { a -> Clock.diffMinutes(argS(a, 0), argS(a, 1), argB(a, 2)) }
        r.add("time.clock.add_minutes", "string long", "string") { a -> Clock.addMinutes(argS(a, 0), argL(a, 1)) }
        r.add("time.clock.overlap_minutes", "string string string string", "int") { a ->
            Clock.overlapMinutes(argS(a, 0), argS(a, 1), argS(a, 2), argS(a, 3))
        }
        r.add("time.duration.parse", "string", "int") { a -> Duration.parse(argS(a, 0)) }
        r.add("time.duration.format", "long enum", "string") { a -> Duration.format(argL(a, 0), argI(a, 1)) }
        r.add("time.duration.to_decimal", "long int enum", "string") { a -> Duration.toDecimal(argL(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("time.duration.from_decimal", "string enum", "int") { a -> Duration.fromDecimal(argS(a, 0), argI(a, 1)) }
        r.add("time.duration.hms_to_seconds", "string", "int") { a -> Duration.hmsToSeconds(argS(a, 0)) }
        r.add("time.duration.seconds_to_hms", "long", "string") { a -> Duration.secondsToHms(argL(a, 0)) }
        r.add("time.duration.round_minutes", "long int enum", "long") { a -> Duration.roundMinutes(argL(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("time.datetime.add_minutes", "string long", "string") { a -> DateTime.addMinutes(argS(a, 0), argL(a, 1)) }
        r.add("time.datetime.diff_minutes", "string string", "long") { a -> DateTime.diffMinutes(argS(a, 0), argS(a, 1)) }
    }
}
