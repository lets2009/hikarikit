using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.DatesCalendar
{
    /// <summary>
    /// 会社のカレンダー：文字で書いた定義（<c>base=std;weekly=wed;dates=…</c>）から営業日を数える・探す・動かす／営業時間で期限を求める。
    /// 最後の引数 <c>calendar</c> が定義の文字列。定義の誤りは <see cref="HikariKitCalendarException"/>（Where に場所）。
    /// 祝日を使う定義（<c>holiday=jp</c>・<c>base</c> が std・bank・gov）は 1955〜2099 年だけ（外は Range）。
    /// 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ Range。関数 id は <c>dates.calendar.*</c>。
    /// </summary>
    public static class CompanyCalendar
    {
        /// <summary>adjust の寄せ方: そのまま</summary>
        public const int AdjustNone = 0;
        /// <summary>adjust の寄せ方: 翌営業日</summary>
        public const int AdjustNext = 1;
        /// <summary>adjust の寄せ方: 前営業日</summary>
        public const int AdjustPrev = 2;
        /// <summary>adjust の寄せ方: 翌営業日（月をまたぐなら前営業日）</summary>
        public const int AdjustNextOrPrev = 3;
        /// <summary>adjust の寄せ方: 前営業日（月をまたぐなら翌営業日）</summary>
        public const int AdjustPrevOrNext = 4;

        private const string Ws = " \t\r\n　";
        private static readonly string[] CalWd = { "mon", "tue", "wed", "thu", "fri", "sat", "sun" };
        private static readonly string[] CalNames = { "base", "weekly", "nth", "yearly", "holiday", "dates", "work" };
        private static readonly string[] CalBases = { "none", "std", "bank", "gov" };
        private static readonly string[] NthHeads = { "1", "2", "3", "4", "5", "-1", "-2", "-3", "-4", "-5" };

        /// <summary>読み込んだカレンダーの定義</summary>
        public sealed class Cal
        {
            /// <summary>土台の種類（none・std・bank・gov）</summary>
            public string Base = "none";
            /// <summary>毎週の休みの曜日（ISO の曜日 1〜7）</summary>
            public readonly bool[] Weekly = new bool[8];          // ISO の曜日 1〜7
            /// <summary>第 n 曜日の休み</summary>
            public List<int[]> Nth = new List<int[]>();            // {n, 曜日}
            /// <summary>毎年の休み（月日の範囲）</summary>
            public List<int[]> Yearly = new List<int[]>();         // {月*100+日 の始め, 終わり}
            /// <summary>祝日の扱い</summary>
            public string Holiday = "none";
            /// <summary>指定した休みの日（通日の範囲）</summary>
            public List<long[]> Dates = new List<long[]>();        // {通日の始め, 終わり}
            /// <summary>指定した出勤の日（通日の範囲）</summary>
            public List<long[]> Work = new List<long[]>();
            /// <summary>元の定義の文字列</summary>
            public string Text = "";
            /// <summary>祝日を使うか</summary>
            public bool UsesHoliday;
        }

        private static readonly Dictionary<string, Cal> CalCache = new Dictionary<string, Cal>();

        internal static HikariKitCalendarException InvalidAt(string where = null, string message = "カレンダーの定義が不正です", string errorCode = null)
        {
            return new HikariKitCalendarException(message + (string.IsNullOrEmpty(where) ? "" : "（" + where + "）"), where, errorCode);
        }

        private static string[] Items(string value)
        {
            return value.Length != 0 ? value.Split(',') : new string[0];
        }

        private static int ParseMd(string t, string name, int idx)
        {
            string where = name + ":" + DateCore.Str(idx);
            if (t.Length != 5 || t[2] != '-' || !DateCore.IsDig(t.Substring(0, 2)) || !DateCore.IsDig(t.Substring(3))) throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadYearlyItem);
            int m = (int)DateCore.DigVal(t.Substring(0, 2)), d = (int)DateCore.DigVal(t.Substring(3));
            if (m < 1 || m > 12 || d < 1 || d > DateCore.Dim(2000, m)) throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadYearlyItem);      // 2/29 は書いてよい（うるう年だけ休み）
            return m * 100 + d;
        }

        private static long[] ParseDateItem(string t, string name, int idx)
        {
            string where = name + ":" + DateCore.Str(idx);
            string[] parts = t.Split(new[] { ".." }, StringSplitOptions.None);
            if (parts.Length > 2) throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDateItem);
            int a, b;
            if (!DateCore.TryParseIso(parts[0], out a)) throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDateItem);
            b = a;
            if (parts.Length == 2 && !DateCore.TryParseIso(parts[1], out b)) throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDateItem);
            if (a > b) throw InvalidAt(where, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDateItem);
            return new[] { (long)a, (long)b };
        }

        private static int CompareIntPairs(int[] x, int[] y)
        {
            return x[0] != y[0] ? x[0].CompareTo(y[0]) : x[1].CompareTo(y[1]);
        }

        private static int CompareLongPairs(long[] x, long[] y)
        {
            return x[0] != y[0] ? x[0].CompareTo(y[0]) : x[1].CompareTo(y[1]);
        }

        private static void SortDistinct(List<int[]> list, Comparison<int[]> cmp)
        {
            list.Sort(cmp);
            for (int i = list.Count - 1; i > 0; i--)
            {
                if (cmp(list[i], list[i - 1]) == 0) list.RemoveAt(i);
            }
        }

        private static void SortDistinct(List<long[]> list)
        {
            list.Sort(CompareLongPairs);
            for (int i = list.Count - 1; i > 0; i--)
            {
                if (CompareLongPairs(list[i], list[i - 1]) == 0) list.RemoveAt(i);
            }
        }

        private static string FmtMd(int md)
        {
            return DateCore.Pad(md / 100, 2) + "-" + DateCore.Pad(md % 100, 2);
        }

        private static string FmtRanges(List<long[]> rs)
        {
            var sb = new StringBuilder();
            for (int i = 0; i < rs.Count; i++)
            {
                if (i > 0) sb.Append(',');
                sb.Append(DateCore.FmtDate(rs[i][0]));
                if (rs[i][0] != rs[i][1]) sb.Append("..").Append(DateCore.FmtDate(rs[i][1]));
            }
            return sb.ToString();
        }

        /// <summary>
        /// カレンダーの定義を読む。決め: 空の区切り（末尾の <c>;</c> など）は無視。<c>名前</c> だけで <c>=</c> が無いものは Invalid（場所は名前）。
        /// 値が空の <c>weekly=</c> などの並びは「なし」、<c>base=</c>・<c>holiday=</c> は Invalid（場所は名前）。
        /// </summary>
        private static Cal ParseCalendarUncached(string text)
        {
            var cal = new Cal();
            var clean = new StringBuilder();
            foreach (char c in text) if (Ws.IndexOf(c) < 0) clean.Append(c);
            var seen = new HashSet<string>();
            foreach (string seg in clean.ToString().Split(';'))
            {
                if (seg.Length == 0) continue;
                int eqi = seg.IndexOf('=');
                string name = eqi < 0 ? seg : seg.Substring(0, eqi);
                string value = eqi < 0 ? "" : seg.Substring(eqi + 1);
                if (Array.IndexOf(CalNames, name) < 0) throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.UnknownOrDuplicateName);
                if (!seen.Add(name)) throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.UnknownOrDuplicateName);
                if (eqi < 0) throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.MissingEquals);
                if (name == "base")
                {
                    if (Array.IndexOf(CalBases, value) < 0) throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadBaseOrHoliday);
                    cal.Base = value;
                }
                else if (name == "holiday")
                {
                    if (value != "jp" && value != "none") throw InvalidAt(name, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadBaseOrHoliday);
                    cal.Holiday = value;
                }
                else if (name == "weekly")
                {
                    string[] items = Items(value);
                    for (int i = 0; i < items.Length; i++)
                    {
                        int w = Array.IndexOf(CalWd, items[i]);
                        if (w < 0) throw InvalidAt("weekly:" + DateCore.Str(i + 1), "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadWeeklyOrNth);
                        cal.Weekly[w + 1] = true;
                    }
                }
                else if (name == "nth")
                {
                    string[] items = Items(value);
                    for (int i = 0; i < items.Length; i++)
                    {
                        string t = items[i];
                        string wd = t.Length >= 3 ? t.Substring(t.Length - 3) : t;
                        string head = t.Length > 3 ? t.Substring(0, t.Length - 3) : "";
                        int w = Array.IndexOf(CalWd, wd);
                        if (w < 0 || Array.IndexOf(NthHeads, head) < 0) throw InvalidAt("nth:" + DateCore.Str(i + 1), "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadWeeklyOrNth);
                        cal.Nth.Add(new[] { int.Parse(head, System.Globalization.CultureInfo.InvariantCulture), w + 1 });
                    }
                }
                else if (name == "yearly")
                {
                    string[] items = Items(value);
                    for (int i = 0; i < items.Length; i++)
                    {
                        string[] parts = items[i].Split(new[] { ".." }, StringSplitOptions.None);
                        if (parts.Length > 2) throw InvalidAt("yearly:" + DateCore.Str(i + 1), "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadYearlyItem);
                        int a = ParseMd(parts[0], "yearly", i + 1);
                        int b = parts.Length == 1 ? a : ParseMd(parts[1], "yearly", i + 1);
                        cal.Yearly.Add(new[] { a, b });
                    }
                }
                else
                {
                    string[] items = Items(value);
                    List<long[]> got = name == "dates" ? cal.Dates : cal.Work;
                    for (int i = 0; i < items.Length; i++) got.Add(ParseDateItem(items[i], name, i + 1));
                }
            }
            SortDistinct(cal.Nth, (x, y) => x[1] != y[1] ? x[1].CompareTo(y[1]) : x[0].CompareTo(y[0]));
            SortDistinct(cal.Yearly, CompareIntPairs);
            SortDistinct(cal.Dates);
            SortDistinct(cal.Work);
            cal.UsesHoliday = cal.Base != "none" || cal.Holiday == "jp";
            // 決まった形
            var parts2 = new List<string>();
            if (seen.Contains("base")) parts2.Add("base=" + cal.Base);
            var wk = new List<string>();
            for (int w = 1; w <= 7; w++) if (cal.Weekly[w]) wk.Add(CalWd[w - 1]);
            if (wk.Count > 0) parts2.Add("weekly=" + string.Join(",", wk.ToArray()));
            if (cal.Nth.Count > 0)
            {
                var ns = new List<string>();
                foreach (int[] x in cal.Nth) ns.Add(DateCore.Str(x[0]) + CalWd[x[1] - 1]);
                parts2.Add("nth=" + string.Join(",", ns.ToArray()));
            }
            if (cal.Yearly.Count > 0)
            {
                var ys = new List<string>();
                foreach (int[] x in cal.Yearly) ys.Add(x[0] == x[1] ? FmtMd(x[0]) : FmtMd(x[0]) + ".." + FmtMd(x[1]));
                parts2.Add("yearly=" + string.Join(",", ys.ToArray()));
            }
            if (seen.Contains("holiday")) parts2.Add("holiday=" + cal.Holiday);
            if (cal.Dates.Count > 0) parts2.Add("dates=" + FmtRanges(cal.Dates));
            if (cal.Work.Count > 0) parts2.Add("work=" + FmtRanges(cal.Work));
            cal.Text = string.Join(";", parts2.ToArray());
            return cal;
        }

        /// <summary>定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）</summary>
        public static Cal ParseCalendar(string text)
        {
            lock (CalCache)
            {
                Cal c;
                if (CalCache.TryGetValue(text, out c)) return c;
            }
            Cal cal = ParseCalendarUncached(text);
            lock (CalCache)
            {
                if (CalCache.Count >= 256) CalCache.Clear();
                CalCache[text] = cal;
            }
            return cal;
        }

        private static bool InRanges(long n, List<long[]> rs)
        {
            for (int i = 0; i < rs.Count; i++)
            {
                if (rs[i][0] <= n && n <= rs[i][1]) return true;
            }
            return false;
        }

        private static string ClosedReason(Cal cal, long n)
        {
            if (InRanges(n, cal.Work)) return null;                     // 決め: work に当たれば祝日の範囲も見ずに営業日
            Ymd p = DateCore.FromOrd(n);
            int y = p.Year, m = p.Month, d = p.Day;
            if (cal.UsesHoliday && (y < DateCore.HolMin || y > DateCore.HolMax)) throw DateCore.RangeError("祝日は 1955〜2099 年だけです", DatesErrorCodes.HolidayYearOutOfRange);
            int w = DateCore.IsoWd(n);
            if (cal.Base != "none")
            {
                if (w == 6) return "土曜";
                if (w == 7) return "日曜";
            }
            if (cal.UsesHoliday)
            {
                string h = DateCore.HolidayName(n);
                if (h != null) return h;
            }
            if (cal.Base == "bank" && ((m == 12 && d == 31) || (m == 1 && d <= 3))) return "年末年始";
            if (cal.Base == "gov" && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) return "年末年始";
            if (cal.Weekly[w]) return "毎週";
            if (cal.Nth.Count > 0)
            {
                int k = (d - 1) / 7 + 1;
                int back = (DateCore.Dim(y, m) - d) / 7 + 1;
                string wk = DateCore.WdKanji.Substring(w - 1, 1);
                foreach (int[] x in cal.Nth)
                {
                    int nn = x[0], ww = x[1];
                    if (ww == w && (k == nn || back == -nn))
                    {
                        if (nn > 0) return "第" + DateCore.Str(nn) + wk + "曜";
                        if (nn == -1) return "最終" + wk + "曜";
                        return "後ろから第" + DateCore.Str(-nn) + wk + "曜";
                    }
                }
            }
            int md = m * 100 + d;
            foreach (int[] x in cal.Yearly)
            {
                int a = x[0], b = x[1];
                if (a <= b ? (a <= md && md <= b) : (md >= a || md <= b)) return "毎年";
            }
            if (InRanges(n, cal.Dates)) return "指定日";
            return null;
        }

        /// <summary>通日 n が営業日か（読み込み済みの定義）</summary>
        public static bool IsBd(Cal cal, long n)
        {
            return ClosedReason(cal, n) == null;
        }

        /// <summary>n の次（direction=1）か前（-1）の営業日。上限の日数探して無ければ Range</summary>
        public static long Step(Cal cal, long n, int direction)
        {
            long c = n;
            for (int i = 0; i < DateCore.ListLimit; i++)
            {
                c += direction;
                if (c < DateCore.MinOrd || c > DateCore.MaxOrd) throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.DateOutOfRange);
                if (IsBd(cal, c)) return c;
            }
            throw DateCore.RangeError("3,700 日探しても営業日がありません", DatesCalendarErrorCodes.NoBusinessDayInLimit);
        }

        private static long AdjustOrd(long n, int mode, string text)
        {
            if (mode < 0 || mode > 4) throw InvalidAt(null, "カレンダーの定義が不正です", ComErrorCodes.BadEnum);                   // 列挙の番号の誤りは、定義の誤りより先
            Cal cal = ParseCalendar(text);
            if (mode == 0 || IsBd(cal, n)) return n;
            if (mode == 1) return Step(cal, n, 1);
            if (mode == 2) return Step(cal, n, -1);
            Ymd p = DateCore.FromOrd(n);
            if (mode == 3)
            {
                long f = Step(cal, n, 1);
                Ymd fp = DateCore.FromOrd(f);
                return (fp.Year == p.Year && fp.Month == p.Month) ? f : Step(cal, n, -1);
            }
            long q = Step(cal, n, -1);
            Ymd qp = DateCore.FromOrd(q);
            return (qp.Year == p.Year && qp.Month == p.Month) ? q : Step(cal, n, 1);
        }

        /// <summary>その月の全日の通日（年月の範囲を確かめる）</summary>
        public static List<long> MonthDays(int y, int m)
        {
            DateCore.NeedMonth(m);
            DateCore.NeedYear(y);
            long first = DateCore.ToOrd(y, m, 1);
            var days = new List<long>();
            for (int i = 0; i < DateCore.Dim(y, m); i++) days.Add(first + i);
            return days;
        }

        /// <summary>その月の第 k 営業日（負は月末から数える）。無ければ Invalid</summary>
        public static long NthBd(Cal cal, int y, int m, int k)
        {
            if (k == 0) throw InvalidAt(null, "何番目かに 0 は渡せません", DatesErrorCodes.BadNthOrMonth);
            List<long> days = MonthDays(y, m);
            if (k < 0) days.Reverse();
            long target = Math.Abs((long)k);
            long c = 0;
            foreach (long n in days)
            {
                if (IsBd(cal, n))
                {
                    c++;
                    if (c == target) return n;
                }
            }
            throw InvalidAt(null, "その月に指定した番目の営業日がありません", DatesErrorCodes.NotEnoughBusinessDays);
        }

        // ---- 営業時間

        /// <summary>
        /// 営業時間の定義 <c>09:00-12:00,13:00-18:00</c> → {開始の分, 終了の分} の並び。誤りは Invalid。
        /// 決め: 空白は許さない。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
        /// </summary>
        internal static List<int[]> ParseHours(string text)
        {
            if (text.Length == 0) throw InvalidAt(null, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadHours);
            var res = new List<int[]>();
            foreach (string part in text.Split(','))
            {
                if (part.Length != 11 || part[5] != '-') throw InvalidAt(null, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadHours);
                int a = Hm(part.Substring(0, 5), false, DatesCalendarErrorCodes.BadHours), b = Hm(part.Substring(6), true, DatesCalendarErrorCodes.BadHours);
                if (a >= b || (res.Count > 0 && a < res[res.Count - 1][1])) throw InvalidAt(null, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadHours);
                res.Add(new[] { a, b });
            }
            return res;
        }

        internal static int Hm(string t, bool allow24, string errorCode)
        {
            if (t.Length != 5 || t[2] != ':' || !DateCore.IsDig(t.Substring(0, 2)) || !DateCore.IsDig(t.Substring(3))) throw InvalidAt(null, "HH:MM の形ではありません", errorCode);
            int h = (int)DateCore.DigVal(t.Substring(0, 2)), mi = (int)DateCore.DigVal(t.Substring(3));
            if (mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24))) throw InvalidAt(null, "時刻が不正です", errorCode);
            return h * 60 + mi;
        }

        /// <summary><c>YYYY-MM-DD HH:MM</c> → {通日, 0 時からの分}。形の誤りは Invalid</summary>
        internal static long[] ParseDt(string s)
        {
            s = OneCharPairs(s);
            if (s.Length != 16 || s[10] != ' ') throw InvalidAt(null, "カレンダーの定義が不正です", DatesCalendarErrorCodes.BadDatetime);
            long n = DateCore.ParseIso(s.Substring(0, 10));
            long hm = Hm(s.Substring(11), false, DatesCalendarErrorCodes.BadDatetime);
            return new[] { n, hm };
        }

        /// <summary>サロゲートペア（UTF-16 で 2 つ）を 1 文字に数える（長さと位置を、手本の 1 文字ずつの数え方にそろえる）。日付や時刻としては読めない文字なので、1 文字の別の文字に置く</summary>
        private static string OneCharPairs(string s)
        {
            bool any = false;
            foreach (char ch in s) if (char.IsHighSurrogate(ch)) { any = true; break; }
            if (!any) return s;
            var sb = new System.Text.StringBuilder(s.Length);
            for (int i = 0; i < s.Length; i++)
            {
                if (char.IsHighSurrogate(s[i]) && i + 1 < s.Length && char.IsLowSurrogate(s[i + 1])) { sb.Append('\uFFFD'); i++; }
                else sb.Append(s[i]);
            }
            return sb.ToString();
        }

        internal static string FmtDt(long n, long hm)
        {
            if (hm >= 1440)
            {
                n += 1;
                hm -= 1440;
                DateCore.Chk(n);
            }
            return DateCore.FmtDate(n) + " " + DateCore.Pad(hm / 60, 2) + ":" + DateCore.Pad(hm % 60, 2);
        }

        // ---------------------------------------------------------------- 公開

        /// <summary>定義を検査して決まった形に並べ直す。誤りは <see cref="HikariKitCalendarException"/>（Where に場所）</summary>
        public static string Normalize(string calendar)
        {
            try
            {
                return ParseCalendar(calendar).Text;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarNormalize, new object[] { calendar }))
            {
                throw;
            }
        }

        /// <summary>営業日か</summary>
        public static bool IsBusinessDay(DateTime date, string calendar)
        {
            try
            {
                return IsBd(ParseCalendar(calendar), DateCore.OrdOf(date));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarIsBusinessDay, new object[] { date, calendar }))
            {
                throw;
            }
        }

        /// <summary>休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら null</summary>
        public static string ClosedReason(DateTime date, string calendar)
        {
            try
            {
                return ClosedReason(ParseCalendar(calendar), DateCore.OrdOf(date));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarClosedReason, new object[] { date, calendar }))
            {
                throw;
            }
        }

        /// <summary>翌営業日（その日は含まない）</summary>
        public static DateTime NextBusinessDay(DateTime date, string calendar)
        {
            try
            {
                return DateCore.DateOf(Step(ParseCalendar(calendar), DateCore.OrdOf(date), 1));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarNextBusinessDay, new object[] { date, calendar }))
            {
                throw;
            }
        }

        /// <summary>前営業日（その日は含まない）</summary>
        public static DateTime PrevBusinessDay(DateTime date, string calendar)
        {
            try
            {
                return DateCore.DateOf(Step(ParseCalendar(calendar), DateCore.OrdOf(date), -1));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarPrevBusinessDay, new object[] { date, calendar }))
            {
                throw;
            }
        }

        /// <summary>n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）</summary>
        public static DateTime AddBusinessDays(DateTime date, int n, string calendar)
        {
            try
            {
                long day = DateCore.OrdOf(date);
                Cal cal = ParseCalendar(calendar);
                int s = n >= 0 ? 1 : -1;
                long count = Math.Abs((long)n);
                for (long i = 0; i < count; i++) day = Step(cal, day, s);
                return DateCore.DateOf(day);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarAddBusinessDays, new object[] { date, n, calendar }))
            {
                throw;
            }
        }

        /// <summary>休みの日を寄せる（mode: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌））</summary>
        public static DateTime Adjust(DateTime date, int mode, string calendar)
        {
            try
            {
                return DateCore.DateOf(AdjustOrd(DateCore.OrdOf(date), mode, calendar));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarAdjust, new object[] { date, mode, calendar }))
            {
                throw;
            }
        }

        /// <summary>両端を含む営業日数。from が後なら負</summary>
        public static int CountBusinessDays(DateTime fromDate, DateTime toDate, string calendar)
        {
            try
            {
                int a = DateCore.OrdOf(fromDate), b = DateCore.OrdOf(toDate);
                Cal cal = ParseCalendar(calendar);
                int sign = 1;
                if (a > b)
                {
                    int t = a;
                    a = b;
                    b = t;
                    sign = -1;
                }
                int c = 0;
                for (int n = a; n <= b; n++)
                {
                    if (IsBd(cal, n)) c++;
                }
                return c * sign;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarCountBusinessDays, new object[] { fromDate, toDate, calendar }))
            {
                throw;
            }
        }

        /// <summary>両端を含む営業日の一覧。3,700 個を超えると Range</summary>
        public static List<DateTime> ListBusinessDays(DateTime fromDate, DateTime toDate, string calendar)
        {
            try
            {
                int a = DateCore.OrdOf(fromDate), b = DateCore.OrdOf(toDate);
                Cal cal = ParseCalendar(calendar);
                var res = new List<DateTime>();
                for (int n = a; n <= b; n++)
                {
                    if (IsBd(cal, n))
                    {
                        res.Add(DateCore.DateOf(n));
                        if (res.Count > DateCore.ListLimit) throw DateCore.RangeError("日付が範囲外です", DatesCalcErrorCodes.ListTooLong);
                    }
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarListBusinessDays, new object[] { fromDate, toDate, calendar }))
            {
                throw;
            }
        }

        /// <summary>休みの日と理由の表 [[YYYY-MM-DD, 理由], ...]。3,700 行を超えると Range</summary>
        public static List<string[]> ListClosedDays(DateTime fromDate, DateTime toDate, string calendar)
        {
            try
            {
                int a = DateCore.OrdOf(fromDate), b = DateCore.OrdOf(toDate);
                Cal cal = ParseCalendar(calendar);
                var res = new List<string[]>();
                for (int n = a; n <= b; n++)
                {
                    string r = ClosedReason(cal, n);
                    if (r != null)
                    {
                        res.Add(new[] { DateCore.FmtDate(n), r });
                        if (res.Count > DateCore.ListLimit) throw DateCore.RangeError("日付が範囲外です", DatesCalcErrorCodes.ListTooLong);
                    }
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarListClosedDays, new object[] { fromDate, toDate, calendar }))
            {
                throw;
            }
        }

        /// <summary>月の営業日数</summary>
        public static int BusinessDaysInMonth(int year, int month, string calendar)
        {
            try
            {
                Cal cal = ParseCalendar(calendar);
                int c = 0;
                foreach (long n in MonthDays(year, month))
                {
                    if (IsBd(cal, n)) c++;
                }
                return c;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarBusinessDaysInMonth, new object[] { year, month, calendar }))
            {
                throw;
            }
        }

        /// <summary>月の n 番目の営業日（1 は月初、-1 は月末）。無ければ Invalid</summary>
        public static DateTime NthBusinessDay(int year, int month, int n, string calendar)
        {
            try
            {
                return DateCore.DateOf(NthBd(ParseCalendar(calendar), year, month, n));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarNthBusinessDay, new object[] { year, month, n, calendar }))
            {
                throw;
            }
        }

        /// <summary>月の最後の営業日</summary>
        public static DateTime LastBusinessDay(int year, int month, string calendar)
        {
            try
            {
                return DateCore.DateOf(NthBd(ParseCalendar(calendar), year, month, -1));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarLastBusinessDay, new object[] { year, month, calendar }))
            {
                throw;
            }
        }

        /// <summary>営業時間だけを数えて minutes 分後の日時（<c>YYYY-MM-DD HH:MM</c>）。hours は <c>09:00-12:00,13:00-18:00</c> の形</summary>
        public static string AddBusinessMinutes(string datetimeText, int minutes, string hours, string calendar)
        {
            try
            {
                long[] dt = ParseDt(datetimeText);
                if (minutes < 0) throw InvalidAt(null, "カレンダーの定義が不正です", DatesCalendarErrorCodes.NegativeMinutes);
                List<int[]> periods = ParseHours(hours);
                Cal cal = ParseCalendar(calendar);
                long day = dt[0], t = dt[1];
                if (!IsBd(cal, day))
                {
                    day = Step(cal, day, 1);
                    t = 0;
                }
                long remaining = minutes;
                while (true)
                {
                    foreach (int[] p in periods)
                    {
                        long s = p[0], e = p[1];
                        if (e <= t) continue;                    // もう終わった時間帯
                        long start = Math.Max(s, t);
                        if (remaining <= e - start) return FmtDt(day, start + remaining);
                        remaining -= e - start;
                    }
                    day = Step(cal, day, 1);
                    t = 0;
                }
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarAddBusinessMinutes, new object[] { datetimeText, minutes, hours, calendar }))
            {
                throw;
            }
        }

        /// <summary>2 つの日時（<c>YYYY-MM-DD HH:MM</c>）の間の営業時間（分）。from が後なら負</summary>
        public static long BusinessMinutesBetween(string fromDatetime, string toDatetime, string hours, string calendar)
        {
            try
            {
                long[] a = ParseDt(fromDatetime);
                long[] b = ParseDt(toDatetime);
                List<int[]> periods = ParseHours(hours);
                Cal cal = ParseCalendar(calendar);
                long sign = 1;
                if (a[0] > b[0] || (a[0] == b[0] && a[1] > b[1]))
                {
                    long[] tmp = a;
                    a = b;
                    b = tmp;
                    sign = -1;
                }
                long total = 0;
                for (long n = a[0]; n <= b[0]; n++)
                {
                    if (!IsBd(cal, n)) continue;
                    long lo = n == a[0] ? a[1] : 0;
                    long hi = n == b[0] ? b[1] : 1440;
                    foreach (int[] p in periods) total += Math.Max(0, Math.Min(p[1], hi) - Math.Max(p[0], lo));
                }
                return total * sign;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookCalendarBusinessMinutesBetween, new object[] { fromDatetime, toDatetime, hours, calendar }))
            {
                throw;
            }
        }
    }
}
