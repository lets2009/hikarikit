#if HAS_TIME
import HikariKit

// Time の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func timeFunctions() -> [String: Entry] {
    return [
        "time.clock.parse": entryX("string", "string") { a in .string(try TimeClock.parse(a.s(0))) },
        "time.clock.format": entryX("string enum", "string") { a in .string(try TimeClock.format(a.s(0), a.i(1))) },
        "time.clock.to_minutes": entryX("string", "int") { a in .int(try TimeClock.toMinutes(a.s(0))) },
        "time.clock.from_minutes": entryX("long", "string") { a in .string(try TimeClock.fromMinutes(a.i(0))) },
        "time.clock.diff_minutes": entryX("string string bool", "int") { a in .int(try TimeClock.diffMinutes(a.s(0), a.s(1), a.b(2))) },
        "time.clock.add_minutes": entryX("string long", "string") { a in .string(try TimeClock.addMinutes(a.s(0), a.i(1))) },
        "time.clock.overlap_minutes": entryX("string string string string", "int") { a in .int(try TimeClock.overlapMinutes(a.s(0), a.s(1), a.s(2), a.s(3))) },
        "time.duration.parse": entryX("string", "int") { a in .int(try TimeDuration.parse(a.s(0))) },
        "time.duration.format": entryX("long enum", "string") { a in .string(try TimeDuration.format(a.i(0), a.i(1))) },
        "time.duration.to_decimal": entryX("long int enum", "string") { a in .string(try TimeDuration.toDecimal(a.i(0), a.i(1), a.i(2))) },
        "time.duration.from_decimal": entryX("string enum", "int") { a in .int(try TimeDuration.fromDecimal(a.s(0), a.i(1))) },
        "time.duration.hms_to_seconds": entryX("string", "int") { a in .int(try TimeDuration.hmsToSeconds(a.s(0))) },
        "time.duration.seconds_to_hms": entryX("long", "string") { a in .string(try TimeDuration.secondsToHms(a.i(0))) },
        "time.duration.round_minutes": entryX("long int enum", "long") { a in .int(try TimeDuration.roundMinutes(a.i(0), a.i(1), a.i(2))) },
        "time.datetime.add_minutes": entryX("string long", "string") { a in .string(try TimeDateTime.addMinutes(a.s(0), a.i(1))) },
        "time.datetime.diff_minutes": entryX("string string", "long") { a in .int(try TimeDateTime.diffMinutes(a.s(0), a.s(1))) },
    ]
}
#endif
