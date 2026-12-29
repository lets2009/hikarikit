using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Report
{
    /// <summary>表示の整え（report.format.*）</summary>
    public static class Format
    {
        private static readonly string[] BlankKnown = { "cols", "mode", "starts" };
        private const string FwDigit = "０１２３４５６７８９";

        private static int CpWidth(int o)
        {
            if (o < 0x20 || o == 0x7F) throw Fail.Invalid(null, "制御文字は幅を決められません", ReportErrorCodes.ControlChar);
            if ((o >= 0x20 && o <= 0x7E) || (o >= 0xFF61 && o <= 0xFF9F)) return 1;
            return 2;
        }

        private static int Width(string s)
        {
            int sum = 0;
            foreach (int cp in CodePoints.ToArray(s)) sum += CpWidth(cp);
            return sum;
        }

        private static long NeedRange(long v, long lo, long hi, string errorCode = ComErrorCodes.BadEnum)
        {
            if (v < lo || v > hi) throw Fail.Invalid(null, "範囲の外です", errorCode);
            return v;
        }

        /// <summary>同じ値が続くとき、2 行目以降の指定の列を空にする（mode 0: 左のキーから順に同じ間だけ・1: 列ごと）</summary>
        public static IList<string[]> BlankRepeats(IList<string[]> table, string spec)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                Spec sp = Spec.Parse(spec, BlankKnown);
                List<int> cols = ReportCommon.Cols(ReportCommon.GetOr(sp, "cols", ""), "cols");
                long mode = sp.IntOr("mode", 0, 0, 1);
                List<int> st = ReportCommon.Cols(ReportCommon.GetOr(sp, "starts", ""), "starts");
                int w = ReportCommon.Rect(table);
                if (cols.Any(c => c > w)) throw Fail.Invalid(null, "列番号が列数を超えています", ReportErrorCodes.ColumnOutOfTable);
                var starts = new HashSet<int>(st);
                var res = new List<string[]>();
                for (int i = 0; i < table.Count; i++)
                {
                    var row = (string[])table[i].Clone();
                    if (i > 0 && !starts.Contains(i + 1))
                    {
                        string[] prev = table[i - 1];
                        bool same = true;
                        foreach (int c in cols)
                        {
                            bool eq = table[i][c - 1] == prev[c - 1];
                            if (mode == 0)
                            {
                                same = same && eq;
                                if (same) row[c - 1] = "";
                            }
                            else if (eq) row[c - 1] = "";
                        }
                    }
                    res.Add(row);
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookFormatBlankRepeats, new object[] { table, spec }))
            {
                throw;
            }
        }

        /// <summary>表示の幅（半角 1・全角 2。制御文字は !INVALID）</summary>
        public static int DisplayWidth(string text)
        {
            try
            {
                return Width(text);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookFormatDisplayWidth, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>幅 width に合わせる（align 0: 左・1: 右・2: 中央。overflow 0: 超えたら !RANGE・1: 切り捨て）</summary>
        public static string Fit(string text, long width, long align, long overflow)
        {
            var lookText = text;
            try
            {
                long w = NeedRange(width, 0, 1000, ReportErrorCodes.BadWidth);
                long al = NeedRange(align, 0, 2);
                long ov = NeedRange(overflow, 0, 1);
                int tw = Width(text);
                if (tw > w)
                {
                    if (ov == 0) throw Fail.Range("幅に入りません", ReportErrorCodes.TextTooWide);
                    var cut = new StringBuilder();
                    int acc = 0;
                    foreach (int cp in CodePoints.ToArray(text))
                    {
                        int cw = CpWidth(cp);
                        if (acc + cw > w) break;
                        cut.Append(CodePoints.ToStr(cp));
                        acc += cw;
                    }
                    text = cut.ToString();
                    tw = acc;
                }
                int extra = (int)(w - tw);
                if (al == 0) return text + new string(' ', extra);
                if (al == 1) return new string(' ', extra) + text;
                int left = extra / 2;
                return new string(' ', left) + text + new string(' ', extra - left);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookFormatFit, new object[] { lookText, width, align, overflow }))
            {
                throw;
            }
        }

        /// <summary>金額の整形。negStyle 0: −・1: ▲・2: △・3: （）・4: 末尾の −。comma: 3 桁区切り。fullwidth: 全角</summary>
        public static string Amount(string value, long width, long negStyle, bool comma, bool fullwidth)
        {
            try
            {
                Dec v = Scaled.ParseDec(value);
                long w = NeedRange(width, 0, 1000, ReportErrorCodes.BadWidth);
                long ns = NeedRange(negStyle, 0, 4);
                bool neg = v.M.Sign < 0;
                string body = Scaled.FmtDec(BigInteger.Abs(v.M), v.Sc);
                string ip, fp;
                int dot = body.IndexOf('.');
                if (dot < 0) { ip = body; fp = ""; }
                else { ip = body.Substring(0, dot); fp = body.Substring(dot + 1); }
                if (comma)
                {
                    var g = new List<string>();
                    while (ip.Length > 3)
                    {
                        g.Add(ip.Substring(ip.Length - 3));
                        ip = ip.Substring(0, ip.Length - 3);
                    }
                    g.Add(ip);
                    g.Reverse();
                    ip = string.Join(",", g);
                }
                string s = ip + (fp.Length > 0 ? "." + fp : "");
                if (fullwidth)
                {
                    var res = new StringBuilder();
                    foreach (char ch in s)
                    {
                        if (ch == ',') res.Append('，');
                        else if (ch == '.') res.Append('．');
                        else res.Append(FwDigit[ch - '0']);
                    }
                    s = res.ToString();
                }
                if (neg)
                {
                    if (ns == 0) s = (fullwidth ? "－" : "-") + s;
                    else if (ns == 1) s = "▲" + s;
                    else if (ns == 2) s = "△" + s;
                    else if (ns == 3) s = fullwidth ? "（" + s + "）" : "(" + s + ")";
                    else s = s + (fullwidth ? "－" : "-");
                }
                int tw = Width(s);
                if (tw > w && w > 0) throw Fail.Range("幅に入りません", ReportErrorCodes.TextTooWide);
                string pad = fullwidth ? "　" : " ";
                if (w > 0)
                {
                    int unit = fullwidth ? 2 : 1;
                    int k = (int)((w - tw) / unit);
                    var sb = new StringBuilder();
                    for (int i = 0; i < k; i++) sb.Append(pad);
                    s = sb.ToString() + s;
                    if ((w - tw) % unit != 0) s = " " + s;
                }
                return s;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookFormatAmount, new object[] { value, width, negStyle, comma, fullwidth }))
            {
                throw;
            }
        }
    }
}
