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

    End Module

End Namespace
