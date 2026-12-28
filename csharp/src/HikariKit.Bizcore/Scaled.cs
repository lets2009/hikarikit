using System.Collections.Generic;
using System.Numerics;

namespace MileageTechno.HikariKit.Bizcore
{
    /// <summary>整数 ＋ 小数点以下の桁数で持つ小数</summary>
    public struct Dec
    {
        /// <summary>10^Sc 倍の整数</summary>
        public BigInteger M;
        /// <summary>小数点以下の桁数</summary>
        public int Sc;

        /// <summary>作る</summary>
        public Dec(BigInteger m, int sc)
        {
            M = m;
            Sc = sc;
        }
    }

    /// <summary>
    /// 小数の一覧・固定小数の計算の部品（stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
    /// 小数は「整数 ＋ 小数点以下の桁数」で持つ。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
    /// 途中の計算は 64 ビットを超えてよい。答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す。
    /// </summary>
    public static class Scaled
    {
        /// <summary>2^63−1</summary>
        public static readonly BigInteger I64 = Num.I64;
        /// <summary>一覧の長さ・表の行数の上限</summary>
        public const int NMax = 100000;
        /// <summary>小数 1 つの数字の個数の上限</summary>
        public const int DigTotal = 15;
        /// <summary>小数点以下の桁数の上限</summary>
        public const int DigFrac = 9;
        /// <summary>共通の桁数にそろえた値の絶対値の上限（これ未満）</summary>
        public static readonly BigInteger ScaledMax = BigInteger.Pow(10, 15);

        /// <summary>答えの確かめ。|x| が 2^63−1 を超えたら !RANGE</summary>
        public static BigInteger Ck(BigInteger x)
        {
            return Num.CheckI64(x);
        }

        /// <summary>小数の文字列 → (整数, 桁数)。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE</summary>
        public static Dec ParseDec(string s)
        {
            bool neg; string ip, fp;
            if (!Decimals.Split(s, out neg, out ip, out fp)) throw Fail.Invalid(null, "小数ではありません", BizcoreErrorCodes.NotDecimal);
            if (ip.Length + fp.Length > DigTotal || fp.Length > DigFrac) throw Fail.Range("小数の桁が多すぎます", BizcoreErrorCodes.DecimalTooLong);
            BigInteger v = BigInteger.Parse(ip + fp, System.Globalization.CultureInfo.InvariantCulture);
            return new Dec(neg ? -v : v, fp.Length);
        }

        /// <summary>spec の小数。形・桁数の誤りは !INVALID@名前</summary>
        public static Dec SDec(Spec spec, string name)
        {
            try
            {
                return ParseDec(spec.Str(name));
            }
            catch (HikariKitException)
            {
                throw Fail.Invalid(name, "小数の指定が不正です", BizcoreErrorCodes.BadDecimalSpec);
            }
        }

        /// <summary>桁数 sc の整数 m を桁数 S（S &gt;= sc）にそろえる。絶対値が 10^15 以上なら !RANGE</summary>
        public static BigInteger Rescale(BigInteger m, int sc, int S)
        {
            BigInteger x = m * Num.Pow10(S - sc);
            if (BigInteger.Abs(x) >= ScaledMax) throw Fail.Range("値が大きすぎます", BizcoreErrorCodes.ValueTooLarge);
            return x;
        }

        /// <summary>小数の文字列の一覧 → 共通の桁数にそろえた整数のリスト。空の一覧は ([], 0)。件数が nmax を超えれば !RANGE</summary>
        public static List<BigInteger> ParseDlist(IList<string> items, out int S, int nmax = NMax)
        {
            var res = new List<BigInteger>();
            S = 0;
            if (items == null || items.Count == 0) return res;
            var ps = new List<Dec>();
            foreach (string p in items) ps.Add(ParseDec(p));
            if (ps.Count > nmax) throw Fail.Range("件数が多すぎます", BizcoreErrorCodes.TooManyItems);
            foreach (Dec d in ps) if (d.Sc > S) S = d.Sc;
            foreach (Dec d in ps) res.Add(Rescale(d.M, d.Sc, S));
            return res;
        }

        /// <summary>桁数 S の整数のリストを桁数 S2（&gt;= S）にそろえる</summary>
        public static List<BigInteger> Realign(IList<BigInteger> xs, int S, int S2)
        {
            var res = new List<BigInteger>();
            foreach (BigInteger x in xs) res.Add(Rescale(x, S, S2));
            return res;
        }

        /// <summary>文字列の一覧の件数を確かめる（nmax を超えたら !RANGE）</summary>
        public static void NeedList(int count, int nmax = NMax)
        {
            if (count > nmax) throw Fail.Range("件数が多すぎます", BizcoreErrorCodes.TooManyItems);
        }

        /// <summary>表の行数を確かめる（nmax を超えたら !RANGE）</summary>
        public static void NeedRows(int count, int nmax = NMax)
        {
            if (count > nmax) throw Fail.Range("行が多すぎます", BizcoreErrorCodes.TooManyRows);
        }

        /// <summary>(整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）</summary>
        public static string FmtDec(BigInteger m, int sc)
        {
            bool neg = m.Sign < 0;
            BigInteger a = BigInteger.Abs(m);
            string body = a.ToString(System.Globalization.CultureInfo.InvariantCulture);
            if (sc > 0)
            {
                body = body.PadLeft(sc + 1, '0');
                body = body.Substring(0, body.Length - sc) + "." + body.Substring(body.Length - sc);
            }
            return (neg && !a.IsZero) ? "-" + body : body;
        }

        /// <summary>答えの書き出し。|m| が 2^63−1 を超えたら !RANGE</summary>
        public static string FmtAns(BigInteger m, int sc)
        {
            return FmtDec(Ck(m), sc);
        }

        /// <summary>端数処理の番号 0〜3（外は !INVALID）</summary>
        public static int PMode(long mode)
        {
            return Num.CheckRoundMode(mode);
        }

        /// <summary>小数点以下の桁数 0〜9（外は !INVALID）</summary>
        public static int PDigits(long d)
        {
            if (d < 0 || d > DigFrac) throw Fail.Invalid(null, "桁数が 0〜9 ではありません", BizcoreErrorCodes.BadDigits);
            return (int)d;
        }

        /// <summary>num ÷ den × 10^e（den &gt; 0。e は負でもよい）を端数処理した整数（答えの確かめなし）</summary>
        public static BigInteger DivRoundNock(BigInteger num, BigInteger den, int e, int mode)
        {
            if (e >= 0) return Num.RoundDiv(num * Num.Pow10(e), den, mode);
            return Num.RoundDiv(num, den * Num.Pow10(-e), mode);
        }

        /// <summary>num ÷ den × 10^e を端数処理した整数。答えが 64 ビットに入らなければ !RANGE</summary>
        public static BigInteger DivRound(BigInteger num, BigInteger den, int e, int mode)
        {
            return Ck(DivRoundNock(num, den, e, mode));
        }

        /// <summary>値 num ÷ (den × 10^sFrom)（den &gt; 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する</summary>
        public static BigInteger ScaledDiv(BigInteger num, BigInteger den, int sFrom, int d, int mode)
        {
            return DivRound(num, den, d - sFrom, mode);
        }

        /// <summary>sqrt(W/D) × 10^e（W &gt;= 0, D &gt; 0, e &gt;= 0）を端数処理した整数。整数の平方根で正確に</summary>
        public static BigInteger SqrtRatioRound(BigInteger W, BigInteger D, int e, int mode)
        {
            BigInteger X = W * Num.Pow10(2 * e);
            BigInteger r = Num.Isqrt(X / D);
            if (mode == 0) return Ck(r);
            bool exact = (r * r * D == X);
            if (mode == 2) return Ck(r + (exact ? 0 : 1));
            BigInteger lhs = 4 * X;
            BigInteger t = 2 * r + 1;
            BigInteger rhs = D * t * t;
            bool up;
            if (mode == 1) up = lhs >= rhs;
            else up = lhs > rhs || (lhs == rhs && !r.IsEven);
            return Ck(r + (up ? 1 : 0));
        }

        /// <summary>10^k（k は 0〜18。外は !RANGE）</summary>
        public static BigInteger Pow10(int k)
        {
            if (k < 0 || k > 18) throw Fail.Range("桁が大きすぎます", BizcoreErrorCodes.ValueTooLarge);
            return Num.Pow10(k);
        }
    }
}
