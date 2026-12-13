#if HAS_BIZCORE
import HikariKit

// 拡充の新しいモジュールの戻り値を実行役の値にする（担当 B の 19 モジュールの関数の表が使う）。
// 値が無い（nil）ときは !NULL。

func rv(_ x: String) -> RValue { .string(x) }
func rv(_ x: String?) -> RValue { x.map { .string($0) } ?? .null }
func rv(_ x: Int) -> RValue { .int(x) }
func rv(_ x: Int?) -> RValue { x.map { .int($0) } ?? .null }
func rv(_ x: Bool) -> RValue { .bool(x) }
func rv(_ x: Bool?) -> RValue { x.map { .bool($0) } ?? .null }
func rv(_ x: [String]) -> RValue { .list(x.map { .string($0) }) }
func rv(_ x: [String]?) -> RValue { x.map { rv($0) } ?? .null }
func rv(_ x: [Int]) -> RValue { .list(x.map { .int($0) }) }
func rv(_ x: [Int]?) -> RValue { x.map { rv($0) } ?? .null }
func rv(_ x: [[String]]) -> RValue { .table(x) }
func rv(_ x: [[String]]?) -> RValue { x.map { rv($0) } ?? .null }
#if HAS_DATES
func rv(_ x: CalendarDate) -> RValue { bzDate(x) }
func rv(_ x: CalendarDate?) -> RValue { x.map { bzDate($0) } ?? .null }
#endif
#endif
