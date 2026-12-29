Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Codemap

    ''' <summary>コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module CodemapErrorCodes

        ''' <summary>default が指定されていません</summary>
        Public Const MissingDefault As String = "HK-CMAP-0001"

        ''' <summary>変換表の行が 2 列ありません</summary>
        Public Const ShortMapRow As String = "HK-CMAP-0002"

        ''' <summary>変換表にないコードです</summary>
        Public Const CodeNotFound As String = "HK-CMAP-0003"

        ''' <summary>同じコードに別のコードが対応しています</summary>
        Public Const ConflictingMapping As String = "HK-CMAP-0004"

        ''' <summary>空のコードがあります</summary>
        Public Const BlankCodeInMap As String = "HK-CMAP-0005"

        ''' <summary>つなぐ相手がありません</summary>
        Public Const UnmatchedMiddle As String = "HK-CMAP-0006"

        ''' <summary>コードの一覧が多すぎます</summary>
        Public Const ListTooLong As String = "HK-CMAP-0007"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookMapNormalizeKey As String = "code,fold=|HK-COM-0001=1"
        Friend Const LookMapApply As String = "code,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=0.1.2"
        Friend Const LookMapApplyAll As String = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=2 HK-CMAP-0004=1"
        Friend Const LookMapApplyColumn As String = "table,col=,map,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-CMAP-0002=2 HK-CMAP-0003=3 HK-MIG-0003=1 HK-MIG-0004=1"
        Friend Const LookMapCheck As String = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0"
        Friend Const LookMapFindCycles As String = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0"
        Friend Const LookMapManyToOne As String = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0"
        Friend Const LookMapOneToMany As String = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0"
        Friend Const LookMapInvert As String = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0 HK-CMAP-0005=0"
        Friend Const LookMapUnmapped As String = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1"
        Friend Const LookMapUnused As String = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1"
        Friend Const LookMapCompose As String = "a,b,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=0.1 HK-CMAP-0006=0"

    End Module

End Namespace
