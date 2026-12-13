#if HAS_BIZCORE  // 拡充の新しいモジュール用。bizcore を書き出さない組み立てでは丸ごと外す
import XCTest
@testable import HikariKit

// 担当 B の単体テストが使う戻り値の変換（runner/Modules/BizReturn.swift の写し。生成）。

func wrv(_ x: String) -> WARValue { .string(x) }
func wrv(_ x: String?) -> WARValue { x.map { .string($0) } ?? .null }
func wrv(_ x: Int) -> WARValue { .int(x) }
func wrv(_ x: Int?) -> WARValue { x.map { .int($0) } ?? .null }
func wrv(_ x: Bool) -> WARValue { .bool(x) }
func wrv(_ x: Bool?) -> WARValue { x.map { .bool($0) } ?? .null }
func wrv(_ x: [String]) -> WARValue { .list(x.map { .string($0) }) }
func wrv(_ x: [String]?) -> WARValue { x.map { wrv($0) } ?? .null }
func wrv(_ x: [Int]) -> WARValue { .list(x.map { .int($0) }) }
func wrv(_ x: [Int]?) -> WARValue { x.map { wrv($0) } ?? .null }
func wrv(_ x: [[String]]) -> WARValue { .table(x) }
func wrv(_ x: [[String]]?) -> WARValue { x.map { wrv($0) } ?? .null }
#if HAS_DATES
func wrv(_ x: CalendarDate) -> WARValue { waBzDate(x) }
func wrv(_ x: CalendarDate?) -> WARValue { x.map { waBzDate($0) } ?? .null }
#endif
#endif
