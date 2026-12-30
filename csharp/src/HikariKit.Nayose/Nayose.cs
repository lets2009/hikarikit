using System;
using System.Collections.Generic;
using System.Text;
using Parts = MileageTechno.HikariKit.Nayose.CompanyParts;

namespace MileageTechno.HikariKit.Nayose
{
    /// <summary>
    /// 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
    /// 表（幅・互換・旧字体・法人格・カナ）は <c>NayoseTables</c> に埋め込んである。
    /// .NET の <c>string.Normalize</c> は使わない（全言語で同じ結果にするため）。
    /// 文字は Unicode の符号位置（コードポイント）で扱うので、𠮷 のような 4 バイトの文字（サロゲートペア）も 1 文字。
    /// </summary>
    public static class Nayose
    {
        /// <summary>英数字・記号は半角、カナは全角にそろえる</summary>
        public const int Width = 1;
        /// <summary>囲み文字・単位記号・互換漢字などを分解する</summary>
        public const int Compat = 2;
        /// <summary>旧字体・異体字を標準の字にする</summary>
        public const int Kanji = 4;
        /// <summary>空白を取り除く</summary>
        public const int Space = 8;
        /// <summary>英字を大文字にそろえる</summary>
        public const int Case = 16;
        /// <summary>ハイフン・長音・ダッシュの類を 1 種類にそろえる</summary>
        public const int Hyphen = 32;
        /// <summary>中黒・読点・括弧などの区切り記号を取り除く</summary>
        public const int Symbol = 64;
        /// <summary>カナのゆれを吸収する</summary>
        public const int KanaLoose = 128;
        /// <summary>Width | Compat | Kanji | Space | Case | Hyphen</summary>
        public const int Standard = 63;
        /// <summary>全部</summary>
        public const int Loose = 255;

        /// <summary>corpMode：法人格はそのまま</summary>
        public const int CorpKeep = 0;
        /// <summary>corpMode：法人格を取り除く</summary>
        public const int CorpRemove = 1;
        /// <summary>corpMode：法人格を正式名に統一する</summary>
        public const int CorpUnify = 2;

        private sealed class Variant
        {
            internal int[] Text;
            internal int Id;
            internal char Pos;
        }

        private static readonly Dictionary<int, int[]> CompatMap = new Dictionary<int, int[]>();
        private static readonly Dictionary<int, int> WideMap = new Dictionary<int, int>();
        private static readonly Dictionary<int, int> NarrowMap = new Dictionary<int, int>();
        private static readonly Dictionary<long, int> ComposeMap = new Dictionary<long, int>();
        private static readonly Dictionary<int, int> KanjiMap = new Dictionary<int, int>();
        private static readonly Dictionary<int, int> KanaFirst = new Dictionary<int, int>();
        private static readonly Dictionary<int, int> KanaSmall = new Dictionary<int, int>();
        private static readonly Dictionary<int, int> KanaVoice = new Dictionary<int, int>();
        private static readonly HashSet<int> Symbols = new HashSet<int>();
        private static readonly HashSet<int> Hyphens = new HashSet<int>();
        private static readonly HashSet<int> Spaces = new HashSet<int>();
        private static readonly List<Variant> CorpVariants = new List<Variant>();
        private static readonly Dictionary<int, int[]> CorpFormal = new Dictionary<int, int[]>();

        static Nayose()
        {
            foreach (string chunk in NayoseTables.Compat)
            {
                foreach (string line in chunk.Split('\n'))
                {
                    if (line.Length == 0) continue;
                    string[] f = line.Split(';');
                    int cp = Convert.ToInt32(f[0], 16);
                    int[] to = HexList(f[2]);
                    switch (f[1])
                    {
                        case "wide": WideMap[cp] = to[0]; break;
                        case "narrow": NarrowMap[cp] = to[0]; break;
                        case "compose": ComposeMap[((long)to[0] << 32) | (uint)to[1]] = cp; break;
                        default: CompatMap[cp] = to; break;
                    }
                }
            }
            foreach (string chunk in NayoseTables.Kanji)
            {
                foreach (string line in chunk.Split('\n'))
                {
                    if (line.Length == 0) continue;
                    string[] f = line.Split(';');
                    KanjiMap[Convert.ToInt32(f[0], 16)] = Convert.ToInt32(f[1], 16);
                }
            }
            foreach (string chunk in NayoseTables.Kana)
            {
                foreach (string line in chunk.Split('\n'))
                {
                    if (line.Length == 0) continue;
                    string[] f = line.Split(';');
                    Dictionary<int, int> m = f[0] == "first" ? KanaFirst : f[0] == "small" ? KanaSmall : KanaVoice;
                    m[Convert.ToInt32(f[1], 16)] = Convert.ToInt32(f[2], 16);
                }
            }
            var pending = new List<Variant>();
            foreach (string chunk in NayoseTables.Corp)
            {
                foreach (string line in chunk.Split('\n'))
                {
                    if (line.Length == 0) continue;
                    string[] f = line.Split(';');
                    int id = int.Parse(f[0], System.Globalization.CultureInfo.InvariantCulture);
                    int[] formal = HexList(f[1]);
                    CorpFormal[id] = formal;
                    pending.Add(new Variant { Text = formal, Id = id, Pos = 'A' });
                    if (f[2].Length > 0)
                    {
                        foreach (string sh in f[2].Split('|'))
                        {
                            pending.Add(new Variant { Text = Wrap('(', HexList(sh), ')'), Id = id, Pos = 'A' });
                        }
                    }
                    if (f[3].Length > 0)
                    {
                        int[] z = HexList(f[3]);
                        pending.Add(new Variant { Text = Wrap(-1, z, ')'), Id = id, Pos = 'F' });
                        pending.Add(new Variant { Text = Wrap('(', z, -1), Id = id, Pos = 'B' });
                    }
                }
            }
            foreach (Variant v in pending)
            {
                // 検出に使う形（Compat | Width | Kanji をかけたもの）
                CorpVariants.Add(new Variant { Text = NormalizeCps(v.Text, Compat | Width | Kanji), Id = v.Id, Pos = v.Pos });
            }
            foreach (int c in ToCps("・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》")) Symbols.Add(c);
            foreach (int c in new[] { 0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70, 0x2500, 0x2501, 0xFE58, 0xFE63 }) Hyphens.Add(c);
            foreach (int c in new[] { 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000 }) Spaces.Add(c);
            for (int c = 0x2000; c <= 0x200A; c++) Spaces.Add(c);
        }

        // ------------------------------------------------------------ 部品

        private static int[] HexList(string s)
        {
            if (s.Length == 0) return new int[0];
            string[] p = s.Split(' ');
            var r = new int[p.Length];
            for (int i = 0; i < p.Length; i++) r[i] = Convert.ToInt32(p[i], 16);
            return r;
        }

        /// <summary>前後に 1 文字ずつ付ける（-1 なら付けない）</summary>
        private static int[] Wrap(int before, int[] mid, int after)
        {
            var r = new List<int>();
            if (before >= 0) r.Add(before);
            r.AddRange(mid);
            if (after >= 0) r.Add(after);
            return r.ToArray();
        }

        /// <summary>文字列 → 符号位置の並び（サロゲートペアは 1 文字。対になっていない片方はそのまま 1 文字）</summary>
        private static int[] ToCps(string s)
        {
            var r = new List<int>(s.Length);
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (char.IsHighSurrogate(c) && i + 1 < s.Length && char.IsLowSurrogate(s[i + 1]))
                {
                    r.Add(char.ConvertToUtf32(c, s[i + 1]));
                    i++;
                }
                else
                {
                    r.Add(c);
                }
            }
            return r.ToArray();
        }

        private static string Str(List<int> cps)
        {
            var sb = new StringBuilder(cps.Count);
            foreach (int c in cps)
            {
                if (c >= 0x10000) sb.Append(char.ConvertFromUtf32(c));
                else sb.Append((char)c);
            }
            return sb.ToString();
        }

        private static string Str(int[] cps)
        {
            return Str(new List<int>(cps));
        }

        private static void CheckFlags(int flags)
        {
            if (flags < 0 || flags > 255) throw new HikariKitNayoseException("flags は 0〜255", NayoseErrorCodes.BadFlags);
        }

        private static bool IsKana(int c)
        {
            return (c >= 0x3041 && c <= 0x3096) || (c >= 0x309D && c <= 0x309F) || (c >= 0x30A1 && c <= 0x30FA)
                || (c >= 0x30FC && c <= 0x30FF) || (c >= 0x31F0 && c <= 0x31FF) || (c >= 0xFF66 && c <= 0xFF9F);
        }

        private static bool IsKanji(int c)
        {
            return (c >= 0x3400 && c <= 0x4DBF) || (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0xF900 && c <= 0xFAFF)
                || (c >= 0x20000 && c <= 0x2FA1F) || c == 0x3005;
        }

        // ------------------------------------------------------------ NormalizeText

        private static int[] CompatStep(int[] input)
        {
            var o = new List<int>(input.Length);
            foreach (int c in input)
            {
                int[] to;
                if (CompatMap.TryGetValue(c, out to)) o.AddRange(to);
                else o.Add(c);
            }
            return o.ToArray();
        }

        private static int[] WidthStep(int[] input)
        {
            var o = new List<int>(input.Length);
            foreach (int c in input)
            {
                int w;
                if (WideMap.TryGetValue(c, out w))
                {
                    o.Add(w);
                    continue;
                }
                int m;
                if (!NarrowMap.TryGetValue(c, out m))
                {
                    o.Add(c);
                    continue;
                }
                if ((c == 0xFF9E || c == 0xFF9F) && o.Count > 0)
                {
                    int mark = c == 0xFF9E ? 0x3099 : 0x309A;
                    int comp;
                    if (ComposeMap.TryGetValue(((long)o[o.Count - 1] << 32) | (uint)mark, out comp))
                    {
                        o[o.Count - 1] = comp;
                        continue;
                    }
                }
                o.Add(m);
            }
            return o.ToArray();
        }

        private static int[] KanjiStep(int[] input)
        {
            var o = new int[input.Length];
            for (int i = 0; i < input.Length; i++)
            {
                int n;
                o[i] = KanjiMap.TryGetValue(input[i], out n) ? n : input[i];
            }
            return o;
        }

        private static int[] HyphenStep(int[] input)
        {
            var o = new List<int>(input.Length);
            foreach (int c in input)
            {
                if (Hyphens.Contains(c)) o.Add(o.Count > 0 && IsKana(o[o.Count - 1]) ? 0x30FC : 0x2D);
                else o.Add(c);
            }
            return o.ToArray();
        }

        private static int LooseOne(int c)
        {
            bool hira = (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E;
            if (hira) c += 0x60;
            int v;
            if (KanaFirst.TryGetValue(c, out v)) c = v;
            if (KanaSmall.TryGetValue(c, out v)) c = v;
            if (KanaVoice.TryGetValue(c, out v)) c = v;
            if (hira) c -= 0x60;
            return c;
        }

        private static int[] LooseStep(int[] input)
        {
            var o = new List<int>(input.Length);
            foreach (int c in input)
            {
                if (c == 0x30FC || (c >= 0x3099 && c <= 0x309C)) continue;
                o.Add(LooseOne(c));
            }
            return o.ToArray();
        }

        private static int[] UpperStep(int[] input)
        {
            var o = new int[input.Length];
            for (int i = 0; i < input.Length; i++)
            {
                int c = input[i];
                if ((c >= 0x61 && c <= 0x7A) || (c >= 0xFF41 && c <= 0xFF5A)) c -= 0x20;
                o[i] = c;
            }
            return o;
        }

        private static int[] Remove(int[] input, HashSet<int> set)
        {
            var o = new List<int>(input.Length);
            foreach (int c in input)
            {
                if (!set.Contains(c)) o.Add(c);
            }
            return o.ToArray();
        }

        private static int[] NormalizeCps(int[] cps, int flags)
        {
            if ((flags & Compat) != 0) cps = CompatStep(cps);
            if ((flags & Width) != 0) cps = WidthStep(cps);
            if ((flags & Kanji) != 0) cps = KanjiStep(cps);
            if ((flags & Hyphen) != 0) cps = HyphenStep(cps);
            if ((flags & KanaLoose) != 0) cps = LooseStep(cps);
            if ((flags & Symbol) != 0) cps = Remove(cps, Symbols);
            if ((flags & Space) != 0) cps = Remove(cps, Spaces);
            if ((flags & Case) != 0) cps = UpperStep(cps);
            return cps;
        }

        /// <summary>
        /// 汎用のそろえ。順番は Compat → Width → Kanji → Hyphen → KanaLoose → Symbol → Space → Case。
        /// </summary>
        /// <exception cref="HikariKitNayoseException">flags が 0〜255 でないとき</exception>
        public static string NormalizeText(string s, int flags)
        {
            try
            {
                CheckFlags(flags);
                return Str(NormalizeCps(ToCps(s), flags));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizeText, new object[] { s, flags }))
            {
                throw;
            }
        }

        /// <summary>旧字体・異体字を標準の字に置き換えるだけ</summary>
        public static string StandardKanji(string s)
        {
            return Str(KanjiStep(ToCps(s)));
        }

        private static int[] Trim(int[] input)
        {
            int a = 0;
            int b = input.Length;
            while (a < b && Spaces.Contains(input[a])) a++;
            while (b > a && Spaces.Contains(input[b - 1])) b--;
            return Slice(input, a, b);
        }

        private static int[] Slice(int[] input, int from, int to)
        {
            var r = new int[to - from];
            Array.Copy(input, from, r, 0, r.Length);
            return r;
        }

        // ------------------------------------------------------------ 会社・法人

        private static bool StartsWith(int[] s, int[] p)
        {
            if (p.Length > s.Length) return false;
            for (int i = 0; i < p.Length; i++)
            {
                if (s[i] != p[i]) return false;
            }
            return true;
        }

        private static bool EndsWith(int[] s, int[] p)
        {
            if (p.Length > s.Length) return false;
            int off = s.Length - p.Length;
            for (int i = 0; i < p.Length; i++)
            {
                if (s[off + i] != p[i]) return false;
            }
            return true;
        }

        /// <summary>法人格の種類・位置・本体を返す。本体は Compat・Width・Kanji をかけ、前後の空白を取り除いた形。</summary>
        public static Parts CompanyParts(string s)
        {
            int[] d = Trim(NormalizeCps(ToCps(s), Compat | Width | Kanji));
            int bestLen = -1;
            int bestId = 0;
            foreach (Variant v in CorpVariants)
            {
                if ((v.Pos == 'A' || v.Pos == 'F') && StartsWith(d, v.Text))
                {
                    if (v.Text.Length > bestLen || (v.Text.Length == bestLen && v.Id < bestId))
                    {
                        bestLen = v.Text.Length;
                        bestId = v.Id;
                    }
                }
            }
            if (bestLen >= 0)
            {
                return new Parts(bestId, Parts.PositionFront, Str(Trim(Slice(d, bestLen, d.Length))));
            }
            foreach (Variant v in CorpVariants)
            {
                if ((v.Pos == 'A' || v.Pos == 'B') && EndsWith(d, v.Text))
                {
                    if (v.Text.Length > bestLen || (v.Text.Length == bestLen && v.Id < bestId))
                    {
                        bestLen = v.Text.Length;
                        bestId = v.Id;
                    }
                }
            }
            if (bestLen >= 0)
            {
                return new Parts(bestId, Parts.PositionBack, Str(Trim(Slice(d, 0, d.Length - bestLen))));
            }
            return new Parts(0, Parts.PositionNone, Str(d));
        }

        /// <summary>
        /// 会社・法人名のそろえ。corpMode が 1・2 のときは、法人格の検出のために先に Compat・Width・Kanji をかける
        /// （flags に含まれていなくても本体に反映される）。
        /// </summary>
        /// <param name="s">入力</param>
        /// <param name="flags">0〜255</param>
        /// <param name="corpMode">0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）</param>
        /// <exception cref="HikariKitNayoseException">flags・corpMode が範囲外のとき</exception>
        public static string NormalizeCompany(string s, int flags, int corpMode)
        {
            try
            {
                CheckFlags(flags);
                if (corpMode < 0 || corpMode > 2) throw new HikariKitNayoseException("corp_mode は 0〜2", ComErrorCodes.BadEnum);
                if (corpMode == CorpKeep) return NormalizeText(s, flags);
                Parts p = CompanyParts(s);
                string body = p.Body;
                if (corpMode == CorpUnify && p.Type != 0)
                {
                    string formal = Str(CorpFormal[p.Type]);
                    body = p.Position == Parts.PositionFront ? formal + body : body + formal;
                }
                return NormalizeText(body, flags);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizeCompany, new object[] { s, flags, corpMode }))
            {
                throw;
            }
        }

        // ------------------------------------------------------------ 個人・カナ・住所

        /// <summary>個人の氏名のそろえ。前後の空白を取り除いてから <see cref="NormalizeText"/>。</summary>
        public static string NormalizePerson(string s, int flags)
        {
            try
            {
                CheckFlags(flags);
                return Str(NormalizeCps(Trim(ToCps(s)), flags));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizePerson, new object[] { s, flags }))
            {
                throw;
            }
        }

        /// <summary>読みのカナのそろえ。ひらがな→カタカナを行い、Width を必ず付けて <see cref="NormalizeText"/>。</summary>
        public static string NormalizeKana(string s, int flags)
        {
            try
            {
                CheckFlags(flags);
                int[] cps = ToCps(s);
                for (int i = 0; i < cps.Length; i++)
                {
                    int c = cps[i];
                    if ((c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E) cps[i] = c + 0x60;
                }
                return Str(NormalizeCps(cps, flags | Width));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizeKana, new object[] { s, flags }))
            {
                throw;
            }
        }

        private const string KNum = "〇一二三四五六七八九十百千";

        private static bool IsKNum(int c)
        {
            return c < 0x10000 && KNum.IndexOf((char)c) >= 0;
        }

        private static bool IsDigit(int c)
        {
            return c >= '0' && c <= '9';
        }

        private static bool Has(int[] t, int i, string lit)
        {
            if (i + lit.Length > t.Length) return false;
            for (int k = 0; k < lit.Length; k++)
            {
                if (t[i + k] != lit[k]) return false;
            }
            return true;
        }

        private static int KDigit(int c)
        {
            return c < 0x10000 ? "〇一二三四五六七八九".IndexOf((char)c) : -1;
        }

        private static int KUnit(int c)
        {
            return c == '十' ? 10 : c == '百' ? 100 : c == '千' ? 1000 : 0;
        }

        /// <summary>漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ null。</summary>
        private static string KanjiNumber(int[] t, int from, int to)
        {
            bool pos = false;
            for (int i = from; i < to; i++)
            {
                if (KUnit(t[i]) != 0) pos = true;
            }
            if (!pos)
            {
                var sb = new StringBuilder();
                for (int i = from; i < to; i++) sb.Append(KDigit(t[i]));
                return sb.ToString();
            }
            int total = 0;
            int cur = -1;
            int last = 10000;
            for (int i = from; i < to; i++)
            {
                int c = t[i];
                int u = KUnit(c);
                if (u == 0)
                {
                    if (cur != -1) return null;
                    cur = KDigit(c);
                }
                else
                {
                    if (u >= last) return null;
                    total += (cur == -1 ? 1 : cur) * u;
                    cur = -1;
                    last = u;
                }
            }
            if (cur != -1) total += cur;
            return total.ToString(System.Globalization.CultureInfo.InvariantCulture);
        }

        private static bool AfterHyphen(List<int> o)
        {
            int k = o.Count;
            while (k > 0 && IsDigit(o[k - 1])) k--;
            return k > 0 && o[k - 1] == '-';
        }

        private static bool IsNoChar(int c)
        {
            return c == 'の' || c == 'ノ' || c == '之';
        }

        private static int[] AddressRules(int[] t)
        {
            // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
            var o = new List<int>();
            int i = 0;
            while (i < t.Length)
            {
                if (IsKNum(t[i]))
                {
                    int j = i;
                    while (j < t.Length && IsKNum(t[j])) j++;
                    string conv = null;
                    int n = o.Count;
                    bool afterNo = n >= 2 && IsNoChar(o[n - 1])
                        && (o[n - 2] == '番'
                        || (n >= 3 && o[n - 3] == '丁' && o[n - 2] == '目')
                        || (n >= 3 && o[n - 3] == '番' && o[n - 2] == '地'));
                    if (afterNo)
                    {
                        conv = KanjiNumber(t, i, j);
                    }
                    else if (Has(t, j, "丁目") || Has(t, j, "番地") || Has(t, j, "号") || Has(t, j, "階"))
                    {
                        conv = KanjiNumber(t, i, j);
                    }
                    else if (Has(t, j, "番") && !(j - i == 1 && t[i] == '十'))
                    {
                        if (j + 1 < t.Length && (IsDigit(t[j + 1]) || IsKNum(t[j + 1]))) conv = KanjiNumber(t, i, j);
                    }
                    if (conv != null)
                    {
                        foreach (char ch in conv) o.Add(ch);
                    }
                    else
                    {
                        for (int k = i; k < j; k++) o.Add(t[k]);
                    }
                    i = j;
                }
                else
                {
                    o.Add(t[i]);
                    i++;
                }
            }
            t = o.ToArray();
            // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
            o = new List<int>();
            i = 0;
            while (i < t.Length)
            {
                int c = t[i];
                if (i > 0 && IsDigit(t[i - 1]))
                {
                    string unit = null;
                    if (Has(t, i, "丁目")) unit = "丁目";
                    else if (Has(t, i, "番地")) unit = "番地";
                    else if (Has(t, i, "番")) unit = "番";
                    if (unit != null)
                    {
                        int k = i + unit.Length;
                        if (k < t.Length && IsDigit(t[k]))
                        {
                            o.Add('-');
                            i = k;
                            continue;
                        }
                        if (k + 1 < t.Length && IsNoChar(t[k]) && IsDigit(t[k + 1]))
                        {
                            o.Add('-');
                            i = k + 1;
                            continue;
                        }
                    }
                    if (IsNoChar(c) && i + 1 < t.Length && IsDigit(t[i + 1]))
                    {
                        o.Add('-');
                        i++;
                        continue;
                    }
                    if (c == '号' && (i + 1 == t.Length || (t[i + 1] != '室' && AfterHyphen(o))))
                    {
                        i++;
                        continue;
                    }
                }
                o.Add(c);
                i++;
            }
            t = o.ToArray();
            // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
            o = new List<int>();
            for (i = 0; i < t.Length; i++)
            {
                int c = t[i];
                bool prevK = i > 0 && IsKanji(t[i - 1]);
                bool nextK = i + 1 < t.Length && IsKanji(t[i + 1]);
                if (c == 'ヶ' || c == 'ゖ') o.Add('ケ');
                else if (c == 'が' && prevK && nextK) o.Add('ケ');
                else if (IsNoChar(c) && prevK && nextK) o.Add('ノ');
                else o.Add(c);
            }
            return o.ToArray();
        }

        /// <summary>住所のそろえ。Compat・Width・Hyphen を必ず付けて NormalizeText し、漢数字・丁目番地号・ヶ・ノ をそろえる。</summary>
        public static string NormalizeAddress(string s, int flags)
        {
            try
            {
                CheckFlags(flags);
                return Str(AddressRules(NormalizeCps(ToCps(s), flags | Width | Compat | Hyphen)));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NayoseErrorCodes.LookNayoseNormalizeAddress, new object[] { s, flags }))
            {
                throw;
            }
        }
    }
}
