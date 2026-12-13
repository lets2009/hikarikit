Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Fixed
Imports Xunit

Namespace HikariKitTests

    Public Class FixedTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerFixed.Register(t)
            Assert.Equal(11, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"fixed_width.tsv", "fixed_pad.tsv", "fixed_record.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 幅と埋め()
            Assert.Equal(8L, Width.ByteLength("あいう a", 0))
            Assert.Equal("あい", Width.Truncate("あいう", 5, 0))
            Assert.Equal("ab   ", Pad.Ljust("ab", 5, " ", 0, 0))
            Assert.Equal("-0012", Pad.ZeroPad(-12, 5, 1))
            Assert.Equal("!RANGE", Assert.Throws(Of HikariKitException)(Function() Pad.Ljust("あいう", 4, " ", 0, 0)).Code)
        End Sub

        <Fact>
        Public Sub レコード()
            Assert.Equal(10L, FixedRecord.RecordLength("A:1:4:X,B:5:6:M"))
            Dim r As List(Of String()) = FixedRecord.Split("ab  あい ", "A:1:4:X,B:5:5:C")
            Assert.Equal("ab", r(0)(1))
            Assert.Equal("!INVALID@1", Assert.Throws(Of HikariKitException)(Function() FixedRecord.RecordLength("")).Code)
        End Sub
    End Class

End Namespace
