# frozen_string_literal: true

module HikariKit
  module Tsugo
    # 突合の結果の 1 行。status（MATCH・DIFF・LEFT・RIGHT・BAD）、left・right（件番号。1 始まり、無い側は 0）、
    # columns（違った比べる項目の番号を , でつないだもの）。
    class MatchRow
      attr_reader :status, :left, :right, :columns

      def initialize(status, left, right, columns = '')
        @status = status
        @left = left
        @right = right
        @columns = columns
      end

      # 結果の表の 1 行（状態・左の件番号・右の件番号・違った列。すべて文字列）
      def to_list
        [@status, @left.to_s, @right.to_s, @columns]
      end

      def ==(other)
        other.is_a?(MatchRow) && to_list == other.to_list
      end
      alias eql? ==

      def hash
        to_list.hash
      end
    end

    # 2 つの表の突合。
    module Match
      STATUSES = %w[MATCH DIFF LEFT RIGHT BAD].freeze
      KINDS = %w[text amount date number].freeze

      COLS = /\A([1-9][0-9]{0,8}):([1-9][0-9]{0,8})\z/.freeze
      TOL = /\A(0|[1-9][0-9]{0,17})\z/.freeze
      NORM = /\A(0|[1-9][0-9]{0,2})\z/.freeze
      INT = /\A-?[0-9]{1,18}\z/.freeze
      DATE = /\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z/.freeze

      module_function

      def bad(msg, error_code)
        raise TsugoError.new(msg, error_code: error_code)
      end

      # 空の文字列は [''] にする（空の部分を不正として扱うため）
      def spl(s, sep)
        s.empty? ? [''] : s.split(sep, -1)
      end

      def parse_spec(spec)
        seen = {}
        spl(spec, ';').each do |part|
          i = part.index('=')
          bad('spec は 名前=値 を ; でつなぐ', ErrorCodes::SPEC_SYNTAX) if i.nil?
          name = part[0, i]
          bad("spec の名前が不正です: #{name}", ErrorCodes::BAD_SPEC_NAME) if !%w[key cmp norm match].include?(name) || seen.key?(name)
          seen[name] = part[(i + 1)..]
        end
        bad('spec に key がありません', ErrorCodes::MISSING_KEY) unless seen.key?('key')
        keys = spl(seen['key'], ',').map do |x|
          m = COLS.match(x)
          bad('key の列の組が不正です', ErrorCodes::BAD_KEY) unless m
          [m[1].to_i, m[2].to_i]
        end
        cmps = []
        spl(seen['cmp'], ',').each { |x| cmps << parse_cmp(x) } if seen.key?('cmp')
        norm = 0
        if seen.key?('norm')
          bad('norm は 0〜255', ErrorCodes::BAD_NORM) if !NORM.match?(seen['norm']) || seen['norm'].to_i > 255
          norm = seen['norm'].to_i
        end
        mode = seen.fetch('match', 'order')
        bad('match は order か best', ErrorCodes::BAD_MATCH_MODE) unless %w[order best].include?(mode)
        [keys, cmps, norm, mode]
      end

      def parse_cmp(item)
        f = spl(item, ':')
        bad('cmp の項目が不正です', ErrorCodes::BAD_CMP) if f.length != 4 || !KINDS.include?(f[2]) || !TOL.match?(f[3])
        m = COLS.match("#{f[0]}:#{f[1]}")
        bad('cmp の列の組が不正です', ErrorCodes::BAD_CMP) unless m
        tol = f[3].to_i
        bad('text・number の許容は 0', ErrorCodes::BAD_CMP) if %w[text number].include?(f[2]) && tol != 0
        [m[1].to_i, m[2].to_i, f[2], tol]
      end

      def read_int(s)
        INT.match?(s) ? s.to_i : nil
      end

      def days_from_civil(y, m, d)
        y -= 1 if m <= 2
        era = y.div(400)
        yoe = y - (era * 400)
        doy = ((153 * (m > 2 ? m - 3 : m + 9)) + 2).div(5) + d - 1
        doe = (yoe * 365) + yoe.div(4) - yoe.div(100) + doy
        (era * 146_097) + doe - 719_468
      end

      def read_date(s)
        m = DATE.match(s)
        return nil unless m

        y = m[1].to_i
        mo = m[2].to_i
        d = m[3].to_i
        return nil if y < 1 || mo < 1 || mo > 12

        leap = ((y % 4).zero? && !(y % 100).zero?) || (y % 400).zero?
        dim = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][mo - 1]
        return nil if d < 1 || d > dim

        days_from_civil(y, mo, d)
      end

      def cell(row, col)
        col <= row.length ? row[col - 1] : ''
      end

      # 1 組の評価: [状態, 違った項目の番号の並び, 違う数]
      def evaluate(cmps, norm, lrow, rrow)
        bad_cols = []
        diff = []
        cmps.each_with_index do |(lc, rc, kind, tol), idx|
          n = idx + 1
          a = cell(lrow, lc)
          b = cell(rrow, rc)
          if kind == 'text'
            diff << n if nz(a, norm) != nz(b, norm)
            next
          end
          x, y = kind == 'date' ? [read_date(a), read_date(b)] : [read_int(a), read_int(b)]
          if x.nil? || y.nil?
            bad_cols << n
          elsif (x - y).abs > tol
            diff << n
          end
        end
        return ['BAD', bad_cols, bad_cols.length + diff.length] unless bad_cols.empty?
        return ['DIFF', diff, diff.length] unless diff.empty?

        ['MATCH', [], 0]
      end

      def nz(s, norm)
        norm.zero? ? s : Nayose.normalize_text(s, norm)
      end

      # left・right（文字列の表）を spec に従って突き合わせ、MatchRow の並びを返す。
      def reconcile(left, right, spec)
        keys, cmps, norm, mode = parse_spec(spec)
        [[left, 0], [right, 1]].each do |tbl, side|
          next if tbl.empty?

          width = tbl.map(&:length).max
          cols = keys.map { |k| k[side] } + cmps.map { |c| c[side] }
          bad('列の番号が表の幅を超えています', ErrorCodes::COLUMN_BEYOND_WIDTH) if cols.any? { |c| c > width }
        end
        keyof = lambda do |row, side|
          v = keys.map { |k| nz(cell(row, k[side]), norm) }
          v.any?(&:empty?) ? nil : v
        end
        lkeys = left.map { |r| keyof.call(r, 0) }
        rkeys = right.map { |r| keyof.call(r, 1) }
        lby = {}
        rby = {}
        lkeys.each_with_index { |k, i| (lby[k] ||= []) << (i + 1) unless k.nil? }
        rkeys.each_with_index { |k, j| (rby[k] ||= []) << (j + 1) unless k.nil? }

        pairs = {}
        used_right = {}
        lby.each do |k, ls|
          rs = rby[k]
          next if rs.nil? || rs.empty?

          evs = {}
          if mode == 'order'
            chosen = (0...[ls.length, rs.length].min).map { |t| [ls[t], rs[t]] }
            chosen.each { |p| evs[p] = evaluate(cmps, norm, left[p[0] - 1], right[p[1] - 1]) }
          else
            ls.each { |l| rs.each { |r| evs[[l, r]] = evaluate(cmps, norm, left[l - 1], right[r - 1]) } }
            chosen = []
            ul = {}
            ur = {}
            evs.keys.sort_by { |p| [evs[p][2], p[0], p[1]] }.each do |l, r|
              next if ul[l] || ur[r]

              ul[l] = true
              ur[r] = true
              chosen << [l, r]
            end
          end
          chosen.each do |l, r|
            st, cols, = evs[[l, r]]
            pairs[l] = [r, st, cols.join(',')]
            used_right[r] = true
          end
        end
        out = []
        (1..left.length).each do |i|
          if lkeys[i - 1].nil?
            out << MatchRow.new('BAD', i, 0)
          elsif pairs.key?(i)
            r, st, cols = pairs[i]
            out << MatchRow.new(st, i, r, cols)
          else
            out << MatchRow.new('LEFT', i, 0)
          end
        end
        (1..right.length).each do |j|
          if rkeys[j - 1].nil?
            out << MatchRow.new('BAD', 0, j)
          elsif !used_right[j]
            out << MatchRow.new('RIGHT', 0, j)
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MATCH_RECONCILE, [left, right, spec])
        raise
      end

      # 結果（MatchRow の並び）を数えて "MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数" にする。
      def summary(result)
        counts = STATUSES.to_h { |s| [s, 0] }
        result.each do |r|
          bad("状態が不正です", ErrorCodes::BAD_STATUS) unless counts.key?(r.status)
          counts[r.status] += 1
        end
        STATUSES.map { |s| "#{s} #{counts[s]}" }.join('|')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MATCH_SUMMARY, [result])
        raise
      end
    end
  end
end
