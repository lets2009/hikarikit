# frozen_string_literal: true

module HikariKit
  module TimeCalc
    # 読み取りの関数が使う小さな部品（内部用）
    module TextUtil
      module_function

      # 人が書いた文字を読む前の整形：全角英数を半角にして、前後の空白を取る（NFKC は使わない）
      def read_text(text)
        Bizcore.fullwidth_ascii_to_half(text).gsub(/\A[ \t\r\n]+|[ \t\r\n]+\z/, '')
      end

      def digits?(s)
        Bizcore.ascii_digits?(s)
      end
    end
  end
end
