# frozen_string_literal: true

require_relative 'test_helper'

# 正解表（aggregate_*.tsv）を、実行役の表を通して全件照合する
class TestAggregate < Minitest::Test
  def test_vectors
    assert_operator Wire.check(self, 'aggregate'), :>, 0
  end
end
