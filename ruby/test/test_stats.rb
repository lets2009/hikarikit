# frozen_string_literal: true

require_relative 'test_helper'

# 正解表（stats_*.tsv）を、実行役の表を通して全件照合する
class TestStats < Minitest::Test
  def test_vectors
    assert_operator Wire.check(self, 'stats'), :>, 0
  end
end
