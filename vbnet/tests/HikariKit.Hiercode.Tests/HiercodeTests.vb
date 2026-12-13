Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Hiercode
Imports Xunit

Namespace HikariKitTests

    Public Class HiercodeTests
        Private Shared ReadOnly Tables As String() = New String() {"hiercode_basic.tsv", "hiercode_convert.tsv"}

        <Fact>
        Public Sub 全関数の正解表()
            Dim funcs As New Dictionary(Of String, Entry)()
            RunnerHiercode.Register(funcs)
            Assert.Equal(11, funcs.Count)
            Dim n As Integer = WireVectors.CheckAll(funcs, Tables)
            Assert.[True](n > (11 * 3), "照合した行数: " & n)
        End Sub
    End Class

End Namespace
