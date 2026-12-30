using System;
using System.Collections.Generic;

namespace MileageTechno.HikariKit.Tsugo
{
    /// <summary>合算が合う組み合わせの探索（まとめ払いの消込など）。仕様は 説明書_突合モジュール.md。</summary>
    public static class Combination
    {
        private const long AmountMax = 1000000000000000L;

        /// <summary>数字だけ（ASCII）で、先頭に 0 を付けない（allowZero なら「0」だけは可）。maxDigits 桁まで。</summary>
        private static bool ReadNumber(string v, int maxDigits, bool allowZero, out long value)
        {
            value = 0;
            if (v.Length == 0) return false;
            if (v[0] == '0')
            {
                if (!allowZero || v.Length != 1) return false;
                return true;
            }
            if (v.Length > maxDigits) return false;
            foreach (char c in v)
            {
                if (c < '0' || c > '9') return false;
                value = value * 10 + (c - '0');
            }
            return true;
        }

        /// <summary>
        /// amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。見つからなければ空。
        /// spec は <c>max=件数の上限;tol=許容（円）;limit=調べる組み合わせの上限</c>（省略可。既定は max=5・tol=0・limit=1000000）。
        /// </summary>
        /// <exception cref="HikariKitTsugoException">spec が不正、金額が 0〜10^15 の外のとき</exception>
        public static IReadOnlyList<int> Find(IReadOnlyList<long> amounts, long target, string spec = "")
        {
            try
            {
                if (amounts == null) throw new ArgumentNullException(nameof(amounts));
                if (spec == null) throw new ArgumentNullException(nameof(spec));
                long mx = 5;
                long tol = 0;
                long limit = 1000000L;
                if (spec.Length > 0)
                {
                    bool seenMax = false;
                    bool seenTol = false;
                    bool seenLimit = false;
                    foreach (string part in spec.Split(';'))
                    {
                        int i = part.IndexOf('=');
                        if (i < 0) throw new HikariKitTsugoException("spec は 名前=値 を ; でつなぐ", TsugoErrorCodes.SpecSyntax);
                        string name = part.Substring(0, i);
                        string v = part.Substring(i + 1);
                        if (name == "max" && !seenMax && ReadNumber(v, 3, false, out mx)) seenMax = true;
                        else if (name == "tol" && !seenTol && ReadNumber(v, 15, true, out tol)) seenTol = true;
                        else if (name == "limit" && !seenLimit && ReadNumber(v, 12, false, out limit)) seenLimit = true;
                        else throw new HikariKitTsugoException("spec が不正です: " + part, TsugoErrorCodes.BadFindSpec);
                    }
                    if (mx > 100) throw new HikariKitTsugoException("max は 1〜100", TsugoErrorCodes.MaxTooLarge);
                }
                if (target < 0 || target > AmountMax) throw new HikariKitTsugoException("金額は 0〜10^15", TsugoErrorCodes.AmountOutOfRange);
                foreach (long a in amounts)
                {
                    if (a < 0 || a > AmountMax) throw new HikariKitTsugoException("金額は 0〜10^15", TsugoErrorCodes.AmountOutOfRange);
                }
                int n = amounts.Count;
                long examined = 0;
                int kmax = (int)Math.Min(mx, (long)n);
                for (int k = 1; k <= kmax; k++)
                {
                    var idx = new int[k];
                    for (int i = 0; i < k; i++) idx[i] = i;
                    while (true)
                    {
                        examined++;
                        long total = 0;
                        foreach (int i in idx) total += amounts[i];
                        if (Math.Abs(total - target) <= tol)
                        {
                            var found = new List<int>(k);
                            foreach (int i in idx) found.Add(i + 1);
                            return found;
                        }
                        if (examined >= limit) return new List<int>();
                        int p = k - 1;
                        while (p >= 0 && idx[p] == n - k + p) p--;
                        if (p < 0) break;
                        idx[p]++;
                        for (int q = p + 1; q < k; q++) idx[q] = idx[q - 1] + 1;
                    }
                }
                return new List<int>();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TsugoErrorCodes.LookCombinationFind, new object[] { amounts, target, spec }))
            {
                throw;
            }
        }
    }
}
