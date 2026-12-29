# frozen_string_literal: true

module HikariKit
  module Tsugo
    # 合算が合う組み合わせ（まとめ払いの消込）。
    module Combination
      AMOUNT_MAX = 10**15
      PATTERNS = {
        'max' => /\A[1-9][0-9]{0,2}\z/, 'tol' => /\A(0|[1-9][0-9]{0,14})\z/, 'limit' => /\A[1-9][0-9]{0,11}\z/
      }.freeze

      module_function

      # amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）の並びを返す。
      # 見つからなければ空の並び。spec は "max=5;tol=0;limit=1000000"（省略可）。
      def find(amounts, target, spec = '')
        mx = 5
        tol = 0
        limit = 1_000_000
        unless spec.empty?
          seen = {}
          spec.split(';', -1).each do |part|
            i = part.index('=')
            raise TsugoError.new('spec は 名前=値 を ; でつなぐ', error_code: ErrorCodes::SPEC_SYNTAX) if i.nil?

            name = part[0, i]
            value = part[(i + 1)..]
            raise TsugoError.new("spec が不正です: #{part}", error_code: ErrorCodes::BAD_FIND_SPEC) if !PATTERNS.key?(name) || seen.key?(name) || !PATTERNS[name].match?(value)

            seen[name] = true
            case name
            when 'max' then mx = value.to_i
            when 'tol' then tol = value.to_i
            else limit = value.to_i
            end
          end
          raise TsugoError.new('max は 1〜100', error_code: ErrorCodes::MAX_TOO_LARGE) if mx > 100
        end
        if !target.between?(0, AMOUNT_MAX) || amounts.any? { |a| !a.between?(0, AMOUNT_MAX) }
          raise TsugoError.new('金額は 0〜10^15', error_code: ErrorCodes::AMOUNT_OUT_OF_RANGE)
        end

        search(amounts, target, mx, tol, limit)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_COMBINATION_FIND, [amounts, target, spec])
        raise
      end

      def search(amounts, target, mx, tol, limit)
        n = amounts.length
        examined = 0
        (1..[mx, n].min).each do |k|
          idx = (0...k).to_a
          loop do
            examined += 1
            return idx.map { |i| i + 1 } if (idx.sum { |i| amounts[i] } - target).abs <= tol
            return [] if examined >= limit

            p = k - 1
            p -= 1 while p >= 0 && idx[p] == n - k + p
            break if p.negative?

            idx[p] += 1
            ((p + 1)...k).each { |q| idx[q] = idx[q - 1] + 1 }
          end
        end
        []
      end
    end
  end
end
