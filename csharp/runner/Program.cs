// JP Hikari Kit C# 版の実行役（取り決め: docs/runner-protocol.md）
// 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
// 「ERR<TAB>!エラー<TAB>メッセージ」を返す。外部ライブラリ・JSON は使わない。
// 選ばれていないモジュール（../src に無いもの）の関数は !PROTOCOL で断る。
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;

namespace HikariKitRunner
{
    public static partial class Program
    {
        private static Dictionary<string, Fn> Load()
        {
            var t = new Dictionary<string, Fn>();
#if HAS_DATES
            DatesFuncs.Register(t);
#endif
#if HAS_TEXT
            TextFuncs.Register(t);
#endif
#if HAS_NUMBER
            NumberFuncs.Register(t);
#endif
#if HAS_MONEY
            MoneyFuncs.Register(t);
#endif
#if HAS_FILE
            FileFuncs.Register(t);
#endif
#if HAS_TAX
            TaxFuncs.Register(t);
#endif
#if HAS_LAW
            LawFuncs.Register(t);
#endif
#if HAS_MEDICAL
            MedicalFuncs.Register(t);
#endif
#if HAS_FINANCE
            FinanceFuncs.Register(t);
#endif
#if HAS_NAYOSE
            NayoseFuncs.Register(t);
#endif
#if HAS_TSUGO
            TsugoFuncs.Register(t);
#endif
#if HAS_SHOKOMI
            ShokomiFuncs.Register(t);
#endif
#if HAS_DOITSU
            DoitsuFuncs.Register(t);
#endif
#if HAS_DATESCALC
            DatesCalcFuncs.Register(t);
#endif
#if HAS_DATESTEXT
            DatesTextFuncs.Register(t);
#endif
#if HAS_DATESCALENDAR
            DatesCalendarFuncs.Register(t);
#endif
#if HAS_KOYOMI
            KoyomiFuncs.Register(t);
#endif
#if HAS_STATS
            StatsFuncs.Register(t);
#endif
#if HAS_RANKING
            RankingFuncs.Register(t);
#endif
#if HAS_AGGREGATE
            AggregateFuncs.Register(t);
#endif
#if HAS_RATIO
            RatioFuncs.Register(t);
#endif
#if HAS_TREE
            TreeFuncs.Register(t);
#endif
#if HAS_BOM
            BomFuncs.Register(t);
#endif
#if HAS_HIERCODE
            HiercodeFuncs.Register(t);
#endif
#if HAS_REPORT
            ReportFuncs.Register(t);
#endif
#if HAS_KOUMUINKYUYO
            KoumuinKyuyoFuncs.Register(t);
#endif
#if HAS_KOUMUINTEATE
            KoumuinTeateFuncs.Register(t);
#endif
#if HAS_KIMATSUKINBEN
            KimatsuKinbenFuncs.Register(t);
#endif
#if HAS_KYOUSAI
            KyousaiFuncs.Register(t);
#endif
#if HAS_TAISHOKUTEATE
            TaishokuTeateFuncs.Register(t);
#endif
#if HAS_TOKUBETSUSHOKU
            TokubetsushokuFuncs.Register(t);
#endif
#if HAS_SHAHO
            ShahoFuncs.Register(t);
#endif
#if HAS_ZAIKO
            ZaikoFuncs.Register(t);
#endif
#if HAS_KESSAI
            KessaiFuncs.Register(t);
#endif
#if HAS_TSUHAN
            TsuhanFuncs.Register(t);
#endif
#if HAS_YOYAKU
            YoyakuFuncs.Register(t);
#endif
#if HAS_COMPOUND
            CompoundFuncs.Register(t);
#endif
#if HAS_TIME
            TimeFuncs.Register(t);
#endif
#if HAS_KINTAI
            KintaiFuncs.Register(t);
#endif
#if HAS_DATESTERMS
            DatesTermsFuncs.Register(t);
#endif
#if HAS_ENCODING
            EncodingFuncs.Register(t);
#endif
#if HAS_TEXTCHECK
            TextCheckFuncs.Register(t);
#endif
#if HAS_FIXED
            FixedFuncs.Register(t);
#endif
#if HAS_CSV
            CsvFuncs.Register(t);
#endif
#if HAS_NUMTEXT
            NumtextFuncs.Register(t);
#endif
#if HAS_ALLOCATE
            AllocateFuncs.Register(t);
#endif
#if HAS_KINSHU
            KinshuFuncs.Register(t);
#endif
#if HAS_DECIMALFORMAT
            DecimalFormatFuncs.Register(t);
#endif
#if HAS_UNITS
            UnitsFuncs.Register(t);
#endif
#if HAS_MIGRATE
            MigrateFuncs.Register(t);
#endif
#if HAS_CODEMAP
            CodemapFuncs.Register(t);
#endif
#if HAS_RECONCILETOTALS
            ReconcileTotalsFuncs.Register(t);
#endif
#if HAS_DELTA
            DeltaFuncs.Register(t);
#endif
#if HAS_VALIDATE
            ValidateFuncs.Register(t);
#endif
#if HAS_CHIHOUZEI
            ChihouzeiFuncs.Register(t);
#endif
#if HAS_KOKUHO
            KokuhoFuncs.Register(t);
#endif
#if HAS_FUKUSHI
            FukushiFuncs.Register(t);
#endif
#if HAS_GYOUSEI
            GyouseiFuncs.Register(t);
#endif
#if HAS_SHUUNOU
            ShuunouFuncs.Register(t);
#endif
            return t;
        }

        /// <summary>LF だけを行の区切りにする（文字列に生の CR が入っていても分けない）</summary>
        private static string ReadLineLf(TextReader r)
        {
            var sb = new StringBuilder();
            int c;
            bool any = false;
            while ((c = r.Read()) >= 0)
            {
                any = true;
                if (c == '\n') return sb.ToString();
                sb.Append((char)c);
            }
            return any ? sb.ToString() : null;
        }

        public static int Main(string[] argv)
        {
            var funcs = Load();
            var utf8 = new UTF8Encoding(false);
            var stdin = new StreamReader(Console.OpenStandardInput(), utf8);
            var stdout = new StreamWriter(Console.OpenStandardOutput(), utf8) { AutoFlush = true, NewLine = "\n" };
            string line;
            while ((line = ReadLineLf(stdin)) != null)
            {
                string o;
                try { o = Handle(line, funcs); }
                catch (Exception e) { o = "ERR\t!INTERNAL\t" + OneLine(e.GetType().Name + ": " + e.Message); }
                if (o == null) break;
                stdout.Write(o + "\n");
            }
            return 0;
        }
    }
}
