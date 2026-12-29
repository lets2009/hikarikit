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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookBasicCount As String = "values|HK-BIZ-0008=0 HK-BIZ-0011=0"
        Friend Const LookBasicSum As String = "values|HK-BIZ-0008=0 HK-BIZ-0011=0"
        Friend Const LookBasicMin As String = "values|HK-BIZ-0008=0 HK-BIZ-0011=0"
        Friend Const LookBasicMax As String = "values|HK-BIZ-0008=0 HK-BIZ-0011=0"
        Friend Const LookBasicRange As String = "values|HK-BIZ-0008=0 HK-BIZ-0011=0"
        Friend Const LookBasicMean As String = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2"
        Friend Const LookBasicMedian As String = "values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2"
        Friend Const LookBasicMode As String = "values,tie=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1"
        Friend Const LookBasicModes As String = "values|HK-BIZ-0008=0 HK-BIZ-0011=0"
        Friend Const LookBasicQuantile As String = "values,p,method=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0001=1"
        Friend Const LookBasicIqr As String = "values,method=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3"
        Friend Const LookBasicVariance As String = "values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3"
        Friend Const LookBasicStddev As String = "values,kind=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=1.3"
        Friend Const LookBasicCovariance As String = "xs,ys,kind=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-STATS-0002=0.1"
        Friend Const LookBasicWeightedMean As String = "values,weights,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3 HK-STATS-0002=0.1 HK-STATS-0003=1"
        Friend Const LookBasicSqrt As String = "value,digits=,mode=|HK-BIZ-0004=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2"
        Friend Const LookBasicRound As String = "value,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2"

    End Module

End Namespace
