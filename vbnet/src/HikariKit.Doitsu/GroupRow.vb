Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization

Namespace MileageTechno.HikariKit.Doitsu

    ''' <summary>束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。相手が無いときは相手の件番号・点数とも 0。</summary>
    Public NotInheritable Class GroupRow
        Implements IEquatable(Of GroupRow)

        ''' <summary>結果の行を作る</summary>
        Public Sub New(index As Integer, cluster As Integer, representative As Integer, representativeScore As Integer, partner As Integer, partnerScore As Integer)
            Me.IndexValue = index
            Me.ClusterValue = cluster
            Me.RepresentativeValue = representative
            Me.RepresentativeScoreValue = representativeScore
            Me.PartnerValue = partner
            Me.PartnerScoreValue = partnerScore
        End Sub

        Private ReadOnly IndexValue As Integer
        Private ReadOnly ClusterValue As Integer
        Private ReadOnly RepresentativeValue As Integer
        Private ReadOnly RepresentativeScoreValue As Integer
        Private ReadOnly PartnerValue As Integer
        Private ReadOnly PartnerScoreValue As Integer

        ''' <summary>件番号（1 始まり）</summary>
        Public ReadOnly Property Index As Integer
            Get
                Return IndexValue
            End Get
        End Property

        ''' <summary>まとまりの番号（まとまりの中で最も小さい件番号）</summary>
        Public ReadOnly Property Cluster As Integer
            Get
                Return ClusterValue
            End Get
        End Property

        ''' <summary>代表の件番号（まとまりの中で最も小さい件番号）</summary>
        Public ReadOnly Property Representative As Integer
            Get
                Return RepresentativeValue
            End Get
        End Property

        ''' <summary>代表との点数（代表自身は 100）</summary>
        Public ReadOnly Property RepresentativeScore As Integer
            Get
                Return RepresentativeScoreValue
            End Get
        End Property

        ''' <summary>同じとみなした相手のうち点数が最も高いもの（同点は件番号の小さい方）。無ければ 0</summary>
        Public ReadOnly Property Partner As Integer
            Get
                Return PartnerValue
            End Get
        End Property

        ''' <summary>相手との点数。相手が無ければ 0</summary>
        Public ReadOnly Property PartnerScore As Integer
            Get
                Return PartnerScoreValue
            End Get
        End Property

        ''' <summary>結果の表の 1 行（件番号・まとまりの番号・代表の件番号・代表との点数・相手の件番号・その点数）</summary>
        Public Function ToList() As IReadOnlyList(Of String)
            Return New String() {
                IndexValue.ToString(CultureInfo.InvariantCulture),
                ClusterValue.ToString(CultureInfo.InvariantCulture),
                RepresentativeValue.ToString(CultureInfo.InvariantCulture),
                RepresentativeScoreValue.ToString(CultureInfo.InvariantCulture),
                PartnerValue.ToString(CultureInfo.InvariantCulture),
                PartnerScoreValue.ToString(CultureInfo.InvariantCulture)}
        End Function

        ''' <inheritdoc />
        Public Overloads Function Equals(other As GroupRow) As Boolean Implements IEquatable(Of GroupRow).Equals
            Return other IsNot Nothing AndAlso IndexValue = other.IndexValue AndAlso ClusterValue = other.ClusterValue _
                AndAlso RepresentativeValue = other.RepresentativeValue AndAlso RepresentativeScoreValue = other.RepresentativeScoreValue _
                AndAlso PartnerValue = other.PartnerValue AndAlso PartnerScoreValue = other.PartnerScoreValue
        End Function

        ''' <inheritdoc />
        Public Overloads Overrides Function Equals(obj As Object) As Boolean
            Return Equals(TryCast(obj, GroupRow))
        End Function

        ''' <inheritdoc />
        Public Overrides Function GetHashCode() As Integer
            Dim h As Long = IndexValue
            h = (h * 31L + ClusterValue) And &H7FFFFFFFL
            h = (h * 31L + RepresentativeValue) And &H7FFFFFFFL
            h = (h * 31L + RepresentativeScoreValue) And &H7FFFFFFFL
            h = (h * 31L + PartnerValue) And &H7FFFFFFFL
            h = (h * 31L + PartnerScoreValue) And &H7FFFFFFFL
            Return CInt(h)
        End Function

        ''' <inheritdoc />
        Public Overrides Function ToString() As String
            Return "GroupRow(" & String.Join(", ", ToList()) & ")"
        End Function

    End Class

End Namespace
