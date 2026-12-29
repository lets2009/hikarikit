# frozen_string_literal: true

module HikariKit
  # エラー番号（HK-CSV-0001 など。一覧は docs/error-codes.md）を持つ例外の部品。
  # 番号は {#error_code} で取れる（無ければ nil）。番号があるときは、文面の先頭にも `[HK-CSV-0001] ` と付く。
  # 番号なしの作り方（`raise LawError, '文'`）もそのまま使える。
  # 公開の関数が出した例外には、文の末尾に「（引数 amount: 負の数）」が付くことがある（docs/error-detail.md）。
  module ErrorCoded
    # 文面の先頭に番号を付ける（番号が無ければそのまま）
    def self.tag(message, error_code)
      error_code.nil? ? message : "[#{error_code}] #{message}"
    end

    # エラー番号。無ければ nil
    attr_reader :error_code

    def initialize(message = nil, error_code: nil)
      super(ErrorCoded.tag(message, error_code))
      @error_code = error_code
    end

    # 文面。公開の関数が「見る引数」を付けたときは、元の文の末尾の（引数 …）を付け直して返す。
    # message・detailed_message・full_message・inspect はこれを通るので、例外の型・番号・スタックは変えずに文だけが変わる。
    def to_s
      s = super
      return s if @look_detail.nil?

      i = s.index('（引数 ')
      (i ? s[0, i] : s) + @look_detail
    end
  end

  # エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用）。公開の関数の出入口（メソッド全体の rescue）から呼ぶ。
  # 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。区分の番号・日数・桁数・年などは値を書く。
  # 指定の書き方は tools/error_look.py、書く形は docs/error-detail.md。エラーが起きないときは何も動かない。
  module ComErrorDetail
    module_function

    # 値の書き方。show が真なら値、偽なら形だけ。
    def shape(value, show)
      case value
      when nil then '値なし'
      when true, false then show ? value.to_s : '値'
      when Symbol then show ? value.to_s : '値'   # 列挙（シンボル）。Python 版は番号
      when Integer
        if show then value.to_s
        elsif value < 0 then '負の数'
        elsif value == 0 then '0'
        else "#{value.to_s.length} 桁の数"
        end
      when String
        if value.encoding == Encoding::BINARY then "#{value.bytesize} バイト"
        elsif value.empty? then '空の文字列'
        else "#{value.length} 文字"
        end
      else
        if value.respond_to?(:year) then '日付'
        elsif value.is_a?(Array) || value.is_a?(Hash) then "#{value.length} 件"
        else '値'
        end
      end
    end

    # 列挙の値（シンボルなど）を、番号（並びの中の位置）にする。並びに無ければそのまま。
    def enum(list, value)
      list.index(value) || value
    end

    # 足す文（見る引数が分からなければ空文字）。候補が 2 つ以上でも、エラーの場所が引数の名前（`table:3` など）ならその 1 つにする。
    def detail(spec, code, args, where = nil)
      head, _, tail = spec.partition('|')
      at = nil
      tail.split(' ').each do |x|
        k, v = x.split('=')
        if k == code
          at = v
          break
        end
      end
      return '' if at.nil?

      names = head.split(',')
      idx = at.split('.').map(&:to_i)
      if where.is_a?(String)
        hit = idx.select { |i| names[i].sub(/[=-]\z/, '') == where.split(':')[0] }
        idx = hit unless hit.empty?
      end
      out = idx.map do |i|
        n = names[i]
        n.end_with?('-') ? n[0...-1] : "#{n.sub(/=\z/, '')}: #{shape(args[i], n.end_with?('='))}"
      end
      "（引数 #{out.join('、')}）"
    end

    # 公開の関数の rescue から呼ぶ。中で別の公開の関数を呼んでいても、いちばん外側（利用者が呼んだ関数）の引数で書き直す
    # （外側の指定に無い番号なら、（引数 …）を切ったまま）。codes は番号の定数の module、name は指定の定数の名前（private_constant）。
    def refine(err, codes, name, args)
      code = err.error_code
      return if code.nil?

      where = err.respond_to?(:where) ? err.where : nil
      err.instance_variable_set(:@look_detail, detail(codes.const_get(name, false), code, args, where))
    end
  end

  private_constant :ComErrorDetail
end
