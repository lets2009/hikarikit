Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.TextCheck

Namespace HikariKitRunner

    Friend Module RunnerTextCheck

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "text_check.kind.is_zenkaku_kana", "string int", "bool", Function(a) Kind.IsZenkakuKana(CStr(a(0)), CInt(a(1))))
            Add(t, "text_check.kind.is_hankaku_kana", "string int", "bool", Function(a) Kind.IsHankakuKana(CStr(a(0)), CInt(a(1))))
            Add(t, "text_check.kind.is_hiragana", "string int", "bool", Function(a) Kind.IsHiragana(CStr(a(0)), CInt(a(1))))
            Add(t, "text_check.kind.is_alnum", "string enum", "bool", Function(a) Kind.IsAlnum(CStr(a(0)), CInt(a(1))))
            Add(t, "text_check.kind.is_digits", "string enum", "bool", Function(a) Kind.IsDigits(CStr(a(0)), CInt(a(1))))
            Add(t, "text_check.kind.find_platform_dependent", "string", "long", Function(a) Kind.FindPlatformDependent(CStr(a(0))))
            Add(t, "text_check.kind.jis_level", "string", "int", Function(a) Kind.JisLevel(CStr(a(0))))
            Add(t, "text_check.kind.is_jis_x0208", "string int bool", "bool", Function(a) Kind.IsJisX0208(CStr(a(0)), CInt(a(1)), CBool(a(2))))
            Add(t, "text_check.kind.find_nonbmp", "string", "long", Function(a) Kind.FindNonbmp(CStr(a(0))))
            Add(t, "text_check.kind.count_nonbmp", "string", "long", Function(a) Kind.CountNonbmp(CStr(a(0))))
            Add(t, "text_check.kind.find_control", "string int", "long", Function(a) Kind.FindControl(CStr(a(0)), CInt(a(1))))
            Add(t, "text_check.kind.is_postal_code", "string enum", "bool", Function(a) Kind.IsPostalCode(CStr(a(0)), CInt(a(1))))
            Add(t, "text_check.kind.format_postal_code", "string bool", "string", Function(a) Kind.FormatPostalCode(CStr(a(0)), CBool(a(1))))
            Add(t, "text_check.kind.is_email", "string bool", "bool", Function(a) Kind.IsEmail(CStr(a(0)), CBool(a(1))))
            Add(t, "text_check.kind.is_kana_name", "string enum enum", "bool", Function(a) Kind.IsKanaName(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "text_check.clean.trim", "string enum enum", "string", Function(a) Clean.Trim(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "text_check.clean.squeeze_spaces", "string enum enum", "string", Function(a) Clean.SqueezeSpaces(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "text_check.clean.normalize_newline", "string enum", "string", Function(a) Clean.NormalizeNewline(CStr(a(0)), CInt(a(1))))
            Add(t, "text_check.clean.has_bom", "string", "bool", Function(a) Clean.HasBom(CStr(a(0))))
            Add(t, "text_check.clean.strip_bom", "string", "string", Function(a) Clean.StripBom(CStr(a(0))))
            Add(t, "text_check.clean.add_bom", "string", "string", Function(a) Clean.AddBom(CStr(a(0))))
            Add(t, "text_check.clean.remove_control", "string int", "string", Function(a) Clean.RemoveControl(CStr(a(0)), CInt(a(1))))
        End Sub
    End Module

End Namespace
