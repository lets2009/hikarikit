package HikariKit::DatesCalc::ErrorCodes;
# 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 日付が YYYY-MM-DD の形ではありません
use constant DATE_FORMAT => 'HK-CALC-0001';

# 年月が YYYY-MM の形ではありません
use constant YEAR_MONTH_FORMAT => 'HK-CALC-0002';

# 月が 1〜12 の外です
use constant BAD_MONTH => 'HK-CALC-0003';

# 年度の始まりの月が 1〜12 の外です
use constant BAD_FISCAL_START_MONTH => 'HK-CALC-0004';

# 何番目か、曜日の指定が不正です
use constant BAD_NTH_OR_WEEKDAY => 'HK-CALC-0005';

# その月に該当の曜日がありません
use constant NO_SUCH_WEEKDAY_IN_MONTH => 'HK-CALC-0006';

# 終了日が開始日より前です
use constant END_BEFORE_START => 'HK-CALC-0007';

# 期間の始めが終わりより後です
use constant PERIOD_REVERSED => 'HK-CALC-0008';

# 一覧が 3,700 個を超えます
use constant LIST_TOO_LONG => 'HK-CALC-0009';

# 曜日の組み合わせが 1〜127 の外です
use constant BAD_WEEKDAY_MASK => 'HK-CALC-0010';

# 元号の名前か年が不正です
use constant BAD_ERA_NAME_OR_YEAR => 'HK-CALC-0011';

# その元号にない年です
use constant NO_SUCH_ERA_YEAR => 'HK-CALC-0012';

# 決まった桁数の半角数字ではありません
use constant CODE_DIGITS => 'HK-CALC-0013';

# 元号の番号か年が不正です
use constant BAD_ERA_NUMBER_OR_YEAR => 'HK-CALC-0014';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_CALC_WEEKDAY => 'date,style=|HK-COM-0001=1 HK-COM-0002=0';
use constant LOOK_CALC_WEEKDAY_T => 'di';
use constant LOOK_CALC_WEEKDAY_NAME => 'date,style=|HK-COM-0001=1 HK-COM-0002=0';
use constant LOOK_CALC_WEEKDAY_NAME_T => 'di';
use constant LOOK_CALC_IS_WEEKEND => 'date|HK-COM-0002=0';
use constant LOOK_CALC_IS_WEEKEND_T => 'd';
use constant LOOK_CALC_NEXT_WEEKDAY => 'date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0';
use constant LOOK_CALC_NEXT_WEEKDAY_T => 'dib';
use constant LOOK_CALC_PREV_WEEKDAY => 'date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0';
use constant LOOK_CALC_PREV_WEEKDAY_T => 'dib';
use constant LOOK_CALC_NTH_WEEKDAY => 'year=,month=,n=,weekday=|HK-CALC-0003=1 HK-CALC-0005=2.3 HK-DATE-0011=0';
use constant LOOK_CALC_NTH_WEEKDAY_T => 'iiii';
use constant LOOK_CALC_ADD_DAYS => 'date,n=|HK-COM-0002=0 HK-DATE-0002=0.1';
use constant LOOK_CALC_ADD_DAYS_T => 'di';
use constant LOOK_CALC_ADD_WEEKS => 'date,n=|HK-COM-0002=0 HK-DATE-0002=0.1';
use constant LOOK_CALC_ADD_WEEKS_T => 'di';
use constant LOOK_CALC_ADD_MONTHS => 'date,n=,end_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0.1';
use constant LOOK_CALC_ADD_MONTHS_T => 'dii';
use constant LOOK_CALC_ADD_YEARS => 'date,n=,leap_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0011=0.1';
use constant LOOK_CALC_ADD_YEARS_T => 'dii';
use constant LOOK_CALC_ADD_YMD => 'date,years=,months=,days=,end_mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0002=0.1.2.3';
use constant LOOK_CALC_ADD_YMD_T => 'diiii';
use constant LOOK_CALC_DIFF_DAYS => 'from,to|HK-COM-0002=0.1';
use constant LOOK_CALC_DIFF_DAYS_T => 'dd';
use constant LOOK_CALC_DIFF_WEEKS => 'from,to|HK-COM-0002=0.1';
use constant LOOK_CALC_DIFF_WEEKS_T => 'dd';
use constant LOOK_CALC_DIFF_MONTHS => 'from,to|HK-COM-0002=0.1';
use constant LOOK_CALC_DIFF_MONTHS_T => 'dd';
use constant LOOK_CALC_DIFF_YEARS => 'from,to|HK-COM-0002=0.1';
use constant LOOK_CALC_DIFF_YEARS_T => 'dd';
use constant LOOK_CALC_DIFF_YMD => 'from,to|HK-CALC-0007=0.1 HK-COM-0002=0.1';
use constant LOOK_CALC_DIFF_YMD_T => 'dd';
use constant LOOK_CALC_FIRST_OF_MONTH => 'date|HK-COM-0002=0';
use constant LOOK_CALC_FIRST_OF_MONTH_T => 'd';
use constant LOOK_CALC_END_OF_MONTH => 'date|HK-COM-0002=0';
use constant LOOK_CALC_END_OF_MONTH_T => 'd';
use constant LOOK_CALC_DAYS_IN_MONTH => 'year=,month=|HK-CALC-0003=1 HK-DATE-0011=0';
use constant LOOK_CALC_DAYS_IN_MONTH_T => 'ii';
use constant LOOK_CALC_IS_LEAP_YEAR => 'year=|HK-DATE-0011=0';
use constant LOOK_CALC_IS_LEAP_YEAR_T => 'i';
use constant LOOK_CALC_DAY_OF_YEAR => 'date|HK-COM-0002=0';
use constant LOOK_CALC_DAY_OF_YEAR_T => 'd';
use constant LOOK_CALC_ADD_YEAR_MONTH => 'ym,n=|HK-CALC-0002=0 HK-DATE-0002=1';
use constant LOOK_CALC_ADD_YEAR_MONTH_T => 'si';
use constant LOOK_CALC_DIFF_YEAR_MONTH => 'from_ym,to_ym|HK-CALC-0002=0.1';
use constant LOOK_CALC_DIFF_YEAR_MONTH_T => 'ss';
use constant LOOK_CALC_LIST_YEAR_MONTHS => 'from_ym,to_ym|HK-CALC-0002=0.1';
use constant LOOK_CALC_LIST_YEAR_MONTHS_T => 'ss';
use constant LOOK_CALC_WEEK_START => 'date,start=|HK-COM-0001=1 HK-COM-0002=0';
use constant LOOK_CALC_WEEK_START_T => 'di';
use constant LOOK_CALC_WEEK_END => 'date,start=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0';
use constant LOOK_CALC_WEEK_END_T => 'di';
use constant LOOK_CALC_ISO_WEEK => 'date|HK-COM-0002=0';
use constant LOOK_CALC_ISO_WEEK_T => 'd';
use constant LOOK_CALC_ISO_WEEK_YEAR => 'date|HK-COM-0002=0';
use constant LOOK_CALC_ISO_WEEK_YEAR_T => 'd';
use constant LOOK_CALC_WEEK_OF_MONTH => 'date,start=|HK-COM-0001=1 HK-COM-0002=0';
use constant LOOK_CALC_WEEK_OF_MONTH_T => 'di';
use constant LOOK_CALC_FISCAL_YEAR => 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0';
use constant LOOK_CALC_FISCAL_YEAR_T => 'di';
use constant LOOK_CALC_FISCAL_YEAR_START => 'fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0';
use constant LOOK_CALC_FISCAL_YEAR_START_T => 'ii';
use constant LOOK_CALC_FISCAL_YEAR_END => 'fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0';
use constant LOOK_CALC_FISCAL_YEAR_END_T => 'ii';
use constant LOOK_CALC_FISCAL_QUARTER => 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0';
use constant LOOK_CALC_FISCAL_QUARTER_T => 'di';
use constant LOOK_CALC_QUARTER_START => 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0';
use constant LOOK_CALC_QUARTER_START_T => 'di';
use constant LOOK_CALC_QUARTER_END => 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0 HK-DATE-0002=0';
use constant LOOK_CALC_QUARTER_END_T => 'di';
use constant LOOK_CALC_FISCAL_HALF => 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0';
use constant LOOK_CALC_FISCAL_HALF_T => 'di';
use constant LOOK_CALC_OVERLAPS => 'a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3';
use constant LOOK_CALC_OVERLAPS_T => 'dddd';
use constant LOOK_CALC_OVERLAP_DAYS => 'a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3';
use constant LOOK_CALC_OVERLAP_DAYS_T => 'dddd';
use constant LOOK_CALC_LIST_DAYS => 'from,to,weekdays=|HK-CALC-0009=0.1 HK-CALC-0010=2 HK-COM-0002=0.1';
use constant LOOK_CALC_LIST_DAYS_T => 'ddi';
use constant LOOK_WAREKI_ERA_OF => 'date|HK-COM-0002=0 HK-DATE-0003=0';
use constant LOOK_WAREKI_ERA_OF_T => 'd';
use constant LOOK_WAREKI_ERA_YEAR => 'date|HK-COM-0002=0 HK-DATE-0003=0';
use constant LOOK_WAREKI_ERA_YEAR_T => 'd';
use constant LOOK_WAREKI_TO_SEIREKI => 'era,year=|HK-CALC-0011=0.1 HK-CALC-0012=1 HK-DATE-0003=1';
use constant LOOK_WAREKI_TO_SEIREKI_T => 'si';
use constant LOOK_WAREKI_YEAR_FROM_CODE => 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1';
use constant LOOK_WAREKI_YEAR_FROM_CODE_T => 'si';
use constant LOOK_WAREKI_FROM_CODE => 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1';
use constant LOOK_WAREKI_FROM_CODE_T => 'si';
use constant LOOK_WAREKI_TO_CODE => 'date,rule=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0';
use constant LOOK_WAREKI_TO_CODE_T => 'di';
use constant LOOK_WAREKI_CODE_TO_YMD => 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1';
use constant LOOK_WAREKI_CODE_TO_YMD_T => 'si';
use constant LOOK_WAREKI_YMD_TO_CODE => 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1';
use constant LOOK_WAREKI_YMD_TO_CODE_T => 'si';
use constant LOOK_WAREKI_FORMAT_WITH_RULE => 'date,style=,rule=|HK-COM-0001=1.2 HK-COM-0002=0 HK-DATE-0003=0';
use constant LOOK_WAREKI_FORMAT_WITH_RULE_T => 'dii';
use constant LOOK_CALC_ETO_OF_YEAR => 'year=|HK-DATE-0011=0';
use constant LOOK_CALC_ETO_OF_YEAR_T => 'i';
use constant LOOK_CALC_ETO_OF_DAY => 'date|HK-COM-0002=0';
use constant LOOK_CALC_ETO_OF_DAY_T => 'd';
use constant LOOK_AGES_SCHOOL_GRADE => 'birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1';
use constant LOOK_AGES_SCHOOL_GRADE_T => 'dd';

1;
