Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.ReconcileTotals

    ''' <summary>移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module ReconcileTotalsErrorCodes

        ''' <summary>空のセルがあります</summary>
        Public Const BlankNumber As String = "HK-RECON-0001"

        ''' <summary>コントロールトータルの指定が不正です</summary>
        Public Const BadControlSpec As String = "HK-RECON-0002"

        ''' <summary>行の列数が多すぎます</summary>
        Public Const RowTooWide As String = "HK-RECON-0003"

        ''' <summary>コントロールトータルの列が数字ではありません</summary>
        Public Const BadTotalColumn As String = "HK-RECON-0004"

        ''' <summary>区間の行数が 1 未満です</summary>
        Public Const BadBlockSize As String = "HK-RECON-0005"

        ''' <summary>区間の行数が多すぎます</summary>
        Public Const BlockSizeTooLarge As String = "HK-RECON-0006"

    End Module

End Namespace
