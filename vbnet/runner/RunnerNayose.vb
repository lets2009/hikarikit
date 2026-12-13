Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports MileageTechno.HikariKit.Nayose

Namespace HikariKitRunner

    Friend Module RunnerNayose

        Private Function Parts(s As String) As Object
            Dim p As CompanyParts = Nayose.CompanyParts(s)
            Dim output As New List(Of String())()
            output.Add(New String() {p.Type.ToString(CultureInfo.InvariantCulture), p.Position.ToString(CultureInfo.InvariantCulture), p.Body})
            Return output
        End Function

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "nayose.nayose.normalize_text", "string int", "string", Function(a) Nayose.NormalizeText(CStr(a(0)), CInt(a(1))))
            Add(t, "nayose.nayose.normalize_company", "string int enum", "string",
                Function(a) Nayose.NormalizeCompany(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "nayose.nayose.company_parts", "string", "table", Function(a) Parts(CStr(a(0))))
            Add(t, "nayose.nayose.normalize_person", "string int", "string", Function(a) Nayose.NormalizePerson(CStr(a(0)), CInt(a(1))))
            Add(t, "nayose.nayose.normalize_kana", "string int", "string", Function(a) Nayose.NormalizeKana(CStr(a(0)), CInt(a(1))))
            Add(t, "nayose.nayose.normalize_address", "string int", "string", Function(a) Nayose.NormalizeAddress(CStr(a(0)), CInt(a(1))))
            Add(t, "nayose.nayose.standard_kanji", "string", "string", Function(a) Nayose.StandardKanji(CStr(a(0))))
        End Sub

    End Module

End Namespace
