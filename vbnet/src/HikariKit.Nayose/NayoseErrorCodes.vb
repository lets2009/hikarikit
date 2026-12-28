Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Nayose

    ''' <summary>名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module NayoseErrorCodes

        ''' <summary>flags が 0〜255 の外です</summary>
        Public Const BadFlags As String = "HK-NAYOSE-0001"

    End Module

End Namespace
