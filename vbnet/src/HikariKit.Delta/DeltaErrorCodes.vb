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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookDiffDiff As String = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2"
        Friend Const LookDiffAdded As String = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2"
        Friend Const LookDiffDeleted As String = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2"
        Friend Const LookDiffChangedRows As String = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2"
        Friend Const LookDiffSummary As String = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2"
        Friend Const LookDiffChangedColumns As String = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2"
        Friend Const LookDiffIsSame As String = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2"

    End Module

End Namespace
