Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports MileageTechno.HikariKit.Dates
Imports Xunit

Namespace MileageTechno.HikariKit.Dates.Tests

    Public Class AgesTests

        <Fact>
        Public Sub 満年齢()
            For Each r In Vectors.Read("age.csv")
                Assert.True(Vectors.I(r(2)) = Ages.Age(Vectors.D(r(0)), Vectors.D(r(1))), r(0) & " " & r(1))
            Next
            Assert.Throws(Of HikariKitDateException)(Sub() Ages.Age(New DateTime(2026, 12, 9), New DateTime(2026, 12, 8)))
        End Sub

        <Fact>
        Public Sub 入学年()
            For Each r In Vectors.Read("school_entry.csv")
                Assert.True(Vectors.I(r(1)) = Ages.SchoolEntryYear(Vectors.D(r(0))), r(0))
            Next
        End Sub

    End Class

End Namespace
