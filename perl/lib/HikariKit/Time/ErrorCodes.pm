package HikariKit::Time::ErrorCodes;
# 時刻のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 時刻が HH:MM の形ではありません
use constant CLOCK_FORMAT => 'HK-TIME-0001';

# 分・秒が 00〜59 の外です
use constant MINUTE_OVER_59 => 'HK-TIME-0002';

# 時が 00〜47 の外です
use constant CLOCK_HOUR_OUT_OF_RANGE => 'HK-TIME-0003';

# 時刻・時間の書き方が読み取れません
use constant UNREADABLE => 'HK-TIME-0004';

# 午前・午後の時が 0〜11 の外です
use constant BAD_AMPM_HOUR => 'HK-TIME-0005';

# 24 時以上は午前・午後で表せません
use constant AMPM_NOT_ALLOWED => 'HK-TIME-0006';

# 小数点以下の桁数が 0〜4 の外です
use constant BAD_DECIMAL_DIGITS => 'HK-TIME-0007';

# 丸める単位が 1〜1440 分の外です
use constant BAD_ROUND_UNIT => 'HK-TIME-0008';

# 分・結果が 00:00〜47:59 の外です
use constant CLOCK_RESULT_OUT_OF_RANGE => 'HK-TIME-0009';

# 足す分の絶対値が大きすぎます
use constant ADD_MINUTES_TOO_LARGE => 'HK-TIME-0010';

# 終了が開始より前です
use constant TIME_PERIOD_REVERSED => 'HK-TIME-0011';

# 時間が 99999 時間 59 分の外です
use constant DURATION_OUT_OF_RANGE => 'HK-TIME-0012';

# 小数の時間が分で割り切れません
use constant NOT_WHOLE_MINUTE => 'HK-TIME-0013';

# 日時が YYYY-MM-DD HH:MM の形ではありません
use constant DATETIME_FORMAT => 'HK-TIME-0014';

# 日時の時刻が不正です
use constant BAD_DATETIME_TIME => 'HK-TIME-0015';

# 日時が範囲の外です
use constant DATETIME_OUT_OF_RANGE => 'HK-TIME-0016';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_CLOCK_PARSE => 'text|HK-TIME-0004=0';
use constant LOOK_CLOCK_PARSE_T => 's';
use constant LOOK_CLOCK_FORMAT => 'time,style=|HK-COM-0001=1 HK-TIME-0001=0';
use constant LOOK_CLOCK_FORMAT_T => 'si';
use constant LOOK_CLOCK_TO_MINUTES => 'time|HK-TIME-0001=0';
use constant LOOK_CLOCK_TO_MINUTES_T => 's';
use constant LOOK_CLOCK_FROM_MINUTES => 'minutes|HK-COM-0005=0 HK-TIME-0009=0';
use constant LOOK_CLOCK_FROM_MINUTES_T => 'i';
use constant LOOK_CLOCK_DIFF_MINUTES => 'from,to,overnight=|HK-TIME-0001=0.1';
use constant LOOK_CLOCK_DIFF_MINUTES_T => 'ssb';
use constant LOOK_CLOCK_ADD_MINUTES => 'time,minutes|HK-COM-0005=1 HK-TIME-0001=0 HK-TIME-0009=1 HK-TIME-0010=1';
use constant LOOK_CLOCK_ADD_MINUTES_T => 'si';
use constant LOOK_CLOCK_OVERLAP_MINUTES => 'a_from,a_to,b_from,b_to|HK-TIME-0001=0.1.2.3';
use constant LOOK_CLOCK_OVERLAP_MINUTES_T => 'ssss';
use constant LOOK_DURATION_PARSE => 'text|HK-TIME-0004=0';
use constant LOOK_DURATION_PARSE_T => 's';
use constant LOOK_DURATION_FORMAT => 'minutes,style=|HK-COM-0001=1 HK-COM-0005=0 HK-TIME-0012=0';
use constant LOOK_DURATION_FORMAT_T => 'ii';
use constant LOOK_DURATION_TO_DECIMAL => 'minutes,digits=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0007=1 HK-TIME-0012=0';
use constant LOOK_DURATION_TO_DECIMAL_T => 'iii';
use constant LOOK_DURATION_FROM_DECIMAL => 'text,mode=|HK-COM-0001=1 HK-TIME-0004=0 HK-TIME-0012=0';
use constant LOOK_DURATION_FROM_DECIMAL_T => 'si';
use constant LOOK_DURATION_HMS_TO_SECONDS => 'text|HK-TIME-0004=0';
use constant LOOK_DURATION_HMS_TO_SECONDS_T => 's';
use constant LOOK_DURATION_SECONDS_TO_HMS => 'seconds|HK-COM-0005=0 HK-TIME-0012=0';
use constant LOOK_DURATION_SECONDS_TO_HMS_T => 'i';
use constant LOOK_DURATION_ROUND_MINUTES => 'minutes,unit=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0008=1 HK-TIME-0012=0';
use constant LOOK_DURATION_ROUND_MINUTES_T => 'iii';
use constant LOOK_DATETIME_ADD_MINUTES => 'datetime,minutes|HK-COM-0005=1 HK-TIME-0010=1 HK-TIME-0014=0';
use constant LOOK_DATETIME_ADD_MINUTES_T => 'si';
use constant LOOK_DATETIME_DIFF_MINUTES => 'from,to|HK-TIME-0014=0.1';
use constant LOOK_DATETIME_DIFF_MINUTES_T => 'ss';

1;
