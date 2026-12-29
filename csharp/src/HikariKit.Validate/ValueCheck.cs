using System;
using System.Collections.Generic;
using System.Globalization;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.DatesText;
using MileageTechno.HikariKit.Migrate;

namespace MileageTechno.HikariKit.Validate
{
    /// <summary>値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較（関数 id <c>validate.value.*</c>）</summary>
    public static class ValueCheck
    {
        private const string Atext = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+/=?^_`{|}~.-";
        private const string Alnum = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";

        /// <summary>日付の形（区切りが sep・無ければ 8 桁）と存在を調べる。y m d を返す</summary>
        internal static bool DateParts(string t, string sep, out int y, out int m, out int d)
        {
            y = m = d = 0;
            string ys, ms, ds;
            if (sep.Length > 0)
            {
                if (t.Length != 10 || t[4] != sep[0] || t[7] != sep[0]) return false;
                ys = t.Substring(0, 4);
                ms = t.Substring(5, 2);
                ds = t.Substring(8);
            }
            else
            {
                if (t.Length != 8) return false;
                ys = t.Substring(0, 4);
                ms = t.Substring(4, 2);
                ds = t.Substring(6);
            }
            if (!(MigrateCore.IsDig(ys) && MigrateCore.IsDig(ms) && MigrateCore.IsDig(ds))) return false;
            y = int.Parse(ys, CultureInfo.InvariantCulture);
            m = int.Parse(ms, CultureInfo.InvariantCulture);
            d = int.Parse(ds, CultureInfo.InvariantCulture);
            return !(y < 1 || m < 1 || m > 12 || d < 1 || d > DateCore.Dim(y, m));
        }

        private static bool DateOk(string t)
        {
            try
            {
                DateText.ParseDate(t);
            }
            catch (Exception e) when (MigrateCore.IsCaught(e))
            {
                return false;
            }
            return true;
        }

        private static bool InClass(int bit, int o)
        {
            switch (bit)
            {
                case 1: return o >= 0x30 && o <= 0x39;
                case 2: return o >= 0x41 && o <= 0x5A;
                case 4: return o >= 0x61 && o <= 0x7A;
                case 8:
                    return o >= 0x21 && o <= 0x7E
                        && !((o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A));
                case 16: return o == 0x20;
                case 32: return (o >= 0x30A1 && o <= 0x30F6) || o == 0x30FB || o == 0x30FC;
                case 64: return (o >= 0x3041 && o <= 0x3096) || o == 0x30FC;
                case 128: return o >= 0xFF61 && o <= 0xFF9F;
                case 256: return o == 0x3000;
                case 512: return (o >= 0xFF10 && o <= 0xFF19) || (o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A);
                default:
                    return (o >= 0x4E00 && o <= 0x9FFF) || (o >= 0x3400 && o <= 0x4DBF) || o == 0x3005 || o == 0x3006;
            }
        }

        /// <summary>マスクの 1 要素（リテラルか文字の種類）</summary>
        internal struct MaskItem
        {
            public bool IsClass;
            public int Ch;
        }

        internal static List<MaskItem> MaskParse(string mask)
        {
            int[] cps = CodePoints.ToArray(mask);
            var output = new List<MaskItem>();
            int i = 0;
            while (i < cps.Length)
            {
                int c = cps[i];
                if (c == '\\')
                {
                    if (i + 1 >= cps.Length) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadMask);
                    output.Add(new MaskItem { IsClass = false, Ch = cps[i + 1] });
                    i += 2;
                }
                else
                {
                    bool cls = c == '9' || c == 'A' || c == 'a' || c == 'Z' || c == 'N' || c == '*' || c == 'K';
                    output.Add(new MaskItem { IsClass = cls, Ch = c });
                    i++;
                }
            }
            return output;
        }

        private static bool MaskOk(MaskItem it, int o)
        {
            if (!it.IsClass) return o == it.Ch;
            // 文字の種類は 7 つだけ。switch にするとコンパイラが足す判定の木に通らない枝が残るので、if で並べる
            if (it.Ch == '9') return o >= 0x30 && o <= 0x39;
            if (it.Ch == 'A') return o >= 0x41 && o <= 0x5A;
            if (it.Ch == 'a') return o >= 0x61 && o <= 0x7A;
            if (it.Ch == 'Z') return (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A);
            if (it.Ch == 'N') return (o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A);
            if (it.Ch == '*') return true;
            return (o >= 0x30A1 && o <= 0x30F6) || o == 0x30FB || o == 0x30FC;
        }

        /// <summary>整数の形か調べる（符号つき・38 桁まで）</summary>
        public static bool IsInteger(string t)
        {
            string body = t.Length > 0 && (t[0] == '+' || t[0] == '-') ? t.Substring(1) : t;
            return MigrateCore.IsDig(body) && body.Length <= 38;
        }

        /// <summary>DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる</summary>
        public static bool IsDecimal(string t, int prec, int scale)
        {
            try
            {
                if (prec < 1 || prec > 38 || scale < 0 || scale > prec) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadDecimalSpec);
                string body = t.Length > 0 && (t[0] == '+' || t[0] == '-') ? t.Substring(1) : t;
                string ip, fp = "";
                int dot = body.IndexOf('.');
                if (dot >= 0)
                {
                    ip = body.Substring(0, dot);
                    fp = body.Substring(dot + 1);
                }
                else ip = body;
                if (!MigrateCore.IsDig(ip) || (dot >= 0 && !MigrateCore.IsDig(fp))) return false;
                ip = ip.TrimStart('0');
                return fp.Length <= scale && ip.Length <= prec - scale;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsDecimal, new object[] { t, prec, scale }))
            {
                throw;
            }
        }

        /// <summary>日付の形か調べる（mode 0 YYYY-MM-DD・1 YYYY/MM/DD・YYYYMMDD も・2 和暦・漢数字なども読めれば）</summary>
        public static bool IsDate(string t, int mode)
        {
            try
            {
                if (mode < 0 || mode > 2) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                if (mode == 2) return DateOk(t);
                int y, m, d;
                if (DateParts(t, "-", out y, out m, out d)) return true;
                return mode == 1 && (DateParts(t, "/", out y, out m, out d) || DateParts(t, "", out y, out m, out d));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsDate, new object[] { t, mode }))
            {
                throw;
            }
        }

        /// <summary>時刻の形か調べる（mode 0 HH:MM・1 24:00 も・2 HH:MM:SS）</summary>
        public static bool IsTime(string t, int mode)
        {
            try
            {
                if (mode < 0 || mode > 2) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                int n = mode == 2 ? 8 : 5;
                if (t.Length != n || t[2] != ':' || (mode == 2 && t[5] != ':')) return false;
                string hh = t.Substring(0, 2), mm = t.Substring(3, 2);
                string ss = mode == 2 ? t.Substring(6) : "00";
                if (!(MigrateCore.IsDig(hh) && MigrateCore.IsDig(mm) && MigrateCore.IsDig(ss))) return false;
                int h = int.Parse(hh, CultureInfo.InvariantCulture), m = int.Parse(mm, CultureInfo.InvariantCulture), s = int.Parse(ss, CultureInfo.InvariantCulture);
                if (mode == 1 && h == 24) return m == 0;
                return h <= 23 && m <= 59 && s <= 59;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsTime, new object[] { t, mode }))
            {
                throw;
            }
        }

        /// <summary>年月（YYYY-MM）の形か調べる</summary>
        public static bool IsYearMonth(string t)
        {
            if (t.Length != 7 || t[4] != '-' || !MigrateCore.IsDig(t.Substring(0, 4)) || !MigrateCore.IsDig(t.Substring(5))) return false;
            int y = int.Parse(t.Substring(0, 4), CultureInfo.InvariantCulture), m = int.Parse(t.Substring(5), CultureInfo.InvariantCulture);
            return y >= 1 && m >= 1 && m <= 12;
        }

        /// <summary>郵便番号の形か調べる（存在は調べない。mode 1 はハイフン無しの 7 桁も）</summary>
        public static bool IsPostal(string t, int mode)
        {
            try
            {
                if (mode < 0 || mode > 1) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                if (t.Length == 8 && t[3] == '-') return MigrateCore.IsDig(t.Substring(0, 3)) && MigrateCore.IsDig(t.Substring(4));
                return mode == 1 && t.Length == 7 && MigrateCore.IsDig(t);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsPostal, new object[] { t, mode }))
            {
                throw;
            }
        }

        /// <summary>メールアドレスの形か調べる（mode 1 は先頭・末尾の . と .. も許す）</summary>
        public static bool IsEmail(string t, int mode)
        {
            try
            {
                if (mode < 0 || mode > 1) throw Fail.Invalid(null, "不正な値です", ComErrorCodes.BadEnum);
                if (t.Length > 254) return false;
                int at = t.IndexOf('@');
                if (at < 0 || t.IndexOf('@', at + 1) >= 0) return false;
                string local = t.Substring(0, at), domain = t.Substring(at + 1);
                if (local.Length < 1 || local.Length > 64) return false;
                foreach (char c in local) if (Atext.IndexOf(c) < 0) return false;
                if (mode == 0 && (local[0] == '.' || local[local.Length - 1] == '.' || local.IndexOf("..", StringComparison.Ordinal) >= 0)) return false;
                string[] labels = domain.Split('.');
                if (labels.Length < 2) return false;
                foreach (string lb in labels)
                {
                    if (lb.Length < 1 || lb.Length > 63 || lb[0] == '-' || lb[lb.Length - 1] == '-') return false;
                    foreach (char c in lb) if (Alnum.IndexOf(c) < 0 && c != '-') return false;
                }
                return !MigrateCore.IsDig(labels[labels.Length - 1]);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsEmail, new object[] { t, mode }))
            {
                throw;
            }
        }

        /// <summary>使える文字の種類だけでできているか調べる（classes は 1〜2047 のビットの和）</summary>
        public static bool IsCharset(string t, int classes)
        {
            try
            {
                if (classes < 1 || classes > 2047) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadCharsetClasses);
                foreach (int cp in CodePoints.ToArray(t))
                {
                    bool ok = false;
                    for (int bit = 1; bit <= 1024 && !ok; bit <<= 1) if ((classes & bit) != 0 && InClass(bit, cp)) ok = true;
                    if (!ok) return false;
                }
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueIsCharset, new object[] { t, classes }))
            {
                throw;
            }
        }

        /// <summary>型（マスク）に合うか調べる（999-9999 など。9 数字・A 英大・a 英小・Z 英字・N 英数・K カタカナ・* 何でも・\ で文字そのもの）</summary>
        public static bool MatchesMask(string t, string mask)
        {
            try
            {
                List<MaskItem> m = MaskParse(mask);
                if (m.Count == 0) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadMask);
                int[] cps = CodePoints.ToArray(t);
                if (cps.Length != m.Count) return false;
                for (int i = 0; i < cps.Length; i++) if (!MaskOk(m[i], cps[i])) return false;
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueMatchesMask, new object[] { t, mask }))
            {
                throw;
            }
        }

        /// <summary>2 つの数を比べる（-1・0・1）。読めなければ !PARSE</summary>
        public static int CompareDecimal(string a, string b)
        {
            try
            {
                return MigrateCore.DecCmp(MigrateCore.ReadNumber(a, 0), MigrateCore.ReadNumber(b, 0));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookValueCompareDecimal, new object[] { a, b }))
            {
                throw;
            }
        }
    }
}
