Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Stats

    ''' <summary>統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module StatsErrorCodes

        ''' <summary>分位の位置が正しくありません</summary>
        Public Const BadQuantilePosition As String = "HK-STATS-0001"

        ''' <summary>2 つの一覧の件数が違います</summary>
        Public Const CountMismatch As String = "HK-STATS-0002"

        ''' <summary>重みが負です</summary>
        Public Const NegativeWeight As String = "HK-STATS-0003"

    End Module

End Namespace
