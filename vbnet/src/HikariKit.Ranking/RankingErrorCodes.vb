Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Ranking

    ''' <summary>順位・ABC 分析のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module RankingErrorCodes

        ''' <summary>表の行の列が足りません</summary>
        Public Const RowTooShort As String = "HK-RANK-0001"

        ''' <summary>上位の件数が負です</summary>
        Public Const TopNNegative As String = "HK-RANK-0002"

        ''' <summary>百分率の小数点以下が 2 桁を超えています</summary>
        Public Const PercentTooManyDecimals As String = "HK-RANK-0003"

        ''' <summary>ABC 分析の境目が正しくありません</summary>
        Public Const BadAbcBoundary As String = "HK-RANK-0004"

        ''' <summary>金額が負です</summary>
        Public Const NegativeAmount As String = "HK-RANK-0005"

        ''' <summary>金額の合計が 0 です</summary>
        Public Const TotalZero As String = "HK-RANK-0006"

        ''' <summary>ABC 分析の結果の形ではありません</summary>
        Public Const BadClassifyResult As String = "HK-RANK-0007"

        ''' <summary>累積構成比が正しくありません</summary>
        Public Const BadParetoPercent As String = "HK-RANK-0008"

        ''' <summary>上位の件数が多すぎます</summary>
        Public Const TopNTooLarge As String = "HK-RANK-0009"

    End Module

End Namespace
