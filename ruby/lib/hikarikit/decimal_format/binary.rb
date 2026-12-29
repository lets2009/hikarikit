# frozen_string_literal: true

module HikariKit
  module DecimalFormat
    # バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8）
    module Binary
      module_function

      def bin_size(digits, table)
        if table.zero?
          return 2 if digits <= 4

          return digits <= 9 ? 4 : 8
        end
        return 1 if digits <= 2
        return 2 if digits <= 4

        digits <= 9 ? 4 : 8
      end

      # 桁数 → バイト数
      def size(digits, table)
        Util.check_enum(table, 2)
        Util.check_digits(digits)
        bin_size(digits, table)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BINARY_SIZE, [digits, table])
        raise
      end

      # 値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・2 TRUNC(BIN)
      def encode(value, digits, signed, endian, table, overflow)
        Util.check_enum(endian, 2)
        Util.check_enum(table, 2)
        Util.check_enum(overflow, 3)
        B.check_long_arg(value)
        Util.check_digits(digits)
        sz = bin_size(digits, table)
        bits = sz * 8
        if overflow == 2
          v = value % (1 << bits)
        else
          a, neg = Util.store_magnitude(value, digits, signed, overflow)
          v = (neg ? -a : a) % (1 << bits)
        end
        bytes = (0...sz).map { |i| (v >> (8 * (sz - 1 - i))) & 0xFF }
        bytes.reverse! if endian == 1
        bytes.pack('C*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BINARY_ENCODE, [value, digits, signed, endian, table, overflow])
        raise
      end

      # バイナリを読む。長さが合わなければ !PARSE。check なら PICTURE の桁数に収まらない値は !RANGE
      def decode(data, digits, signed, endian, table, check)
        Util.check_enum(endian, 2)
        Util.check_enum(table, 2)
        Util.check_digits(digits)
        sz = bin_size(digits, table)
        raw = data.bytes
        raise B.parse_error('バイト数が合いません', error_code: ErrorCodes::BYTE_LENGTH_MISMATCH) if raw.length != sz

        raw = raw.reverse if endian == 1
        v = raw.reduce(0) { |acc, b| (acc << 8) | b }
        v -= 1 << (sz * 8) if signed && v >= 1 << (sz * 8 - 1)
        raise B.range_error('64 ビットに入りません', error_code: HikariKit::Bizcore::ErrorCodes::INT64_OVERFLOW) if v.abs > (1 << 63) - 1
        raise B.range_error('PICTURE の桁数に収まりません', error_code: ErrorCodes::PICTURE_OVERFLOW) if check && v.abs >= 10**digits

        v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BINARY_DECODE, [data, digits, signed, endian, table, check])
        raise
      end
    end
  end
end
