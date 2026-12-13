# frozen_string_literal: true

# テスト共通の道具。全言語共通の正解表（tests/vectors）を読む。
# 場所は環境変数 HIKARIKIT_VECTORS、無ければ ruby/ から見て ../tests/vectors。

$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))
require 'minitest/autorun'
require 'hikarikit'

module Vectors
  module_function

  def dir
    ENV['HIKARIKIT_VECTORS'] || File.expand_path('../../tests/vectors', __dir__)
  end

  # 見出しとコメントを除いた行。各行は列の配列（末尾の空の列も残す）。sep は "," か "\t"。
  def read(name, sep)
    rows = []
    header = true
    File.read(File.join(dir, name), encoding: 'UTF-8').each_line do |line|
      line = line.chomp
      next if line.empty? || line.start_with?('#')

      if header
        header = false
        next
      end
      rows << line.split(sep, -1)
    end
    rows
  end

  def csv(name)
    read(name, ',')
  end

  def tsv(name)
    read(name, "\t")
  end

  # 日付の拡充・旧暦の正解表（見出し fn・a〜e・expected の tsv）から、関数 fn の行 [a, b, c, d, e, expected] を返す
  def fn_rows(names, fn)
    names.flat_map do |name|
      tsv(name).select { |r| r[0] == fn }.map { |r| (r + [''] * 7)[1, 6] }
    end
  end

  # 形は YYYY-MM-DD だが存在しない日（実行役の取り決めでは !INVALID）
  # 日付モジュールに頼らない（日付を含まない組み立てでもこのファイルを読めるように）。
  class ArgInvalid < StandardError
    def kind
      :invalid
    end
  end

  # 正解表の日付の引数 → Date。存在しない日・0000 年は ArgInvalid
  def date_arg(s)
    y, m, d = s.split('-').map(&:to_i)
    raise ArgInvalid, "存在しない日付です: #{s}" if y < 1 || !Date.valid_civil?(y, m, d, Date::GREGORIAN)

    Date.new(y, m, d, Date::GREGORIAN)
  end

  def cell_escape(s)
    s.gsub('\\', '\\\\\\\\').gsub(';', '\\;').gsub('|', '\\|').gsub("\t", '\\t').gsub("\n", '\\n')
  end

  # 戻り値を、実行役の取り決めと同じ書き方の文字列にする（日付は YYYY-MM-DD・真偽は true/false・nil は !NULL・
  # 一覧は | でつなぐ・表は行を ; 列を | でつなぐ）
  def wire(value)
    case value
    when nil then '!NULL'
    when true then 'true'
    when false then 'false'
    when Date then value.iso8601
    when Array
      if value.first.is_a?(Array)
        value.map { |row| row.map { |c| cell_escape(c.to_s) }.join('|') }.join(';')
      else
        value.map { |x| wire(x) }.join('|')
      end
    else value.to_s
    end
  end

  # 呼び出しの結果を wire() の書き方で返す。日付モジュールの例外は !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所）
  def outcome
    wire(yield)
  rescue StandardError => e
    raise unless e.is_a?(ArgInvalid) || (defined?(HikariKit::Dates::DateError) && e.is_a?(HikariKit::Dates::DateError))

    where = e.respond_to?(:where) ? e.where : nil
    "!#{e.kind.to_s.upcase}#{where.nil? ? '' : "@#{where}"}"
  end

  # fns（関数 id → 引数の文字列 a〜e を受ける lambda）を、正解表 names の行で全件照合する。
  # どの関数にも 1 行以上あること、不一致が無いことを確かめる。照合した件数を返す。
  def check_functions(test, names, fns)
    count = 0
    fns.sort.each do |fid, call|
      rows = fn_rows(names, fid)
      test.refute_empty rows, "正解表に行がありません: #{fid}"
      ng = []
      rows.each do |r|
        got = outcome { call.call(*r[0, 5]) }
        ng << "#{fid} #{r[0, 5].inspect}\n  期待=[#{r[5]}]\n  結果=[#{got}]" unless got == r[5]
      end
      test.assert_empty ng.first(10), "#{fid}: #{ng.size} 件の不一致（#{rows.size} 件中）"
      count += rows.size
    end
    count
  end
end

# 不一致を溜めて最後にまとめて報告する
module VectorAssertions
  def check(ng, expect, got, label)
    ng << "#{label}\n  期待=[#{expect}]\n  結果=[#{got}]" unless expect.to_s == got.to_s
  end

  def assert_no_mismatch(ng)
    assert_empty ng, ng.first(20).join("\n")
  end
end

# 拡充の新しいモジュール（docs/porting-guide-4.md）の正解表を、実行役（runner/runner.rb）の入口から全件照合する。
# 見出しは fn・a〜h（引数の数だけ使う）・expected。値は実行役の書き方のまま。実行役と同じ読み書き・同じ関数の表を通すので、
# 実行役の取り決め（!PROTOCOL・long の −2^63・引数の読み方）も同時に確かめられる。
module Wire
  module_function

  def runner
    @runner ||= begin
      require File.expand_path('../runner/runner', __dir__)
      HikariKitRunner
    end
  end

  def load(name)
    rows = []
    header = nil
    File.read(File.join(Vectors.dir, name), encoding: 'UTF-8').split("\n", -1).each do |line|
      line = line.chomp("\r")
      next if line.start_with?('#') || (line.empty? && !header.nil?)

      cols = line.split("\t", -1)
      if header.nil?
        header = cols
        next
      end
      d = {}
      header.each_with_index { |h, i| d[h] = cols[i] || '' }
      rows << { fn: d['fn'], args: %w[a b c d e f g h].select { |c| d.key?(c) }.map { |c| d[c] }, expected: d['expected'] }
    end
    rows
  end

  # 実行役の表（module の table メソッド）の関数を、<module>_*.tsv の行で全件照合する。照合した行の数を返す。
  def check(test, mod, table_name = nil)
    r = runner
    all, = r.load_functions
    table = r.send(table_name || "#{mod}_table")
    funcs = table.keys.to_h { |id| [id, all[id]] }
    rows = Dir[File.join(Vectors.dir, "#{mod}_*.tsv")].sort.flat_map { |f| load(File.basename(f)) }
    by_fn = rows.group_by { |x| x[:fn] }
    test.assert_equal [], (by_fn.keys - funcs.keys).sort, '正解表にあるのに照合していない関数'
    count = 0
    funcs.keys.sort.each do |fid|
      rs = by_fn[fid] || []
      test.refute_empty rs, "正解表に行がありません: #{fid}"
      nargs = funcs[fid][0].length
      ng = []
      rs.each do |x|
        args = (x[:args] + [''] * 8)[0, nargs]
        res = r.handle(([fid] + args).join("\t"), funcs)
        got = res.start_with?('OK') ? res.split("\t", 2)[1] : res.split("\t")[1]
        ng << "#{fid} #{args.inspect}\n  期待=[#{x[:expected]}]\n  結果=[#{got}]" unless got == x[:expected]
      end
      test.assert_empty ng.first(10), "#{fid}: #{ng.size} 件の不一致（#{rs.size} 件中）"
      count += rs.size
    end
    count
  end
end
