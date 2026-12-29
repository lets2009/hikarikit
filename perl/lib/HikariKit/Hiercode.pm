package HikariKit::Hiercode;
# 階層コード（hiercode.code.*）。コードの定義は spec（widths・sep・pad・chars）。Python 版 hikarikit/hiercode の Perl 版。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::ComErrorCodes;
use HikariKit::Hiercode::ErrorCodes;
use utf8;
use HikariKit::Bizcore qw(invalid range_error parse_spec spec_int);
use HikariKit::Bizcore::Scaled qw(need_list need_rows);
use HikariKit::Tree;

my %SEPS = map { $_ => 1 } ('', '-', '.', '/', '_', ':');
use constant { LEVEL_MAX => 8, WIDTH_MAX => 6, TOTAL_MAX => 24 };
my $ALNUM = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

sub _cfg {
    my ($spec) = @_;
    my $sp = parse_spec($spec, [qw(widths sep pad chars)], ['widths']);
    my %c;
    my @ws = $sp->{widths} eq q() ? (q()) : split(/,/, $sp->{widths}, -1);
    invalid('widths', 'widths の書き方が不正です', HikariKit::Hiercode::ErrorCodes::BAD_WIDTHS) if (grep { !/\A[0-9]\z/ } @ws) || @ws > LEVEL_MAX;
    $c{w} = [ map { 0 + $_ } @ws ];
    my ($mn, $mx, $sum) = ($c{w}[0], $c{w}[0], 0);
    for my $w (@{ $c{w} }) { $mn = $w if $w < $mn; $mx = $w if $w > $mx; $sum += $w }
    invalid('widths', 'widths の範囲が不正です', HikariKit::Hiercode::ErrorCodes::BAD_WIDTHS) if $mn < 1 || $mx > WIDTH_MAX || $sum > TOTAL_MAX;
    $c{sep} = exists $sp->{sep} ? $sp->{sep} : '';
    invalid('sep', 'sep が不正です', HikariKit::Hiercode::ErrorCodes::BAD_SEP) unless $SEPS{ $c{sep} };
    $c{pad} = spec_int($sp, 'pad', 0, 1, [0]);
    my $ch = exists $sp->{chars} ? $sp->{chars} : 'digit';
    invalid('chars', 'chars は digit か alnum です', HikariKit::Hiercode::ErrorCodes::BAD_CHARS) if $ch ne 'digit' && $ch ne 'alnum';
    $c{alnum} = $ch eq 'alnum' ? 1 : 0;
    $c{K} = scalar @{ $c{w} };
    return \%c;
}

sub _okseg {
    my ($s, $w, $c) = @_;
    return 0 if length($s) != $w;
    return ($c->{alnum} ? $s =~ /\A[0-9A-Z]*\z/ : $s =~ /\A[0-9]*\z/) ? 1 : 0;
}

# コード → 段ごとの文字列の配列。誤りは !INVALID
sub _parse_code {
    my ($code, $c) = @_;
    invalid(undef, 'コードが空です', HikariKit::Hiercode::ErrorCodes::CODE_EMPTY) if $code eq '';
    my @parts;
    if ($c->{sep} ne '') {
        @parts = split /\Q$c->{sep}\E/, $code, -1;
    } else {
        my $n = length $code;
        my $tot = 0;
        my @cuts;
        for my $w (@{ $c->{w} }) { $tot += $w; push @cuts, $tot }
        my $L;
        if ($c->{pad} == 1) {
            invalid(undef, 'コードの長さが不正です', HikariKit::Hiercode::ErrorCodes::BAD_CODE_LENGTH) if $n != $tot;
            $L = $c->{K};
        } else {
            my ($ix) = grep { $cuts[$_] == $n } 0 .. $#cuts;
            invalid(undef, 'コードの長さが不正です', HikariKit::Hiercode::ErrorCodes::BAD_CODE_LENGTH) unless defined $ix;
            $L = $ix + 1;
        }
        my $pos = 0;
        for my $i (0 .. $L - 1) {
            push @parts, substr($code, $pos, $c->{w}[$i]);
            $pos += $c->{w}[$i];
        }
    }
    if ($c->{pad} == 1) {
        invalid(undef, '段の数が不正です', HikariKit::Hiercode::ErrorCodes::BAD_LEVEL_COUNT) if @parts != $c->{K};
    } elsif (@parts > $c->{K}) {
        invalid(undef, '段の数が不正です', HikariKit::Hiercode::ErrorCodes::BAD_LEVEL_COUNT);
    }
    for my $i (0 .. $#parts) {
        invalid(undef, '段の書き方が不正です', HikariKit::Hiercode::ErrorCodes::BAD_SEGMENT) unless _okseg($parts[$i], $c->{w}[$i], $c);
    }
    my @zero = map { '0' x $_ } @{ $c->{w} };
    my @segs = @parts;
    if ($c->{pad} == 1) {
        pop @segs while @segs && $segs[-1] eq $zero[$#segs];
    }
    invalid(undef, 'コードが全部 0 です', HikariKit::Hiercode::ErrorCodes::ZERO_SEGMENT) unless @segs;
    for my $i (0 .. $#segs) {
        invalid(undef, '段が 0 です', HikariKit::Hiercode::ErrorCodes::ZERO_SEGMENT) if $segs[$i] eq $zero[$i];
    }
    return \@segs;
}

sub _fmt_code {
    my ($segs, $c) = @_;
    my @parts = @$segs;
    if ($c->{pad} == 1) {
        push @parts, '0' x $c->{w}[$_] for scalar(@parts) .. $c->{K} - 1;
    }
    return join $c->{sep}, @parts;
}

sub _segval {
    my ($s, $c) = @_;
    return 0 + $s unless $c->{alnum};
    my $v = 0;
    $v = $v * 36 + index($ALNUM, $_) for split //, $s;
    return $v;
}

sub _segstr {
    my ($v, $w, $c) = @_;
    invalid(undef, '段の番号は 1 以上です') if $v < 1;
    my $s;
    if ($c->{alnum}) {
        my @digs;
        my $x = $v;
        while ($x) {
            push @digs, substr($ALNUM, $x % 36, 1);
            $x = int($x / 36);
        }
        $s = join '', reverse @digs;
    } else {
        $s = '' . $v;
    }
    range_error('段の桁数に入りません', HikariKit::Hiercode::ErrorCodes::SEGMENT_OVERFLOW) if length($s) > $w;
    return ('0' x ($w - length $s)) . $s;
}

# 段ごとの文字列の配列どうしの並び（Python のリストの比べ方）
sub _cmp_segs {
    my ($x, $y) = @_;
    my $n = @$x < @$y ? @$x : @$y;
    for my $i (0 .. $n - 1) {
        my $r = $x->[$i] cmp $y->[$i];
        return $r if $r;
    }
    return @$x <=> @$y;
}

sub validate {
    my ($code, $spec) = @_;
    my $c = _cfg($spec);
    my $ok = eval { _parse_code($code, $c); 1 };
    return 1 if $ok;
    my $e = $@;
    return 0 if ref $e && $e->isa('HikariKit::Error') && $e->kind eq 'INVALID' && !defined $e->where;
    die $e;
}

sub level {
    my ($code, $spec) = @_;
    my $c = _cfg($spec);
    return scalar @{ _parse_code($code, $c) };
}

sub segments {
    my ($code, $spec) = @_;
    my $c = _cfg($spec);
    return _parse_code($code, $c);
}

sub join_ {
    my ($segments, $spec) = @_;
    my $c = _cfg($spec);
    my $segs = need_list($segments);
    invalid(undef, '段の数が不正です', HikariKit::Hiercode::ErrorCodes::BAD_LEVEL_COUNT) if !@$segs || @$segs > $c->{K};
    for my $i (0 .. $#$segs) {
        my $s = $segs->[$i];
        invalid(undef, '段の書き方が不正です', HikariKit::Hiercode::ErrorCodes::BAD_SEGMENT) if !_okseg($s, $c->{w}[$i], $c) || $s eq '0' x $c->{w}[$i];
    }
    return _fmt_code($segs, $c);
}

sub parent {
    my ($code, $spec) = @_;
    my $c = _cfg($spec);
    my $segs = _parse_code($code, $c);
    return undef if @$segs == 1;
    return _fmt_code([ @{$segs}[0 .. $#$segs - 1] ], $c);
}

sub ancestors {
    my ($code, $spec) = @_;
    my $c = _cfg($spec);
    my $segs = _parse_code($code, $c);
    return [ map { _fmt_code([ @{$segs}[0 .. $_ - 1] ], $c) } reverse 1 .. $#$segs ];
}

sub is_ancestor {
    my ($a, $b, $spec) = @_;
    my $c = _cfg($spec);
    my ($sa, $sb) = (_parse_code($a, $c), _parse_code($b, $c));
    return 0 unless @$sa < @$sb;
    for my $i (0 .. $#$sa) { return 0 if $sa->[$i] ne $sb->[$i] }
    return 1;
}

sub sort_ {
    my ($codes, $spec) = @_;
    my $c = _cfg($spec);
    my $cs = need_list($codes);
    my @keyed = map { [ _parse_code($cs->[$_], $c), $_, $cs->[$_] ] } 0 .. $#$cs;
    @keyed = sort { _cmp_segs($a->[0], $b->[0]) || $a->[1] <=> $b->[1] } @keyed;
    return [ map { $_->[2] } @keyed ];
}

sub to_table {
    my ($codes, $spec) = @_;
    my $c = _cfg($spec);
    my $cs = need_list($codes);
    my @out;
    for my $x (@$cs) {
        my $segs = _parse_code($x, $c);
        push @out, [ $x, @$segs > 1 ? _fmt_code([ @{$segs}[0 .. $#$segs - 1] ], $c) : '' ];
    }
    return \@out;
}

sub from_table {
    my ($table, $spec) = @_;
    my $c = _cfg($spec);
    my $t = HikariKit::Tree::Load::load(need_rows($table));
    my (@out, @stack);
    for (my $i = $#{ $t->{roots} }; $i >= 0; $i--) {
        push @stack, [ $t->{roots}[$i], $i + 1, [] ];
    }
    while (@stack) {
        my ($k, $no, $psegs) = @{ pop @stack };
        my $L = @$psegs + 1;
        range_error('段の数が多すぎます', HikariKit::Hiercode::ErrorCodes::TOO_MANY_LEVELS) if $L > $c->{K};
        my $segs = [ @$psegs, _segstr($no, $c->{w}[$L - 1], $c) ];
        push @out, [ $k, _fmt_code($segs, $c) ];
        my $ch = $t->{kids}{$k};
        for (my $i = $#$ch; $i >= 0; $i--) {
            push @stack, [ $ch->[$i], $i + 1, $segs ];
        }
    }
    return \@out;
}

sub next_sibling {
    my ($codes, $parent, $spec, $fill) = @_;
    my $c = _cfg($spec);
    invalid(undef, 'fill は 0 か 1 です', HikariKit::ComErrorCodes::BAD_ENUM) if $fill < 0 || $fill > 1;
    my @cs = map { _parse_code($_, $c) } @{ need_list($codes) };
    my $psegs = $parent eq '' ? [] : _parse_code($parent, $c);
    my $L = @$psegs + 1;
    range_error('段の数が多すぎます', HikariKit::Hiercode::ErrorCodes::TOO_MANY_LEVELS) if $L > $c->{K};
    my %used;
    for my $s (@cs) {
        next unless @$s == $L;
        my $same = 1;
        for my $i (0 .. $L - 2) { if ($s->[$i] ne $psegs->[$i]) { $same = 0; last } }
        $used{ _segval($s->[-1], $c) } = 1 if $same;
    }
    my $v;
    if ($fill == 0) {
        my $mx = 0;
        for my $u (keys %used) { $mx = $u if $u > $mx }
        $v = $mx + 1;
    } else {
        $v = 1;
        $v++ while $used{$v};
    }
    return _fmt_code([ @$psegs, _segstr($v, $c->{w}[$L - 1], $c) ], $c);
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Hiercode',
    ancestors => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_ANCESTORS, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_ANCESTORS_T],
    from_table => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_FROM_TABLE, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_FROM_TABLE_T],
    is_ancestor => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_IS_ANCESTOR, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_IS_ANCESTOR_T],
    join_ => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_JOIN, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_JOIN_T],
    level => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_LEVEL, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_LEVEL_T],
    next_sibling => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_NEXT_SIBLING, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_NEXT_SIBLING_T],
    parent => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_PARENT, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_PARENT_T],
    segments => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_SEGMENTS, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_SEGMENTS_T],
    sort_ => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_SORT, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_SORT_T],
    to_table => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_TO_TABLE, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_TO_TABLE_T],
    validate => [HikariKit::Hiercode::ErrorCodes::LOOK_CODE_VALIDATE, HikariKit::Hiercode::ErrorCodes::LOOK_CODE_VALIDATE_T],
);

1;
