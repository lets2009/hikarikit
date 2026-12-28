Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit

    ''' <summary>共通のエラー番号（各分野の DLL に取り込まれる内部用）。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Friend Module ComErrorCodes

        ''' <summary>区分の番号が表にありません</summary>
        Public Const BadEnum As String = "HK-COM-0001"

        ''' <summary>存在しない日付です</summary>
        Public Const NoSuchDate As String = "HK-COM-0002"

        ''' <summary>64 ビットの最小値は使えません</summary>
        Public Const Int64Min As String = "HK-COM-0005"

    End Module

End Namespace
