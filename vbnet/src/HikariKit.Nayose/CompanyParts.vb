Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Nayose

    ''' <summary><see cref="Nayose.CompanyParts(String)"/> の結果：法人格の種類（番号）・位置・本体</summary>
    Public NotInheritable Class CompanyParts

        ''' <summary>位置：法人格が無い</summary>
        Public Const PositionNone As Integer = 0

        ''' <summary>位置：名前の前（株式会社サンプル）</summary>
        Public Const PositionFront As Integer = 1

        ''' <summary>位置：名前の後ろ（サンプル株式会社）</summary>
        Public Const PositionBack As Integer = 2

        Private ReadOnly _type As Integer
        Private ReadOnly _position As Integer
        Private ReadOnly _body As String

        Friend Sub New(type As Integer, position As Integer, body As String)
            _type = type
            _position = position
            _body = body
        End Sub

        ''' <summary>法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし</summary>
        Public ReadOnly Property Type As Integer
            Get
                Return _type
            End Get
        End Property

        ''' <summary>0 なし、1 前、2 後</summary>
        Public ReadOnly Property Position As Integer
            Get
                Return _position
            End Get
        End Property

        ''' <summary>法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形）</summary>
        Public ReadOnly Property Body As String
            Get
                Return _body
            End Get
        End Property
    End Class

End Namespace
