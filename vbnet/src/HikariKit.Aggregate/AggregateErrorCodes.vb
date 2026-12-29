Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Aggregate

    ''' <summary>期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module AggregateErrorCodes

        ''' <summary>表の行の列が足りません</summary>
        Public Const RowTooShort As String = "HK-AGG-0001"

        ''' <summary>月度の名前の付け方と締め日が合いません</summary>
        Public Const BadNamingClosing As String = "HK-AGG-0002"

        ''' <summary>年齢階級の幅が 1〜100 の外です</summary>
        Public Const BadBandWidth As String = "HK-AGG-0003"

        ''' <summary>「何歳以上」とまとめる年齢が正しくありません</summary>
        Public Const BadOpenFrom As String = "HK-AGG-0004"

        ''' <summary>年齢が負です</summary>
        Public Const AgeNegative As String = "HK-AGG-0005"

        ''' <summary>基準日より後の生年月日があります</summary>
        Public Const BirthAfterBaseDate As String = "HK-AGG-0006"

        ''' <summary>階級の幅が 0 以下です</summary>
        Public Const BadClassWidth As String = "HK-AGG-0007"

        ''' <summary>集計方法が sum か count ではありません</summary>
        Public Const BadAgg As String = "HK-AGG-0008"

        ''' <summary>並び順が first か asc ではありません</summary>
        Public Const BadOrder As String = "HK-AGG-0009"

        ''' <summary>期間が長すぎます</summary>
        Public Const PeriodTooLong As String = "HK-AGG-0010"

        ''' <summary>年齢が 200 を超えています</summary>
        Public Const AgeTooLarge As String = "HK-AGG-0011"

        ''' <summary>階級の数が多すぎます</summary>
        Public Const TooManyClasses As String = "HK-AGG-0012"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookPeriodPeriodOf As String = "date,unit=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0"
        Friend Const LookPeriodListPeriods As String = "from,to,unit=,spec|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-BIZ-0019=3 HK-CALC-0001=0.1 HK-COM-0001=2 HK-COM-0002=0.1"
        Friend Const LookPeriodByPeriod As String = "table,unit=,spec|HK-AGG-0001=0 HK-BIZ-0005=2 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0"
        Friend Const LookAgeAgeBand As String = "age,width=,open_from=|HK-AGG-0003=1 HK-AGG-0004=2 HK-AGG-0005=0 HK-AGG-0011=0"
        Friend Const LookAgeByAgeBand As String = "births,asof,width=,open_from=|HK-AGG-0003=2 HK-AGG-0004=3 HK-CALC-0001=0.1 HK-COM-0002=0.1"
        Friend Const LookHistogramBins As String = "values,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1"
        Friend Const LookHistogramClassOf As String = "value,width,start,right=|HK-AGG-0007=1 HK-BIZ-0008=0.1.2 HK-BIZ-0011=0.1.2 HK-COM-0001=3"
        Friend Const LookCrossCrosstab As String = "table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1"
        Friend Const LookGroupGroupBy As String = "table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1"

    End Module

End Namespace
