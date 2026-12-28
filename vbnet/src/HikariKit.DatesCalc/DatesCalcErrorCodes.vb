Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.DatesCalc

    ''' <summary>日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module DatesCalcErrorCodes

        ''' <summary>日付が YYYY-MM-DD の形ではありません</summary>
        Public Const DateFormat As String = "HK-CALC-0001"

        ''' <summary>年月が YYYY-MM の形ではありません</summary>
        Public Const YearMonthFormat As String = "HK-CALC-0002"

        ''' <summary>月が 1〜12 の外です</summary>
        Public Const BadMonth As String = "HK-CALC-0003"

        ''' <summary>年度の始まりの月が 1〜12 の外です</summary>
        Public Const BadFiscalStartMonth As String = "HK-CALC-0004"

        ''' <summary>何番目か、曜日の指定が不正です</summary>
        Public Const BadNthOrWeekday As String = "HK-CALC-0005"

        ''' <summary>その月に該当の曜日がありません</summary>
        Public Const NoSuchWeekdayInMonth As String = "HK-CALC-0006"

        ''' <summary>終了日が開始日より前です</summary>
        Public Const EndBeforeStart As String = "HK-CALC-0007"

        ''' <summary>期間の始めが終わりより後です</summary>
        Public Const PeriodReversed As String = "HK-CALC-0008"

        ''' <summary>一覧が 3,700 個を超えます</summary>
        Public Const ListTooLong As String = "HK-CALC-0009"

        ''' <summary>曜日の組み合わせが 1〜127 の外です</summary>
        Public Const BadWeekdayMask As String = "HK-CALC-0010"

        ''' <summary>元号の名前か年が不正です</summary>
        Public Const BadEraNameOrYear As String = "HK-CALC-0011"

        ''' <summary>その元号にない年です</summary>
        Public Const NoSuchEraYear As String = "HK-CALC-0012"

        ''' <summary>決まった桁数の半角数字ではありません</summary>
        Public Const CodeDigits As String = "HK-CALC-0013"

        ''' <summary>元号の番号か年が不正です</summary>
        Public Const BadEraNumberOrYear As String = "HK-CALC-0014"

    End Module

End Namespace
