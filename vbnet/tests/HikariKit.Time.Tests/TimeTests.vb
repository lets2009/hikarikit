Option Strict On
Option Explicit On
Option Infer On

Imports System.Collections.Generic
Imports HikariKitRunner
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.Time
Imports Xunit

Namespace HikariKitTests

    Public Class TimeTests

        <Fact>
        Public Sub 全関数の正解表()
            Dim t As New Dictionary(Of String, Entry)()
            RunnerTime.Register(t)
            Assert.Equal(16, t.Count)
            Assert.True(WireVectors.CheckAll(t, New String() {"time_clock.tsv", "time_duration.tsv", "time_datetime.tsv"}) > 100)
        End Sub

        <Fact>
        Public Sub 時刻と時間()
            Assert.Equal("15:30", Clock.Parse("午後3時30分"))
            Assert.Equal("7.75", Duration.ToDecimal(465, 2, 1))
            Assert.Equal("2026-01-01 00:00", ClockDateTime.AddMinutes("2025-12-31 23:59", 1))
            Assert.Equal(HikariKitErrorKind.Range, Assert.Throws(Of HikariKitException)(Function() Clock.Parse("48:00")).Kind)
        End Sub
    End Class

End Namespace
