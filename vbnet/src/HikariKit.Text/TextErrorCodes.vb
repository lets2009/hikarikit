Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Text

    ''' <summary>文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module TextErrorCodes

        ''' <summary>全銀フォーマットで使えない文字です</summary>
        Public Const CharNotZengin As String = "HK-TEXT-0001"

        ''' <summary>同じ種類の略語が 2 回あります</summary>
        Public Const DuplicateAbbreviation As String = "HK-TEXT-0002"

    End Module

End Namespace
