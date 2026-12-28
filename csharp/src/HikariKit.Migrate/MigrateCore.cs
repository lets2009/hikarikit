using System;
using System.Collections.Generic;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.Migrate
{
    /// <summary>10 進数 1 つ（整数 V × 10^-S）。<see cref="MigrateCore.ReadNumber"/> の答え</summary>
    public struct DecNum
    {
        /// <summary>符号つきの整数</summary>
        public BigInteger V;

        /// <summary>小数点以下の桁数</summary>
        public int S;

        /// <summary>作る</summary>
        public DecNum(BigInteger v, int s)
        {
            V = v;
            S = s;
        }
    }

    /// <summary>表の 1 行（元の表の行番号 1 始まりつき）</summary>
    public sealed class NumberedRow
    {
        /// <summary>元の表での行番号（1 始まり）</summary>
        public int Index;

        /// <summary>行のセル</summary>
        public string[] Row;
    }

    /// <summary>
    /// 移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う）。Python の <c>migrate/_core.py</c> の写し。
    /// 数のゆれの読み取り・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
    /// 浮動小数点は使わない。
    /// </summary>
    public static class MigrateCore
    {
        /// <summary>表の行数の上限</summary>
        public const int MaxRows = 2000000;

        /// <summary>列番号・定義の規則の数の上限</summary>
        public const int MaxCols = 1000;

        /// <summary>長さ・幅・桁位置の引数の上限</summary>
        public const int MaxLen = 1000000;

        /// <summary>小数の桁数の合計の上限</summary>
        public const int MaxDigits = 38;

        /// <summary>合計の小数点以下の桁数の上限</summary>
        public const int MaxScaleSum = 9;

        /// <summary>一覧の要素数の上限</summary>
        public const int MaxList = 1000000;

        /// <summary>64 ビット符号つき整数の最大（合計の答えの範囲）</summary>
        public static readonly BigInteger I63 = new BigInteger(long.MaxValue);

        private static readonly char[] WsChars = { ' ', '\t', '\r', '\n', '　' };

        // ---------------------------------------------------------------- エラー

        /// <summary>実行役の取り決めで !RANGE などに書き直されるエラーか（このモジュールの例外と、日付の部品の例外）</summary>
        public static bool IsCaught(Exception e)
        {
            return e is HikariKitException || e is HikariKitDateException;
        }

        /// <summary>例外が持つエラー番号（日付・このモジュール・既存のモジュールの例外。無ければ null）</summary>
        public static string ErrorCodeOf(Exception e)
        {
            var p = e.GetType().GetProperty("ErrorCode");
            return p == null ? null : (string)p.GetValue(e, null);
        }

        /// <summary>種類が Invalid か</summary>
        public static bool KindIsInvalid(Exception e)
        {
            return KindOf(e) == HikariKitErrorKind.Invalid;
        }

        private static HikariKitErrorKind KindOf(Exception e)
        {
            var he = e as HikariKitException;
            if (he != null) return he.Kind;
            var de = (HikariKitDateException)e;
            if (de.Kind == HikariKitDateErrorKind.Range) return HikariKitErrorKind.Range;
            if (de.Kind == HikariKitDateErrorKind.Parse) return HikariKitErrorKind.Parse;
            return HikariKitErrorKind.Invalid;
        }

        /// <summary>エラーを実行役の書き方（<c>!INVALID@場所</c> など）にする</summary>
        public static string CodeOf(Exception e)
        {
            var he = e as HikariKitException;
            string where = he != null ? he.Where : null;
            return "!" + KindOf(e).ToString().ToUpperInvariant() + (where != null ? "@" + where : "");
        }

        /// <summary>
        /// 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
        /// !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所
        /// </summary>
        public static HikariKitException At(Exception e, string where)
        {
            HikariKitErrorKind kind = KindOf(e);
            string code = ErrorCodeOf(e);
            if (kind == HikariKitErrorKind.Range) return Fail.Range(errorCode: code);
            // 種類が !INVALID に変わるので、元の番号（!PARSE の番号）は引き継げない（番号の種類は 1 つ）
            if (kind == HikariKitErrorKind.Parse)
            {
                kind = HikariKitErrorKind.Invalid;
                code = MigrateErrorCodes.CellUnreadable;
            }
            return new HikariKitException(kind, kind == HikariKitErrorKind.Invalid ? "不正な値です（" + where + "）" : "表の形が違います", where, code);
        }

        /// <summary>
        /// 既存のモジュールの関数を呼ぶ。そのモジュールの例外（ArgumentException の仲間）は !INVALID にする
        /// （日付・このモジュールの例外はそのまま）
        /// </summary>
        public static T Lib<T>(Func<T> f)
        {
            try
            {
                return f();
            }
            catch (Exception e) when (IsCaught(e))
            {
                throw;
            }
            catch (ArgumentException e)
            {
                throw Fail.Invalid(errorCode: ErrorCodeOf(e));
            }
        }

        // ---------------------------------------------------------------- spec・文字

        /// <summary>全角の英数記号・全角空白を半角にする</summary>
        public static string FoldWidth(string s)
        {
            return Tables.FullwidthAsciiToHalf(s);
        }

        /// <summary>spec を読む（<c>名前=値;…</c>。Bizcore の spec と同じ決まり）</summary>
        public static Spec ParseOpts(string spec, string[] allowed, string[] required = null)
        {
            return Spec.Parse(spec, allowed, required);
        }

        /// <summary>spec の整数（-?[0-9]+・18 桁まで）。無ければ deflt。形・範囲の誤りは !INVALID@名前</summary>
        public static long OptInt(Spec o, string name, long lo, long hi, long deflt)
        {
            return o.IntOr(name, deflt, lo, hi);
        }

        /// <summary>spec の <c>1,3,5</c> の列番号の並び（1〜1000・重なりなし）。無ければ null。誤りは !INVALID@名前</summary>
        public static List<int> OptCols(Spec o, string name, int maxn = 100)
        {
            if (!o.Has(name)) return null;
            return ParseCols(o.Get(name), name, maxn);
        }

        /// <summary>ASCII の 0〜9 だけの空でない文字列か</summary>
        public static bool IsDig(string s)
        {
            return Num.IsAsciiDigits(s);
        }

        /// <summary>前後の空白（半角の空白・タブ・改行・全角空白）を取る</summary>
        public static string Strip(string s)
        {
            return s.Trim(WsChars);
        }

        /// <summary>ASCII の英大文字だけを小文字にする</summary>
        public static string AsciiLower(string s)
        {
            StringBuilder sb = null;
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (c >= 'A' && c <= 'Z')
                {
                    if (sb == null) sb = new StringBuilder(s);
                    sb[i] = (char)(c + 32);
                }
            }
            return sb == null ? s : sb.ToString();
        }

        /// <summary>
        /// 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）
        /// </summary>
        public static string FoldKey(string s, int flags)
        {
            if ((flags & 2) != 0) s = FoldWidth(s);
            if ((flags & 1) != 0) s = Strip(s);
            if ((flags & 4) != 0) s = AsciiLower(s);
            return s;
        }

        /// <summary>列番号の並び（<c>1,3,5</c>）。誤りは !INVALID@where</summary>
        public static List<int> ParseCols(string v, string where, int maxn = 100)
        {
            string[] parts = v.Split(',');
            if (parts.Length > maxn) throw Fail.Invalid(where, "不正な値です", MigrateErrorCodes.BadColumnList);
            var output = new List<int>();
            foreach (string p in parts)
            {
                if (!IsDig(p) || p.Length > 4 || p[0] == '0') throw Fail.Invalid(where, "不正な値です", MigrateErrorCodes.BadColumnList);
                int n = int.Parse(p, System.Globalization.CultureInfo.InvariantCulture);
                if (n < 1 || n > MaxCols || output.Contains(n)) throw Fail.Invalid(where, "不正な値です", MigrateErrorCodes.BadColumnList);
                output.Add(n);
            }
            return output;
        }

        /// <summary>表の行数が上限を超えたら !RANGE</summary>
        public static void CheckTable(IList<string[]> t)
        {
            if (t.Count > MaxRows) throw Fail.Range("範囲の外です", MigrateErrorCodes.TooManyRows);
        }

        /// <summary>1 始まりの列番号のセル。行が短ければ空</summary>
        public static string Cell(string[] row, int c)
        {
            return c <= row.Length ? row[c - 1] : "";
        }

        /// <summary>表の最大の幅</summary>
        public static int Width(IList<string[]> t)
        {
            int w = 0;
            foreach (string[] r in t) if (r.Length > w) w = r.Length;
            return w;
        }

        /// <summary>列番号の確かめ（1 未満は !INVALID・1000 を超えると !RANGE）。c を返す</summary>
        public static int NeedCol(int c)
        {
            if (c < 1) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadColumnNumber);
            if (c > MaxCols) throw Fail.Range("範囲の外です", MigrateErrorCodes.ColumnTooLarge);
            return c;
        }

        /// <summary>見出し行を除いた（行番号つきの）データ行。表の行数も確かめる</summary>
        public static List<NumberedRow> DataRows(IList<string[]> table, bool header)
        {
            CheckTable(table);
            var output = new List<NumberedRow>();
            for (int i = 1; i <= table.Count; i++)
            {
                if (header && i == 1) continue;
                output.Add(new NumberedRow { Index = i, Row = table[i - 1] });
            }
            return output;
        }

        /// <summary>文字列を Unicode のコードポイント順に比べる（Python の文字列の比べ方）</summary>
        public static int CompareCp(string a, string b)
        {
            int n = Math.Min(a.Length, b.Length);
            for (int i = 0; i < n; i++)
            {
                char x = a[i], y = b[i];
                if (x == y) continue;
                bool sx = char.IsSurrogate(x), sy = char.IsSurrogate(y);
                if (sx && !sy) return 1;
                if (!sx && sy) return -1;
                return x < y ? -1 : 1;
            }
            return a.Length == b.Length ? 0 : (a.Length < b.Length ? -1 : 1);
        }

        /// <summary>安定な並べ替え（等しいものは元の順のまま）。新しい一覧を返す</summary>
        public static List<T> StableSort<T>(IList<T> items, Comparison<T> cmp)
        {
            var idx = new int[items.Count];
            for (int i = 0; i < idx.Length; i++) idx[i] = i;
            Array.Sort(idx, (p, q) =>
            {
                int c = cmp(items[p], items[q]);
                return c != 0 ? c : p.CompareTo(q);
            });
            var output = new List<T>(idx.Length);
            foreach (int i in idx) output.Add(items[i]);
            return output;
        }

        /// <summary>文字列の一覧をコードポイント順に並べる（重複はそのまま）</summary>
        public static List<string> SortedCp(IEnumerable<string> items)
        {
            var l = new List<string>(items);
            l.Sort(CompareCp);
            return l;
        }

        /// <summary>
        /// 文字列の組（キー）を 1 つの文字列にする（区切りに左右されない。辞書・集合のキー用）
        /// </summary>
        public static string JoinKey(IList<string> parts)
        {
            var sb = new StringBuilder();
            foreach (string p in parts) sb.Append(p.Length.ToString(System.Globalization.CultureInfo.InvariantCulture)).Append(':').Append(p);
            return sb.ToString();
        }

        // ---------------------------------------------------------------- 10 進数

        private static string StripLeadingZeros(string s)
        {
            string t = s.TrimStart('0');
            return t.Length == 0 ? "0" : t;
        }

        /// <summary>
        /// 数のゆれを読んで (符号つき整数, 小数点以下の桁数) にする。
        /// 受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）: <c>1234</c> <c>1,234</c>（3 桁区切りだけ）<c>12.50</c> <c>+5</c> <c>-5</c> <c>−5</c> <c>△5</c> <c>▲5</c>
        /// <c>(1,234)</c> <c>¥1,234</c> <c>1,234円</c> <c>5-</c>（末尾のマイナス）<c>-¥5</c>。負の印は 1 つだけ。読めないと !PARSE、桁が 38 を超えると !RANGE。
        /// mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・2 小数点以下の末尾の 0 を落とす。
        /// </summary>
        public static DecNum ReadNumber(string text, int mode = 0)
        {
            string s = FoldWidth(text);
            s = s.Replace('－', '-').Replace('−', '-').Replace('￥', '¥').Replace('，', ',');
            s = Strip(s);
            int neg = 0;
            if (s.Length >= 2 && s[0] == '(' && s[s.Length - 1] == ')')
            {
                neg++;
                s = Strip(s.Substring(1, s.Length - 2));
            }
            if (s.Length > 0 && (s[0] == '△' || s[0] == '▲'))
            {
                neg++;
                s = Strip(s.Substring(1));
            }
            if (s.Length > 0 && (s[0] == '+' || s[0] == '-'))
            {
                if (s[0] == '-') neg++;
                s = Strip(s.Substring(1));
            }
            if (s.Length > 0 && s[0] == '¥')
            {
                s = Strip(s.Substring(1));
                if (s.Length > 0 && (s[0] == '+' || s[0] == '-'))
                {
                    if (s[0] == '-') neg++;
                    s = Strip(s.Substring(1));
                }
            }
            if (s.Length > 0 && s[s.Length - 1] == '円') s = Strip(s.Substring(0, s.Length - 1));
            if (s.Length > 0 && s[s.Length - 1] == '-')
            {
                neg++;
                s = Strip(s.Substring(0, s.Length - 1));
            }
            if (neg > 1 || s.Length == 0) throw Fail.Parse("読み取れません", null, MigrateErrorCodes.NumberUnreadable);
            string ip, fp;
            int dot = s.IndexOf('.');
            if (dot >= 0)
            {
                ip = s.Substring(0, dot);
                fp = s.Substring(dot + 1);
                if (!IsDig(fp)) throw Fail.Parse("読み取れません", null, MigrateErrorCodes.NumberUnreadable);
            }
            else
            {
                ip = s;
                fp = "";
            }
            if (ip.IndexOf(',') >= 0)
            {
                string[] g = ip.Split(',');
                bool ok = g[0].Length >= 1 && g[0].Length <= 3;
                for (int i = 1; ok && i < g.Length; i++) if (g[i].Length != 3) ok = false;
                for (int i = 0; ok && i < g.Length; i++) if (!IsDig(g[i])) ok = false;
                if (!ok) throw Fail.Parse("読み取れません", null, MigrateErrorCodes.NumberUnreadable);
                ip = string.Concat(g);
            }
            if (!IsDig(ip)) throw Fail.Parse("読み取れません", null, MigrateErrorCodes.NumberUnreadable);
            ip = StripLeadingZeros(ip);
            if (mode == 2) fp = fp.TrimEnd('0');
            else if (mode == 1)
            {
                if (fp.Trim('0').Length != 0) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.NotWholeNumber);
                fp = "";
            }
            if ((ip == "0" ? 0 : ip.Length) + fp.Length > MaxDigits) throw Fail.Range("範囲の外です", MigrateErrorCodes.NumberTooLong);      // 整数部が 0 だけなら 0 桁と数える
            BigInteger v = BigInteger.Parse(ip + fp, System.Globalization.CultureInfo.InvariantCulture);
            return new DecNum(neg != 0 && !v.IsZero ? BigInteger.Negate(v) : v, fp.Length);
        }

        /// <summary>整数 v と小数点以下の桁数 scale から、小数の文字列（<c>-1.50</c>）にする</summary>
        public static string FmtDec(BigInteger v, int scale)
        {
            BigInteger a = BigInteger.Abs(v);
            string s = a.ToString(System.Globalization.CultureInfo.InvariantCulture).PadLeft(scale + 1, '0');
            string body = scale == 0 ? s : s.Substring(0, s.Length - scale) + "." + s.Substring(s.Length - scale);
            return v.Sign < 0 ? "-" + body : body;
        }

        /// <summary>小数点以下の桁数を s から newScale にする（桁が減るときは端数処理 mode）</summary>
        public static BigInteger Rescale(BigInteger v, int s, int newScale, int mode)
        {
            if (newScale >= s) return v * Num.Pow10(newScale - s);
            return Num.RoundDiv(v, Num.Pow10(s - newScale), mode);
        }

        /// <summary>絶対値の 10 進の桁数</summary>
        public static int NDigits(BigInteger v)
        {
            return BigInteger.Abs(v).ToString(System.Globalization.CultureInfo.InvariantCulture).Length;
        }

        /// <summary>2 つの数を比べる（-1・0・1）</summary>
        public static int DecCmp(DecNum a, DecNum b)
        {
            int s = Math.Max(a.S, b.S);
            BigInteger x = a.V * Num.Pow10(s - a.S), y = b.V * Num.Pow10(s - b.S);
            return x.CompareTo(y) < 0 ? -1 : (x.CompareTo(y) > 0 ? 1 : 0);
        }

        // ---------------------------------------------------------------- 空・真偽のゆれ

        private static readonly string[] BlankTokens = { "", "null", "nil", "n/a", "-", "--", "\\n" };

        private static readonly string[] TrueTokens =
        {
            "1", "y", "yes", "true", "t", "on", "有", "有り", "あり", "○", "〇", "◯", "◎",
            "はい", "要", "真",
        };

        private static readonly string[] FalseTokens =
        {
            "0", "n", "no", "false", "f", "off", "無", "無し", "なし", "×", "✕", "いいえ",
            "不要", "偽",
        };

        private static string Tok(string s)
        {
            return AsciiLower(Strip(FoldWidth(s)));
        }

        /// <summary>空のゆれ（空・NULL・-・n/a など）か</summary>
        public static bool IsBlank(string text)
        {
            return Array.IndexOf(BlankTokens, Tok(text)) >= 0;
        }

        /// <summary>真偽のゆれを読む。空なら null、読めなければ !INVALID</summary>
        public static bool? ParseBool(string text)
        {
            string t = Tok(text);
            if (Array.IndexOf(BlankTokens, t) >= 0) return null;
            if (Array.IndexOf(TrueTokens, t) >= 0) return true;
            if (Array.IndexOf(FalseTokens, t) >= 0) return false;
            throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadBool);
        }

        // ---------------------------------------------------------------- 長さ・文字

        /// <summary>長さの数え方: 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数。CP932 で表せない文字があれば !INVALID</summary>
        public static int CharLen(int cp, int unit)
        {
            if (unit == 0) return 1;
            if (unit == 2) return cp < 0x80 ? 1 : cp < 0x800 ? 2 : cp < 0x10000 ? 3 : 4;
            if (!MileageTechno.HikariKit.Text.Cp932.IsCp932Char(cp)) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.CharNotCp932);
            return (cp <= 0x7F || (cp >= 0xFF61 && cp <= 0xFF9F)) ? 1 : 2;
        }

        /// <summary>文字列の長さ（unit は <see cref="CharLen"/> と同じ）</summary>
        public static int TextLength(string s, int unit)
        {
            int total = 0;
            foreach (int cp in CodePoints.ToArray(s)) total += CharLen(cp, unit);
            return total;
        }

        /// <summary>対になっていないサロゲートがあれば !INVALID</summary>
        public static void SurrogateFree(string s)
        {
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (char.IsHighSurrogate(c) && i + 1 < s.Length && char.IsLowSurrogate(s[i + 1]))
                {
                    i++;
                    continue;
                }
                if (char.IsSurrogate(c)) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.SurrogateChar);
            }
        }

        /// <summary>
        /// (整数, 桁数) の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
        /// check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE（答えだけを確かめる）。
        /// check でない（等しいかを調べるだけの）ときは大きさを見ない。
        /// </summary>
        public static DecNum SumScaled(IList<DecNum> vals, bool check = true)
        {
            int sc = 0;
            foreach (DecNum d in vals) if (d.S > sc) sc = d.S;
            if (sc > MaxScaleSum) throw Fail.Range("範囲の外です", MigrateErrorCodes.ScaleTooLarge);
            BigInteger total = BigInteger.Zero;
            foreach (DecNum d in vals) total += d.V * Num.Pow10(sc - d.S);
            if (check && BigInteger.Abs(total) > I63) throw Fail.Range("範囲の外です", MigrateErrorCodes.SumOutOfRange);
            return new DecNum(total, sc);
        }
    }
}
