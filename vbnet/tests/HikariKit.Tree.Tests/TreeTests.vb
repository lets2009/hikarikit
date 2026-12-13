Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Tree
Imports Xunit

Namespace HikariKitTests

    Public Class TreeTests
        Private Shared ReadOnly Tables As String() = New String() {"tree_diag.tsv", "tree_order.tsv", "tree_query.tsv"}

        <Fact>
        Public Sub 全関数の正解表()
            Dim funcs As New Dictionary(Of String, Entry)()
            RunnerTree.Register(funcs)
            Assert.Equal(18, funcs.Count)
            Dim n As Integer = WireVectors.CheckAll(funcs, Tables)
            Assert.[True](n > (18 * 3), "照合した行数: " & n)
        End Sub
    End Class

End Namespace
