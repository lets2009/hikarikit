Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Numtext

    ''' <summary>数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module NumtextErrorCodes

        ''' <summary>文字列が長すぎます</summary>
        Public Const TextTooLong As String = "HK-NTEXT-0001"

        ''' <summary>「¥」と「円」が両方あります</summary>
        Public Const CurrencyMarkConflict As String = "HK-NTEXT-0002"

        ''' <summary>符号が 2 つ以上あります</summary>
        Public Const TooManySigns As String = "HK-NTEXT-0003"

        ''' <summary>数字として読めません</summary>
        Public Const NotANumber As String = "HK-NTEXT-0004"

        ''' <summary>単位の順序が不正です</summary>
        Public Const BadUnitOrder As String = "HK-NTEXT-0005"

        ''' <summary>桁数が多すぎます</summary>
        Public Const TooManyDigits As String = "HK-NTEXT-0006"

        ''' <summary>値が扱える範囲の外です</summary>
        Public Const ValueOutOfRange As String = "HK-NTEXT-0007"

        ''' <summary>小数点以下の桁数が 0〜18 の外です</summary>
        Public Const ScaleOutOfRange As String = "HK-NTEXT-0008"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookParseAmount As String = "text,rounding=|HK-COM-0001=1 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0"
        Friend Const LookParseFixed As String = "text,scale=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0"
        Friend Const LookKanjiParse As String = "text|HK-NTEXT-0001=0 HK-NTEXT-0004=0"
        Friend Const LookKanjiToPositional As String = "number|HK-COM-0005=0 HK-NTEXT-0007=0"
        Friend Const LookFormatFixed As String = "value,scale=,comma=|HK-COM-0005=0 HK-NTEXT-0008=1"
        Friend Const LookFormatNegative As String = "amount,style=|HK-COM-0001=1 HK-COM-0005=0"
        Friend Const LookFormatManOku As String = "amount,style=|HK-COM-0001=1 HK-COM-0005=0 HK-NTEXT-0007=0"
        Friend Const LookFormatToUnit As String = "amount,unit=,scale=,rounding=|HK-BIZ-0016=2 HK-COM-0001=1.3 HK-COM-0005=0 HK-NTEXT-0007=0"
        Friend Const LookFormatFromUnit As String = "value,scale=,unit=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2.3 HK-COM-0005=0 HK-NTEXT-0007=0"
        Friend Const LookFixedRescale As String = "value,from_scale=,to_scale=,rounding=|HK-COM-0001=3 HK-COM-0005=0 HK-NTEXT-0007=0 HK-NTEXT-0008=1.2"

    End Module

End Namespace
