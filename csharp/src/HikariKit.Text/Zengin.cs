using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace MileageTechno.HikariKit.Text
{
    /// <summary>
    /// 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
    /// 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
    /// 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
    /// <c>ext</c> を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
    /// <list type="bullet">
    /// <item><description>全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。</description></item>
    /// <item><description>小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。</description></item>
    /// <item><description>長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .</description></item>
    /// <item><description>それ以外の文字（漢字・、 。 , &amp; など）は <see cref="HikariKitTextException"/>。位置は Index で分かる。</description></item>
    /// </list>
    /// </summary>
    public static class Zengin
    {
        private const string SmallFull = "ァィゥェォッャュョヮヵヶヰヱ";
        private const string LargeFull = "アイウエオツヤユヨワカケイエ";
        private const string SmallHalf = "ｧｨｩｪｫｯｬｭｮ";
        private const string LargeHalf = "ｱｲｳｴｵﾂﾔﾕﾖ";
        private const string Dashes = "ーｰ-‐‑–—―−";

        /// <summary>全銀フォーマット用の半角カナにする</summary>
        public static string ToZengin(string s, bool ext)
        {
            try
            {
                if (s == null) throw new ArgumentNullException(nameof(s));
                return Convert(s, ext, 0);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextErrorCodes.LookZenginToZengin, new object[] { s, ext }))
            {
                throw;
            }
        }

        /// <summary>全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す</summary>
        public static byte[] ToZenginBytes(string s, bool ext)
        {
            try
            {
                string z = ToZengin(s, ext);
                var b = new byte[z.Length];
                for (int i = 0; i < z.Length; i++)
                {
                    char c = z[i];
                    b[i] = (byte)(c < 0x80 ? c : c - 0xFF61 + 0xA1);
                }
                return b;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextErrorCodes.LookZenginToZenginBytes, new object[] { s, ext }))
            {
                throw;
            }
        }

        private static bool IsDash(int c)
        {
            return c < 0x10000 && Dashes.IndexOf((char)c) >= 0;
        }

        private static string Convert(string s, bool ext, int offset)
        {
            var sb = new StringBuilder(s.Length);
            int idx = 0;
            for (int i = 0; i < s.Length; idx++)
            {
                int c = CodePoints.At(s, i);
                i += CodePoints.Length(c);
                if (c >= 0xFF01 && c <= 0xFF5E)
                {
                    c -= 0xFEE0;
                }
                else if (c == 0x3000)
                {
                    c = ' ';
                }
                if (c >= 'a' && c <= 'z')
                {
                    c -= 0x20;
                }
                if (c < 0x10000)
                {
                    c = Kana.HiraToKata((char)c);
                }
                if (IsDash(c))
                {
                    sb.Append('-');
                    continue;
                }
                if (c == 0x30FB || c == 0xFF65)
                {
                    sb.Append('.');
                    continue;
                }
                if (c == '\\' || c == 0xA5 || c == 0xFFE5)
                {
                    if (!ext)
                    {
                        throw Invalid(offset + idx, c);
                    }
                    sb.Append('\\');
                    continue;
                }
                if (c == 0x300C)
                {
                    c = 0xFF62;
                }
                else if (c == 0x300D)
                {
                    c = 0xFF63;
                }
                // 全角カナ: 大きい字にしてから半角へ
                string seq;
                if (c == 0x30F8)
                {
                    seq = "ｲﾞ"; // ヸ → ｲﾞ
                }
                else if (c == 0x30F9)
                {
                    seq = "ｴﾞ"; // ヹ → ｴﾞ
                }
                else
                {
                    int k = c < 0x10000 ? SmallFull.IndexOf((char)c) : -1;
                    if (k >= 0)
                    {
                        c = LargeFull[k];
                    }
                    string h = c < 0x10000 ? Kana.HalfKana(c) : null;
                    seq = h != null ? h : CodePoints.ToStr(c);
                }
                foreach (char ch in seq)
                {
                    char x = ch;
                    int k = SmallHalf.IndexOf(x);
                    if (k >= 0)
                    {
                        x = LargeHalf[k];
                    }
                    if (!Allowed(x, ext))
                    {
                        throw Invalid(offset + idx, c);
                    }
                    sb.Append(x);
                }
            }
            return sb.ToString();
        }

        private static bool Allowed(char x, bool ext)
        {
            if ((x >= '0' && x <= '9') || (x >= 'A' && x <= 'Z'))
            {
                return true;
            }
            if (x == ' ' || x == '(' || x == ')' || x == '-' || x == '.')
            {
                return true;
            }
            if (x >= 0xFF66 && x <= 0xFF9F && x != 0xFF70)
            {
                return true; // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
            }
            return ext && (x == '\\' || x == '/' || x == 0xFF62 || x == 0xFF63);
        }

        private static HikariKitTextException Invalid(int index, int c)
        {
            return new HikariKitTextException(index,
                "全銀フォーマットで使えない文字です: 位置 " + index + " 「" + CodePoints.ToStr(c) + "」", TextErrorCodes.CharNotZengin);
        }

        // ---- 口座名義の略語 --------------------------------------------------

        /// <summary>略語の種類</summary>
        public enum Category
        {
            /// <summary>法人略語（株式会社 → ｶ など）。かっこを付ける</summary>
            Corp,
            /// <summary>営業所略語（営業所 → ｴｲ など）。かっこを付ける</summary>
            Office,
            /// <summary>事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない</summary>
            Business
        }

        /// <summary>略語表の 1 行</summary>
        public sealed class Abbreviation
        {
            internal Abbreviation(Category category, string name, string kana)
            {
                Category = category;
                Name = name;
                Kana = kana;
            }

            /// <summary>略語の種類</summary>
            public Category Category { get; }

            /// <summary>正式名称（漢字）</summary>
            public string Name { get; }

            /// <summary>略語（半角カナ）</summary>
            public string Kana { get; }
        }

        private static readonly string[][] Table =
        {
            new[] {"C", "株式会社", "カ"}, new[] {"C", "有限会社", "ユ"}, new[] {"C", "合名会社", "メ"}, new[] {"C", "合資会社", "シ"},
            new[] {"C", "合同会社", "ド"}, new[] {"C", "医療法人", "イ"}, new[] {"C", "医療法人社団", "イ"}, new[] {"C", "医療法人財団", "イ"},
            new[] {"C", "社会医療法人", "イ"}, new[] {"C", "財団法人", "ザイ"}, new[] {"C", "一般財団法人", "ザイ"},
            new[] {"C", "公益財団法人", "ザイ"}, new[] {"C", "社団法人", "シヤ"}, new[] {"C", "一般社団法人", "シヤ"},
            new[] {"C", "公益社団法人", "シヤ"}, new[] {"C", "宗教法人", "シユウ"}, new[] {"C", "学校法人", "ガク"},
            new[] {"C", "社会福祉法人", "フク"}, new[] {"C", "更生保護法人", "ホゴ"}, new[] {"C", "相互会社", "ソ"},
            new[] {"C", "特定非営利活動法人", "トクヒ"}, new[] {"C", "独立行政法人", "ドク"}, new[] {"C", "地方独立行政法人", "チドク"},
            new[] {"C", "中期目標管理法人", "モク"}, new[] {"C", "国立研究開発法人", "ケン"}, new[] {"C", "行政執行法人", "シツ"},
            new[] {"C", "弁護士法人", "ベン"}, new[] {"C", "有限責任中間法人", "チユウ"}, new[] {"C", "無限責任中間法人", "チユウ"},
            new[] {"C", "行政書士法人", "ギヨ"}, new[] {"C", "司法書士法人", "シホウ"}, new[] {"C", "税理士法人", "ゼイ"},
            new[] {"C", "国立大学法人", "ダイ"}, new[] {"C", "公立大学法人", "ダイ"}, new[] {"C", "農事組合法人", "ノウ"},
            new[] {"C", "管理組合法人", "カンリ"}, new[] {"C", "社会保険労務士法人", "ロウム"},
            new[] {"O", "営業所", "エイ"}, new[] {"O", "出張所", "シユツ"},
            new[] {"B", "連合会", "レン"}, new[] {"B", "共済組合", "キヨウサイ"}, new[] {"B", "協同組合", "キヨウクミ"},
            new[] {"B", "生命保険", "セイメイ"}, new[] {"B", "海上火災保険", "カイジヨウ"}, new[] {"B", "火災海上保険", "カサイ"},
            new[] {"B", "健康保険組合", "ケンポ"}, new[] {"B", "国民健康保険組合", "コクホ"},
            new[] {"B", "国民健康保険団体連合会", "コクホレン"}, new[] {"B", "社会保険診療報酬支払基金", "シヤホ"},
            new[] {"B", "厚生年金基金", "コウネン"}, new[] {"B", "従業員組合", "ジユウクミ"}, new[] {"B", "労働組合", "ロウクミ"},
            new[] {"B", "生活協同組合", "セイキヨウ"}, new[] {"B", "食糧販売協同組合", "シヨクハンキヨウ"},
            new[] {"B", "国家公務員共済組合連合会", "コクキヨウレン"}, new[] {"B", "農業協同組合連合会", "ノウキヨウレン"},
            new[] {"B", "経済農業協同組合連合会", "ケイザイレン"}, new[] {"B", "共済農業協同組合連合会", "キヨウサイレン"},
            new[] {"B", "漁業協同組合", "ギヨキヨウ"}, new[] {"B", "漁業協同組合連合会", "ギヨレン"},
            new[] {"B", "公共職業安定所", "シヨクアン"}, new[] {"B", "社会福祉協議会", "シヤキヨウ"},
            new[] {"B", "特別養護老人ホーム", "トクヨウ"}, new[] {"B", "有限責任事業組合", "ユウクミ"},
        };

        private static readonly IReadOnlyList<Abbreviation> AbbreviationList;
        // 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）。同じ長さは表の順
        private static readonly Abbreviation[] ByLength;

        static Zengin()
        {
            var list = new List<Abbreviation>();
            foreach (string[] r in Table)
            {
                Category cat = r[0] == "C" ? Category.Corp : r[0] == "O" ? Category.Office : Category.Business;
                list.Add(new Abbreviation(cat, r[1], Convert(r[2], false, 0)));
            }
            AbbreviationList = list.AsReadOnly();
            ByLength = list.OrderByDescending(a => a.Name.Length).ToArray();
        }

        /// <summary>略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）</summary>
        public static IReadOnlyList<Abbreviation> Abbreviations
        {
            get { return AbbreviationList; }
        }

        /// <summary>正式名称（漢字）から略語を探す。無ければ null</summary>
        public static Abbreviation FindAbbreviation(string name)
        {
            foreach (Abbreviation a in AbbreviationList)
            {
                if (a.Name == name)
                {
                    return a;
                }
            }
            return null;
        }

        private static bool IsSpace(int c)
        {
            return c == ' ' || c == 0x3000;
        }

        /// <summary>
        /// 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
        /// <code>
        /// 株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
        /// ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
        /// </code>
        /// 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
        /// 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら <see cref="HikariKitTextException"/>。
        /// 漢字の名称（商事 など）が残っていても <see cref="HikariKitTextException"/>（名称部分はカナで渡す）。
        /// </summary>
        public static string AccountName(string s, bool ext)
        {
            try
            {
                if (s == null) throw new ArgumentNullException(nameof(s));
                int[] cps = CodePoints.ToArray(s);
                int start = 0;
                int end = cps.Length;
                while (start < end && IsSpace(cps[start]))
                {
                    start++;
                }
                while (end > start && IsSpace(cps[end - 1]))
                {
                    end--;
                }
                var output = new StringBuilder();
                var used = new HashSet<Category>();
                int bufStart = start;
                bool afterAbbrev = false;
                int i = start;
                while (i < end)
                {
                    Abbreviation hit = null;
                    foreach (Abbreviation a in ByLength)
                    {
                        if (Matches(cps, i, end, a.Name))
                        {
                            hit = a;
                            break;
                        }
                    }
                    if (hit == null)
                    {
                        i++;
                        continue;
                    }
                    if (!used.Add(hit.Category))
                    {
                        throw new HikariKitTextException(i, "同じ種類の略語が 2 回あります: 位置 " + i + " 「" + hit.Name + "」", TextErrorCodes.DuplicateAbbreviation);
                    }
                    AppendText(output, cps, bufStart, i, afterAbbrev, true, ext);
                    int len = CodePoints.ToArray(hit.Name).Length;
                    bool head = i == start;
                    bool tail = i + len == end;
                    if (hit.Category == Category.Business)
                    {
                        output.Append(hit.Kana);
                    }
                    else if (head)
                    {
                        output.Append(hit.Kana).Append(')');
                    }
                    else if (tail)
                    {
                        output.Append('(').Append(hit.Kana);
                    }
                    else
                    {
                        output.Append('(').Append(hit.Kana).Append(')');
                    }
                    i += len;
                    bufStart = i;
                    afterAbbrev = true;
                }
                AppendText(output, cps, bufStart, end, afterAbbrev, false, ext);
                return output.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextErrorCodes.LookZenginAccountName, new object[] { s, ext }))
            {
                throw;
            }
        }

        private static bool Matches(int[] cps, int at, int end, string word)
        {
            int[] w = CodePoints.ToArray(word);
            if (at + w.Length > end)
            {
                return false;
            }
            for (int k = 0; k < w.Length; k++)
            {
                if (cps[at + k] != w[k])
                {
                    return false;
                }
            }
            return true;
        }

        // cps[from, to) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
        private static void AppendText(StringBuilder output, int[] cps, int from, int to,
                                       bool afterAbbrev, bool beforeAbbrev, bool ext)
        {
            if (afterAbbrev)
            {
                while (from < to && IsSpace(cps[from]))
                {
                    from++;
                }
            }
            if (beforeAbbrev)
            {
                while (to > from && IsSpace(cps[to - 1]))
                {
                    to--;
                }
            }
            output.Append(Convert(CodePoints.FromArray(cps, from, to), ext, from));
        }
    }
}
