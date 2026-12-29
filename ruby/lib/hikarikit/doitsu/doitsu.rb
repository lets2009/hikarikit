# frozen_string_literal: true

module HikariKit
  module Doitsu
    KINDS = %w[exact company person kana address phone postal similar].freeze
    COL = '[1-9][0-9]{0,8}'
    FIELD_RE = /\A(#{COL}):([a-z]+):([1-9][0-9]{0,3})\z/.freeze
    BLOCK_RE = /\A(#{COL}):([a-z]+):([1-9][0-9]?)\z/.freeze
    THRESHOLD_RE = /\A[1-9][0-9]{0,2}\z/.freeze
    MAX_PAIRS_RE = /\A[1-9][0-9]{0,7}\z/.freeze

    MAX_FIELDS = 100
    MAX_BLOCKS = 10
    MAX_WEIGHT = 1000
    MAX_BLOCK_LEN = 20
    MAX_PAIRS_LIMIT = 10_000_000
    DEFAULT_THRESHOLD = 80
    DEFAULT_MAX_PAIRS = 1_000_000

    # 内部の処理（公開しない）
    module Impl
      module_function

      def bad(msg, error_code)
        raise DoitsuError.new(msg, error_code: error_code)
      end

      # 末尾の空の部分も残して分ける
      def split_all(s, sep)
        s.empty? ? [''] : s.split(sep, -1)
      end

      def parse_spec(spec, allowed)
        seen = {}
        split_all(spec, ';').each do |part|
          i = part.index('=')
          bad('spec は 名前=値 を ; でつなぐ', ErrorCodes::SPEC_SYNTAX) if i.nil?
          name = part[0, i]
          bad("spec の名前が不正です: #{name}", ErrorCodes::BAD_SPEC_NAME) if !allowed.include?(name) || seen.key?(name)
          seen[name] = part[(i + 1)..]
        end
        bad('spec に fields がありません', ErrorCodes::MISSING_FIELDS) unless seen.key?('fields')
        fields = split_all(seen['fields'], ',').map do |x|
          m = FIELD_RE.match(x)
          bad('fields は 列:種類:重み を , でつなぐ', ErrorCodes::BAD_FIELDS) if m.nil? || !KINDS.include?(m[2]) || m[3].to_i > MAX_WEIGHT
          [m[1].to_i, m[2], m[3].to_i]
        end
        bad('fields が多すぎます', ErrorCodes::TOO_MANY_FIELDS) if fields.size > MAX_FIELDS
        sp = { fields: fields, threshold: DEFAULT_THRESHOLD, block: [], max_pairs: DEFAULT_MAX_PAIRS }
        if seen.key?('threshold')
          v = seen['threshold']
          bad('threshold は 1〜100', ErrorCodes::BAD_THRESHOLD) if !THRESHOLD_RE.match?(v) || v.to_i > 100
          sp[:threshold] = v.to_i
        end
        if seen.key?('block')
          sp[:block] = split_all(seen['block'], ',').map do |x|
            m = BLOCK_RE.match(x)
            bad('block は 列:種類:長さ を , でつなぐ', ErrorCodes::BAD_BLOCK) if m.nil? || !KINDS.include?(m[2]) || m[3].to_i > MAX_BLOCK_LEN
            [m[1].to_i, m[2], m[3].to_i]
          end
          bad('block が多すぎます', ErrorCodes::TOO_MANY_BLOCKS) if sp[:block].size > MAX_BLOCKS
        end
        if seen.key?('max_pairs')
          v = seen['max_pairs']
          bad('max_pairs は 1〜10000000', ErrorCodes::BAD_MAX_PAIRS) if !MAX_PAIRS_RE.match?(v) || v.to_i > MAX_PAIRS_LIMIT
          sp[:max_pairs] = v.to_i
        end
        sp
      end

      def digits(s)
        out = +''
        s.each_char do |c|
          c = (c.ord - 0xFEE0).chr(Encoding::UTF_8) if c >= '０' && c <= '９'
          out << c if c >= '0' && c <= '9'
        end
        out
      end

      def normalize(kind, v)
        n = HikariKit::Nayose
        case kind
        when 'exact' then v
        when 'company' then n.normalize_company(v, n::STANDARD, n::CORP_REMOVE)
        when 'person' then n.normalize_person(v, n::STANDARD)
        when 'kana' then n.normalize_kana(v, n::LOOSE)
        when 'address' then n.normalize_address(v, n::STANDARD)
        when 'similar' then n.normalize_text(v, n::STANDARD)
        when 'phone'
          d = digits(v)
          t = v.sub(/\A[ 　]+/, '')
          d = "0#{d[2..]}" if (t.start_with?('+') || t.start_with?('＋')) && d.start_with?('81')
          d
        else # postal
          d = digits(v)
          d.length == 7 ? d : ''
        end
      end

      # レーベンシュタイン距離（コードポイント単位）
      def lev(a, b)
        a, b = b, a if a.length < b.length
        prev = (0..b.length).to_a
        (1..a.length).each do |i|
          cur = [i] + Array.new(b.length, 0)
          ca = a[i - 1]
          (1..b.length).each do |j|
            cost = ca == b[j - 1] ? 0 : 1
            cur[j] = [prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost].min
          end
          prev = cur
        end
        prev[b.length]
      end

      def similar(a, b)
        ca = a.chars
        cb = b.chars
        n = [ca.length, cb.length].max
        100 * (n - lev(ca, cb)) / n
      end

      def split_digit(s)
        i = s.index(/[0-9]/)
        i.nil? ? [s, ''] : [s[0, i], s[i..]]
      end

      def points(kind, a, b)
        case kind
        when 'exact' then a == b ? 100 : 0
        when 'phone'
          return 100 if a == b

          a.length >= 4 && b.length >= 4 && a[-4..] == b[-4..] ? 30 : 0
        when 'postal'
          return 100 if a == b

          a[0, 3] == b[0, 3] ? 30 : 0
        when 'address'
          return 100 if a == b

          pa, ta = split_digit(a)
          pb, tb = split_digit(b)
          return similar(a, b) if ta == tb

          pa == pb ? 50 : 0
        else similar(a, b)
        end
      end

      def cell(row, col)
        col <= row.length ? row[col - 1] : ''
      end

      def norm_row(row, fields)
        fields.map { |col, kind, _| normalize(kind, cell(row, col)) }
      end

      def score(na, nb, fields)
        total = 0
        wsum = 0
        per = []
        fields.each_with_index do |(_, kind, w), i|
          if na[i].empty? || nb[i].empty?
            per << nil
            next
          end
          p = points(kind, na[i], nb[i])
          per << p
          total += p * w
          wsum += w
        end
        [wsum.positive? ? total / wsum : 0, per]
      end

      def fmt_per(cols, per)
        cols.zip(per).map { |c, p| "#{c}:#{p.nil? ? '-' : p}" }.join(',')
      end

      def block_key(kind, v, n)
        nv = normalize(kind, v)
        return nil if nv.empty?

        kind == 'phone' ? nv[-n..] || nv : nv[0, n]
      end

      def candidates(rows, sp)
        n = rows.length
        if sp[:block].empty?
          bad('比べる組の数が max_pairs を超えています', ErrorCodes::TOO_MANY_PAIRS) if n * (n - 1) / 2 > sp[:max_pairs]
          return (0...n).flat_map { |i| ((i + 1)...n).map { |j| [i, j] } }
        end
        pairs = {}
        sp[:block].each do |col, kind, ln|
          buckets = {}
          rows.each_with_index do |r, i|
            k = block_key(kind, cell(r, col), ln)
            (buckets[k] ||= []) << i unless k.nil?
          end
          buckets.each_value do |idx|
            idx.each_with_index do |x, xi|
              idx[(xi + 1)..].each do |y|
                pairs[[x, y]] = true
                bad('比べる組の数が max_pairs を超えています', ErrorCodes::TOO_MANY_PAIRS) if pairs.size > sp[:max_pairs]
              end
            end
          end
        end
        pairs.keys.sort
      end

      def prepare(rows, spec)
        sp = parse_spec(spec, %w[fields threshold block max_pairs])
        unless rows.empty?
          w = rows.map(&:length).max
          cols = sp[:fields].map(&:first) + sp[:block].map(&:first)
          bad('列の番号が表の幅を超えています', ErrorCodes::COLUMN_BEYOND_WIDTH) if cols.any? { |c| c > w }
        end
        fields = sp[:fields]
        norms = rows.map { |r| norm_row(r, fields) }
        edges = []
        candidates(rows, sp).each do |i, j|
          s, per = score(norms[i], norms[j], fields)
          edges << [i, j, s, per] if s >= sp[:threshold]
        end
        [sp, norms, edges]
      end
    end

    # 2 件の点数。+score+ は 0〜100、+fields+ は項目ごとの [列, 点または nil]（nil は比べなかった項目）。
    PairScore = Struct.new(:score, :fields) do
      # 項目ごとの点を「列:点」を「,」でつないだ文字列にする（比べなかった項目は「列:-」）
      def detail
        Impl.fmt_per(fields.map(&:first), fields.map(&:last))
      end

      def to_s
        "#{score}|#{detail}"
      end
    end

    # 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。
    GroupRow = Struct.new(:index, :cluster, :representative, :representative_score, :partner, :partner_score) do
      # 結果の行（文字列の並び）にする
      def to_list
        to_a.map(&:to_s)
      end
    end

    # しきい値以上だった組。+a+ < +b+（件番号。1 始まり）。
    PairRow = Struct.new(:a, :b, :score, :detail) do
      # 結果の行（文字列の並び）にする
      def to_list
        [a.to_s, b.to_s, score.to_s, detail]
      end
    end

    # 2 件の似ている度合いの点数
    module Score
      module_function

      # 1 件 +a+・+b+（文字列の並び）を +spec+（+fields=列:種類:重み,…+）で比べる。spec が不正なら DoitsuError。
      def pair(a, b, spec)
        sp = Impl.parse_spec(spec, %w[fields])
        f = sp[:fields]
        s, per = Impl.score(Impl.norm_row(a, f), Impl.norm_row(b, f), f)
        PairScore.new(s, f.map(&:first).zip(per))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SCORE_PAIR, [a, b, spec])
        raise
      end
    end

    # 1 つの表の中の「同じ」を束ねる
    module Cluster
      module_function

      # 表 +rows+ の各件をまとまりに束ね、件番号の順に GroupRow を返す。
      def group(rows, spec)
        sp, norms, edges = Impl.prepare(rows, spec)
        n = rows.length
        parent = (0...n).to_a
        find = lambda do |x|
          while parent[x] != x
            parent[x] = parent[parent[x]]
            x = parent[x]
          end
          x
        end
        best = Array.new(n)
        edges.each do |i, j, s, _|
          ri = find.call(i)
          rj = find.call(j)
          if ri != rj
            ri < rj ? parent[rj] = ri : parent[ri] = rj
          end
          [[i, j], [j, i]].each do |a, b|
            best[a] = [s, b] if best[a].nil? || s > best[a][0] || (s == best[a][0] && b < best[a][1])
          end
        end
        (0...n).map do |i|
          rep = find.call(i)
          rs = rep == i ? 100 : Impl.score(norms[i], norms[rep], sp[:fields])[0]
          if best[i].nil?
            GroupRow.new(i + 1, rep + 1, rep + 1, rs, 0, 0)
          else
            GroupRow.new(i + 1, rep + 1, rep + 1, rs, best[i][1] + 1, best[i][0])
          end
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLUSTER_GROUP, [rows, spec])
        raise
      end

      # 比べた組のうち点数がしきい値以上のものを、(A, B) の小さい順に PairRow で返す。
      def pairs(rows, spec)
        sp, _, edges = Impl.prepare(rows, spec)
        cols = sp[:fields].map(&:first)
        edges.map { |i, j, s, per| PairRow.new(i + 1, j + 1, s, Impl.fmt_per(cols, per)) }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLUSTER_PAIRS, [rows, spec])
        raise
      end
    end
  end
end
