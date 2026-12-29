Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Nayose

    ''' <summary>名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module NayoseErrorCodes

        ''' <summary>flags が 0〜255 の外です</summary>
        Public Const BadFlags As String = "HK-NAYOSE-0001"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookNayoseNormalizeText As String = "input,flags=|HK-NAYOSE-0001=1"
        Friend Const LookNayoseNormalizeCompany As String = "input,flags=,corp_mode=|HK-COM-0001=2 HK-NAYOSE-0001=1"
        Friend Const LookNayoseNormalizePerson As String = "input,flags=|HK-NAYOSE-0001=1"
        Friend Const LookNayoseNormalizeKana As String = "input,flags=|HK-NAYOSE-0001=1"
        Friend Const LookNayoseNormalizeAddress As String = "input,flags=|HK-NAYOSE-0001=1"

    End Module

End Namespace
