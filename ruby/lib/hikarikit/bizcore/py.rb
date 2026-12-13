# frozen_string_literal: true

require 'date'

module HikariKit
  module Bizcore
    # Python の手本（python/hikarikit/）の書き方を、Ruby で同じ答えにするための小さな補助。内部用。
    #
    # 手本と同じ決まりで動く: 真偽（0・空の文字列・空の一覧は偽）、添字の範囲（x[a:b] は範囲を丸める）、
    # 並べ替えは安定（同じキーは元の順）、辞書を for で回すとキー、zip は短い方に合わせる。
    module Py
      module_function

      # Python の真偽（nil・false・0・空の文字列・空の一覧・空の辞書は偽）
      def t(x)
        !(x.nil? || x == false || x == 0 || (x.respond_to?(:empty?) && x.empty?))
      end

      # item in coll（辞書はキー、文字列は部分文字列、それ以外は要素）
      def in?(item, coll)
        coll.is_a?(Hash) ? coll.key?(item) : coll.include?(item)
      end

      # for x in coll（辞書はキー、文字列は 1 文字ずつ）
      def iter(coll)
        return coll.keys if coll.is_a?(Hash)
        return coll.chars if coll.is_a?(String)

        coll
      end

      # x[lo:hi]（負の添字・範囲外は Python と同じに丸める。nil は省略）
      def slice(x, lo, hi)
        n = x.length
        lo = lo.nil? ? 0 : (lo.negative? ? [n + lo, 0].max : [lo, n].min)
        hi = hi.nil? ? n : (hi.negative? ? [n + hi, 0].max : [hi, n].min)
        return x.is_a?(String) ? '' : [] if hi <= lo

        x[lo, hi - lo]
      end

      # s.split(sep)（空の文字列は ['']。区切りが空白 1 文字でも空白の連なりにしない）
      def split(s, sep)
        return [''] if s.empty?

        s.split(Regexp.new(Regexp.escape(sep)), -1)
      end

      # 比べられる形にする（真偽は 0・1 に）
      def sort_key(k)
        case k
        when true then 1
        when false then 0
        when Array then k.map { |e| sort_key(e) }
        else k
        end
      end

      # sorted(xs, key=, reverse=)。安定（同じキーは元の順。reverse でも元の順）
      def sorted(xs, key = nil, reverse = false)
        src = xs.is_a?(Hash) ? xs.keys : xs.to_a
        keyed = src.each_with_index.map { |x, i| [sort_key(key ? key.call(x) : x), i, x] }
        keyed.sort! do |a, b|
          c = a[0] <=> b[0]
          raise ArgumentError, '比べられません' if c.nil?

          c = -c if reverse
          c.zero? ? a[1] <=> b[1] : c
        end
        keyed.map { |e| e[2] }
      end

      # zip(*ls)（いちばん短い一覧に合わせる）
      def zip(*ls)
        n = ls.map(&:length).min || 0
        (0...n).map { |i| ls.map { |l| l[i] } }
      end

      # int(x)・int(x, base)（文字列は ASCII の数字と英字だけ。形が合わなければ ArgumentError）
      def int(x, base = 10)
        return x if x.is_a?(Integer)
        return(x ? 1 : 0) if x == true || x == false

        Integer(x, base)
      end

      # datetime.date(y, m, d)（1〜9999 年。存在しない日は ArgumentError）
      def date(y, m, d)
        raise ArgumentError, '年が範囲の外です' if y < 1 || y > 9999

        Date.new(y, m, d, Date::GREGORIAN)
      end
    end
  end
end
