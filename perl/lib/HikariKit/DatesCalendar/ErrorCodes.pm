package HikariKit::DatesCalendar::ErrorCodes;
# 会社のカレンダーのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 定義の項目の名前が不正です
use constant UNKNOWN_OR_DUPLICATE_NAME => 'HK-CAL-0001';

# 定義の項目に「=」がありません
use constant MISSING_EQUALS => 'HK-CAL-0002';

# base か holiday の値が不正です
use constant BAD_BASE_OR_HOLIDAY => 'HK-CAL-0003';

# 毎週・第何曜日の指定が不正です
use constant BAD_WEEKLY_OR_NTH => 'HK-CAL-0004';

# 毎年の休みの日付が不正です
use constant BAD_YEARLY_ITEM => 'HK-CAL-0005';

# dates・work の日付の指定が不正です
use constant BAD_DATE_ITEM => 'HK-CAL-0006';

# 営業時間の指定が不正です
use constant BAD_HOURS => 'HK-CAL-0007';

# 日時が YYYY-MM-DD HH:MM の形ではありません
use constant BAD_DATETIME => 'HK-CAL-0008';

# 分に負の数は渡せません
use constant NEGATIVE_MINUTES => 'HK-CAL-0009';

# 3,700 日探しても営業日がありません
use constant NO_BUSINESS_DAY_IN_LIMIT => 'HK-CAL-0010';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_CALENDAR_NORMALIZE => 'calendar|HK-CAL-0001=0 HK-CAL-0004=0';
use constant LOOK_CALENDAR_NORMALIZE_T => 's';
use constant LOOK_CALENDAR_IS_BUSINESS_DAY => 'date,calendar|HK-CAL-0001=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0';
use constant LOOK_CALENDAR_IS_BUSINESS_DAY_T => 'ds';
use constant LOOK_CALENDAR_CLOSED_REASON => 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0006=1 HK-COM-0002=0 HK-DATE-0001=0';
use constant LOOK_CALENDAR_CLOSED_REASON_T => 'ds';
use constant LOOK_CALENDAR_NEXT_BUSINESS_DAY => 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0';
use constant LOOK_CALENDAR_NEXT_BUSINESS_DAY_T => 'ds';
use constant LOOK_CALENDAR_PREV_BUSINESS_DAY => 'date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0';
use constant LOOK_CALENDAR_PREV_BUSINESS_DAY_T => 'ds';
use constant LOOK_CALENDAR_ADD_BUSINESS_DAYS => 'date,n=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0';
use constant LOOK_CALENDAR_ADD_BUSINESS_DAYS_T => 'dis';
use constant LOOK_CALENDAR_ADJUST => 'date,mode=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0';
use constant LOOK_CALENDAR_ADJUST_T => 'dis';
use constant LOOK_CALENDAR_COUNT_BUSINESS_DAYS => 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0.1 HK-DATE-0001=0.1';
use constant LOOK_CALENDAR_COUNT_BUSINESS_DAYS_T => 'dds';
use constant LOOK_CALENDAR_LIST_BUSINESS_DAYS => 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0';
use constant LOOK_CALENDAR_LIST_BUSINESS_DAYS_T => 'dds';
use constant LOOK_CALENDAR_LIST_CLOSED_DAYS => 'from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0';
use constant LOOK_CALENDAR_LIST_CLOSED_DAYS_T => 'dds';
use constant LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH => 'year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0';
use constant LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH_T => 'iis';
use constant LOOK_CALENDAR_NTH_BUSINESS_DAY => 'year=,month=,n=,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0003=1 HK-DATE-0010=2 HK-DATE-0011=0 HK-DATE-0012=2';
use constant LOOK_CALENDAR_NTH_BUSINESS_DAY_T => 'iiis';
use constant LOOK_CALENDAR_LAST_BUSINESS_DAY => 'year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0';
use constant LOOK_CALENDAR_LAST_BUSINESS_DAY_T => 'iis';
use constant LOOK_CALENDAR_ADD_BUSINESS_MINUTES => 'datetime,minutes=,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0 HK-CAL-0009=1 HK-CALC-0001=0 HK-DATE-0001=1';
use constant LOOK_CALENDAR_ADD_BUSINESS_MINUTES_T => 'siss';
use constant LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN => 'from,to,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0.1 HK-CALC-0001=0.1';
use constant LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN_T => 'ssss';
use constant LOOK_HOLIDAYS_LIST_YEAR => 'year=|HK-DATE-0001=0';
use constant LOOK_HOLIDAYS_LIST_YEAR_T => 'i';
use constant LOOK_HOLIDAYS_LIST_RANGE => 'from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1';
use constant LOOK_HOLIDAYS_LIST_RANGE_T => 'dd';
use constant LOOK_HOLIDAYS_NEXT_HOLIDAY => 'date|HK-COM-0002=0 HK-DATE-0001=0';
use constant LOOK_HOLIDAYS_NEXT_HOLIDAY_T => 'd';

1;
