# frozen_string_literal: true

require_relative 'test_helper'

# 時刻・時間・日時の足し引き（time_*.tsv）。実行役の表を通して正解表を全件照合する
class TestTime < Minitest::Test
  def test_vectors
    assert_operator Wire.check(self, 'time'), :>, 0
  end
end
