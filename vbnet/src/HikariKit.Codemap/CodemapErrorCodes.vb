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

    End Module

End Namespace
