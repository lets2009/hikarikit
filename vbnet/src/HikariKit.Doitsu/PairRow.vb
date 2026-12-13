Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization

Namespace MileageTechno.HikariKit.Doitsu

    ''' <summary>しきい値以上だった組。<see cref="A"/> &lt; <see cref="B"/>（件番号。1 始まり）。</summary>
    Public NotInheritable Class PairRow
        Implements IEquatable(Of PairRow)

        ''' <summary>結果の行を作る</summary>
        Public Sub New(a As Integer, b As Integer, score As Integer, detail As String)
            Me.AValue = a
            Me.BValue = b
            Me.ScoreValue = score
            Me.DetailValue = detail
        End Sub

        Private ReadOnly AValue As Integer
        Private ReadOnly BValue As Integer
        Private ReadOnly ScoreValue As Integer
        Private ReadOnly DetailValue As String

        ''' <summary>1 件目の件番号</summary>
        Public ReadOnly Property A As Integer
            Get
                Return AValue
            End Get
        End Property

        ''' <summary>2 件目の件番号</summary>
        Public ReadOnly Property B As Integer
            Get
                Return BValue
            End Get
        End Property

        ''' <summary>点数（0〜100）</summary>
        Public ReadOnly Property Score As Integer
            Get
                Return ScoreValue
            End Get
        End Property

        ''' <summary>項目ごとの点（<c>列:点</c> を <c>,</c> でつないだもの。比べなかった項目は <c>列:-</c>）</summary>
        Public ReadOnly Property Detail As String
            Get
                Return DetailValue
            End Get
        End Property

        ''' <summary>結果の表の 1 行（件番号 A・件番号 B・点数・項目ごとの点）</summary>
        Public Function ToList() As IReadOnlyList(Of String)
            Return New String() {
                AValue.ToString(CultureInfo.InvariantCulture),
                BValue.ToString(CultureInfo.InvariantCulture),
                ScoreValue.ToString(CultureInfo.InvariantCulture),
                DetailValue}
        End Function

        ''' <inheritdoc />
        Public Overloads Function Equals(other As PairRow) As Boolean Implements IEquatable(Of PairRow).Equals
            Return other IsNot Nothing AndAlso AValue = other.AValue AndAlso BValue = other.BValue _
                AndAlso ScoreValue = other.ScoreValue AndAlso DetailValue = other.DetailValue
        End Function

        ''' <inheritdoc />
        Public Overloads Overrides Function Equals(obj As Object) As Boolean
            Return Equals(TryCast(obj, PairRow))
        End Function

        ''' <inheritdoc />
        Public Overrides Function GetHashCode() As Integer
            Dim h As Long = AValue
            h = (h * 31L + BValue) And &H7FFFFFFFL
            h = (h * 31L + ScoreValue) And &H7FFFFFFFL
            h = (h * 31L + (If(DetailValue, "").GetHashCode() And &H7FFFFFFF)) And &H7FFFFFFFL
            Return CInt(h)
        End Function

        ''' <inheritdoc />
        Public Overrides Function ToString() As String
            Return "PairRow(" & AValue & ", " & BValue & ", " & ScoreValue & ", " & DetailValue & ")"
        End Function

    End Class

End Namespace
