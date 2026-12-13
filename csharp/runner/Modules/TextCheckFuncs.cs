#if HAS_TEXTCHECK
using System.Collections.Generic;
using MileageTechno.HikariKit.TextCheck;

namespace HikariKitRunner
{
    internal static class TextCheckFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "text_check.kind.is_zenkaku_kana", "string int", "bool", a => Kind.IsZenkakuKana((string)a[0], (int)a[1]));
            Program.Add(t, "text_check.kind.is_hankaku_kana", "string int", "bool", a => Kind.IsHankakuKana((string)a[0], (int)a[1]));
            Program.Add(t, "text_check.kind.is_hiragana", "string int", "bool", a => Kind.IsHiragana((string)a[0], (int)a[1]));
            Program.Add(t, "text_check.kind.is_alnum", "string enum", "bool", a => Kind.IsAlnum((string)a[0], (int)a[1]));
            Program.Add(t, "text_check.kind.is_digits", "string enum", "bool", a => Kind.IsDigits((string)a[0], (int)a[1]));
            Program.Add(t, "text_check.kind.find_platform_dependent", "string", "long", a => Kind.FindPlatformDependent((string)a[0]));
            Program.Add(t, "text_check.kind.jis_level", "string", "int", a => Kind.JisLevel((string)a[0]));
            Program.Add(t, "text_check.kind.is_jis_x0208", "string int bool", "bool", a => Kind.IsJisX0208((string)a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "text_check.kind.find_nonbmp", "string", "long", a => Kind.FindNonbmp((string)a[0]));
            Program.Add(t, "text_check.kind.count_nonbmp", "string", "long", a => Kind.CountNonbmp((string)a[0]));
            Program.Add(t, "text_check.kind.find_control", "string int", "long", a => Kind.FindControl((string)a[0], (int)a[1]));
            Program.Add(t, "text_check.kind.is_postal_code", "string enum", "bool", a => Kind.IsPostalCode((string)a[0], (int)a[1]));
            Program.Add(t, "text_check.kind.format_postal_code", "string bool", "string", a => Kind.FormatPostalCode((string)a[0], (bool)a[1]));
            Program.Add(t, "text_check.kind.is_email", "string bool", "bool", a => Kind.IsEmail((string)a[0], (bool)a[1]));
            Program.Add(t, "text_check.kind.is_kana_name", "string enum enum", "bool", a => Kind.IsKanaName((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "text_check.clean.trim", "string enum enum", "string", a => Clean.Trim((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "text_check.clean.squeeze_spaces", "string enum enum", "string", a => Clean.SqueezeSpaces((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "text_check.clean.normalize_newline", "string enum", "string", a => Clean.NormalizeNewline((string)a[0], (int)a[1]));
            Program.Add(t, "text_check.clean.has_bom", "string", "bool", a => Clean.HasBom((string)a[0]));
            Program.Add(t, "text_check.clean.strip_bom", "string", "string", a => Clean.StripBom((string)a[0]));
            Program.Add(t, "text_check.clean.add_bom", "string", "string", a => Clean.AddBom((string)a[0]));
            Program.Add(t, "text_check.clean.remove_control", "string int", "string", a => Clean.RemoveControl((string)a[0], (int)a[1]));
        }
    }
}
#endif
