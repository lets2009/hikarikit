# frozen_string_literal: true

module HikariKit
  module Bizcore
    NO_DEFAULT = Object.new.freeze

    module_function

    # spec（名前=値;…）を { 名前 => 値の文字列 } にする。空の要素は読み飛ばす・空白は取り除かない・
    # = の無い要素は !INVALID@spec・知らない名前と重複は !INVALID@名前・必須の名前が無いのは !INVALID@名前
    def parse_spec(text, allowed, required = [], where = 'spec')
      out = {}
      if text && !text.empty?
        text.split(';', -1).each do |part|
          next if part.empty?

          name, eq, value = part.partition('=')
          raise invalid(where, 'spec の書き方が不正です', error_code: ErrorCodes::SPEC_SYNTAX) if eq.empty? || name.empty?
          raise invalid(name, 'spec の名前が不正です', error_code: ErrorCodes::SPEC_UNKNOWN_NAME) if !allowed.include?(name) || out.key?(name)

          out[name] = value
        end
      end
      required.each do |name|
        raise invalid(name, 'spec に必要な名前がありません', error_code: ErrorCodes::SPEC_MISSING_NAME) unless out.key?(name)
      end
      out
    end

    # spec の整数。無ければ default（default が無ければ !INVALID@名前）
    def spec_int(spec, name, lo = nil, hi = nil, default = NO_DEFAULT, range_is_error = false)
      unless spec.key?(name)
        raise invalid(name, 'spec に必要な名前がありません', error_code: ErrorCodes::SPEC_MISSING_NAME) if default.equal?(NO_DEFAULT)

        return default
      end
      parse_ascii_int(spec[name], lo, hi, name, range_is_error)
    end
  end
end
