Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization

Namespace MileageTechno.HikariKit.Tsugo

    ''' <summary>
    ''' 突合の結果の 1 行（VB.NET は大文字小文字を区別しないので、定数の LEFT・RIGHT と重ならないよう件番号の名前は LeftIndex・RightIndex）。状態（<see cref="MATCH"/> など）、左・右の件番号（1 始まり。無い側は 0）、
    ''' 違った比べる項目の番号（<c>,</c> でつないだもの。無ければ空）。
    ''' </summary>
    Public NotInheritable Class MatchRow
        Implements IEquatable(Of MatchRow)

        ''' <summary>キーが合い、比べる項目もすべて一致</summary>
        Public Const MATCH As String = "MATCH"

        ''' <summary>キーは合うが比べる項目のどれかが違う</summary>
        Public Const DIFF As String = "DIFF"

        ''' <summary>左にだけある</summary>
        Public Const LEFT As String = "LEFT"

        ''' <summary>右にだけある</summary>
        Public Const RIGHT As String = "RIGHT"

        ''' <summary>比べる項目が読めない、またはキーが空</summary>
        Public Const BAD As String = "BAD"

        ''' <summary>結果の行を作る</summary>
        Public Sub New(status As String, left As Integer, right As Integer, columns As String)
            Me.StatusValue = status
            Me.LeftValue = left
            Me.RightValue = right
            Me.ColumnsValue = columns
        End Sub

        Private ReadOnly StatusValue As String
        Private ReadOnly LeftValue As Integer
        Private ReadOnly RightValue As Integer
        Private ReadOnly ColumnsValue As String

        ''' <summary>状態（MATCH・DIFF・LEFT・RIGHT・BAD）</summary>
        Public ReadOnly Property Status As String
            Get
                Return StatusValue
            End Get
        End Property

        ''' <summary>左の件番号（1 始まり。無ければ 0）</summary>
        Public ReadOnly Property LeftIndex As Integer
            Get
                Return LeftValue
            End Get
        End Property

        ''' <summary>右の件番号（1 始まり。無ければ 0）</summary>
        Public ReadOnly Property RightIndex As Integer
            Get
                Return RightValue
            End Get
        End Property

        ''' <summary>違った項目の番号（, でつないだもの。無ければ空）</summary>
        Public ReadOnly Property Columns As String
            Get
                Return ColumnsValue
            End Get
        End Property

        ''' <summary>結果の表の 1 行（状態・左の件番号・右の件番号・違った列）</summary>
        Public Function ToList() As IReadOnlyList(Of String)
            Return New String() {
                StatusValue,
                LeftValue.ToString(CultureInfo.InvariantCulture),
                RightValue.ToString(CultureInfo.InvariantCulture),
                ColumnsValue}
        End Function

        ''' <inheritdoc />
        Public Overloads Function Equals(other As MatchRow) As Boolean Implements IEquatable(Of MatchRow).Equals
            Return other IsNot Nothing AndAlso StatusValue = other.StatusValue AndAlso LeftValue = other.LeftValue _
                AndAlso RightValue = other.RightValue AndAlso ColumnsValue = other.ColumnsValue
        End Function

        ''' <inheritdoc />
        Public Overloads Overrides Function Equals(obj As Object) As Boolean
            Return Equals(TryCast(obj, MatchRow))
        End Function

        ''' <inheritdoc />
        Public Overrides Function GetHashCode() As Integer
            Dim h As Long = If(StatusValue, "").GetHashCode() And &H7FFFFFFFL
            h = (h * 31L + LeftValue) And &H7FFFFFFFL
            h = (h * 31L + RightValue) And &H7FFFFFFFL
            h = (h * 31L + (If(ColumnsValue, "").GetHashCode() And &H7FFFFFFF)) And &H7FFFFFFFL
            Return CInt(h)
        End Function

        ''' <inheritdoc />
        Public Overrides Function ToString() As String
            Return "MatchRow(" & StatusValue & ", " & LeftValue & ", " & RightValue & ", " & ColumnsValue & ")"
        End Function

    End Class

End Namespace
