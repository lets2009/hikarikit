using System;
using System.Collections.Generic;
using System.Numerics;

namespace MileageTechno.HikariKit.Bizcore
{
    /// <summary>
    /// spec（<c>名前=値;名前=値</c>）の読み取り結果。決まり:
    /// 空の文字列は空の指定。要素は <c>;</c> で区切る。空の要素（<c>;;</c>・末尾の <c>;</c>）は読み飛ばす。空白は取り除かない（値の一部）。
    /// <c>=</c> の無い要素・名前が空の要素は <c>!INVALID@spec</c>。知らない名前・同じ名前が 2 回は <c>!INVALID@名前</c>。
    /// 値の誤り・必須の名前が無いときは <c>!INVALID@名前</c>。数は ASCII の数字だけ。
    /// </summary>
    public sealed class Spec
    {
        private readonly Dictionary<string, string> _values = new Dictionary<string, string>(StringComparer.Ordinal);
        private readonly List<string> _names = new List<string>();

        private Spec()
        {
        }

        /// <summary>spec を読む（allowed は受ける名前、required は必須の名前）</summary>
        public static Spec Parse(string text, IEnumerable<string> allowed, IEnumerable<string> required = null, string where = "spec")
        {
            var ok = new HashSet<string>(allowed, StringComparer.Ordinal);
            var sp = new Spec();
            if (!string.IsNullOrEmpty(text))
            {
                foreach (string part in text.Split(';'))
                {
                    if (part.Length == 0) continue;
                    int eq = part.IndexOf('=');
                    if (eq <= 0) throw Fail.Invalid(where, "spec の書き方が不正です", BizcoreErrorCodes.SpecSyntax);
                    string name = part.Substring(0, eq);
                    if (!ok.Contains(name) || sp._values.ContainsKey(name)) throw Fail.Invalid(name, "spec の名前が不正です", BizcoreErrorCodes.SpecUnknownName);
                    sp._values[name] = part.Substring(eq + 1);
                    sp._names.Add(name);
                }
            }
            if (required != null)
            {
                foreach (string name in required)
                {
                    if (!sp._values.ContainsKey(name)) throw Fail.Invalid(name, "spec に必要な名前がありません", BizcoreErrorCodes.SpecMissingName);
                }
            }
            return sp;
        }

        /// <summary>書いた順の名前</summary>
        public IList<string> Names
        {
            get { return _names; }
        }

        /// <summary>その名前があるか</summary>
        public bool Has(string name)
        {
            return _values.ContainsKey(name);
        }

        /// <summary>値の文字列（無ければ null）</summary>
        public string Get(string name)
        {
            string v;
            return _values.TryGetValue(name, out v) ? v : null;
        }

        /// <summary>値の文字列。無ければ !INVALID@名前</summary>
        public string Str(string name)
        {
            string v;
            if (!_values.TryGetValue(name, out v)) throw Fail.Invalid(name, "spec に必要な名前がありません", BizcoreErrorCodes.SpecMissingName);
            return v;
        }

        /// <summary>整数。無ければ !INVALID@名前。形・範囲の誤りは !INVALID@名前（rangeIsError なら hi を超えたときだけ !RANGE）</summary>
        public long Int(string name, long? lo = null, long? hi = null, bool rangeIsError = false)
        {
            return Num.ParseAsciiInt(Str(name), lo, hi, name, rangeIsError);
        }

        /// <summary>整数。無ければ deflt</summary>
        public long IntOr(string name, long deflt, long? lo = null, long? hi = null, bool rangeIsError = false)
        {
            if (!_values.ContainsKey(name)) return deflt;
            return Int(name, lo, hi, rangeIsError);
        }
    }
}
