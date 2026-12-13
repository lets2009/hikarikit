import XCTest
@testable import HikariKit

/// 拡充の共通の部品（bizcore）の確かめ: 端数処理・muldiv・多倍長・小数・spec
final class BizcoreTests: XCTestCase {
    func testRounding() throws {
        XCTAssertEqual(try Bz.roundDiv(5, 2, Bz.halfUp), 3)
        XCTAssertEqual(try Bz.roundDiv(-5, 2, Bz.halfUp), -3)
        XCTAssertEqual(try Bz.roundDiv(5, 2, Bz.halfEven), 2)
        XCTAssertEqual(try Bz.roundDiv(7, 2, Bz.halfEven), 4)
        XCTAssertEqual(try Bz.roundDiv(5, 2, Bz.halfDown), 2)
        XCTAssertEqual(try Bz.roundDiv(-5, 2, Bz.halfDown), -2)
        XCTAssertEqual(try Bz.roundDiv(-1, 3, Bz.roundUp), -1)
        XCTAssertThrowsError(try Bz.roundDiv(1, 0, 0))
        XCTAssertThrowsError(try Bz.roundDiv(1, 1, 9))
    }

    func testMuldiv() throws {
        XCTAssertEqual(try Bz.muldiv(Int.max, Int.max, Int.max, Bz.halfUp), Int.max)
        XCTAssertThrowsError(try Bz.muldiv(Int.max, 2, 1, Bz.halfUp)) { XCTAssertEqual(($0 as? BizError)?.code, "!RANGE") }
        XCTAssertEqual(try Bz.muldiv(-3, 5, 2, Bz.halfUp), -8)
        XCTAssertEqual(try Bz.muldiv(Int.max, 3, 3, Bz.roundDown), Int.max)
    }

    func testBig() throws {
        var s: UInt64 = 12345
        func rnd() -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; return s >> 11 }
        for _ in 0..<3000 {
            var a = Big.one, b = Big.one
            for _ in 0..<(Int(rnd() % 6) + 1) { a = a * Big(Int(rnd() % 1_000_000_007) + 1) * Big(Int(rnd() % 3) == 0 ? -1 : 1) }
            for _ in 0..<(Int(rnd() % 4) + 1) { b = b * Big(Int(rnd() % 1_000_003) + 1) }
            let (q, r) = a.quoRem(b)
            XCTAssertEqual(q * b + r, a)
            XCTAssertTrue(r.abs < b.abs)
            let (fq, fr) = a.divModFloor(b)
            XCTAssertEqual(fq * b + fr, a)
            XCTAssertTrue(fr.sign >= 0 && fr < b)
            XCTAssertEqual(Big.parseDigits(a.abs.description), a.abs)
            let rt = a.abs.isqrt()!
            XCTAssertTrue(rt * rt <= a.abs && (rt + 1) * (rt + 1) > a.abs)
        }
        XCTAssertEqual(Big(Int.min).asInt, Int.min)
        XCTAssertNil((Big(Int.max) + 1).asInt)
        XCTAssertEqual(Big.pow10(30).description, "1" + String(repeating: "0", count: 30))
    }

    func testDecimalAndSpec() throws {
        XCTAssertEqual(try Bz.parseDecimal("12.3", scale: 3), 12300)
        XCTAssertEqual(try Bz.parseDecimal("-1.5", scale: 2, allowNeg: true), -150)
        XCTAssertThrowsError(try Bz.parseDecimal("-1.5", scale: 2))
        XCTAssertThrowsError(try Bz.parseDecimal(".5", scale: 2))
        XCTAssertThrowsError(try Bz.parseDecimal("1.234", scale: 2))
        XCTAssertEqual(Bz.formatDecimal(-150, scale: 2), "-1.50")
        XCTAssertEqual(Bz.formatDecimal(-150, scale: 2, trim: true), "-1.5")
        XCTAssertEqual(Bz.formatDecimal(0, scale: 2), "0.00")
        let sp = try Bz.parseSpec("a=1;;b=x;", allowed: ["a", "b"], required: ["a"])
        XCTAssertEqual(sp.get("a"), "1")
        XCTAssertEqual(sp.names, ["a", "b"])
        XCTAssertThrowsError(try Bz.parseSpec("a", allowed: ["a"])) { XCTAssertEqual(($0 as? BizError)?.code, "!INVALID@spec") }
        XCTAssertThrowsError(try Bz.parseSpec("c=1", allowed: ["a"])) { XCTAssertEqual(($0 as? BizError)?.code, "!INVALID@c") }
        XCTAssertThrowsError(try Bz.parseAsciiInt("１")); XCTAssertThrowsError(try Bz.parseAsciiInt("+1"))
    }
}
