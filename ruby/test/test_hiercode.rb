# frozen_string_literal: true

require_relative 'test_helper'

# 正解表（hiercode_*.tsv）を、実行役の表を通して全件照合する
class TestHiercode < Minitest::Test
  def test_vectors
    assert_operator Wire.check(self, 'hiercode'), :>, 0
  end
end
