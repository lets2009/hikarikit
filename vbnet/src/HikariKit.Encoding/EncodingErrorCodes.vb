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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookConvertApplyReplaceTable As String = "input,map|HK-ENC-0001=1"
        Friend Const LookUtf8Decode As String = "data|HK-ENC-0003=0"
        Friend Const LookUtf16Encode As String = "input,endian=,bom=|HK-COM-0001=1"
        Friend Const LookUtf16Decode As String = "data,endian=|HK-COM-0001=1 HK-ENC-0004=0 HK-ENC-0005=0"
        Friend Const LookCp932Encode As String = "input,on_error=,map|HK-COM-0001=1 HK-ENC-0001=2 HK-ENC-0006=0"
        Friend Const LookCp932FindUnconvertible As String = "input,map|HK-ENC-0001=1"
        Friend Const LookCp932Decode As String = "data,on_error=|HK-COM-0001=1 HK-ENC-0007=0"
        Friend Const LookEbcdicEncode As String = "input,ccsid=,on_error=|HK-COM-0001=1.2 HK-ENC-0006=0"
        Friend Const LookEbcdicDecode As String = "data,ccsid=,on_error=|HK-COM-0001=1.2"
        Friend Const LookEbcdicFindUnconvertible As String = "input,ccsid=|HK-COM-0001=1"
        Friend Const LookEbcdicIsValid As String = "data,ccsid=|HK-COM-0001=1"
        Friend Const LookCustomCheckTable As String = "table|HK-ENC-0008=0"
        Friend Const LookCustomEncode As String = "input,table,on_error=|HK-COM-0001=2 HK-ENC-0008=1"
        Friend Const LookCustomDecode As String = "data,table,on_error=|HK-COM-0001=2 HK-ENC-0007=0.1 HK-ENC-0008=1"

    End Module

End Namespace
