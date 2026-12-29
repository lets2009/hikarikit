using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.CharEncoding;

namespace MileageTechno.HikariKit.Fixed
{
    /// <summary>
    /// 固定長のレコード（関数 id は <c>fixed.record.*</c>。xUnit の <c>Record</c> などと紛れないよう <c>FixedRecord</c> にした）。spec は <c>名前:位置:長さ:種類</c> を <c>,</c> でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。
    /// 名前が <c>_</c> で始まる項目は読み飛ばす）
    /// </summary>
    public static class FixedRecord
    {
        private sealed class Field
        {
            internal string Name;
            internal int Pos;
            internal int Len;
            internal char Kind;
        }

        private static bool Al(char c)
        {
            return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
        }

        private static bool IsName(string n)
        {
            if (n.Length == 0 || !(Al(n[0]) || n[0] == '_')) return false;
            foreach (char c in n) if (!(Al(c) || (c >= '0' && c <= '9') || c == '_')) return false;
            return true;
        }

        private static bool Digits(string x)
        {
            if (x.Length == 0) return false;
            foreach (char c in x) if (c < '0' || c > '9') return false;
            return true;
        }

        /// <summary>→ 項目の並び。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE</summary>
        private static List<Field> ParseSpec(string spec)
        {
            if (spec.Length == 0) throw Fail.Invalid("1", "1", FixedErrorCodes.SpecEmpty);
            string[] items = spec.Split(',');
            if (items.Length > Limits.MaxFields) throw Fail.Range("項目が多すぎます", FixedErrorCodes.TooManyFields);
            var o = new List<Field>();
            var names = new HashSet<string>();
            for (int n = 1; n <= items.Length; n++)
            {
                string[] p = items[n - 1].Split(':');
                string w = Num.Str(n);
                if (p.Length != 4 || !IsName(p[0]) || (p[3] != "X" && p[3] != "M" && p[3] != "C" && p[3] != "9" && p[3] != "S"))
                    throw Fail.Invalid(w, "不正な値です", FixedErrorCodes.BadFieldDefinition);
                if (!Digits(p[1]) || p[1].Length > 9 || !Digits(p[2]) || p[2].Length > 9) throw Fail.Invalid(w, "不正な値です", FixedErrorCodes.BadFieldDefinition);
                int pos = int.Parse(p[1], System.Globalization.CultureInfo.InvariantCulture);
                int ln = int.Parse(p[2], System.Globalization.CultureInfo.InvariantCulture);
                if (pos < 1 || ln < 1) throw Fail.Invalid(w, "不正な値です", FixedErrorCodes.BadFieldDefinition);
                if ((long)pos + ln - 1 > Limits.MaxWidth) throw Fail.Range("レコードが長すぎます", FixedErrorCodes.RecordTooLong);
                if (p[3] == "M" && ln % 2 != 0) throw Fail.Invalid(w, "不正な値です", FixedErrorCodes.BadFieldDefinition);
                if (p[0][0] != '_')
                {
                    if (names.Contains(p[0])) throw Fail.Invalid(w, "不正な値です", FixedErrorCodes.BadFieldDefinition);
                    names.Add(p[0]);
                }
                o.Add(new Field { Name = p[0], Pos = pos, Len = ln, Kind = p[3][0] });
            }
            var order = new List<int>();
            for (int i = 0; i < o.Count; i++) order.Add(i);
            order.Sort((x, y) =>
            {
                int c = o[x].Pos.CompareTo(o[y].Pos);
                if (c != 0) return c;
                c = (o[x].Pos + o[x].Len).CompareTo(o[y].Pos + o[y].Len);
                return c != 0 ? c : x.CompareTo(y);
            });
            for (int i = 0; i + 1 < order.Count; i++)
            {
                Field a = o[order[i]], b = o[order[i + 1]];
                if (b.Pos <= a.Pos + a.Len - 1) throw Fail.Invalid(Num.Str(Math.Max(order[i], order[i + 1]) + 1), "不正な値です", FixedErrorCodes.BadFieldDefinition);
            }
            return o;
        }

        private static int RecLen(List<Field> fields)
        {
            int m = 0;
            foreach (Field f in fields) m = Math.Max(m, f.Pos + f.Len - 1);
            return m;
        }

        private static string TrimEndChar(string s, char c)
        {
            int e = s.Length;
            while (e > 0 && s[e - 1] == c) e--;
            return s.Substring(0, e);
        }

        /// <summary>バイト列 → 値。形が合わなければ !PARSE</summary>
        private static string DecodeField(byte[] raw, char kind)
        {
            var sb = new StringBuilder();
            bool anyNot1 = false, anyNot2 = false;
            int i = 0;
            while (i < raw.Length)
            {
                int n;
                int c = DecodeOne(raw, i, out n);
                if (c < 0) throw Fail.Parse("CP932 として読めません", null, FixedErrorCodes.BadCp932Bytes);
                if (n != 1) anyNot1 = true;
                if (n != 2) anyNot2 = true;
                sb.Append((char)c);
                i += n;
            }
            if (kind == 'X')
            {
                if (anyNot1) throw Fail.Parse("半角の項目に全角があります", null, FixedErrorCodes.FieldKindMismatch);
                return TrimEndChar(sb.ToString(), ' ');
            }
            if (kind == 'M')
            {
                if (anyNot2) throw Fail.Parse("全角の項目に半角があります", null, FixedErrorCodes.FieldKindMismatch);
                return TrimEndChar(sb.ToString(), '　');
            }
            if (kind == 'C') return TrimEndChar(sb.ToString(), ' ');
            foreach (byte b in raw) if (b >= 0x80) throw Fail.Parse("数字の項目に半角英数以外があります", null, FixedErrorCodes.NotANumber);
            string t = AsciiString(raw);
            if (t.Trim(' ').Length == 0) return "";
            // 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
            bool neg = false;
            if (kind == 'S' && (t[0] == '-' || t[0] == '+'))
            {
                neg = t[0] == '-';
                t = t.Substring(1);
            }
            if (!Digits(t)) throw Fail.Parse("数字の項目が数字ではありません", null, FixedErrorCodes.NotANumber);
            t = t.TrimStart('0');
            if (t.Length == 0) t = "0";
            return neg && t != "0" ? "-" + t : t;
        }

        private static string AsciiString(byte[] raw)
        {
            var sb = new StringBuilder();
            foreach (byte b in raw) sb.Append((char)b);
            return sb.ToString();
        }

        private static int DecodeOne(byte[] raw, int i, out int n)
        {
            Cp932Char c = Cp932.DecodeAt(raw, i);
            n = c.Length;
            return c.Text == null ? -1 : c.Text[0];
        }

        private static List<string[]> SplitBytes(byte[] data, string spec)
        {
            List<Field> fields = ParseSpec(spec);
            if (data.Length != RecLen(fields)) throw Fail.Parse("レコードの長さが定義と違います", null, FixedErrorCodes.RecordLengthMismatch);
            var o = new List<string[]>();
            foreach (Field f in fields)
            {
                if (f.Name[0] == '_') continue;
                var raw = new byte[f.Len];
                Array.Copy(data, f.Pos - 1, raw, 0, f.Len);
                o.Add(new[] { f.Name, DecodeField(raw, f.Kind) });
            }
            return o;
        }

        private static byte[] LineBytes(string line)
        {
            var o = new List<byte>();
            int[] cps = CodePoints.ToArray(line);
            for (int i = 0; i < cps.Length; i++)
            {
                byte[] b = Cp932.EncodeChar(cps[i]);
                if (b == null) throw Fail.Invalid(Num.Str(i), "不正な値です", FixedErrorCodes.CharNotInCp932);
                o.AddRange(b);
            }
            return o.ToArray();
        }

        private static byte[] AsciiBytes(string s)
        {
            var b = new byte[s.Length];
            for (int i = 0; i < b.Length; i++) b[i] = (byte)s[i];
            return b;
        }

        /// <summary>値 → ちょうど ln バイト</summary>
        private static byte[] EncodeField(string name, string value, int ln, char kind)
        {
            byte[] b;
            try
            {
                b = LineBytes(value);
            }
            catch (HikariKitException e)
            {
                throw Fail.Invalid(name, errorCode: e.ErrorCode);
            }
            int nch = CodePoints.Length(value);
            byte[] pad;
            if (kind == 'X')
            {
                foreach (byte x in b) if (x >= 0x80 && !(x >= 0xA1 && x <= 0xDF)) throw Fail.Invalid(name, "不正な値です", FixedErrorCodes.ValueKindMismatch);
                pad = new byte[] { 0x20 };      // 半角（1 バイト）の文字だけが残るので、バイト数は文字数と同じ
            }
            else if (kind == 'M')
            {
                if (b.Length != 2 * nch) throw Fail.Invalid(name, "不正な値です", FixedErrorCodes.ValueKindMismatch);
                pad = Cp932.EncodeChar(0x3000);
            }
            else if (kind == 'C') pad = new byte[] { 0x20 };
            else
            {
                if (value.Length == 0)
                {
                    b = new byte[ln];
                    for (int i = 0; i < ln; i++) b[i] = 0x20;
                    return b;
                }
                string t = value;
                bool neg = false;
                if (kind == 'S' && t[0] == '-')
                {
                    neg = true;
                    t = t.Substring(1);
                }
                if (!Digits(t)) throw Fail.Invalid(name, "不正な値です", FixedErrorCodes.ValueNotANumber);
                t = t.TrimStart('0');
                if (t.Length == 0) t = "0";
                if (t == "0") neg = false;
                int dlen = (neg ? 1 : 0) + t.Length;
                if (dlen > ln) throw Fail.Range("桁があふれます", FixedErrorCodes.DigitsOverflow);
                string zeros = new string('0', ln - dlen);
                return AsciiBytes(neg ? "-" + zeros + t : zeros + t);
            }
            if (b.Length > ln) throw Fail.Range("項目の長さを超えています", FixedErrorCodes.ValueTooLong);
            var o = new byte[ln - (ln - b.Length) % pad.Length];
            Array.Copy(b, o, b.Length);
            for (int i = b.Length; i < o.Length; i += pad.Length) Array.Copy(pad, 0, o, i, pad.Length);
            return o;
        }

        private static byte[] JoinBytes(string spec, IList<string[]> table)
        {
            Tables.NeedColumns(table, 2);       // 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
            List<Field> fields = ParseSpec(spec);
            var vals = new Dictionary<string, string>();
            var order = new List<string>();
            foreach (string[] row in table)
            {
                if (vals.ContainsKey(row[0])) throw Fail.Invalid(row[0], "不正な値です", FixedErrorCodes.FieldNameMismatch);
                vals[row[0]] = row[1];
                order.Add(row[0]);
            }
            var names = new HashSet<string>();
            foreach (Field f in fields) if (f.Name[0] != '_') names.Add(f.Name);
            foreach (string k in order) if (!names.Contains(k)) throw Fail.Invalid(k, "不正な値です", FixedErrorCodes.FieldNameMismatch);
            var buf = new byte[RecLen(fields)];
            for (int i = 0; i < buf.Length; i++) buf[i] = 0x20;
            foreach (Field f in fields)
            {
                if (f.Name[0] == '_') continue;
                string v;
                if (!vals.TryGetValue(f.Name, out v)) throw Fail.Invalid(f.Name, "不正な値です", FixedErrorCodes.FieldNameMismatch);
                byte[] enc = EncodeField(f.Name, v, f.Len, f.Kind);
                Array.Copy(enc, 0, buf, f.Pos - 1, enc.Length);
            }
            return buf;
        }

        /// <summary>レコードの長さ（バイト）</summary>
        public static long RecordLength(string spec)
        {
            try
            {
                return RecLen(ParseSpec(spec));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordRecordLength, new object[] { spec }))
            {
                throw;
            }
        }

        /// <summary>1 行（文字列）を項目に切る → [[名前, 値], …]（名前が <c>_</c> で始まる項目は含めない）。CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE</summary>
        public static List<string[]> Split(string line, string spec)
        {
            try
            {
                ParseSpec(spec);
                return SplitBytes(LineBytes(line), spec);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordSplit, new object[] { line, spec }))
            {
                throw;
            }
        }

        /// <summary>1 レコード（CP932 のバイト列）を項目に切る</summary>
        public static List<string[]> SplitHex(byte[] data, string spec)
        {
            try
            {
                return SplitBytes(data, spec);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordSplitHex, new object[] { data, spec }))
            {
                throw;
            }
        }

        /// <summary>項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前</summary>
        public static byte[] JoinHex(string spec, IList<string[]> table)
        {
            try
            {
                return JoinBytes(spec, table);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordJoinHex, new object[] { spec, table }))
            {
                throw;
            }
        }

        /// <summary>項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）</summary>
        public static string Join(string spec, IList<string[]> table)
        {
            try
            {
                byte[] b = JoinBytes(spec, table);
                var sb = new StringBuilder();
                int i = 0;
                while (i < b.Length)
                {
                    Cp932Char c = Cp932.DecodeAt(b, i);
                    sb.Append(c.Text);
                    i += c.Length;
                }
                return sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, FixedErrorCodes.LookRecordJoin, new object[] { spec, table }))
            {
                throw;
            }
        }
    }
}
