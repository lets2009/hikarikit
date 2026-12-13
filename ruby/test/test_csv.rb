# frozen_string_literal: true

require_relative 'test_helper'

# 正解表 csv_*.tsv を、実行役の表を通して全件照合する
class TestCsv < Minitest::Test
  def test_vectors
    assert_operator Wire.check(self, 'csv'), :>, 0
  end
end
