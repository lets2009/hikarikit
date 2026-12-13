// swift-tools-version:5.9
import Foundation
import PackageDescription

// 実行役（hikarikit-runner）は、Sources/HikariKit/ にあるモジュールの関数だけ呼べるようにビルドする。
// 組み立てで一部のモジュールだけ書き出したときも通るよう、あるフォルダごとに HAS_xxx を定義する。
let packageDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().path
let moduleDirs = [
    ("Dates", "HAS_DATES"), ("Text", "HAS_TEXT"), ("Number", "HAS_NUMBER"), ("Money", "HAS_MONEY"),
    ("ZenginFile", "HAS_FILE"), ("Tax", "HAS_TAX"), ("Law", "HAS_LAW"), ("Medical", "HAS_MEDICAL"),
    ("Finance", "HAS_FINANCE"), ("Nayose", "HAS_NAYOSE"), ("Tsugo", "HAS_TSUGO"),
    ("Shokomi", "HAS_SHOKOMI"), ("Doitsu", "HAS_DOITSU"),
    ("DatesCalc", "HAS_DATESCALC"), ("DatesText", "HAS_DATESTEXT"), ("DatesCalendar", "HAS_DATESCALENDAR"),
    ("Koyomi", "HAS_KOYOMI"),
    // 拡充（第 4 期）グループ A
    ("Bizcore", "HAS_BIZCORE"),
    ("Time", "HAS_TIME"),
    ("Kintai", "HAS_KINTAI"),
    ("DatesTerms", "HAS_DATESTERMS"),
    ("TextCheck", "HAS_TEXTCHECK"),
    ("Fixed", "HAS_FIXED"),
    ("Csv", "HAS_CSV"),
    ("Encoding", "HAS_ENCODING"),
    ("Numtext", "HAS_NUMTEXT"),
    ("Allocate", "HAS_ALLOCATE"),
    ("Kinshu", "HAS_KINSHU"),
    ("DecimalFormat", "HAS_DECIMALFORMAT"),
    ("Units", "HAS_UNITS"),
    ("Migrate", "HAS_MIGRATE"),
    ("Codemap", "HAS_CODEMAP"),
    ("ReconcileTotals", "HAS_RECONCILETOTALS"),
    ("Delta", "HAS_DELTA"),
    ("Validate", "HAS_VALIDATE"),
    ("Chihouzei", "HAS_CHIHOUZEI"),
    ("Kokuho", "HAS_KOKUHO"),
    ("Fukushi", "HAS_FUKUSHI"),
    ("Gyousei", "HAS_GYOUSEI"),
    ("Shuunou", "HAS_SHUUNOU"),
    // 拡充（第 4 期）グループ B
    ("Stats", "HAS_STATS"),
    ("Ranking", "HAS_RANKING"),
    ("Aggregate", "HAS_AGGREGATE"),
    ("Ratio", "HAS_RATIO"),
    ("Tree", "HAS_TREE"),
    ("Bom", "HAS_BOM"),
    ("HierCode", "HAS_HIERCODE"),
    ("Report", "HAS_REPORT"),
    ("KoumuinKyuyo", "HAS_KOUMUINKYUYO"),
    ("KoumuinTeate", "HAS_KOUMUINTEATE"),
    ("KimatsuKinben", "HAS_KIMATSUKINBEN"),
    ("Kyousai", "HAS_KYOUSAI"),
    ("TaishokuTeate", "HAS_TAISHOKUTEATE"),
    ("Tokubetsushoku", "HAS_TOKUBETSUSHOKU"),
    ("Shaho", "HAS_SHAHO"),
    ("Zaiko", "HAS_ZAIKO"),
    ("Kessai", "HAS_KESSAI"),
    ("Tsuhan", "HAS_TSUHAN"),
    ("Yoyaku", "HAS_YOYAKU"),
    ("Compound", "HAS_COMPOUND"),
]
let runnerDefines: [SwiftSetting] = moduleDirs
    .filter { FileManager.default.fileExists(atPath: packageDir + "/Sources/HikariKit/" + $0.0) }
    .map { .define($0.1) }

let package = Package(
    name: "HikariKit",
    products: [
        .library(name: "HikariKit", targets: ["HikariKit"]),
        .executable(name: "hikarikit-runner", targets: ["HikariKitRunner"]),
    ],
    targets: [
        .target(name: "HikariKit"),
        .executableTarget(name: "HikariKitRunner", dependencies: ["HikariKit"], path: "runner", swiftSettings: runnerDefines),
        .testTarget(name: "HikariKitTests", dependencies: ["HikariKit"], swiftSettings: runnerDefines),
    ]
)
