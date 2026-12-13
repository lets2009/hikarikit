# frozen_string_literal: true

require_relative 'test_helper'

# 正解表 text_check_*.tsv を、実行役の表を通して全件照合する
class TestTextCheck < Minitest::Test
  def test_vectors
    assert_operator Wire.check(self, 'text_check'), :>, 0
  end
end
