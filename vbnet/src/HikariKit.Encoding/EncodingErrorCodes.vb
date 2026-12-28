Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.CharEncoding

    ''' <summary>文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module EncodingErrorCodes

        ''' <summary>置き換え表の書き方が不正です</summary>
        Public Const BadReplaceTable As String = "HK-ENC-0001"

        ''' <summary>表の項目が多すぎます</summary>
        Public Const TableTooLarge As String = "HK-ENC-0002"

        ''' <summary>UTF-8 として読めないバイトがあります</summary>
        Public Const BadUtf8 As String = "HK-ENC-0003"

        ''' <summary>UTF-16 として読めないバイトがあります</summary>
        Public Const BadUtf16 As String = "HK-ENC-0004"

        ''' <summary>先頭に BOM がありません</summary>
        Public Const NoBom As String = "HK-ENC-0005"

        ''' <summary>変換できない文字があります</summary>
        Public Const CharNotConvertible As String = "HK-ENC-0006"

        ''' <summary>読めないバイトがあります</summary>
        Public Const BadBytes As String = "HK-ENC-0007"

        ''' <summary>変換表の書き方が不正です</summary>
        Public Const BadConversionTable As String = "HK-ENC-0008"

    End Module

End Namespace
