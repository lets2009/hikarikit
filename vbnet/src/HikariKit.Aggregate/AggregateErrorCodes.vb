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

    End Module

End Namespace
