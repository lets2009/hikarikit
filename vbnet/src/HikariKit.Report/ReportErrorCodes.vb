Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Report

    ''' <summary>帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module ReportErrorCodes

        ''' <summary>列番号の指定が不正です</summary>
        Public Const BadColumnList As String = "HK-REPORT-0001"

        ''' <summary>行の列数がそろっていません</summary>
        Public Const RaggedRows As String = "HK-REPORT-0002"

        ''' <summary>列がありません</summary>
        Public Const NoColumns As String = "HK-REPORT-0003"

        ''' <summary>列番号が列数を超えています</summary>
        Public Const ColumnOutOfTable As String = "HK-REPORT-0004"

        ''' <summary>キーが多すぎます</summary>
        Public Const TooManyKeys As String = "HK-REPORT-0005"

        ''' <summary>見出しの列の指定が不正です</summary>
        Public Const BadLabelColumn As String = "HK-REPORT-0006"

        ''' <summary>キーの列は合計できません</summary>
        Public Const SumKeyOverlap As String = "HK-REPORT-0007"

        ''' <summary>合計の列は 1 つです</summary>
        Public Const BadSumCount As String = "HK-REPORT-0008"

        ''' <summary>キーの数より大きい段の見出しです</summary>
        Public Const BadLevelLabel As String = "HK-REPORT-0009"

        ''' <summary>行の種類が不正です</summary>
        Public Const BadRowKind As String = "HK-REPORT-0010"

        ''' <summary>見出しの行数が多すぎます</summary>
        Public Const HeadTooLarge As String = "HK-REPORT-0011"

        ''' <summary>1 ページの行数が 1 未満です</summary>
        Public Const PerPageTooSmall As String = "HK-REPORT-0012"

        ''' <summary>1 ページの行数が多すぎます</summary>
        Public Const PerPageTooLarge As String = "HK-REPORT-0013"

        ''' <summary>件数が違います</summary>
        Public Const CountMismatch As String = "HK-REPORT-0014"

        ''' <summary>ページ番号の並びが不正です</summary>
        Public Const BadPageNumbers As String = "HK-REPORT-0015"

        ''' <summary>制御文字は幅を決められません</summary>
        Public Const ControlChar As String = "HK-REPORT-0016"

        ''' <summary>幅の指定が範囲の外です</summary>
        Public Const BadWidth As String = "HK-REPORT-0017"

        ''' <summary>幅に入りません</summary>
        Public Const TextTooWide As String = "HK-REPORT-0018"

    End Module

End Namespace
