Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Delta

    ''' <summary>差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module DeltaErrorCodes

        ''' <summary>比べる列がキーの列と重なっています</summary>
        Public Const ColsOverlapKey As String = "HK-DELTA-0001"

        ''' <summary>同じキーの行があります</summary>
        Public Const DuplicateKey As String = "HK-DELTA-0002"

    End Module

End Namespace
