# frozen_string_literal: true

module HikariKit
  module Bizcore
    module_function

    # 表の各行の列の数が ncols（整数か、受ける数の配列）でなければ、表の形の誤り（実行役では !PROTOCOL）。行を上から順に確かめる
    def need_columns(rows, ncols)
      ok = ncols.is_a?(Integer) ? [ncols] : ncols
      rows.each do |r|
        raise shape_error("表の列の数が #{ok.join('・')} ではありません") unless ok.include?(r.length)
      end
      rows
    end

    # Python の s.split(sep) と同じ分け方（空の文字列は [''] になる。末尾の空の部分も残す。Ruby の split は空の文字列を [] にするため）
    def split_all(s, sep)
      s.empty? ? [''] : s.split(sep, -1)
    end

    # 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（NFKC は使わない）
    def fullwidth_ascii_to_half(s)
      s.gsub(/[！-～　]/) { |c| c == "　" ? ' ' : (c.ord - 0xFEE0).chr(Encoding::UTF_8) }
    end
  end
end
