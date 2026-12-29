# frozen_string_literal: true

module HikariKit
  module TimeCalc
    # 時刻のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 時刻が HH:MM の形ではありません
      CLOCK_FORMAT = 'HK-TIME-0001'

      # 分・秒が 00〜59 の外です
      MINUTE_OVER_59 = 'HK-TIME-0002'

      # 時が 00〜47 の外です
      CLOCK_HOUR_OUT_OF_RANGE = 'HK-TIME-0003'

      # 時刻・時間の書き方が読み取れません
      UNREADABLE = 'HK-TIME-0004'

      # 午前・午後の時が 0〜11 の外です
      BAD_AMPM_HOUR = 'HK-TIME-0005'

      # 24 時以上は午前・午後で表せません
      AMPM_NOT_ALLOWED = 'HK-TIME-0006'

      # 小数点以下の桁数が 0〜4 の外です
      BAD_DECIMAL_DIGITS = 'HK-TIME-0007'

      # 丸める単位が 1〜1440 分の外です
      BAD_ROUND_UNIT = 'HK-TIME-0008'

      # 分・結果が 00:00〜47:59 の外です
      CLOCK_RESULT_OUT_OF_RANGE = 'HK-TIME-0009'

      # 足す分の絶対値が大きすぎます
      ADD_MINUTES_TOO_LARGE = 'HK-TIME-0010'

      # 終了が開始より前です
      TIME_PERIOD_REVERSED = 'HK-TIME-0011'

      # 時間が 99999 時間 59 分の外です
      DURATION_OUT_OF_RANGE = 'HK-TIME-0012'

      # 小数の時間が分で割り切れません
      NOT_WHOLE_MINUTE = 'HK-TIME-0013'

      # 日時が YYYY-MM-DD HH:MM の形ではありません
      DATETIME_FORMAT = 'HK-TIME-0014'

      # 日時の時刻が不正です
      BAD_DATETIME_TIME = 'HK-TIME-0015'

      # 日時が範囲の外です
      DATETIME_OUT_OF_RANGE = 'HK-TIME-0016'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_CLOCK_PARSE = 'text|HK-TIME-0004=0'
      LOOK_CLOCK_FORMAT = 'time,style=|HK-COM-0001=1 HK-TIME-0001=0'
      LOOK_CLOCK_TO_MINUTES = 'time|HK-TIME-0001=0'
      LOOK_CLOCK_FROM_MINUTES = 'minutes|HK-COM-0005=0 HK-TIME-0009=0'
      LOOK_CLOCK_DIFF_MINUTES = 'from,to,overnight=|HK-TIME-0001=0.1'
      LOOK_CLOCK_ADD_MINUTES = 'time,minutes|HK-COM-0005=1 HK-TIME-0001=0 HK-TIME-0009=1 HK-TIME-0010=1'
      LOOK_CLOCK_OVERLAP_MINUTES = 'a_from,a_to,b_from,b_to|HK-TIME-0001=0.1.2.3'
      LOOK_DURATION_PARSE = 'text|HK-TIME-0004=0'
      LOOK_DURATION_FORMAT = 'minutes,style=|HK-COM-0001=1 HK-COM-0005=0 HK-TIME-0012=0'
      LOOK_DURATION_TO_DECIMAL = 'minutes,digits=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0007=1 HK-TIME-0012=0'
      LOOK_DURATION_FROM_DECIMAL = 'text,mode=|HK-COM-0001=1 HK-TIME-0004=0 HK-TIME-0012=0'
      LOOK_DURATION_HMS_TO_SECONDS = 'text|HK-TIME-0004=0'
      LOOK_DURATION_SECONDS_TO_HMS = 'seconds|HK-COM-0005=0 HK-TIME-0012=0'
      LOOK_DURATION_ROUND_MINUTES = 'minutes,unit=,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-TIME-0008=1 HK-TIME-0012=0'
      LOOK_DATETIME_ADD_MINUTES = 'datetime,minutes|HK-COM-0005=1 HK-TIME-0010=1 HK-TIME-0014=0'
      LOOK_DATETIME_DIFF_MINUTES = 'from,to|HK-TIME-0014=0.1'
      private_constant(
        :LOOK_CLOCK_PARSE,
        :LOOK_CLOCK_FORMAT,
        :LOOK_CLOCK_TO_MINUTES,
        :LOOK_CLOCK_FROM_MINUTES,
        :LOOK_CLOCK_DIFF_MINUTES,
        :LOOK_CLOCK_ADD_MINUTES,
        :LOOK_CLOCK_OVERLAP_MINUTES,
        :LOOK_DURATION_PARSE,
        :LOOK_DURATION_FORMAT,
        :LOOK_DURATION_TO_DECIMAL,
        :LOOK_DURATION_FROM_DECIMAL,
        :LOOK_DURATION_HMS_TO_SECONDS,
        :LOOK_DURATION_SECONDS_TO_HMS,
        :LOOK_DURATION_ROUND_MINUTES,
        :LOOK_DATETIME_ADD_MINUTES,
        :LOOK_DATETIME_DIFF_MINUTES
      )
    end
  end
end
