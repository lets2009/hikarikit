package HikariKit::Doitsu;
# 同一判定（名寄せの第 3 段：似ている度合いの点数と束ね）。手順は 説明書_同一判定モジュール.md。Java 版 Score・Cluster と同じ仕様。
# 名寄せ（HikariKit::Nayose）に依存する。浮動小数点は使わない。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Doitsu::ErrorCodes;
use utf8;

use HikariKit::Error;
use HikariKit::Nayose;

=head1 NAME

HikariKit::Doitsu - 同一判定（表の中の「同じ人・同じ会社」を点数で見つけて束ねる）

=head1 SYNOPSIS

    use utf8;
    use HikariKit::Doitsu;
    my $spec = 'fields=2:company:50,3:kana:20,4:phone:20,6:address:10;threshold=80;block=2:company:2,4:phone:4';
    my $groups = HikariKit::Doitsu::cluster_group($master, $spec);
    print join('|', @{ HikariKit::Doitsu::group_to_list($_) }), "\n" for @$groups;
    my $pairs = HikariKit::Doitsu::cluster_pairs($master, $spec);      # 人が確認する一覧
    my $p = HikariKit::Doitsu::score_pair($master->[0], $master->[1], 'fields=2:company:50,4:phone:50');
    print HikariKit::Doitsu::score_to_string($p);                      # 100|2:100,4:100

=head1 関数

C<score_pair($a, $b, $spec)>: 1 件（文字列の配列リファレンス）2 つを C<fields=列:種類:重み,…> で比べ、
C<{score =E<gt> 点数, fields =E<gt> [[列, 点または undef], …]}> を返す（undef は比べなかった項目）。
C<score_to_string($r)>: C<点数|項目ごとの点>。C<score_detail($r)>: 項目ごとの点（C<列:点> を C<,> でつなぐ。比べなかった項目は C<列:->）。

C<cluster_group($rows, $spec)>: 表（文字列の配列リファレンスの配列リファレンス）の各件をまとまりに束ね、
件番号の順に C<{index, cluster, representative, representative_score, partner, partner_score}> の配列リファレンスを返す。
C<group_to_list($row)>: その行を文字列の配列リファレンスにする。

C<cluster_pairs($rows, $spec)>: 比べた組のうちしきい値以上のものを C<{a, b, score, detail}> の配列リファレンスで返す（a E<lt> b の順）。
C<pair_to_list($row)>: その行を文字列の配列リファレンスにする。

spec が不正・列が範囲外・比べる組が max_pairs を超えたときは C<HikariKit::Error>（kind INVALID）。

=cut

my %KIND = map { $_ => 1 } qw(exact company person kana address phone postal similar);
use constant {
    MAX_FIELDS => 100, MAX_BLOCKS => 10, MAX_WEIGHT => 1000, MAX_BLOCK_LEN => 20,
    MAX_PAIRS_LIMIT => 10_000_000, DEFAULT_THRESHOLD => 80, DEFAULT_MAX_PAIRS => 1_000_000,
};

sub _bad { HikariKit::Error->throw(kind => 'INVALID', message => $_[0], error_code => $_[1]) }

# 空の文字列は ('') にする（空の部分を不正として扱うため）。末尾の空の部分も残す。
sub _spl {
    my ($s, $sep) = @_;
    return ('') if $s eq '';
    return split /\Q$sep\E/, $s, -1;
}

sub _parse_spec {
    my ($spec, $allowed) = @_;
    my %seen;
    for my $part (_spl($spec, ';')) {
        my $i = index($part, '=');
        _bad('spec は 名前=値 を ; でつなぐ', HikariKit::Doitsu::ErrorCodes::SPEC_SYNTAX) if $i < 0;
        my ($name, $value) = (substr($part, 0, $i), substr($part, $i + 1));
        _bad("spec の名前が不正です: $name", HikariKit::Doitsu::ErrorCodes::BAD_SPEC_NAME) if !$allowed->{$name} || exists $seen{$name};
        $seen{$name} = $value;
    }
    _bad('spec に fields がありません', HikariKit::Doitsu::ErrorCodes::MISSING_FIELDS) unless exists $seen{fields};
    my @fields;
    for my $x (_spl($seen{fields}, ',')) {
        _bad('fields は 列:種類:重み を , でつなぐ', HikariKit::Doitsu::ErrorCodes::BAD_FIELDS)
            unless $x =~ /\A([1-9][0-9]{0,8}):([a-z]+):([1-9][0-9]{0,3})\z/ && $KIND{$2} && $3 <= MAX_WEIGHT;
        push @fields, [ 0 + $1, $2, 0 + $3 ];
    }
    _bad('fields が多すぎます', HikariKit::Doitsu::ErrorCodes::TOO_MANY_FIELDS) if @fields > MAX_FIELDS;
    my %sp = (fields => \@fields, threshold => DEFAULT_THRESHOLD, block => [], max_pairs => DEFAULT_MAX_PAIRS);
    if (exists $seen{threshold}) {
        my $v = $seen{threshold};
        _bad('threshold は 1〜100', HikariKit::Doitsu::ErrorCodes::BAD_THRESHOLD) unless $v =~ /\A[1-9][0-9]{0,2}\z/ && $v <= 100;
        $sp{threshold} = 0 + $v;
    }
    if (exists $seen{block}) {
        for my $x (_spl($seen{block}, ',')) {
            _bad('block は 列:種類:長さ を , でつなぐ', HikariKit::Doitsu::ErrorCodes::BAD_BLOCK)
                unless $x =~ /\A([1-9][0-9]{0,8}):([a-z]+):([1-9][0-9]?)\z/ && $KIND{$2} && $3 <= MAX_BLOCK_LEN;
            push @{ $sp{block} }, [ 0 + $1, $2, 0 + $3 ];
        }
        _bad('block が多すぎます', HikariKit::Doitsu::ErrorCodes::TOO_MANY_BLOCKS) if @{ $sp{block} } > MAX_BLOCKS;
    }
    if (exists $seen{max_pairs}) {
        my $v = $seen{max_pairs};
        _bad('max_pairs は 1〜10000000', HikariKit::Doitsu::ErrorCodes::BAD_MAX_PAIRS) unless $v =~ /\A[1-9][0-9]{0,7}\z/ && $v <= MAX_PAIRS_LIMIT;
        $sp{max_pairs} = 0 + $v;
    }
    return \%sp;
}

# 全角数字は半角にして、半角数字だけを残す
sub _digits {
    my ($s) = @_;
    my $out = '';
    for my $c (split //, $s) {
        my $o = ord $c;
        $o -= 0xFEE0 if $o >= 0xFF10 && $o <= 0xFF19;
        $out .= chr $o if $o >= 0x30 && $o <= 0x39;
    }
    return $out;
}

sub _normalize {
    my ($kind, $v) = @_;
    my ($std, $loose) = (HikariKit::Nayose::STANDARD, HikariKit::Nayose::LOOSE);
    return $v if $kind eq 'exact';
    return HikariKit::Nayose::normalize_company($v, $std, HikariKit::Nayose::CORP_REMOVE) if $kind eq 'company';
    return HikariKit::Nayose::normalize_person($v, $std) if $kind eq 'person';
    return HikariKit::Nayose::normalize_kana($v, $loose) if $kind eq 'kana';
    return HikariKit::Nayose::normalize_address($v, $std) if $kind eq 'address';
    return HikariKit::Nayose::normalize_text($v, $std) if $kind eq 'similar';
    my $d = _digits($v);
    if ($kind eq 'phone') {
        (my $t = $v) =~ s/\A[ \x{3000}]+//;
        $d = '0' . substr($d, 2) if $t =~ /\A[+\x{FF0B}]/ && $d =~ /\A81/;
        return $d;
    }
    return length($d) == 7 ? $d : '';    # postal
}

# レーベンシュタイン距離（コードポイント単位）
sub _lev {
    my ($x, $y) = @_;
    ($x, $y) = ($y, $x) if length $x < length $y;
    my @a = split //, $x;
    my @b = split //, $y;
    my @prev = (0 .. scalar @b);
    for my $i (1 .. scalar @a) {
        my @cur = ($i);
        my $ca = $a[ $i - 1 ];
        for my $j (1 .. scalar @b) {
            my $m = $prev[$j] + 1;
            my $ins = $cur[ $j - 1 ] + 1;
            $m = $ins if $ins < $m;
            my $sub = $prev[ $j - 1 ] + ($ca eq $b[ $j - 1 ] ? 0 : 1);
            $m = $sub if $sub < $m;
            push @cur, $m;
        }
        @prev = @cur;
    }
    return $prev[ scalar @b ];
}

sub _similar {
    my ($a, $b) = @_;
    my ($la, $lb) = (length $a, length $b);
    my $n = $la > $lb ? $la : $lb;
    return int(100 * ($n - _lev($a, $b)) / $n);
}

sub _split_digit {
    my ($s) = @_;
    return $s =~ /\A([^0-9]*)(.*)\z/s ? ($1, $2) : ($s, '');
}

sub _points {
    my ($kind, $a, $b) = @_;
    return $a eq $b ? 100 : 0 if $kind eq 'exact';
    if ($kind eq 'phone') {
        return 100 if $a eq $b;
        return (length $a >= 4 && length $b >= 4 && substr($a, -4) eq substr($b, -4)) ? 30 : 0;
    }
    if ($kind eq 'postal') {
        return 100 if $a eq $b;
        return substr($a, 0, 3) eq substr($b, 0, 3) ? 30 : 0;
    }
    if ($kind eq 'address') {
        return 100 if $a eq $b;
        my ($pa, $ta) = _split_digit($a);
        my ($pb, $tb) = _split_digit($b);
        return _similar($a, $b) if $ta eq $tb;
        return $pa eq $pb ? 50 : 0;
    }
    return _similar($a, $b);
}

sub _cell { my ($row, $col) = @_; return $col <= @$row ? $row->[ $col - 1 ] : '' }

sub _norm_row {
    my ($row, $fields) = @_;
    return [ map { _normalize($_->[1], _cell($row, $_->[0])) } @$fields ];
}

sub _score {
    my ($na, $nb, $fields) = @_;
    my ($total, $wsum, @per) = (0, 0);
    for my $i (0 .. $#$fields) {
        my ($x, $y) = ($na->[$i], $nb->[$i]);
        if ($x eq '' || $y eq '') { push @per, undef; next }
        my $p = _points($fields->[$i][1], $x, $y);
        push @per, $p;
        $total += $p * $fields->[$i][2];
        $wsum += $fields->[$i][2];
    }
    return ($wsum ? int($total / $wsum) : 0, \@per);
}

sub _fmt_per {
    my ($cols, $per) = @_;
    return join ',', map { $cols->[$_] . ':' . (defined $per->[$_] ? $per->[$_] : '-') } 0 .. $#$cols;
}

sub score_pair {
    my ($a, $b, $spec) = @_;
    my $sp = _parse_spec($spec, { fields => 1 });
    my $f = $sp->{fields};
    my ($s, $per) = _score(_norm_row($a, $f), _norm_row($b, $f), $f);
    return { score => $s, fields => [ map { [ $f->[$_][0], $per->[$_] ] } 0 .. $#$f ] };
}

sub score_detail {
    my ($r) = @_;
    return _fmt_per([ map { $_->[0] } @{ $r->{fields} } ], [ map { $_->[1] } @{ $r->{fields} } ]);
}

sub score_to_string { my ($r) = @_; return $r->{score} . '|' . score_detail($r) }

sub _block_key {
    my ($kind, $v, $n) = @_;
    my $nv = _normalize($kind, $v);
    return undef if $nv eq '';
    return $kind eq 'phone' ? (length $nv > $n ? substr($nv, -$n) : $nv) : substr($nv, 0, $n);
}

sub _candidates {
    my ($rows, $sp) = @_;
    my $n = @$rows;
    my $msg = '比べる組の数が max_pairs を超えています';
    if (!@{ $sp->{block} }) {
        _bad($msg, HikariKit::Doitsu::ErrorCodes::TOO_MANY_PAIRS) if $n * ($n - 1) / 2 > $sp->{max_pairs};
        return [ map { my $i = $_; map { [ $i, $_ ] } $i + 1 .. $n - 1 } 0 .. $n - 1 ];
    }
    my %pairs;
    my $count = 0;
    for my $blk (@{ $sp->{block} }) {
        my ($col, $kind, $ln) = @$blk;
        my %buckets;
        for my $i (0 .. $n - 1) {
            my $k = _block_key($kind, _cell($rows->[$i], $col), $ln);
            push @{ $buckets{$k} }, $i if defined $k;
        }
        for my $idx (values %buckets) {
            for my $x (0 .. $#$idx) {
                for my $y ($x + 1 .. $#$idx) {
                    my $key = "$idx->[$x],$idx->[$y]";
                    next if exists $pairs{$key};
                    $pairs{$key} = [ $idx->[$x], $idx->[$y] ];
                    _bad($msg, HikariKit::Doitsu::ErrorCodes::TOO_MANY_PAIRS) if ++$count > $sp->{max_pairs};
                }
            }
        }
    }
    return [ sort { $a->[0] <=> $b->[0] || $a->[1] <=> $b->[1] } values %pairs ];
}

sub _prepare {
    my ($rows, $spec) = @_;
    my $sp = _parse_spec($spec, { fields => 1, threshold => 1, block => 1, max_pairs => 1 });
    if (@$rows) {
        my $w = 0;
        for my $r (@$rows) { $w = @$r if @$r > $w }
        for my $c ((map { $_->[0] } @{ $sp->{fields} }), (map { $_->[0] } @{ $sp->{block} })) {
            _bad('列の番号が表の幅を超えています', HikariKit::Doitsu::ErrorCodes::COLUMN_BEYOND_WIDTH) if $c > $w;
        }
    }
    my $fields = $sp->{fields};
    my @norms = map { _norm_row($_, $fields) } @$rows;
    my @edges;
    for my $p (@{ _candidates($rows, $sp) }) {
        my ($i, $j) = @$p;
        my ($s, $per) = _score($norms[$i], $norms[$j], $fields);
        push @edges, [ $i, $j, $s, $per ] if $s >= $sp->{threshold};
    }
    return ($sp, \@norms, \@edges);
}

sub cluster_group {
    my ($rows, $spec) = @_;
    my ($sp, $norms, $edges) = _prepare($rows, $spec);
    my $n = @$rows;
    my @parent = (0 .. $n - 1);
    my $find = sub {
        my ($x) = @_;
        while ($parent[$x] != $x) {
            $parent[$x] = $parent[ $parent[$x] ];
            $x = $parent[$x];
        }
        return $x;
    };
    my @best;
    for my $e (@$edges) {
        my ($i, $j, $s) = @$e;
        my ($ri, $rj) = ($find->($i), $find->($j));
        if ($ri != $rj) {
            if ($ri < $rj) { $parent[$rj] = $ri } else { $parent[$ri] = $rj }
        }
        for my $ab ([ $i, $j ], [ $j, $i ]) {
            my ($a, $b) = @$ab;
            $best[$a] = [ $s, $b ]
                if !defined $best[$a] || $s > $best[$a][0] || ($s == $best[$a][0] && $b < $best[$a][1]);
        }
    }
    my @out;
    for my $i (0 .. $n - 1) {
        my $rep = $find->($i);
        my $rs = $rep == $i ? 100 : (_score($norms->[$i], $norms->[$rep], $sp->{fields}))[0];
        my ($partner, $ps) = defined $best[$i] ? ($best[$i][1] + 1, $best[$i][0]) : (0, 0);
        push @out, {
            index => $i + 1, cluster => $rep + 1, representative => $rep + 1,
            representative_score => $rs, partner => $partner, partner_score => $ps,
        };
    }
    return \@out;
}

sub group_to_list {
    my ($r) = @_;
    return [ map { "$r->{$_}" } qw(index cluster representative representative_score partner partner_score) ];
}

sub cluster_pairs {
    my ($rows, $spec) = @_;
    my ($sp, undef, $edges) = _prepare($rows, $spec);
    my $cols = [ map { $_->[0] } @{ $sp->{fields} } ];
    return [ map { { a => $_->[0] + 1, b => $_->[1] + 1, score => $_->[2], detail => _fmt_per($cols, $_->[3]) } } @$edges ];
}

sub pair_to_list {
    my ($r) = @_;
    return [ "$r->{a}", "$r->{b}", "$r->{score}", $r->{detail} ];
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Doitsu',
    cluster_group => [HikariKit::Doitsu::ErrorCodes::LOOK_CLUSTER_GROUP, HikariKit::Doitsu::ErrorCodes::LOOK_CLUSTER_GROUP_T],
    cluster_pairs => [HikariKit::Doitsu::ErrorCodes::LOOK_CLUSTER_PAIRS, HikariKit::Doitsu::ErrorCodes::LOOK_CLUSTER_PAIRS_T],
    score_pair => [HikariKit::Doitsu::ErrorCodes::LOOK_SCORE_PAIR, HikariKit::Doitsu::ErrorCodes::LOOK_SCORE_PAIR_T],
);

1;
