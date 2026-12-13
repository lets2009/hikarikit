Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports MileageTechno.HikariKit.Validate
Imports Xunit

Namespace HikariKitTests

    ''' <summary>文字の種類（IsCharset）とマスクの文字の種類の境目の前後の文字</summary>
    Public Class CharClassTests
        Private Shared Function S(cp As Integer) As String
            Return Char.ConvertFromUtf32(cp)
        End Function

        Private Shared Sub Check(bit As Integer, good As Integer(), bad As Integer())
            For Each g As Integer In good
                Assert.True(ValueCheck.IsCharset(S(g), bit), "bit " & bit & " good U+" & g.ToString("X"))
            Next
            For Each b As Integer In bad
                Assert.False(ValueCheck.IsCharset(S(b), bit), "bit " & bit & " bad U+" & b.ToString("X"))
            Next
        End Sub

        <Fact>
        Public Sub 文字の種類の境目()
            Check(1, New Integer() {&H30, &H39}, New Integer() {&H2F, &H3A, &H41})
            Check(2, New Integer() {&H41, &H5A}, New Integer() {&H40, &H5B, &H61})
            Check(4, New Integer() {&H61, &H7A}, New Integer() {&H60, &H7B, &H41})
            Check(8, New Integer() {&H21, &H2F, &H3A, &H40, &H5B, &H60, &H7B, &H7E}, New Integer() {&H20, &H7F, &H30, &H39, &H41, &H5A, &H61, &H7A})
            Check(16, New Integer() {&H20}, New Integer() {&H21, &H1F})
            Check(32, New Integer() {&H30A1, &H30F6, &H30FB, &H30FC}, New Integer() {&H30A0, &H30F7, &H30FA, &H30FD, &H3042})
            Check(64, New Integer() {&H3041, &H3096, &H30FC}, New Integer() {&H3040, &H3097, &H30FB, &H30FD, &H30A2})
            Check(128, New Integer() {&HFF61, &HFF9F}, New Integer() {&HFF60, &HFFA0, &H30A2})
            Check(256, New Integer() {&H3000}, New Integer() {&H2FFF, &H3001})
            Check(512, New Integer() {&HFF10, &HFF19, &HFF21, &HFF3A, &HFF41, &HFF5A}, New Integer() {&HFF0F, &HFF1A, &HFF20, &HFF3B, &HFF40, &HFF5B, &H30})
            Check(1024, New Integer() {&H4E00, &H9FFF, &H3400, &H4DBF, &H3005, &H3006}, New Integer() {&H4DC0, &H4DFF, &HA000, &H33FF, &H3004, &H3007, &H30})
        End Sub

        Private Shared Sub Mask(m As String, good As Integer(), bad As Integer())
            For Each g As Integer In good
                Assert.True(ValueCheck.MatchesMask(S(g), m), m & " good U+" & g.ToString("X"))
            Next
            For Each b As Integer In bad
                Assert.False(ValueCheck.MatchesMask(S(b), m), m & " bad U+" & b.ToString("X"))
            Next
        End Sub

        <Fact>
        Public Sub マスクの文字の種類の境目()
            Mask("9", New Integer() {&H30, &H39}, New Integer() {&H2F, &H3A, &H41})
            Mask("A", New Integer() {&H41, &H5A}, New Integer() {&H40, &H5B, &H61})
            Mask("a", New Integer() {&H61, &H7A}, New Integer() {&H60, &H7B, &H41})
            Mask("Z", New Integer() {&H41, &H5A, &H61, &H7A}, New Integer() {&H40, &H5B, &H60, &H7B, &H30})
            Mask("N", New Integer() {&H30, &H39, &H41, &H5A, &H61, &H7A}, New Integer() {&H2F, &H3A, &H40, &H5B, &H60, &H7B})
            Mask("*", New Integer() {&H30, &H3042, &H1F600}, New Integer() {})
            Mask("K", New Integer() {&H30A1, &H30F6, &H30FB, &H30FC}, New Integer() {&H30A0, &H30F7, &H30FA, &H30FD, &H30})
        End Sub
    End Class

End Namespace
