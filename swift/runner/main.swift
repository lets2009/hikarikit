// JP Hikari Kit Swift 版の実行役（ランナー）の入口。取り決めは docs/runner-protocol.md。
// 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か「ERR<TAB>!エラー<TAB>メッセージ」を返す。
// 選ばれていないモジュール（Package.swift が HAS_xxx を定義しなかったもの）の関数は !PROTOCOL で断る。
import Foundation

var functions: [String: Entry] = [:]
var errorMappers: [(Error) -> (String, String)?] = []

#if HAS_DATES
functions.merge(datesFunctions()) { $1 }
errorMappers.append(datesErrorCode)
#endif
#if HAS_TEXT
functions.merge(textFunctions()) { $1 }
errorMappers.append(textErrorCode)
#endif
#if HAS_NUMBER
functions.merge(numberFunctions()) { $1 }
errorMappers.append(numberErrorCode)
#endif
#if HAS_MONEY
functions.merge(moneyFunctions()) { $1 }
errorMappers.append(moneyErrorCode)
#endif
#if HAS_FILE
functions.merge(fileFunctions()) { $1 }
errorMappers.append(fileErrorCode)
#endif
#if HAS_TAX
functions.merge(taxFunctions()) { $1 }
errorMappers.append(taxErrorCode)
#endif
#if HAS_LAW
functions.merge(lawFunctions()) { $1 }
errorMappers.append(lawErrorCode)
#endif
#if HAS_MEDICAL
functions.merge(medicalFunctions()) { $1 }
errorMappers.append(medicalErrorCode)
#endif
#if HAS_FINANCE
functions.merge(financeFunctions()) { $1 }
errorMappers.append(financeErrorCode)
#endif
#if HAS_NAYOSE
functions.merge(nayoseFunctions()) { $1 }
errorMappers.append(nayoseErrorCode)
#endif
#if HAS_TSUGO
functions.merge(tsugoFunctions()) { $1 }
errorMappers.append(tsugoErrorCode)
#endif
#if HAS_SHOKOMI
functions.merge(shokomiFunctions()) { $1 }
errorMappers.append(shokomiErrorCode)
#endif
#if HAS_DOITSU
functions.merge(doitsuFunctions()) { $1 }
errorMappers.append(doitsuErrorCode)
#endif
#if HAS_DATESCALC
functions.merge(datesCalcFunctions()) { $1 }
#endif
#if HAS_DATESTEXT
functions.merge(datesTextFunctions()) { $1 }
#endif
#if HAS_DATESCALENDAR
functions.merge(datesCalendarFunctions()) { $1 }
errorMappers.append(datesCalendarErrorCode)
#endif
#if HAS_KOYOMI
functions.merge(koyomiFunctions()) { $1 }
#endif

#if HAS_BIZCORE
errorMappers.append(bizErrorCode)
#endif
#if HAS_TIME
functions.merge(timeFunctions()) { $1 }
#endif

// 拡充（第 4 期）グループ B
#if HAS_STATS
functions.merge(statsFunctions()) { $1 }
#endif
#if HAS_RANKING
functions.merge(rankingFunctions()) { $1 }
#endif
#if HAS_AGGREGATE
functions.merge(aggregateFunctions()) { $1 }
#endif
#if HAS_RATIO
functions.merge(ratioFunctions()) { $1 }
#endif
#if HAS_TREE
functions.merge(treeFunctions()) { $1 }
#endif
#if HAS_BOM
functions.merge(bomFunctions()) { $1 }
#endif
#if HAS_HIERCODE
functions.merge(hierCodeFunctions()) { $1 }
#endif
#if HAS_REPORT
functions.merge(reportFunctions()) { $1 }
#endif
#if HAS_KOUMUINKYUYO
functions.merge(koumuinKyuyoFunctions()) { $1 }
#endif
#if HAS_KOUMUINTEATE
functions.merge(koumuinTeateFunctions()) { $1 }
#endif
#if HAS_KIMATSUKINBEN
functions.merge(kimatsuKinbenFunctions()) { $1 }
#endif
#if HAS_KYOUSAI
functions.merge(kyousaiFunctions()) { $1 }
#endif
#if HAS_TAISHOKUTEATE
functions.merge(taishokuTeateFunctions()) { $1 }
#endif
#if HAS_TOKUBETSUSHOKU
functions.merge(tokubetsushokuFunctions()) { $1 }
#endif
#if HAS_SHAHO
functions.merge(shahoFunctions()) { $1 }
#endif
#if HAS_ZAIKO
functions.merge(zaikoFunctions()) { $1 }
#endif
#if HAS_KESSAI
functions.merge(kessaiFunctions()) { $1 }
#endif
#if HAS_TSUHAN
functions.merge(tsuhanFunctions()) { $1 }
#endif
#if HAS_YOYAKU
functions.merge(yoyakuFunctions()) { $1 }
#endif
#if HAS_COMPOUND
functions.merge(compoundFunctions()) { $1 }
#endif

#if HAS_DATESTERMS
functions.merge(datesTermsFunctions()) { $1 }
#endif

#if HAS_KINTAI
functions.merge(kintaiFunctions()) { $1 }
#endif

#if HAS_ALLOCATE
functions.merge(allocateFunctions()) { $1 }
#endif

#if HAS_KINSHU
functions.merge(kinshuFunctions()) { $1 }
#endif
#if HAS_UNITS
functions.merge(unitsFunctions()) { $1 }
#endif

#if HAS_NUMTEXT
functions.merge(numtextFunctions()) { $1 }
#endif

#if HAS_DECIMALFORMAT
functions.merge(decimalFormatFunctions()) { $1 }
#endif

#if HAS_ENCODING
functions.merge(encodingFunctions()) { $1 }
#endif

#if HAS_TEXTCHECK
functions.merge(textCheckFunctions()) { $1 }
#endif

#if HAS_FIXED
functions.merge(fixedFunctions()) { $1 }
#endif

#if HAS_CSV
functions.merge(csvFunctions()) { $1 }
#endif

#if HAS_MIGRATE
functions.merge(migrateFunctions()) { $1 }
#endif

#if HAS_CODEMAP
functions.merge(codemapFunctions()) { $1 }
#endif
#if HAS_DELTA
functions.merge(deltaFunctions()) { $1 }
#endif

#if HAS_RECONCILETOTALS
functions.merge(reconcileTotalsFunctions()) { $1 }
#endif

#if HAS_VALIDATE
functions.merge(validateFunctions()) { $1 }
#endif

#if HAS_CHIHOUZEI
functions.merge(chihouzeiFunctions()) { $1 }
#endif

#if HAS_FUKUSHI
functions.merge(fukushiFunctions()) { $1 }
#endif
#if HAS_KOKUHO
functions.merge(kokuhoFunctions()) { $1 }
#endif

#if HAS_GYOUSEI
functions.merge(gyouseiFunctions()) { $1 }
#endif

#if HAS_SHUUNOU
functions.merge(shuunouFunctions()) { $1 }
#endif

let table = functions
let mappers = errorMappers

readLines { bytes in
    let line = String(decoding: bytes, as: UTF8.self)
    let fields = bytes.split(separator: 9, omittingEmptySubsequences: false).map { String(decoding: $0, as: UTF8.self) }
    let out = handle(fields, line, table) { e in
        for m in mappers { if let r = m(e) { return r } }
        return nil
    }
    guard let o = out else { return false }
    writeLine(o)
    return true
}
