using System;
using System.Text;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.DatesText
{
    /// <summary>
    /// 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
    /// 読み取りの誤りは、読めない形が Parse、形は読めるが存在しない日・元号の期間外・曜日の食い違いが Invalid、
    /// 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が Range。関数 id は <c>dates.text.*</c>。
    /// </summary>
    public static class DateText
    {
        /// <summary>format_range の書式: 2026年4月1日〜2027年3月31日</summary>
        public const int RangeSeireki = 0;
        /// <summary>format_range の書式: 2026年4月1日〜30日（同じ年・月を省く）</summary>
        public const int RangeSeirekiShort = 1;
        /// <summary>format_range の書式: 令和8年4月1日〜令和9年3月31日</summary>
        public const int RangeWareki = 2;
        /// <summary>format_range の書式: 令和8年4月1日〜30日（同じ元号・年・月を省く）</summary>
        public const int RangeWarekiShort = 3;
        /// <summary>format_year_month の書式: 2026年12月</summary>
        public const int YmSeireki = 0;
        /// <summary>format_year_month の書式: 令和8年12月</summary>
        public const int YmWareki = 1;
        /// <summary>format_year_month の書式: R8.12</summary>
        public const int YmAbbr = 2;
        /// <summary>format_year_month の書式: R08.12</summary>
        public const int YmAbbrZero = 3;

        private const string Ws = " \t\r\n　";
        private const string Kpos = "〇一二三四五六七八九";
        private const string Kall = "〇一二三四五六七八九十百千";
        private const long Cap = 1000000000000000L;

        /// <summary>数の読み取り結果（アラビア数字か漢数字か・値・形）</summary>
        private sealed class Num
        {
            public bool Arabic;
            public long Value;       // 10 の 15 乗で頭打ち
            public int Mod400;       // 本当の値を 400 で割った余り
            public int Digits;       // アラビア数字の桁数
            public bool Pos;         // 漢数字の並べ書き（二〇二六）
            public int PosLen;
            public bool HasSen;      // 位取りに千がある
            public int Next;
        }

        private sealed class Scanned
        {
            public EraRow Era;
            public Num Year;
            public long Month;
            public long Day;
        }

        private static string Norm(string text)
        {
            var sb = new StringBuilder(text.Length);
            foreach (char c in text)
            {
                if (c >= '！' && c <= '～') sb.Append((char)(c - 0xFEE0));
                else sb.Append(c);
            }
            return sb.ToString();
        }

        private static string StripWs(string s)
        {
            int i = 0, j = s.Length;
            while (i < j && Ws.IndexOf(s[i]) >= 0) i++;
            while (j > i && Ws.IndexOf(s[j - 1]) >= 0) j--;
            return s.Substring(i, j - i);
        }

        private static string AsciiLower(string s)
        {
            var sb = new StringBuilder(s.Length);
            foreach (char c in s) sb.Append(c >= 'A' && c <= 'Z' ? (char)(c + 32) : c);
            return sb.ToString();
        }

        private static bool StartsAt(string s, int i, string prefix)
        {
            return i >= 0 && i + prefix.Length <= s.Length && string.CompareOrdinal(s, i, prefix, 0, prefix.Length) == 0;
        }

        /// <summary>曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0</summary>
        private static int WeekdayToken(string tok)
        {
            if (tok.Length == 1 && DateCore.WdKanji.IndexOf(tok[0]) >= 0) return DateCore.WdKanji.IndexOf(tok[0]) + 1;
            if (tok.Length == 3 && DateCore.WdKanji.IndexOf(tok[0]) >= 0 && tok.Substring(1) == "曜日")
                return DateCore.WdKanji.IndexOf(tok[0]) + 1;
            string low = AsciiLower(tok);
            for (int i = 0; i < 7; i++)
            {
                if (low == AsciiLower(DateCore.WdEn3[i]) || low == AsciiLower(DateCore.WdEn[i])) return i + 1;
            }
            return 0;
        }

        private static bool IsKall(char c)
        {
            return Kall.IndexOf(c) >= 0;
        }

        /// <summary>語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（<c>20 26</c>）に空白があれば Parse</summary>
        private static string SqueezeWs(string s)
        {
            var sb = new StringBuilder(s.Length);
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (Ws.IndexOf(c) >= 0)
                {
                    if (i > 0 && i < s.Length - 1)
                    {
                        char a = s[i - 1];
                        int j = i + 1;
                        while (j < s.Length && Ws.IndexOf(s[j]) >= 0) j++;
                        bool aNum = (a >= '0' && a <= '9') || IsKall(a);
                        bool bNum = j >= s.Length || (s[j] >= '0' && s[j] <= '9') || IsKall(s[j]);   // 末尾は空の文字として「含まれる」扱い（手本と同じ）
                        if (aNum && bNum) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                    }
                    continue;
                }
                sb.Append(c);
            }
            return sb.ToString();
        }

        /// <summary>
        /// 末尾の曜日を取り除く。決め: <c>(月)</c> <c>(月曜日)</c> <c>(Mon)</c> <c>(Monday)</c> のかっこつきと、かっこなしの <c>月曜日</c> だけ。
        /// 日付と曜日の間の空白は可。英語は大文字小文字を区別しない。曜日が無ければ 0
        /// </summary>
        private static string StripWeekday(string s, out int wd)
        {
            wd = 0;
            if (s.EndsWith(")", StringComparison.Ordinal))
            {
                int i = s.LastIndexOf('(');
                if (i >= 0)
                {
                    int w = WeekdayToken(s.Substring(i + 1, s.Length - 1 - (i + 1)));
                    if (w != 0)
                    {
                        wd = w;
                        return StripWs(s.Substring(0, i));
                    }
                }
            }
            if (s.Length >= 3 && s.EndsWith("曜日", StringComparison.Ordinal) && DateCore.WdKanji.IndexOf(s[s.Length - 3]) >= 0)
            {
                wd = DateCore.WdKanji.IndexOf(s[s.Length - 3]) + 1;
                return StripWs(s.Substring(0, s.Length - 3));
            }
            return s;
        }

        /// <summary>
        /// 漢数字の並びの値。位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない（null）
        /// </summary>
        private static Num KanjiValue(string tok)
        {
            bool allPos = true;
            foreach (char c in tok) if (Kpos.IndexOf(c) < 0) { allPos = false; break; }
            var r = new Num();
            if (allPos)
            {
                long v = 0;
                int m = 0;
                foreach (char c in tok)
                {
                    int d = Kpos.IndexOf(c);
                    v = v * 10 + d;
                    if (v > Cap) v = Cap;
                    m = (m * 10 + d) % 400;
                }
                r.Value = v;
                r.Mod400 = m;
                r.Pos = true;
                r.PosLen = tok.Length;
                return r;
            }
            const string Digits1 = "一二三四五六七八九";
            string units = "千百十";
            int[] mults = { 1000, 100, 10 };
            int pos = 0;
            long total = 0;
            bool hasSen = false;
            for (int u = 0; u < 3; u++)
            {
                char unit = units[u];
                if (pos + 1 < tok.Length && Digits1.IndexOf(tok[pos]) >= 0 && tok[pos + 1] == unit)
                {
                    total += Kpos.IndexOf(tok[pos]) * mults[u];
                    pos += 2;
                    hasSen = hasSen || unit == '千';
                }
                else if (pos < tok.Length && tok[pos] == unit)
                {
                    total += mults[u];
                    pos += 1;
                    hasSen = hasSen || unit == '千';
                }
            }
            if (pos < tok.Length && Digits1.IndexOf(tok[pos]) >= 0)
            {
                total += Kpos.IndexOf(tok[pos]);
                pos++;
            }
            if (pos != tok.Length) return null;
            r.Value = total;
            r.Mod400 = (int)(total % 400);
            r.Pos = false;
            r.HasSen = hasSen;
            return r;
        }

        /// <summary>数を読む。数でなければ null。漢数字の文法違反は Parse</summary>
        private static Num ReadNum(string s, int i)
        {
            if (i >= s.Length) return null;
            char c = s[i];
            if (c >= '0' && c <= '9')
            {
                int j = i;
                long v = 0;
                int m = 0;
                while (j < s.Length && s[j] >= '0' && s[j] <= '9')
                {
                    int d = s[j] - '0';
                    v = v * 10 + d;
                    if (v > Cap) v = Cap;
                    m = (m * 10 + d) % 400;
                    j++;
                }
                return new Num { Arabic = true, Value = v, Mod400 = m, Digits = j - i, Next = j };
            }
            if (IsKall(c))
            {
                int j = i;
                while (j < s.Length && IsKall(s[j])) j++;
                Num r = KanjiValue(s.Substring(i, j - i));
                if (r == null) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                r.Next = j;
                return r;
            }
            return null;
        }

        /// <summary>元号の書き出し。読んだ長さを返す（読めなければ 0・era は null）</summary>
        private static int ReadEraPrefix(string s, out EraRow era)
        {
            foreach (EraRow e in DateCore.EraTable)
            {
                if (StartsAt(s, 0, e.Name))
                {
                    era = e;
                    return 2;
                }
            }
            foreach (EraRow e in DateCore.EraTable)
            {
                if (StartsAt(s, 0, e.Kanji1))
                {
                    era = e;
                    return 1;
                }
            }
            if (s.Length > 0 && ((s[0] >= 'A' && s[0] <= 'Z') || (s[0] >= 'a' && s[0] <= 'z')))
            {
                char u = s[0] >= 'a' ? (char)(s[0] - 32) : s[0];
                foreach (EraRow e in DateCore.EraTable)
                {
                    if (u.ToString() == e.Letter)
                    {
                        era = e;
                        return 1;
                    }
                }
            }
            era = null;
            return 0;
        }

        /// <summary>西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → Parse）</summary>
        private static bool GregYearOk(Num t)
        {
            if (t.Arabic) return t.Digits == 4;
            return t.Pos ? t.PosLen == 4 : t.HasSen;
        }

        /// <summary>日付（年月日）か年月の書き方を読む。意味の検査はしない</summary>
        private static Scanned Scan(string s, bool withDay)
        {
            if (withDay && s.Length == 8 && DateCore.IsDig(s))
            {
                return new Scanned
                {
                    Era = null,
                    Year = new Num { Arabic = true, Value = DateCore.DigVal(s.Substring(0, 4)), Digits = 4 },
                    Month = DateCore.DigVal(s.Substring(4, 2)),
                    Day = DateCore.DigVal(s.Substring(6)),
                };
            }
            if (!withDay && s.Length == 6 && DateCore.IsDig(s))
            {
                return new Scanned
                {
                    Era = null,
                    Year = new Num { Arabic = true, Value = DateCore.DigVal(s.Substring(0, 4)), Digits = 4 },
                    Month = DateCore.DigVal(s.Substring(4)),
                    Day = -1,
                };
            }
            EraRow era;
            int k = ReadEraPrefix(s, out era);
            int i = k;
            bool gan = false;
            Num y;
            if (era != null)
            {
                if (StartsAt(s, i, "元"))
                {
                    gan = true;
                    y = new Num { Arabic = false, Value = 1, Mod400 = 1, Pos = false };
                    i += 1;
                }
                else
                {
                    Num t = ReadNum(s, i);
                    if (t == null) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                    if (t.Arabic && t.Digits > 3) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                    y = t;
                    i = t.Next;
                }
            }
            else
            {
                Num t = ReadNum(s, i);
                if (t == null || !GregYearOk(t)) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                y = t;
                i = t.Next;
            }
            if (i >= s.Length) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
            char sep = s[i];
            bool marker;
            if (sep == '年') marker = true;
            else if ((sep == '.' || sep == '/' || sep == '-') && !gan && y.Arabic) marker = false;   // 記号の区切りは半角の数だけ
            else throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
            i += 1;
            Num tm = ReadNum(s, i);
            if (tm == null || (tm.Arabic && tm.Digits > 2) || (!marker && !tm.Arabic)) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
            long mv = tm.Value;
            i = tm.Next;
            long dv = -1;
            if (marker)
            {
                if (!StartsAt(s, i, "月")) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                i += 1;
                if (withDay)
                {
                    Num td = ReadNum(s, i);
                    if (td == null || (td.Arabic && td.Digits > 2)) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                    dv = td.Value;
                    i = td.Next;
                    if (!StartsAt(s, i, "日")) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                    i += 1;
                }
            }
            else if (withDay)
            {
                if (i >= s.Length || s[i] != sep) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                Num td = ReadNum(s, i + 1);
                if (td == null || !td.Arabic || td.Digits > 2) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
                dv = td.Value;
                i = td.Next;
            }
            if (i != s.Length) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
            return new Scanned { Era = era, Year = y, Month = mv, Day = dv };
        }

        private static int ResolveDate(Scanned sc)
        {
            long m = sc.Month, d = sc.Day;
            EraRow era = sc.Era;
            Num yv = sc.Year;
            if (era == null)
            {
                if (m < 1 || m > 12 || d < 1 || d > DateCore.Dim(yv.Value, (int)m)) throw DateCore.InvalidError("存在しない日付です", ComErrorCodes.NoSuchDate);
                if (yv.Value < 1 || yv.Value > 9999) throw DateCore.RangeError("年は 1〜9999 です", DatesErrorCodes.YearOutOfRange);
                return (int)DateCore.ToOrd(yv.Value, (int)m, (int)d);
            }
            if (yv.Value < 1) throw DateCore.InvalidError("和暦の年は 1 以上です", DatesErrorCodes.BadEraYear);
            long eraYear = DateCore.FromOrd(era.Start).Year;
            long gy = eraYear + yv.Value - 1;
            // うるう年かどうかは年を 400 で割った余りだけで決まる（長い並べ書きで頭打ちになっても正しく判定できる）
            long g400 = DateCore.FloorMod(eraYear + yv.Mod400 - 1, 400);
            if (m < 1 || m > 12 || d < 1 || d > DateCore.Dim(g400, (int)m)) throw DateCore.InvalidError("存在しない日付です", ComErrorCodes.NoSuchDate);
            long n = DateCore.ToOrd(gy, (int)m, (int)d);
            if (n < DateCore.WarekiMinOrd) throw DateCore.RangeError("和暦は 1873-01-01〜2099-12-31 だけです", DatesErrorCodes.WarekiOutOfRange);
            if (n < era.Start || (era.End != EraRow.NoEnd && n > era.End)) throw DateCore.InvalidError("その元号の期間にない日です", DatesErrorCodes.OutsideEra);
            if (n > DateCore.WarekiMaxOrd) throw DateCore.RangeError("和暦は 1873-01-01〜2099-12-31 だけです", DatesErrorCodes.WarekiOutOfRange);
            return (int)n;
        }

        private static int ParseDateOrd(string text)
        {
            string s = StripWs(Norm(text));
            int wd;
            s = StripWeekday(s, out wd);
            if (s.Length == 0) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
            s = SqueezeWs(s);
            Scanned sc = Scan(s, true);
            int n = ResolveDate(sc);
            if (wd != 0 && DateCore.IsoWd(n) != wd) throw DateCore.InvalidError("曜日が日付と合いません", DatesTextErrorCodes.WeekdayMismatch);      // 曜日が日付と合わない
            return n;
        }

        private static string FmtEraYear(int ey)
        {
            return ey == 1 ? "元" : DateCore.Str(ey);
        }

        // 長い記号から先に読む（同じ長さの中の順は問わない）
        private static readonly string[] Tokens =
        {
            "yyyy", "dddd", "aaaa", "ddd", "ggg", "aaa", "yy", "mm", "dd", "gg", "ee", "m", "d", "g", "e", "E",
        };

        private static string FormatDateOrd(int n, string pattern)
        {
            Ymd p = DateCore.FromOrd(n);
            int wd = DateCore.IsoWd(n) - 1;
            var sb = new StringBuilder();
            int i = 0;
            while (i < pattern.Length)
            {
                char c = pattern[i];
                if (c == '"')
                {
                    int j = pattern.IndexOf('"', i + 1);
                    if (j < 0) throw DateCore.InvalidError("引用符が閉じていません", DatesTextErrorCodes.UnclosedQuote);          // 決め: 閉じていない引用符は Invalid
                    sb.Append(pattern, i + 1, j - i - 1);
                    i = j + 1;
                    continue;
                }
                string tok = null;
                foreach (string t in Tokens)
                {
                    if (StartsAt(pattern, i, t))
                    {
                        tok = t;
                        break;
                    }
                }
                if (tok == null)
                {
                    sb.Append(c);
                    i++;
                    continue;
                }
                i += tok.Length;
                switch (tok)
                {
                    case "yyyy": sb.Append(DateCore.Pad(p.Year, 4)); break;
                    case "yy": sb.Append(DateCore.Pad(p.Year % 100, 2)); break;
                    case "m": sb.Append(DateCore.Str(p.Month)); break;
                    case "mm": sb.Append(DateCore.Pad(p.Month, 2)); break;
                    case "d": sb.Append(DateCore.Str(p.Day)); break;
                    case "dd": sb.Append(DateCore.Pad(p.Day, 2)); break;
                    case "dddd": sb.Append(DateCore.WdEn[wd]); break;
                    case "ddd": sb.Append(DateCore.WdEn3[wd]); break;
                    case "aaaa": sb.Append(DateCore.WdKanji.Substring(wd, 1)).Append("曜日"); break;
                    case "aaa": sb.Append(DateCore.WdKanji.Substring(wd, 1)); break;
                    default:
                        EraRow e = DateCore.EraOfOrd(n);
                        int ey = DateCore.EraYearOf(n);
                        switch (tok)
                        {
                            case "ggg": sb.Append(e.Name); break;
                            case "gg": sb.Append(e.Kanji1); break;
                            case "g": sb.Append(e.Letter); break;
                            case "e": sb.Append(DateCore.Str(ey)); break;
                            case "ee": sb.Append(DateCore.Pad(ey, 2)); break;
                            default: sb.Append(FmtEraYear(ey)); break;
                        }
                        break;
                }
            }
            return sb.ToString();
        }

        private static string FormatRangeOrd(int a, int b, int style)
        {
            if (style < 0 || style > 3) throw DateCore.InvalidError("書式の番号が不正です", ComErrorCodes.BadEnum);
            if (a > b) throw DateCore.InvalidError("終了日が開始日より前です", DatesCalcErrorCodes.EndBeforeStart);
            if (style == 0 || style == 1)
            {
                Ymd ap = DateCore.FromOrd(a);
                Ymd bp = DateCore.FromOrd(b);
                string left = DateCore.Str(ap.Year) + "年" + DateCore.Str(ap.Month) + "月" + DateCore.Str(ap.Day) + "日";
                if (style == 1 && a == b) return left;                     // 同じ日なら日付 1 つだけ
                string right;
                if (style == 0 || ap.Year != bp.Year)
                    right = DateCore.Str(bp.Year) + "年" + DateCore.Str(bp.Month) + "月" + DateCore.Str(bp.Day) + "日";
                else if (ap.Month != bp.Month) right = DateCore.Str(bp.Month) + "月" + DateCore.Str(bp.Day) + "日";
                else right = DateCore.Str(bp.Day) + "日";
                return left + "〜" + right;
            }
            EraRow ea = DateCore.EraOfOrd(a);
            int eya = DateCore.EraYearOf(a);
            EraRow eb = DateCore.EraOfOrd(b);
            int eyb = DateCore.EraYearOf(b);
            Ymd am = DateCore.FromOrd(a);
            Ymd bm = DateCore.FromOrd(b);
            string l2 = ea.Name + FmtEraYear(eya) + "年" + DateCore.Str(am.Month) + "月" + DateCore.Str(am.Day) + "日";
            if (style == 3 && a == b) return l2;
            string r2;
            if (style == 2 || !ReferenceEquals(ea, eb) || eya != eyb)
                r2 = eb.Name + FmtEraYear(eyb) + "年" + DateCore.Str(bm.Month) + "月" + DateCore.Str(bm.Day) + "日";
            else if (am.Month != bm.Month) r2 = DateCore.Str(bm.Month) + "月" + DateCore.Str(bm.Day) + "日";
            else r2 = DateCore.Str(bm.Day) + "日";
            return l2 + "〜" + r2;
        }

        private static string ParseYearMonthText(string text)
        {
            string s = StripWs(Norm(text));
            s = SqueezeWs(s);
            if (s.Length > 1 && (s[s.Length - 1] == '分' || s[s.Length - 1] == '度'))      // 決め: 分 度 はどの書き方の後ろにもつけてよい
                s = s.Substring(0, s.Length - 1);
            if (s.Length == 0) throw DateCore.ParseError("読み取れません", DatesTextErrorCodes.Unreadable);
            Scanned sc = Scan(s, false);
            long m = sc.Month;
            if (m < 1 || m > 12) throw DateCore.InvalidError("不正な値です", DatesCalcErrorCodes.BadMonth);
            Num yv = sc.Year;
            if (sc.Era == null)
            {
                if (yv.Value < 1 || yv.Value > 9999) throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.YearOutOfRange);
                return DateCore.FmtYm((int)yv.Value, (int)m);
            }
            EraRow era = sc.Era;
            if (yv.Value < 1) throw DateCore.InvalidError("不正な値です", DatesErrorCodes.BadEraYear);
            long gy = DateCore.FromOrd(era.Start).Year + yv.Value - 1;
            long first = DateCore.ToOrd(gy, (int)m, 1), last = DateCore.ToOrd(gy, (int)m, DateCore.Dim(gy, (int)m));
            if (last < DateCore.WarekiMinOrd) throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.WarekiOutOfRange);
            if (last < era.Start || (era.End != EraRow.NoEnd && first > era.End)) throw DateCore.InvalidError("不正な値です", DatesErrorCodes.OutsideEra);   // 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
            if (first > DateCore.WarekiMaxOrd) throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.WarekiOutOfRange);
            return DateCore.FmtYm((int)gy, (int)m);
        }

        private static string FormatYearMonthText(string ym, int style)
        {
            Ymd p = DateCore.ParseYm(ym);
            if (style == 0) return DateCore.Str(p.Year) + "年" + DateCore.Str(p.Month) + "月";
            if (style < 1 || style > 3) throw DateCore.InvalidError("不正な値です", ComErrorCodes.BadEnum);
            long last = DateCore.ToOrd(p.Year, p.Month, DateCore.Dim(p.Year, p.Month));    // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
            EraRow e = DateCore.EraOfOrd(last);
            int ey = DateCore.EraYearOf(last);
            if (style == 1) return e.Name + FmtEraYear(ey) + "年" + DateCore.Str(p.Month) + "月";
            if (style == 2) return e.Letter + DateCore.Str(ey) + "." + DateCore.Str(p.Month);
            return e.Letter + DateCore.Pad(ey, 2) + "." + DateCore.Pad(p.Month, 2);
        }

        /// <summary>西暦・和暦・漢数字・曜日つきの日付を読んで <see cref="DateTime"/> にする</summary>
        public static DateTime ParseDate(string text)
        {
            try
            {
                return DateCore.DateOf(ParseDateOrd(text));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextParseDate, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く</summary>
        public static string FormatDate(DateTime date, string pattern)
        {
            try
            {
                return FormatDateOrd(DateCore.OrdOf(date), pattern);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextFormatDate, new object[] { date, pattern }))
            {
                throw;
            }
        }

        /// <summary>期間を文字にする。from が後なら Invalid</summary>
        public static string FormatRange(DateTime fromDate, DateTime toDate, int style = 0)
        {
            try
            {
                return FormatRangeOrd(DateCore.OrdOf(fromDate), DateCore.OrdOf(toDate), style);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextFormatRange, new object[] { fromDate, toDate, style }))
            {
                throw;
            }
        }

        /// <summary>年月を読んで <c>YYYY-MM</c> にする</summary>
        public static string ParseYearMonth(string text)
        {
            try
            {
                return ParseYearMonthText(text);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextParseYearMonth, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary><c>YYYY-MM</c> を文字にする（元号をまたぐ月は月末の日の元号）</summary>
        public static string FormatYearMonth(string ym, int style = 0)
        {
            try
            {
                return FormatYearMonthText(ym, style);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTextErrorCodes.LookTextFormatYearMonth, new object[] { ym, style }))
            {
                throw;
            }
        }
    }
}
