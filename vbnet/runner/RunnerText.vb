Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports Cp932Api = MileageTechno.HikariKit.Text.Cp932
Imports MileageTechno.HikariKit.Text

Namespace HikariKitRunner

    Friend Module RunnerText

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "text.kana.to_hankaku", "string int", "string", Function(a) Kana.ToHankaku(CStr(a(0)), CType(CInt(a(1)), KanaFlags)))
            Add(t, "text.kana.to_zenkaku", "string int", "string", Function(a) Kana.ToZenkaku(CStr(a(0)), CType(CInt(a(1)), KanaFlags)))
            Add(t, "text.kana.hiragana_to_katakana", "string", "string", Function(a) Kana.HiraganaToKatakana(CStr(a(0))))
            Add(t, "text.kana.katakana_to_hiragana", "string", "string", Function(a) Kana.KatakanaToHiragana(CStr(a(0))))
            Add(t, "text.zengin.to_zengin", "string bool", "string", Function(a) Zengin.ToZengin(CStr(a(0)), CBool(a(1))))
            Add(t, "text.zengin.to_zengin_bytes", "string bool", "bytes", Function(a) Zengin.ToZenginBytes(CStr(a(0)), CBool(a(1))))
            Add(t, "text.zengin.account_name", "string bool", "string", Function(a) Zengin.AccountName(CStr(a(0)), CBool(a(1))))
            Add(t, "text.cp932.find_non_cp932", "string", "int", Function(a) Cp932Api.FindNonCp932(CStr(a(0))))
            Add(t, "text.cp932.is_cp932", "string", "bool", Function(a) Cp932Api.IsCp932(CStr(a(0))))
            Add(t, "text.cp932.to_cp932_safe", "string", "string", Function(a) Cp932Api.ToCp932Safe(CStr(a(0))))
        End Sub

    End Module

End Namespace
