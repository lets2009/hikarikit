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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookCalcWeekday As String = "date,style=|HK-COM-0001=1 HK-COM-0002=0"
        Friend Const LookCalcWeekdayName As String = "date,style=|HK-COM-0001=1 HK-COM-0002=0"
        Friend Const LookCalcIsWeekend As String = "date|HK-COM-0002=0"
        Friend Const LookCalcNextWeekday As String = "date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0"
        Friend Const LookCalcPrevWeekday As String = "date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0"
        Friend Const LookCalcNthWeekday As String = "year=,month=,n=,weekday=|HK-CALC-0003=1 HK-CALC-0005=2.3 HK-DATE-0011=0"
        Friend Const LookCalcAddDays As String = "date,n=|HK-COM-0002=0 HK-DATE-0002=0.1"
        Friend Const LookCalcAddWeeks As String = "date,n=|HK-COM-0002=0 HK-DATE-0002=0.1"
        Friend Const LookCalcAddMonths As String = "date,n=,end_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0.1"
        Friend Const LookCalcAddYears As String = "date,n=,leap_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0011=0.1"
        Friend Const LookCalcAddYmd As String = "date,years=,months=,days=,end_mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0002=0.1.2.3"
        Friend Const LookCalcDiffDays As String = "from,to|HK-COM-0002=0.1"
        Friend Const LookCalcDiffWeeks As String = "from,to|HK-COM-0002=0.1"
        Friend Const LookCalcDiffMonths As String = "from,to|HK-COM-0002=0.1"
        Friend Const LookCalcDiffYears As String = "from,to|HK-COM-0002=0.1"
        Friend Const LookCalcDiffYmd As String = "from,to|HK-CALC-0007=0.1 HK-COM-0002=0.1"
        Friend Const LookCalcFirstOfMonth As String = "date|HK-COM-0002=0"
        Friend Const LookCalcEndOfMonth As String = "date|HK-COM-0002=0"
        Friend Const LookCalcDaysInMonth As String = "year=,month=|HK-CALC-0003=1 HK-DATE-0011=0"
        Friend Const LookCalcIsLeapYear As String = "year=|HK-DATE-0011=0"
        Friend Const LookCalcDayOfYear As String = "date|HK-COM-0002=0"
        Friend Const LookCalcAddYearMonth As String = "ym,n=|HK-CALC-0002=0 HK-DATE-0002=1"
        Friend Const LookCalcDiffYearMonth As String = "from_ym,to_ym|HK-CALC-0002=0.1"
        Friend Const LookCalcListYearMonths As String = "from_ym,to_ym|HK-CALC-0002=0.1"
        Friend Const LookCalcWeekStart As String = "date,start=|HK-COM-0001=1 HK-COM-0002=0"
        Friend Const LookCalcWeekEnd As String = "date,start=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0"
        Friend Const LookCalcIsoWeek As String = "date|HK-COM-0002=0"
        Friend Const LookCalcIsoWeekYear As String = "date|HK-COM-0002=0"
        Friend Const LookCalcWeekOfMonth As String = "date,start=|HK-COM-0001=1 HK-COM-0002=0"
        Friend Const LookCalcFiscalYear As String = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0"
        Friend Const LookCalcFiscalYearStart As String = "fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0"
        Friend Const LookCalcFiscalYearEnd As String = "fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0"
        Friend Const LookCalcFiscalQuarter As String = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0"
        Friend Const LookCalcQuarterStart As String = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0"
        Friend Const LookCalcQuarterEnd As String = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0 HK-DATE-0002=0"
        Friend Const LookCalcFiscalHalf As String = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0"
        Friend Const LookCalcOverlaps As String = "a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3"
        Friend Const LookCalcOverlapDays As String = "a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3"
        Friend Const LookCalcListDays As String = "from,to,weekdays=|HK-CALC-0009=0.1 HK-CALC-0010=2 HK-COM-0002=0.1"
        Friend Const LookWarekiEraOf As String = "date|HK-COM-0002=0 HK-DATE-0003=0"
        Friend Const LookWarekiEraYear As String = "date|HK-COM-0002=0 HK-DATE-0003=0"
        Friend Const LookWarekiToSeireki As String = "era,year=|HK-CALC-0011=0.1 HK-CALC-0012=1 HK-DATE-0003=1"
        Friend Const LookWarekiYearFromCode As String = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1"
        Friend Const LookWarekiFromCode As String = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1"
        Friend Const LookWarekiToCode As String = "date,rule=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0"
        Friend Const LookWarekiCodeToYmd As String = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1"
        Friend Const LookWarekiYmdToCode As String = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1"
        Friend Const LookWarekiFormatWithRule As String = "date,style=,rule=|HK-COM-0001=1.2 HK-COM-0002=0 HK-DATE-0003=0"
        Friend Const LookCalcEtoOfYear As String = "year=|HK-DATE-0011=0"
        Friend Const LookCalcEtoOfDay As String = "date|HK-COM-0002=0"
        Friend Const LookAgesSchoolGrade As String = "birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1"

    End Module

End Namespace
