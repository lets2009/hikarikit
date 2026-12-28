Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.TextCheck

    ''' <summary>文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module TextCheckErrorCodes

        ''' <summary>flags の値が範囲の外です</summary>
        Public Const BadFlags As String = "HK-TCHK-0001"

        ''' <summary>1 文字ではありません</summary>
        Public Const NotOneChar As String = "HK-TCHK-0002"

        ''' <summary>水準が 1・2 以外です</summary>
        Public Const BadLevel As String = "HK-TCHK-0003"

        ''' <summary>郵便番号の形ではありません</summary>
        Public Const BadPostalFormat As String = "HK-TCHK-0004"

    End Module

End Namespace
