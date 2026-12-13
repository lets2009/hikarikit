Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization

Namespace MileageTechno.HikariKit.Doitsu

    ''' <summary>
    ''' 2 件の点数。<see cref="Total"/> は 0〜100。項目ごとの点は <see cref="Points"/>（比べなかった項目は Nothing）。
    ''' （VB.NET は大文字小文字を区別せず、静的クラス <c>Score</c> と重ならないよう点数の名前は Total。）
    ''' </summary>
    Public NotInheritable Class PairScore
        Implements IEquatable(Of PairScore)

        Friend Sub New(total As Integer, columns As IList(Of Integer), points As IList(Of Integer?))
            Me.TotalValue = total
            Dim c(columns.Count - 1) As Integer
            columns.CopyTo(c, 0)
            Me.ColumnsValue = c
            Dim p(points.Count - 1) As Integer?
            points.CopyTo(p, 0)
            Me.PointsValue = p
        End Sub

        Private ReadOnly TotalValue As Integer
        Private ReadOnly ColumnsValue As Integer()
        Private ReadOnly PointsValue As Integer?()

        ''' <summary>点数（0〜100 の整数）</summary>
        Public ReadOnly Property Total As Integer
            Get
                Return TotalValue
            End Get
        End Property

        ''' <summary>spec の fields の順の列の番号</summary>
        Public ReadOnly Property Columns As IReadOnlyList(Of Integer)
            Get
                Return ColumnsValue
            End Get
        End Property

        ''' <summary>spec の fields の順の項目ごとの点（比べなかった項目は Nothing）</summary>
        Public ReadOnly Property Points As IReadOnlyList(Of Integer?)
            Get
                Return PointsValue
            End Get
        End Property

        ''' <summary>項目ごとの点を <c>列:点</c> を <c>,</c> でつないだ文字列にする（比べなかった項目は <c>列:-</c>）</summary>
        Public Function Detail() As String
            Return Score.Detail(ColumnsValue, PointsValue)
        End Function

        ''' <inheritdoc />
        Public Overloads Function Equals(other As PairScore) As Boolean Implements IEquatable(Of PairScore).Equals
            If other Is Nothing OrElse TotalValue <> other.TotalValue Then Return False
            If ColumnsValue.Length <> other.ColumnsValue.Length Then Return False
            For i As Integer = 0 To ColumnsValue.Length - 1
                If ColumnsValue(i) <> other.ColumnsValue(i) Then Return False
                If Not Nullable.Equals(PointsValue(i), other.PointsValue(i)) Then Return False
            Next
            Return True
        End Function

        ''' <inheritdoc />
        Public Overloads Overrides Function Equals(obj As Object) As Boolean
            Return Equals(TryCast(obj, PairScore))
        End Function

        ''' <inheritdoc />
        Public Overrides Function GetHashCode() As Integer
            Dim h As Long = TotalValue
            For Each c As Integer In ColumnsValue
                h = (h * 31L + c) And &H7FFFFFFFL
            Next
            For Each p As Integer? In PointsValue
                h = (h * 31L + If(p.HasValue, p.Value, -1) + 1L) And &H7FFFFFFFL
            Next
            Return CInt(h)
        End Function

        ''' <summary><c>点数|項目ごとの点</c></summary>
        Public Overrides Function ToString() As String
            Return TotalValue.ToString(CultureInfo.InvariantCulture) & "|" & Detail()
        End Function

    End Class

End Namespace
