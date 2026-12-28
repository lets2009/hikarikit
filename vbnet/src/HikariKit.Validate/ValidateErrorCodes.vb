Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Validate

    ''' <summary>入力の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module ValidateErrorCodes

        ''' <summary>マスクの指定が不正です</summary>
        Public Const BadMask As String = "HK-VALID-0001"

        ''' <summary>DECIMAL の桁数の指定が不正です</summary>
        Public Const BadDecimalSpec As String = "HK-VALID-0002"

        ''' <summary>文字の種類の指定が不正です</summary>
        Public Const BadCharsetClasses As String = "HK-VALID-0003"

        ''' <summary>検査の種類がありません</summary>
        Public Const UnknownRule As String = "HK-VALID-0004"

        ''' <summary>検査の引数が不正です</summary>
        Public Const BadRuleParam As String = "HK-VALID-0005"

        ''' <summary>規則の行が多すぎます</summary>
        Public Const TooManyRules As String = "HK-VALID-0006"

        ''' <summary>規則の行の形が不正です</summary>
        Public Const BadRuleRow As String = "HK-VALID-0007"

        ''' <summary>キーの列の指定が不正です</summary>
        Public Const BadKeyColumns As String = "HK-VALID-0008"

        ''' <summary>キーの列の数が合いません</summary>
        Public Const KeyColumnCountMismatch As String = "HK-VALID-0009"

        ''' <summary>誤りの一覧の番号が数字ではありません</summary>
        Public Const BadErrorList As String = "HK-VALID-0010"

        ''' <summary>合計の突き合わせの列の指定が不正です</summary>
        Public Const BadSumColumn As String = "HK-VALID-0011"

    End Module

End Namespace
