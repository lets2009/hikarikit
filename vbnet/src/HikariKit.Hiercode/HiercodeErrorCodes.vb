Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Hiercode

    ''' <summary>階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module HiercodeErrorCodes

        ''' <summary>段の桁数の指定が不正です</summary>
        Public Const BadWidths As String = "HK-HCODE-0001"

        ''' <summary>区切り文字の指定が不正です</summary>
        Public Const BadSep As String = "HK-HCODE-0002"

        ''' <summary>使う文字の指定が不正です</summary>
        Public Const BadChars As String = "HK-HCODE-0003"

        ''' <summary>コードが空です</summary>
        Public Const CodeEmpty As String = "HK-HCODE-0004"

        ''' <summary>コードの長さが不正です</summary>
        Public Const BadCodeLength As String = "HK-HCODE-0005"

        ''' <summary>段の数が不正です</summary>
        Public Const BadLevelCount As String = "HK-HCODE-0006"

        ''' <summary>段の書き方が不正です</summary>
        Public Const BadSegment As String = "HK-HCODE-0007"

        ''' <summary>段が 0 です</summary>
        Public Const ZeroSegment As String = "HK-HCODE-0008"

        ''' <summary>段の数が多すぎます</summary>
        Public Const TooManyLevels As String = "HK-HCODE-0009"

        ''' <summary>段の桁数に入りません</summary>
        Public Const SegmentOverflow As String = "HK-HCODE-0010"

    End Module

End Namespace
