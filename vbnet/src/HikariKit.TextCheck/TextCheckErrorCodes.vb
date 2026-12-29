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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookKindIsZenkakuKana As String = "input,flags=|HK-TCHK-0001=1"
        Friend Const LookKindIsHankakuKana As String = "input,flags=|HK-TCHK-0001=1"
        Friend Const LookKindIsHiragana As String = "input,flags=|HK-TCHK-0001=1"
        Friend Const LookKindIsAlnum As String = "input,width=|HK-COM-0001=1"
        Friend Const LookKindIsDigits As String = "input,width=|HK-COM-0001=1"
        Friend Const LookKindJisLevel As String = "char|HK-TCHK-0002=0"
        Friend Const LookKindIsJisX0208 As String = "input,max_level=,single_byte=|HK-TCHK-0003=1"
        Friend Const LookKindFindControl As String = "input,flags=|HK-TCHK-0001=1"
        Friend Const LookKindIsPostalCode As String = "input,style=|HK-COM-0001=1"
        Friend Const LookKindFormatPostalCode As String = "input,hyphen=|HK-TCHK-0004=0"
        Friend Const LookKindIsKanaName As String = "input,kind=,sep=|HK-COM-0001=1.2"
        Friend Const LookCleanTrim As String = "input,scope=,mode=|HK-COM-0001=1.2"
        Friend Const LookCleanSqueezeSpaces As String = "input,scope=,keep=|HK-COM-0001=1.2"
        Friend Const LookCleanNormalizeNewline As String = "input,style=|HK-COM-0001=1"
        Friend Const LookCleanRemoveControl As String = "input,flags=|HK-TCHK-0001=1"

    End Module

End Namespace
