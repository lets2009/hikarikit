package HikariKit::Codemap;
# コード変換表（旧コード→新コード）: 適用・検査（空・重複・1 対多・循環・連鎖）・ひっくり返す・つなぐ。
# Python 版 hikarikit/codemap の Perl 版（説明書_データ移行モジュール.md）。表は「旧|新」の 2 列の行（足りない行は INVALID@map:行）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Codemap::ErrorCodes;
use HikariKit::ComErrorCodes;
use utf8;

use HikariKit::Bizcore qw(invalid range_error);
use HikariKit::Migrate qw(MAX_LIST at cell check_table fold_key need_col opt_int parse_opts strip try_hk);

my %REASONS = (1 => '旧コードが空です', 2 => '新コードが空です', 3 => '同じ行が重複しています',
    4 => '同じ旧コードに別の新コードがあります（1対多）', 5 => '旧コードと新コードが同じです',
    6 => '循環しています', 7 => '連鎖しています（新コードがさらに別のコードに変わります）');

sub _map_opts {
    my ($options, $allowed) = @_;
    my $o = parse_opts($options, $allowed);
    my %r = (
        missing => opt_int($o, 'missing', 0, 3, 0), dup => opt_int($o, 'dup', 0, 2, 0),
        fold => opt_int($o, 'fold', 0, 7, 0), header => opt_int($o, 'header', 0, 1, 0),
        blank => opt_int($o, 'blank', 0, 1, 0), unmatched => opt_int($o, 'unmatched', 0, 2, 0),
        default => $o->{default},
    );
    invalid('default', undef, HikariKit::Codemap::ErrorCodes::MISSING_DEFAULT) if $r{missing} == 3 && !defined $r{default};
    return \%r;
}

# [[行番号, 旧, 新], ...]
sub _load_map {
    my ($table, $header, $label) = @_;
    $label = 'map' unless defined $label;
    check_table($table);
    my @out;
    my $i = 0;
    for my $r (@$table) {
        $i++;
        next if $header && $i == 1;
        invalid("$label:$i", undef, HikariKit::Codemap::ErrorCodes::SHORT_MAP_ROW) if @$r < 2;
        push @out, [ $i, $r->[0], $r->[1] ];
    }
    return \@out;
}

# { キー => [新, ...] }
sub _index {
    my ($entries, $fold) = @_;
    my %idx;
    push @{ $idx{ fold_key($_->[1], $fold) } }, $_->[2] for @$entries;
    return \%idx;
}

sub _distinct { my %s; return scalar grep { !$s{$_}++ } @_ }

sub _lookup {
    my ($code, $idx, $o) = @_;
    return $code if $o->{blank} && strip($code) eq '';
    my $news = $idx->{ fold_key($code, $o->{fold}) };
    if (!defined $news) {
        my $m = $o->{missing};
        invalid(undef, undef, HikariKit::Codemap::ErrorCodes::CODE_NOT_FOUND) if $m == 0;
        return $code if $m == 1;
        return '' if $m == 2;
        return $o->{default};
    }
    if (_distinct(@$news) > 1) {
        invalid(undef, undef, HikariKit::Codemap::ErrorCodes::CONFLICTING_MAPPING) if $o->{dup} == 0;
        return $o->{dup} == 1 ? $news->[0] : $news->[-1];
    }
    return $news->[0];
}

# 辺 旧→新（空・自分自身は除く）。[[行, 旧キー, 新キー], ...]
sub _graph {
    my ($entries, $fold) = @_;
    my @out;
    for my $e (@$entries) {
        my ($i, $old, $new) = @$e;
        my ($a, $b) = (fold_key($old, $fold), fold_key($new, $fold));
        push @out, [ $i, $a, $b ] if strip($old) ne '' && strip($new) ne '' && $a ne $b;
    }
    return \@out;
}

# 強連結成分（Tarjan・再帰なし）。(ノード→成分番号, 成分ごとの要素数)
sub _scc {
    my ($edges) = @_;
    my %adj;
    for my $e (@$edges) {
        push @{ $adj{ $e->[1] } }, $e->[2];
        $adj{ $e->[2] } ||= [];
    }
    my (%index, %low, %onst, %comp, %sizes);
    my (@stack, $counter, $ncomp);
    ($counter, $ncomp) = (0, 0);
    for my $root (sort keys %adj) {
        next if exists $index{$root};
        my @work = ([ $root, 0 ]);
        $index{$root} = $low{$root} = $counter++;
        push @stack, $root;
        $onst{$root} = 1;
        while (@work) {
            my ($v, $pi) = @{ $work[-1] };
            if ($pi < @{ $adj{$v} }) {
                $work[-1] = [ $v, $pi + 1 ];
                my $w = $adj{$v}[$pi];
                if (!exists $index{$w}) {
                    $index{$w} = $low{$w} = $counter++;
                    push @stack, $w;
                    $onst{$w} = 1;
                    push @work, [ $w, 0 ];
                } elsif ($onst{$w}) {
                    $low{$v} = $index{$w} if $index{$w} < $low{$v};
                }
            } else {
                pop @work;
                if (@work) {
                    my $u = $work[-1][0];
                    $low{$u} = $low{$v} if $low{$v} < $low{$u};
                }
                if ($low{$v} == $index{$v}) {
                    my $n = 0;
                    while (1) {
                        my $w = pop @stack;
                        delete $onst{$w};
                        $comp{$w} = $ncomp;
                        $n++;
                        last if $w eq $v;
                    }
                    $sizes{$ncomp} = $n;
                    $ncomp++;
                }
            }
        }
    }
    return (\%comp, \%sizes);
}

sub map_normalize_key {
    my ($code, $fold) = @_;
    invalid(undef, undef, HikariKit::ComErrorCodes::BAD_ENUM) if $fold < 0 || $fold > 7;
    return fold_key($code, $fold);
}

my $APPLY_KEYS = [qw(missing default dup fold header blank)];

sub map_apply {
    my ($code, $mp, $options) = @_;
    my $o = _map_opts($options, $APPLY_KEYS);
    return _lookup($code, _index(_load_map($mp, $o->{header}), $o->{fold}), $o);
}

sub map_apply_all {
    my ($codes, $mp, $options) = @_;
    my $o = _map_opts($options, $APPLY_KEYS);
    range_error(undef, HikariKit::Codemap::ErrorCodes::LIST_TOO_LONG) if @$codes > MAX_LIST;
    my $idx = _index(_load_map($mp, $o->{header}), $o->{fold});
    my @out;
    my $i = 0;
    for my $c (@$codes) {
        $i++;
        my ($ok, $v) = try_hk(sub { _lookup($c, $idx, $o) });
        at($v, "$i") unless $ok;
        push @out, $v;
    }
    return \@out;
}

sub map_apply_column {
    my ($table, $col, $mp, $options) = @_;
    my $o = _map_opts($options, $APPLY_KEYS);
    need_col($col);
    my $idx = _index(_load_map($mp, 0), $o->{fold});
    check_table($table);
    my @out;
    my $ri = 0;
    for my $r (@$table) {
        $ri++;
        my @row = @$r;
        if (!($o->{header} && $ri == 1)) {
            my ($ok, $v) = try_hk(sub { _lookup(cell(\@row, $col), $idx, $o) });
            at($v, "$ri:$col") unless $ok;
            push @row, ('') x ($col - @row) if $col > @row;
            $row[ $col - 1 ] = $v;
        }
        push @out, \@row;
    }
    return \@out;
}

sub map_check {
    my ($mp, $options) = @_;
    my $o = _map_opts($options, [qw(fold header)]);
    my $ent = _load_map($mp, $o->{header});
    my $fold = $o->{fold};
    my (@problems, %seen, %news_of);
    for my $e (@$ent) {
        $news_of{ fold_key($e->[1], $fold) }{ fold_key($e->[2], $fold) } = 1;
    }
    my $edges = _graph($ent, $fold);
    my ($comp, $sizes) = _scc($edges);
    my %outgoing;
    $outgoing{ $_->[1] } = 1 for @$edges;
    for my $e (@$ent) {
        my ($i, $old, $new) = @$e;
        my ($ko, $kn) = (fold_key($old, $fold), fold_key($new, $fold));
        my ($blank_o, $blank_n) = (strip($old) eq '', strip($new) eq '');
        push @problems, [ $i, 1, $old, $new ] if $blank_o;
        push @problems, [ $i, 2, $old, $new ] if $blank_n;
        if (!$blank_o) {
            my $key = "$ko\0$kn";
            push @problems, [ $i, 3, $old, $new ] if exists $seen{$key};
            $seen{$key} = $i unless exists $seen{$key};
            push @problems, [ $i, 4, $old, $new ] if keys(%{ $news_of{$ko} }) > 1;
        }
        push @problems, [ $i, 5, $old, $new ] if !$blank_o && !$blank_n && $ko eq $kn;
        if (!$blank_o && !$blank_n && $ko ne $kn) {
            if ($sizes->{ $comp->{$ko} } >= 2 && $comp->{$ko} == $comp->{$kn}) { push @problems, [ $i, 6, $old, $new ] }
            elsif ($outgoing{$kn}) { push @problems, [ $i, 7, $old, $new ] }
        }
    }
    @problems = sort { $a->[0] <=> $b->[0] || $a->[1] <=> $b->[1] } @problems;
    return [ map { [ "$_->[0]", $_->[2], $_->[3], "$_->[1]", $REASONS{ $_->[1] } ] } @problems ];
}

sub map_find_cycles {
    my ($mp, $options) = @_;
    my $o = _map_opts($options, [qw(fold header)]);
    my $edges = _graph(_load_map($mp, $o->{header}), $o->{fold});
    my ($comp, $sizes) = _scc($edges);
    my %groups;
    for my $node (keys %$comp) {
        my $c = $comp->{$node};
        push @{ $groups{$c} }, $node if $sizes->{$c} >= 2;
    }
    my @ordered = sort { $a->[0] cmp $b->[0] } map { [ sort @$_ ] } values %groups;
    my @out;
    my $n = 0;
    for my $mem (@ordered) {
        $n++;
        push @out, [ "$n", $_ ] for @$mem;
    }
    return \@out;
}

sub map_many_to_one {
    my ($mp, $options) = @_;
    my $o = _map_opts($options, [qw(fold header)]);
    my %by_new;
    for my $e (@{ _load_map($mp, $o->{header}) }) { $by_new{ $e->[2] }{ fold_key($e->[1], $o->{fold}) } = 1 }
    my @out;
    for my $n (sort keys %by_new) {
        next unless keys(%{ $by_new{$n} }) >= 2;
        push @out, [ $n, $_ ] for sort keys %{ $by_new{$n} };
    }
    return \@out;
}

sub map_one_to_many {
    my ($mp, $options) = @_;
    my $o = _map_opts($options, [qw(fold header)]);
    my %by_old;
    for my $e (@{ _load_map($mp, $o->{header}) }) { $by_old{ fold_key($e->[1], $o->{fold}) }{ $e->[2] } = 1 }
    my @out;
    for my $k (sort keys %by_old) {
        next unless keys(%{ $by_old{$k} }) >= 2;
        push @out, [ $k, $_ ] for sort keys %{ $by_old{$k} };
    }
    return \@out;
}

sub map_invert {
    my ($mp, $options) = @_;
    my $o = _map_opts($options, [qw(dup header)]);
    my (@order, %olds);
    for my $e (@{ _load_map($mp, $o->{header}) }) {
        my ($i, $old, $new) = @$e;
        invalid("map:$i", undef, HikariKit::Codemap::ErrorCodes::BLANK_CODE_IN_MAP) if strip($old) eq '' || strip($new) eq '';
        if (!exists $olds{$new}) { $olds{$new} = []; push @order, $new }
        if (!grep { $_ eq $old } @{ $olds{$new} }) {
            push @{ $olds{$new} }, $old;
            invalid("map:$i", undef, HikariKit::Codemap::ErrorCodes::CONFLICTING_MAPPING) if @{ $olds{$new} } > 1 && $o->{dup} == 0;
        }
    }
    return [ map { [ $_, $o->{dup} != 2 ? $olds{$_}[0] : $olds{$_}[-1] ] } @order ];
}

sub map_unmapped {
    my ($codes, $mp, $options) = @_;
    my $o = _map_opts($options, [qw(fold header)]);
    range_error(undef, HikariKit::Codemap::ErrorCodes::LIST_TOO_LONG) if @$codes > MAX_LIST;
    my %keys = map { fold_key($_->[1], $o->{fold}) => 1 } @{ _load_map($mp, $o->{header}) };
    my (@out, %seen);
    for my $c (@$codes) {
        my $k = fold_key($c, $o->{fold});
        if (!$keys{$k} && !$seen{$k}) { $seen{$k} = 1; push @out, $k }
    }
    return \@out;
}

sub map_unused {
    my ($codes, $mp, $options) = @_;
    my $o = _map_opts($options, [qw(fold header)]);
    range_error(undef, HikariKit::Codemap::ErrorCodes::LIST_TOO_LONG) if @$codes > MAX_LIST;
    my %used = map { fold_key($_, $o->{fold}) => 1 } @$codes;
    my (@out, %seen);
    for my $e (@{ _load_map($mp, $o->{header}) }) {
        my $k = fold_key($e->[1], $o->{fold});
        if (!$used{$k} && !$seen{$k}) { $seen{$k} = 1; push @out, $k }
    }
    return \@out;
}

sub map_compose {
    my ($a, $b, $options) = @_;
    my $o = _map_opts($options, [qw(unmatched dup fold)]);
    my $idx = _index(_load_map($b, 0, 'b'), $o->{fold});
    my @out;
    for my $e (@{ _load_map($a, 0, 'a') }) {
        my ($i, $old, $mid) = @$e;
        my $news = $idx->{ fold_key($mid, $o->{fold}) };
        if (!defined $news) {
            next if $o->{unmatched} == 0;
            if ($o->{unmatched} == 1) { push @out, [ $old, $mid ]; next }
            invalid("a:$i", undef, HikariKit::Codemap::ErrorCodes::UNMATCHED_MIDDLE);
        }
        if (_distinct(@$news) > 1) {
            invalid("a:$i", undef, HikariKit::Codemap::ErrorCodes::CONFLICTING_MAPPING) if $o->{dup} == 0;
            push @out, [ $old, $o->{dup} == 1 ? $news->[0] : $news->[-1] ];
        } else {
            push @out, [ $old, $news->[0] ];
        }
    }
    return \@out;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Codemap',
    map_apply => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_APPLY, HikariKit::Codemap::ErrorCodes::LOOK_MAP_APPLY_T],
    map_apply_all => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_APPLY_ALL, HikariKit::Codemap::ErrorCodes::LOOK_MAP_APPLY_ALL_T],
    map_apply_column => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_APPLY_COLUMN, HikariKit::Codemap::ErrorCodes::LOOK_MAP_APPLY_COLUMN_T],
    map_check => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_CHECK, HikariKit::Codemap::ErrorCodes::LOOK_MAP_CHECK_T],
    map_compose => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_COMPOSE, HikariKit::Codemap::ErrorCodes::LOOK_MAP_COMPOSE_T],
    map_find_cycles => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_FIND_CYCLES, HikariKit::Codemap::ErrorCodes::LOOK_MAP_FIND_CYCLES_T],
    map_invert => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_INVERT, HikariKit::Codemap::ErrorCodes::LOOK_MAP_INVERT_T],
    map_many_to_one => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_MANY_TO_ONE, HikariKit::Codemap::ErrorCodes::LOOK_MAP_MANY_TO_ONE_T],
    map_normalize_key => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_NORMALIZE_KEY, HikariKit::Codemap::ErrorCodes::LOOK_MAP_NORMALIZE_KEY_T],
    map_one_to_many => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_ONE_TO_MANY, HikariKit::Codemap::ErrorCodes::LOOK_MAP_ONE_TO_MANY_T],
    map_unmapped => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_UNMAPPED, HikariKit::Codemap::ErrorCodes::LOOK_MAP_UNMAPPED_T],
    map_unused => [HikariKit::Codemap::ErrorCodes::LOOK_MAP_UNUSED, HikariKit::Codemap::ErrorCodes::LOOK_MAP_UNUSED_T],
);

1;
