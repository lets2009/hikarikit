using System;

namespace MileageTechno.HikariKit.Bizcore
{
    /// <summary>文字列をコードポイントの順（Python の <c>sorted()</c> の文字列の順）で比べる。UTF-16 の順と違うのは、補助面の文字（サロゲートの組）が U+E000〜U+FFFF より後になる点だけ</summary>
    public static class CodePointOrder
    {
        /// <summary>a と b をコードポイントの順で比べる（負・0・正）</summary>
        public static int Compare(string a, string b)
        {
            int n = Math.Min(a.Length, b.Length);
            for (int i = 0; i < n; i++)
            {
                char ca = a[i], cb = b[i];
                if (ca == cb) continue;
                bool sa = char.IsSurrogate(ca), sb = char.IsSurrogate(cb);
                if (sa != sb) return sa ? 1 : -1;
                return ca < cb ? -1 : 1;
            }
            return a.Length == b.Length ? 0 : (a.Length < b.Length ? -1 : 1);
        }
    }
}
