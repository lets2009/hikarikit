# frozen_string_literal: true

require_relative 'test_helper'

class TestNumber < Minitest::Test
  include VectorAssertions

  N = HikariKit::Number
  C = N::CheckDigits
  P = N::PhoneNumbers
  PC = N::PublicCodes

  def inv
    yield.to_s
  rescue N::NumberError
    '!INVALID'
  end

  def b(v)
    v ? '1' : '0'
  end

  def valid(kind, s)
    case kind
    when 'mynumber' then C.valid_my_number?(s)
    when 'corporate' then C.valid_corporate_number?(s)
    when 'invoice' then C.valid_invoice_number?(s)
    when 'gtin' then C.valid_gtin?(s)
    when 'luhn' then C.valid_luhn?(s)
    else raise ArgumentError, kind
    end
  end

  def check_digit(kind, body)
    inv do
      case kind
      when 'mynumber' then C.my_number_check_digit(body)
      when 'corporate' then C.corporate_number_check_digit(body)
      when 'gtin' then C.gtin_check_digit(body)
      when 'luhn' then C.luhn_check_digit(body)
      else raise ArgumentError, kind
      end
    end
  end

  def test_valid
    ng = []
    Vectors.tsv('number_valid.tsv').each do |r|
      check(ng, r[2], b(valid(r[0], r[1])), "#{r[0]} [#{r[1]}]")
    end
    assert_no_mismatch(ng)
  end

  def test_check_digit
    ng = []
    Vectors.tsv('number_check.tsv').each do |r|
      check(ng, r[2], check_digit(r[0], r[1]), "#{r[0]} [#{r[1]}]")
    end
    assert_no_mismatch(ng)
  end

  def test_normalize
    ng = []
    Vectors.tsv('number_normalize.tsv').each do |r|
      check(ng, r[1], C.normalize(r[0]), "[#{r[0]}]")
    end
    assert_no_mismatch(ng)
  end

  def test_phone
    ng = []
    n = 0
    Vectors.tsv('number_phone.tsv').each do |r|
      check(ng, r[1], inv { P.format_phone(r[0]) }, "[#{r[0]}]")
      ng << "valid_phone? [#{r[0]}]" if P.valid_phone?(r[0]) == r[1].start_with?('!')
      n += 1
    end
    assert_operator n, :>, 400
    assert_no_mismatch(ng)
  end

  def test_postal
    ng = []
    Vectors.tsv('number_postal.tsv').each do |r|
      check(ng, r[1], inv { P.format_postal_code(r[0]) }, "[#{r[0]}]")
    end
    assert_no_mismatch(ng)
  end

  def test_nil_is_false
    assert [C.valid_my_number?(nil), C.valid_corporate_number?(nil), C.valid_invoice_number?(nil),
            C.valid_gtin?(nil), C.valid_luhn?(nil), P.valid_phone?(nil)].none?
    assert_nil C.normalize(nil)
    assert C.valid_invoice_number?(C.normalize('Ｔ７０００－０１２０－５０００２'))
  end

  def test_local_government_code
    ng = []
    n = 0
    Vectors.tsv('code_lg.tsv').each do |r|
      check(ng, r[1], b(PC.valid_local_government_code?(r[0])), "lg [#{r[0]}]")
      n += 1
    end
    Vectors.tsv('code_lg_check.tsv').each do |r|
      check(ng, r[1], inv { PC.local_government_code_check_digit(r[0]) }, "lg cd [#{r[0]}]")
    end
    assert_operator n, :>, 1900
    assert_no_mismatch(ng)
  end

  def test_school_code
    ng = []
    Vectors.tsv('code_school.tsv').each do |r|
      check(ng, r[1], b(PC.valid_school_code?(r[0])), "school strict [#{r[0]}]")
      check(ng, r[2], b(PC.valid_school_code?(r[0], true)), "school lenient [#{r[0]}]")
    end
    Vectors.tsv('code_school_check.tsv').each do |r|
      check(ng, r[1], inv { PC.school_code_check_digit(r[0]) }, "school cd [#{r[0]}]")
    end
    assert_no_mismatch(ng)
  end

  def test_insurer_and_prefecture
    ng = []
    Vectors.tsv('code_insurer.tsv').each do |r|
      check(ng, r[1], b(PC.valid_insurer_number?(r[0])), "insurer [#{r[0]}]")
    end
    Vectors.tsv('code_prefecture.tsv').each do |r|
      check(ng, r[1], PC.prefecture_name(r[0]) || '!INVALID', "pref [#{r[0]}]")
    end
    check(ng, '!INVALID', inv { PC.insurer_number_check_digit('011300') }, 'insurer cd 6')
    check(ng, '2', inv { PC.insurer_number_check_digit('0113001') }, 'insurer cd')
    assert_no_mismatch(ng)
  end
end
