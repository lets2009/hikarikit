#if HAS_TEXT
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Text;

namespace HikariKitRunner
{
    internal static class TextFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "text.kana.to_hankaku", "string int", "string", a => Kana.ToHankaku((string)a[0], (KanaFlags)(int)a[1]));
            Program.Add(t, "text.kana.to_zenkaku", "string int", "string", a => Kana.ToZenkaku((string)a[0], (KanaFlags)(int)a[1]));
            Program.Add(t, "text.kana.hiragana_to_katakana", "string", "string", a => Kana.HiraganaToKatakana((string)a[0]));
            Program.Add(t, "text.kana.katakana_to_hiragana", "string", "string", a => Kana.KatakanaToHiragana((string)a[0]));
            Program.Add(t, "text.zengin.to_zengin", "string bool", "string", a => Zengin.ToZengin((string)a[0], (bool)a[1]));
            Program.Add(t, "text.zengin.to_zengin_bytes", "string bool", "bytes", a => Zengin.ToZenginBytes((string)a[0], (bool)a[1]));
            Program.Add(t, "text.zengin.account_name", "string bool", "string", a => Zengin.AccountName((string)a[0], (bool)a[1]));
            Program.Add(t, "text.cp932.find_non_cp932", "string", "int", a => Cp932.FindNonCp932((string)a[0]));
            Program.Add(t, "text.cp932.is_cp932", "string", "bool", a => Cp932.IsCp932((string)a[0]));
            Program.Add(t, "text.cp932.to_cp932_safe", "string", "string", a => Cp932.ToCp932Safe((string)a[0]));
        }
    }
}
#endif
