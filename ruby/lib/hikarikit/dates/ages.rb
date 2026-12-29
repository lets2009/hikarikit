# frozen_string_literal: true

module HikariKit
  module Dates
    # 年齢・学年。
    module Ages
      module_function

      # 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
      # 基準日が生年月日より前なら DateError（:invalid）。
      def age(birth, on)
        raise DateError.new(:invalid, '基準日が生年月日より前です', error_code: ErrorCodes::BASE_BEFORE_BIRTH) if on < birth

        a = on.year - birth.year
        a -= 1 if on.month * 100 + on.day < birth.month * 100 + birth.day
        a
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_AGES_AGE, [birth, on])
        raise
      end

      # 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる。
      def school_entry_year(birth)
        md = birth.month * 100 + birth.day
        md <= 401 ? birth.year + 6 : birth.year + 7
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_AGES_SCHOOL_ENTRY_YEAR, [birth])
        raise
      end
    end
  end
end
