Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Ratio

    ''' <summary>比率・伸び率のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module RatioErrorCodes

        ''' <summary>負の値は使えません</summary>
        Public Const NegativeValue As String = "HK-RATIO-0001"

        ''' <summary>2 つの一覧の件数が違います</summary>
        Public Const CountMismatch As String = "HK-RATIO-0002"

        ''' <summary>表の行の列が足りません</summary>
        Public Const RowTooShort As String = "HK-RATIO-0003"

        ''' <summary>期の書き方が正しくありません</summary>
        Public Const BadPeriodText As String = "HK-RATIO-0004"

        ''' <summary>期の月が 1〜12 の外です</summary>
        Public Const BadPeriodMonth As String = "HK-RATIO-0005"

        ''' <summary>期の書き方がそろっていません</summary>
        Public Const PeriodStyleMixed As String = "HK-RATIO-0006"

        ''' <summary>同じ期が 2 回あります</summary>
        Public Const DuplicatePeriod As String = "HK-RATIO-0007"

        ''' <summary>遡る期数が 1〜1200 の外です</summary>
        Public Const BadLag As String = "HK-RATIO-0008"

        ''' <summary>移動平均の窓が 1〜100000 の外です</summary>
        Public Const BadWindow As String = "HK-RATIO-0009"

        ''' <summary>基準の位置が正しくありません</summary>
        Public Const BadBasePosition As String = "HK-RATIO-0010"

        ''' <summary>0000 年は扱えません</summary>
        Public Const YearZero As String = "HK-RATIO-0011"

    End Module

End Namespace
