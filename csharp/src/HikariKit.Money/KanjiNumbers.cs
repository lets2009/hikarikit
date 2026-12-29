using System;
using System.Globalization;
using System.Text;

namespace MileageTechno.HikariKit.Money
{
    /// <summary>
    /// 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
    /// 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）。
    /// 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）。
    /// </summary>
    public static class KanjiNumbers
    {
        private const string Digits = "〇一二三四五六七八九";
        private static readonly string[] GroupUnits = { "", "万", "億", "兆" };
        private static readonly long[] Pow = { 1L, 10000L, 100000000L, 1000000000000L };
        private static readonly int[] Vals = { 1000, 100, 10, 1 };
        private static readonly string[] Units = { "千", "百", "十", "" };
        private const long Max = 10000000000000000L;

        /// <summary>漢数字。0 は「零」</summary>
        public static string ToKanji(long n)
        {
            try
            {
                return Build(n, false);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookKanjiNumbersToKanji, new object[] { n }))
            {
                throw;
            }
        }

        /// <summary>大字（壱 弐 参 拾）。0 は「零」</summary>
        public static string ToDaiji(long n)
        {
            try
            {
                return Build(n, true);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookKanjiNumbersToDaiji, new object[] { n }))
            {
                throw;
            }
        }

        /// <summary>領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上）</summary>
        public static string ReceiptAmount(long n)
        {
            try
            {
                if (n <= 0 || n >= Max)
                {
                    throw new HikariKitMoneyException("金額が範囲外です（1 以上 1 京未満）", MoneyErrorCodes.ReceiptAmountOutOfRange);
                }
                return "金" + ToDaiji(n) + "円也";
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookKanjiNumbersReceiptAmount, new object[] { n }))
            {
                throw;
            }
        }

        /// <summary>3 桁区切り（-1234567 → -1,234,567）</summary>
        public static string WithCommas(long n)
        {
            try
            {
                if (n == long.MinValue)
                {
                    throw new HikariKitMoneyException("範囲外です", ComErrorCodes.Int64Min);
                }
                string s = (n < 0 ? -n : n).ToString(CultureInfo.InvariantCulture);
                var sb = new StringBuilder();
                int first = s.Length % 3 == 0 ? 3 : s.Length % 3;
                sb.Append(s, 0, first);
                for (int i = first; i < s.Length; i += 3)
                {
                    sb.Append(',').Append(s, i, 3);
                }
                return (n < 0 ? "-" : "") + sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MoneyErrorCodes.LookKanjiNumbersWithCommas, new object[] { n }))
            {
                throw;
            }
        }

        private static string Build(long n, bool daiji)
        {
            if (n < 0 || n >= Max)
            {
                throw new HikariKitMoneyException("範囲外です（0 以上 1 京未満）", MoneyErrorCodes.KanjiOutOfRange);
            }
            if (n == 0)
            {
                return "零";
            }
            var sb = new StringBuilder();
            for (int gi = 3; gi >= 0; gi--)
            {
                int g = (int)(n / Pow[gi] % 10000);
                if (g == 0)
                {
                    continue;
                }
                for (int k = 0; k < 4; k++)
                {
                    int d = g / Vals[k] % 10;
                    if (d == 0)
                    {
                        continue;
                    }
                    if (!(d == 1 && k < 3 && !daiji))
                    {
                        sb.Append(Digit(d, daiji));
                    }
                    sb.Append(daiji && k == 2 ? "拾" : Units[k]);
                }
                sb.Append(GroupUnits[gi]);
            }
            return sb.ToString();
        }

        private static char Digit(int d, bool daiji)
        {
            if (daiji)
            {
                switch (d)
                {
                    case 1: return '壱';
                    case 2: return '弐';
                    case 3: return '参';
                    default: break;
                }
            }
            return Digits[d];
        }
    }
}
