import XCTest
@testable import HikariKit

// 正解表（time_clock.tsv, time_duration.tsv, time_datetime.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/Time.swift と同じ表（生成）。
final class TimeTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waTimeFunctions(), ["time_clock.tsv", "time_duration.tsv", "time_datetime.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// Time の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waTimeFunctions() -> [String: WAEntry] {
    return [
        "time.clock.parse": waEntryX("string", "string") { a in .string(try TimeClock.parse(a.s(0))) },
        "time.clock.format": waEntryX("string enum", "string") { a in .string(try TimeClock.format(a.s(0), a.i(1))) },
        "time.clock.to_minutes": waEntryX("string", "int") { a in .int(try TimeClock.toMinutes(a.s(0))) },
        "time.clock.from_minutes": waEntryX("long", "string") { a in .string(try TimeClock.fromMinutes(a.i(0))) },
        "time.clock.diff_minutes": waEntryX("string string bool", "int") { a in .int(try TimeClock.diffMinutes(a.s(0), a.s(1), a.b(2))) },
        "time.clock.add_minutes": waEntryX("string long", "string") { a in .string(try TimeClock.addMinutes(a.s(0), a.i(1))) },
        "time.clock.overlap_minutes": waEntryX("string string string string", "int") { a in .int(try TimeClock.overlapMinutes(a.s(0), a.s(1), a.s(2), a.s(3))) },
        "time.duration.parse": waEntryX("string", "int") { a in .int(try TimeDuration.parse(a.s(0))) },
        "time.duration.format": waEntryX("long enum", "string") { a in .string(try TimeDuration.format(a.i(0), a.i(1))) },
        "time.duration.to_decimal": waEntryX("long int enum", "string") { a in .string(try TimeDuration.toDecimal(a.i(0), a.i(1), a.i(2))) },
        "time.duration.from_decimal": waEntryX("string enum", "int") { a in .int(try TimeDuration.fromDecimal(a.s(0), a.i(1))) },
        "time.duration.hms_to_seconds": waEntryX("string", "int") { a in .int(try TimeDuration.hmsToSeconds(a.s(0))) },
        "time.duration.seconds_to_hms": waEntryX("long", "string") { a in .string(try TimeDuration.secondsToHms(a.i(0))) },
        "time.duration.round_minutes": waEntryX("long int enum", "long") { a in .int(try TimeDuration.roundMinutes(a.i(0), a.i(1), a.i(2))) },
        "time.datetime.add_minutes": waEntryX("string long", "string") { a in .string(try TimeDateTime.addMinutes(a.s(0), a.i(1))) },
        "time.datetime.diff_minutes": waEntryX("string string", "long") { a in .int(try TimeDateTime.diffMinutes(a.s(0), a.s(1))) },
    ]
}
