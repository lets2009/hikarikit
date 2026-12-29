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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookTotalColumnHash As String = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0"
        Friend Const LookTotalColumnHashOrdered As String = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0"
        Friend Const LookTotalRowHash As String = "cells,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1"
        Friend Const LookTotalTableHash As String = "table,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1"
        Friend Const LookTotalTableHashOrdered As String = "table,options|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-MIG-0001=1 HK-MIG-0007=0 HK-MIG-0025=0"
        Friend Const LookTotalColumnSum As String = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0.2"
        Friend Const LookTotalGroupTotals As String = "table,key=,value,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-MIG-0003=1.2 HK-MIG-0004=1.2 HK-MIG-0007=0 HK-MIG-0025=0"
        Friend Const LookTotalControlTotals As String = "table,spec,options|HK-BIZ-0005=2 HK-BIZ-0017=1.2 HK-BIZ-0018=1.2 HK-MIG-0025=0.2 HK-RECON-0002=1"
        Friend Const LookTotalCompareTotals As String = "before,after|HK-RECON-0004=0.1"
        Friend Const LookTotalUnmatchedRows As String = "before,after,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2"
        Friend Const LookTotalBlockHashes As String = "table,size=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0001=2 HK-RECON-0005=1 HK-RECON-0006=1"

    End Module

End Namespace
