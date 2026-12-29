using System;
using System.Collections;
using System.Numerics;
using System.Text;

namespace MileageTechno.HikariKit
{
    /// <summary>
    /// エラーの文に「（引数 名前: 形）」を足す部品（内部用。各分野の DLL に取り込まれる）。
    /// どの分野の型も参照しない。番号（ErrorCode）と場所（Where）は、例外の同名のプロパティを名前で読む。
    /// 付けた文は例外の Data に入れ、各例外の Message がそれを返す。決まりは docs/error-detail.md。
    /// </summary>
    internal static class ErrorLook
    {
        /// <summary>例外の Data に文を入れる鍵（各分野の例外の Message が読む）</summary>
        internal const string Key = "hikarikit.look";

        private const string Marker = "（引数 ";

        /// <summary>付けた文があればそれを、無ければ元の文を返す（各例外の Message の中身）</summary>
        internal static string Text(Exception e, string message)
        {
            var s = e.Data[Key] as string;
            return s ?? message;
        }

        /// <summary>
        /// 例外フィルター（when）から呼ぶ。いつも false を返すので、例外は捕まらずスタックも変わらない。
        /// いちばん外側の関数が最後に呼ばれるので、その引数で書き直される。
        /// </summary>
        internal static bool Add(Exception e, string spec, object[] args)
        {
            try
            {
                var code = Read(e, "ErrorCode") as string;
                if (code == null) return false;
                var msg = e.Message;
                int k = msg.IndexOf(Marker, StringComparison.Ordinal);
                if (k >= 0) msg = msg.Substring(0, k);
                e.Data[Key] = msg + Detail(spec, code, args, Read(e, "Where") as string);
            }
            catch (Exception)
            {
                // 文を付けられなくても、元の例外はそのまま流す
            }
            return false;
        }

        private static object Read(Exception e, string name)
        {
            var p = e.GetType().GetProperty(name);
            return p == null ? null : p.GetValue(e, null);
        }

        private static string Detail(string spec, string code, object[] args, string where)
        {
            int bar = spec.IndexOf('|');
            string head = spec.Substring(0, bar), tail = spec.Substring(bar + 1);
            string at = null;
            foreach (var x in tail.Split(' '))
            {
                int eq = x.IndexOf('=');
                if (x.Substring(0, eq) == code) { at = x.Substring(eq + 1); break; }
            }
            if (at == null) return "";
            var names = head.Split(',');
            var idx = new System.Collections.Generic.List<int>();
            foreach (var x in at.Split('.')) idx.Add(int.Parse(x));
            if (where != null)
            {
                string w = where.Split(':')[0];
                var narrowed = new System.Collections.Generic.List<int>();
                foreach (var i in idx) if (names[i].TrimEnd('=', '-') == w) narrowed.Add(i);
                if (narrowed.Count > 0) idx = narrowed;
            }
            var sb = new StringBuilder();
            foreach (var i in idx)
            {
                string n = names[i];
                if (sb.Length > 0) sb.Append("、");
                if (n[n.Length - 1] == '-') sb.Append(n.Substring(0, n.Length - 1));
                else sb.Append(n.TrimEnd('=')).Append(": ").Append(Shape(args[i], n[n.Length - 1] == '='));
            }
            return Marker + sb + "）";
        }

        private static string Shape(object v, bool show)
        {
            if (v == null) return "値なし";
            if (v is bool) return show ? ((bool)v ? "true" : "false") : "値";
            if (v is Enum) return Int(new BigInteger(Convert.ToInt64(v)), show);
            if (v is int || v is long || v is short || v is sbyte || v is byte || v is ushort || v is uint) return Int(new BigInteger(Convert.ToInt64(v)), show);
            if (v is ulong) return Int(new BigInteger((ulong)v), show);
            if (v is BigInteger) return Int((BigInteger)v, show);
            if (v is string) return Chars((string)v);
            if (v is char) return "1 文字";
            if (v is byte[]) return ((byte[])v).Length + " バイト";
            if (v is DateTime || v is DateTimeOffset) return "日付";
            if (v is ICollection) return ((ICollection)v).Count + " 件";
            if (v is IEnumerable)
            {
                int n = 0;
                foreach (var _ in (IEnumerable)v) n++;
                return n + " 件";
            }
            return "値";
        }

        private static string Int(BigInteger n, bool show)
        {
            if (show) return n.ToString();
            if (n.Sign < 0) return "負の数";
            return n.IsZero ? "0" : n.ToString().Length + " 桁の数";
        }

        /// <summary>文字列の長さ（コードポイント。サロゲートの組は 1 文字）</summary>
        private static string Chars(string s)
        {
            if (s.Length == 0) return "空の文字列";
            int n = 0;
            for (int i = 0; i < s.Length; i++)
            {
                if (char.IsHighSurrogate(s[i]) && i + 1 < s.Length && char.IsLowSurrogate(s[i + 1])) i++;
                n++;
            }
            return n + " 文字";
        }
    }
}
