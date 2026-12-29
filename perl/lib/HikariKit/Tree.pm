package HikariKit::Tree::Load;
# 親子の表の読み込み（Tree と Hiercode が使う内部の部品）。再帰を使わない。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Tree::ErrorCodes;
use utf8;
use HikariKit::Bizcore qw(invalid);

# 親子の表 `子|親|…` を読む。tolerant なら重複・循環があっても読む（診断用）。
# 重複した id は最初の行を採る。親が表に無い行は orphans に入れ、根として扱う。
sub load {
    my ($rows, $tolerant) = @_;
    my %t = (ids => [], row => {}, dups => {}, rawpar => {}, par => {}, orphans => [], kids => {}, roots => []);
    for my $r (@$rows) {
        invalid(undef, '行の形が不正です（子|親|…）', HikariKit::Tree::ErrorCodes::BAD_ROW) if @$r < 2 || $r->[0] eq '';
    }
    for my $r (@$rows) {
        my $k = $r->[0];
        if (exists $t{row}{$k}) {
            $t{dups}{$k} = ($t{dups}{$k} // 1) + 1;
            next;
        }
        $t{row}{$k} = $r;
        push @{ $t{ids} }, $k;
        $t{rawpar}{$k} = $r->[1];
    }
    for my $k (@{ $t{ids} }) {
        my $p = $t{rawpar}{$k};
        if ($p eq '') { $t{par}{$k} = undef }
        elsif (exists $t{row}{$p}) { $t{par}{$k} = $p }
        else { $t{par}{$k} = undef; push @{ $t{orphans} }, $k }
    }
    $t{cyc} = cycle_set($t{ids}, $t{par});
    invalid(undef, 'id の重複か循環があります', HikariKit::Tree::ErrorCodes::DUP_OR_CYCLE) if !$tolerant && (%{ $t{dups} } || %{ $t{cyc} });
    $t{kids}{$_} = [] for @{ $t{ids} };
    for my $k (@{ $t{ids} }) {
        my $p = $t{par}{$k};
        if (!defined $p) { push @{ $t{roots} }, $k }
        else { push @{ $t{kids}{$p} }, $k }
    }
    return \%t;
}

# 親をたどる辺でできる循環に含まれる id の集合（ハッシュ）
sub cycle_set {
    my ($ids, $par) = @_;
    my (%state, %cyc);
    for my $s (@$ids) {
        next if exists $state{$s};
        my @path;
        my $u = $s;
        while (defined $u && !exists $state{$u}) {
            $state{$u} = 1;
            push @path, $u;
            $u = $par->{$u};
        }
        if (defined $u && ($state{$u} // 0) == 1) {
            my $j = 0;
            $j++ while $path[$j] ne $u;
            $cyc{$_} = 1 for @path[$j .. $#path];
        }
        $state{$_} = 2 for @path;
    }
    return \%cyc;
}

package HikariKit::Tree;
# 親子の表（tree.tree.*）。表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。
use strict;
use warnings;
use utf8;
use Math::BigInt;
use HikariKit::Bizcore qw(invalid range_error big);
use HikariKit::Bizcore::Scaled qw(ck fmt_dec need_rows parse_dec rescale);

use constant OUTLINE_CHARS => 10000000;    # dfs_order の番号の長さの合計の上限

sub _sorted_kids {
    my ($t, $sort) = @_;
    return ($t->{roots}, $t->{kids}) if $sort == 0;
    my %k = map { $_ => [ sort @{ $t->{kids}{$_} } ] } keys %{ $t->{kids} };
    return ([ sort @{ $t->{roots} } ], \%k);
}

# [[id, 深さ（根が 1）, 番号 '1.2.3' か undef]] を深さ優先（先に親）で返す
sub _preorder {
    my ($t, $sort, $nums) = @_;
    $sort //= 0;
    my ($roots, $kids) = _sorted_kids($t, $sort);
    my (@out, @stack);
    my $used = 0;
    for (my $i = $#$roots; $i >= 0; $i--) {
        push @stack, [ $roots->[$i], 1, $nums ? '' . ($i + 1) : undef ];
    }
    while (@stack) {
        my ($k, $dep, $num) = @{ pop @stack };
        push @out, [ $k, $dep, $num ];
        my $ch = $kids->{$k};
        for (my $i = $#$ch; $i >= 0; $i--) {
            my $nn;
            if ($nums) {
                $nn = $num . '.' . ($i + 1);
                $used += length $nn;
                range_error('番号が長すぎます', HikariKit::Tree::ErrorCodes::OUTLINE_TOO_LONG) if $used > OUTLINE_CHARS;
            }
            push @stack, [ $ch->[$i], $dep + 1, $nn ];
        }
    }
    return \@out;
}

sub _need {
    my ($t, $k) = @_;
    invalid(undef, '表に無い id です', HikariKit::Tree::ErrorCodes::UNKNOWN_ID) unless exists $t->{row}{$k};
}

sub _tree { return HikariKit::Tree::Load::load(need_rows($_[0])) }

# k の子孫（k を含まない）を深さ優先で
sub _descend {
    my ($t, $k) = @_;
    my @out;
    my @stack = reverse @{ $t->{kids}{$k} };
    while (@stack) {
        my $u = pop @stack;
        push @out, $u;
        push @stack, reverse @{ $t->{kids}{$u} };
    }
    return @out;
}

sub _up {
    my ($t, $k) = @_;
    my @out;
    my $p = $t->{par}{$k};
    while (defined $p) {
        push @out, $p;
        $p = $t->{par}{$p};
    }
    return @out;
}

sub _need01 {
    invalid(undef, '0 か 1 です', HikariKit::ComErrorCodes::BAD_ENUM) if $_[0] < 0 || $_[0] > 1;
    return $_[0];
}

sub check {
    my ($table) = @_;
    my $t = HikariKit::Tree::Load::load(need_rows($table), 1);
    my @out;
    for my $k (@{ $t->{ids} }) { push @out, [ 'DUPLICATE', $k, '' . $t->{dups}{$k} ] if exists $t->{dups}{$k} }
    for my $k (@{ $t->{orphans} }) { push @out, [ 'ORPHAN', $k, $t->{rawpar}{$k} ] }
    for my $k (@{ $t->{ids} }) { push @out, [ 'CYCLE', $k, '' ] if exists $t->{cyc}{$k} }
    return \@out;
}

sub has_cycle {
    my $t = HikariKit::Tree::Load::load(need_rows($_[0]), 1);
    return %{ $t->{cyc} } ? 1 : 0;
}

sub cycle_members {
    my $t = HikariKit::Tree::Load::load(need_rows($_[0]), 1);
    return [ grep { exists $t->{cyc}{$_} } @{ $t->{ids} } ];
}

sub roots { return [ @{ _tree($_[0])->{roots} } ] }

sub orphans { return [ @{ _tree($_[0])->{orphans} } ] }

sub children {
    my ($table, $id) = @_;
    my $t = _tree($table);
    _need($t, $id);
    return [ @{ $t->{kids}{$id} } ];
}

sub descendants {
    my ($table, $id, $include_self) = @_;
    my $t = _tree($table);
    _need($t, $id);
    return [ ($include_self ? ($id) : ()), _descend($t, $id) ];
}

sub ancestors {
    my ($table, $id) = @_;
    my $t = _tree($table);
    _need($t, $id);
    return [ _up($t, $id) ];
}

sub path {
    my ($table, $id, $sep) = @_;
    my $t = _tree($table);
    _need($t, $id);
    my $label = sub {
        my $r = $t->{row}{ $_[0] };
        return @$r >= 3 && $r->[2] ne '' ? $r->[2] : $_[0];
    };
    my @chain = reverse(($id, _up($t, $id)));
    return join $sep, map { $label->($_) } @chain;
}

sub depth {
    my ($table, $id, $base) = @_;
    my $t = _tree($table);
    my $b = _need01($base);
    _need($t, $id);
    return scalar(my @u = _up($t, $id)) + $b;
}

sub is_leaf {
    my ($table, $id) = @_;
    my $t = _tree($table);
    _need($t, $id);
    return @{ $t->{kids}{$id} } ? 0 : 1;
}

sub leaves {
    my $t = _tree($_[0]);
    return [ grep { !@{ $t->{kids}{$_} } } map { $_->[0] } @{ _preorder($t) } ];
}

sub subtree_size {
    my ($table, $id) = @_;
    my $t = _tree($table);
    _need($t, $id);
    return 1 + scalar(my @d = _descend($t, $id));
}

sub is_descendant {
    my ($table, $id, $ancestor) = @_;
    my $t = _tree($table);
    _need($t, $id);
    _need($t, $ancestor);
    return (grep { $_ eq $ancestor } _up($t, $id)) ? 1 : 0;
}

sub lowest_common_ancestor {
    my ($table, $a, $b) = @_;
    my $t = _tree($table);
    _need($t, $a);
    _need($t, $b);
    my %sa = map { $_ => 1 } ($a, _up($t, $a));
    for my $k ($b, _up($t, $b)) {
        return $k if $sa{$k};
    }
    return undef;
}

sub would_cycle {
    my ($table, $id, $new_parent) = @_;
    my $t = _tree($table);
    _need($t, $id);
    return 0 if $new_parent eq '';
    _need($t, $new_parent);
    return ($new_parent eq $id || (grep { $_ eq $id } _up($t, $new_parent))) ? 1 : 0;
}

sub dfs_order {
    my ($table, $sort) = @_;
    my $t = _tree($table);
    my $s = _need01($sort);
    return [ map { [ $_->[2], $_->[0], '' . $_->[1] ] } @{ _preorder($t, $s, 1) } ];
}

sub rollup {
    my ($table, $agg) = @_;
    my $rows = need_rows($table);
    invalid(undef, '集計は 0〜3 です', HikariKit::ComErrorCodes::BAD_ENUM) if $agg < 0 || $agg > 3;
    my $t = HikariKit::Tree::Load::load($rows);
    my (%vals, @ps);
    for my $k (@{ $t->{ids} }) {
        my $r = $t->{row}{$k};
        push @ps, [ $k, parse_dec($r->[2]) ] if @$r >= 3 && $r->[2] ne '';
    }
    my $s = 0;
    for my $p (@ps) { $s = $p->[2] if $p->[2] > $s }
    $vals{ $_->[0] } = rescale($_->[1], $_->[2], $s) for @ps;
    my $order = _preorder($t);
    my (%cnt, %tot, %mx, %mn);
    for my $k (@{ $t->{ids} }) {
        $cnt{$k} = exists $vals{$k} ? 1 : 0;
        $tot{$k} = Math::BigInt->new(exists $vals{$k} ? $vals{$k} : 0);
        $mx{$k} = $mn{$k} = $vals{$k};
    }
    for my $e (reverse @$order) {
        my $k = $e->[0];
        my $p = $t->{par}{$k};
        next unless defined $p;
        $cnt{$p} += $cnt{$k};
        $tot{$p} = $tot{$p} + $tot{$k};
        $mx{$p} = $mx{$k} if defined $mx{$k} && (!defined $mx{$p} || $mx{$k} > $mx{$p});
        $mn{$p} = $mn{$k} if defined $mn{$k} && (!defined $mn{$p} || $mn{$k} < $mn{$p});
    }
    my @out;
    for my $e (@$order) {
        my $k = $e->[0];
        my $own = exists $vals{$k} ? fmt_dec($vals{$k}, $s) : '';
        my $tv;
        if ($agg == 0) { $tv = fmt_dec(ck($tot{$k}), $s) }
        elsif ($agg == 1) { $tv = '' . $cnt{$k} }
        elsif ($agg == 2) { $tv = defined $mx{$k} ? fmt_dec($mx{$k}, $s) : '' }
        else { $tv = defined $mn{$k} ? fmt_dec($mn{$k}, $s) : '' }
        push @out, [ $k, $own, $tv ];
    }
    return \@out;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Tree',
    ancestors => [HikariKit::Tree::ErrorCodes::LOOK_TREE_ANCESTORS, HikariKit::Tree::ErrorCodes::LOOK_TREE_ANCESTORS_T],
    check => [HikariKit::Tree::ErrorCodes::LOOK_TREE_CHECK, HikariKit::Tree::ErrorCodes::LOOK_TREE_CHECK_T],
    children => [HikariKit::Tree::ErrorCodes::LOOK_TREE_CHILDREN, HikariKit::Tree::ErrorCodes::LOOK_TREE_CHILDREN_T],
    cycle_members => [HikariKit::Tree::ErrorCodes::LOOK_TREE_CYCLE_MEMBERS, HikariKit::Tree::ErrorCodes::LOOK_TREE_CYCLE_MEMBERS_T],
    depth => [HikariKit::Tree::ErrorCodes::LOOK_TREE_DEPTH, HikariKit::Tree::ErrorCodes::LOOK_TREE_DEPTH_T],
    descendants => [HikariKit::Tree::ErrorCodes::LOOK_TREE_DESCENDANTS, HikariKit::Tree::ErrorCodes::LOOK_TREE_DESCENDANTS_T],
    dfs_order => [HikariKit::Tree::ErrorCodes::LOOK_TREE_DFS_ORDER, HikariKit::Tree::ErrorCodes::LOOK_TREE_DFS_ORDER_T],
    has_cycle => [HikariKit::Tree::ErrorCodes::LOOK_TREE_HAS_CYCLE, HikariKit::Tree::ErrorCodes::LOOK_TREE_HAS_CYCLE_T],
    is_descendant => [HikariKit::Tree::ErrorCodes::LOOK_TREE_IS_DESCENDANT, HikariKit::Tree::ErrorCodes::LOOK_TREE_IS_DESCENDANT_T],
    is_leaf => [HikariKit::Tree::ErrorCodes::LOOK_TREE_IS_LEAF, HikariKit::Tree::ErrorCodes::LOOK_TREE_IS_LEAF_T],
    leaves => [HikariKit::Tree::ErrorCodes::LOOK_TREE_LEAVES, HikariKit::Tree::ErrorCodes::LOOK_TREE_LEAVES_T],
    lowest_common_ancestor => [HikariKit::Tree::ErrorCodes::LOOK_TREE_LOWEST_COMMON_ANCESTOR, HikariKit::Tree::ErrorCodes::LOOK_TREE_LOWEST_COMMON_ANCESTOR_T],
    orphans => [HikariKit::Tree::ErrorCodes::LOOK_TREE_ORPHANS, HikariKit::Tree::ErrorCodes::LOOK_TREE_ORPHANS_T],
    path => [HikariKit::Tree::ErrorCodes::LOOK_TREE_PATH, HikariKit::Tree::ErrorCodes::LOOK_TREE_PATH_T],
    rollup => [HikariKit::Tree::ErrorCodes::LOOK_TREE_ROLLUP, HikariKit::Tree::ErrorCodes::LOOK_TREE_ROLLUP_T],
    roots => [HikariKit::Tree::ErrorCodes::LOOK_TREE_ROOTS, HikariKit::Tree::ErrorCodes::LOOK_TREE_ROOTS_T],
    subtree_size => [HikariKit::Tree::ErrorCodes::LOOK_TREE_SUBTREE_SIZE, HikariKit::Tree::ErrorCodes::LOOK_TREE_SUBTREE_SIZE_T],
    would_cycle => [HikariKit::Tree::ErrorCodes::LOOK_TREE_WOULD_CYCLE, HikariKit::Tree::ErrorCodes::LOOK_TREE_WOULD_CYCLE_T],
);

1;
