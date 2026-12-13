# frozen_string_literal: true

require_relative 'cp932_table'

module HikariKit
  module Text
    # CP932（Windows の Shift_JIS）で表せない文字の検出。
    #
    # 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
    # 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
    # Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
    # {to_cp932_safe} で化けない字に置き換えられる。
    module Cp932
      # U+0000〜U+FFFF の 65536 ビット。バイト i のビット j が コードポイント i*8+j
      BITS = Cp932Table::BITS_BASE64.unpack1('m').freeze

      # 化けやすい 7 文字と、その置き換え先
      UNSAFE = '〜−‖¢£¬—'
      SAFE = '～－∥￠￡￢―'
      private_constant :UNSAFE, :SAFE

      module_function

      # そのコードポイント（整数）を CP932 で表せるか。
      def cp932_char?(code_point)
        return false if code_point < 0 || code_point > 0xFFFF

        (BITS.getbyte(code_point >> 3) & (1 << (code_point & 7))) != 0
      end

      # 全部 CP932 で表せるなら true。
      def cp932?(s)
        find_non_cp932(s) < 0
      end

      # CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1。
      def find_non_cp932(s)
        s.each_char.with_index do |ch, idx|
          return idx unless cp932_char?(ch.ord)
        end
        -1
      end

      # 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える。
      def to_cp932_safe(s)
        s.each_char.map do |c|
          k = UNSAFE.index(c)
          k ? SAFE[k] : c
        end.join
      end
    end
  end
end
