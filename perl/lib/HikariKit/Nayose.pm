package HikariKit::Nayose;
# 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。Java 版 Nayose と同じ仕様。
# 表は HikariKit::Nayose::Tables（tools/embed_nayose_perl.py が生成）。Unicode::Normalize は使わない。
# 入出力は内部文字列（decode 済み）。位置・長さは文字（コードポイント）で数える。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use utf8;

use HikariKit::Error;
use HikariKit::ComErrorCodes;
use HikariKit::Nayose::ErrorCodes;
use HikariKit::Nayose::Tables;

use constant {
    WIDTH => 1, COMPAT => 2, KANJI => 4, SPACE => 8, CASE => 16, HYPHEN => 32, SYMBOL => 64, KANA_LOOSE => 128,
    STANDARD => 63, LOOSE => 255,
    CORP_KEEP => 0, CORP_REMOVE => 1, CORP_UNIFY => 2,
    POSITION_NONE => 0, POSITION_FRONT => 1, POSITION_BACK => 2,
};

=head1 NAME

HikariKit::Nayose - 名寄せの正規化（ゆれをそろえる）

=head1 SYNOPSIS

    use utf8;
    use HikariKit::Nayose;
    print HikariKit::Nayose::normalize_text('ＡＢＣ　ａｂｃ', HikariKit::Nayose::STANDARD);   # ABCABC
    my $p = HikariKit::Nayose::company_parts('㈱サンプル');   # {type => 1, position => 1, body => 'サンプル'}
    print HikariKit::Nayose::normalize_company('(株)サンプル', HikariKit::Nayose::STANDARD, HikariKit::Nayose::CORP_UNIFY);

=head1 関数

C<normalize_text($s, $flags)>・C<normalize_company($s, $flags, $corp_mode)>・C<company_parts($s)>
（C<{type, position, body}> のハッシュリファレンス）・C<normalize_person($s, $flags)>・C<normalize_kana($s, $flags)>・
C<normalize_address($s, $flags)>・C<standard_kanji($s)>。C<$flags> が 0〜255 の外、C<$corp_mode> が 0〜2 の外
（または整数でない）ときは C<HikariKit::Error>（kind INVALID）。

=cut

my (%COMPAT, %WIDE, %NARROW, %COMPOSE, %KANJI, %KFIRST, %KSMALL, %KVOICE, %CORP_FORMAL);
my @VARIANTS;    # [文字列, 種類, 位置 'A'|'F'|'B']

sub _hexlist {
    my ($s) = @_;
    return () if $s eq '';
    return map { hex } split / /, $s;
}

sub _str { return join '', map { chr } @_ }

my %SYMBOLS = map { ord($_) => 1 } split //, '・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》';
my %HYPHENS = map { $_ => 1 } (0x2D, 0x2010 .. 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70, 0x2500, 0x2501, 0xFE58, 0xFE63);
my %SPACES  = map { $_ => 1 } (0x09 .. 0x0D, 0x20, 0xA0, 0x1680, 0x2000 .. 0x200A, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000);

for my $line (@HikariKit::Nayose::Tables::COMPAT) {
    my ($cp, $class, $to) = split /;/, $line, -1;
    $cp = hex $cp;
    my @to = _hexlist($to);
    if    ($class eq 'wide')    { $WIDE{$cp} = $to[0] }
    elsif ($class eq 'narrow')  { $NARROW{$cp} = $to[0] }
    elsif ($class eq 'compose') { $COMPOSE{"$to[0],$to[1]"} = $cp }
    else                        { $COMPAT{$cp} = \@to }
}
for my $line (@HikariKit::Nayose::Tables::KANJI) {
    my ($o, $n) = split /;/, $line;
    $KANJI{hex $o} = hex $n;
}
for my $line (@HikariKit::Nayose::Tables::KANA) {
    my ($step, $f, $t) = split /;/, $line;
    my $m = $step eq 'first' ? \%KFIRST : $step eq 'small' ? \%KSMALL : \%KVOICE;
    $m->{hex $f} = hex $t;
}

sub _checkflags {
    my ($f) = @_;
    HikariKit::Error->throw(kind => 'INVALID', message => 'flags は 0〜255', error_code => HikariKit::Nayose::ErrorCodes::BAD_FLAGS)
        unless defined $f && $f =~ /\A-?[0-9]+\z/ && $f >= 0 && $f <= 255;
}

sub _is_kana {
    my ($c) = @_;
    return ($c >= 0x3041 && $c <= 0x3096) || ($c >= 0x309D && $c <= 0x309F) || ($c >= 0x30A1 && $c <= 0x30FA)
        || ($c >= 0x30FC && $c <= 0x30FF) || ($c >= 0x31F0 && $c <= 0x31FF) || ($c >= 0xFF66 && $c <= 0xFF9F);
}

sub _is_kanji {
    my ($c) = @_;
    return ($c >= 0x3400 && $c <= 0x4DBF) || ($c >= 0x4E00 && $c <= 0x9FFF) || ($c >= 0xF900 && $c <= 0xFAFF)
        || ($c >= 0x20000 && $c <= 0x2FA1F) || $c == 0x3005;
}

# ---------------------------------------------------------------- normalize_text（コードポイントの配列で処理）

sub _compat { return map { $COMPAT{$_} ? @{ $COMPAT{$_} } : $_ } @_ }

sub _width {
    my @out;
    for my $c (@_) {
        if (exists $WIDE{$c}) { push @out, $WIDE{$c}; next }
        if (!exists $NARROW{$c}) { push @out, $c; next }
        if ($c == 0xFF9E || $c == 0xFF9F) {
            my $mark = $c == 0xFF9E ? 0x3099 : 0x309A;
            if (@out) {
                my $comp = $COMPOSE{"$out[-1],$mark"};
                if (defined $comp) { $out[-1] = $comp; next }
            }
        }
        push @out, $NARROW{$c};
    }
    return @out;
}

sub _kanji { return map { exists $KANJI{$_} ? $KANJI{$_} : $_ } @_ }

sub _hyphen {
    my @out;
    for my $c (@_) {
        if ($HYPHENS{$c}) { push @out, (@out && _is_kana($out[-1])) ? 0x30FC : 0x2D }
        else              { push @out, $c }
    }
    return @out;
}

sub _loose_one {
    my ($c) = @_;
    my $hira = ($c >= 0x3041 && $c <= 0x3096) || $c == 0x309D || $c == 0x309E;
    $c += 0x60 if $hira;
    $c = $KFIRST{$c} if exists $KFIRST{$c};
    $c = $KSMALL{$c} if exists $KSMALL{$c};
    $c = $KVOICE{$c} if exists $KVOICE{$c};
    $c -= 0x60 if $hira;
    return $c;
}

sub _loose { return map { _loose_one($_) } grep { !($_ == 0x30FC || ($_ >= 0x3099 && $_ <= 0x309C)) } @_ }

sub _upper { return map { (($_ >= 0x61 && $_ <= 0x7A) || ($_ >= 0xFF41 && $_ <= 0xFF5A)) ? $_ - 0x20 : $_ } @_ }

sub _normalize_cps {
    my ($flags, @c) = @_;
    @c = _compat(@c)                      if $flags & COMPAT;
    @c = _width(@c)                       if $flags & WIDTH;
    @c = _kanji(@c)                       if $flags & KANJI;
    @c = _hyphen(@c)                      if $flags & HYPHEN;
    @c = _loose(@c)                       if $flags & KANA_LOOSE;
    @c = grep { !$SYMBOLS{$_} } @c        if $flags & SYMBOL;
    @c = grep { !$SPACES{$_} } @c         if $flags & SPACE;
    @c = _upper(@c)                       if $flags & CASE;
    return @c;
}

sub _trim {
    my @c = @_;
    shift @c while @c && $SPACES{ $c[0] };
    pop @c   while @c && $SPACES{ $c[-1] };
    return @c;
}

sub normalize_text {
    my ($s, $flags) = @_;
    _checkflags($flags);
    return _str(_normalize_cps($flags, map { ord } split //, $s));
}

sub standard_kanji {
    my ($s) = @_;
    return _str(_kanji(map { ord } split //, $s));
}

# ---------------------------------------------------------------- 会社・法人

for my $line (@HikariKit::Nayose::Tables::CORP) {
    my ($id, $formal, $short, $zengin) = split /;/, $line, -1;
    my @formal = _hexlist($formal);
    $CORP_FORMAL{$id} = _str(@formal);
    my @add = ([ _str(@formal), 'A' ]);
    for my $sh (grep { length } split /\|/, $short) {
        push @add, [ '(' . _str(_hexlist($sh)) . ')', 'A' ];
    }
    if (length $zengin) {
        my $z = _str(_hexlist($zengin));
        push @add, [ $z . ')', 'F' ], [ '(' . $z, 'B' ];
    }
    for my $v (@add) {
        push @VARIANTS, [ _str(_normalize_cps(COMPAT | WIDTH | KANJI, map { ord } split //, $v->[0])), $id + 0, $v->[1] ];
    }
}

sub company_parts {
    my ($s) = @_;
    my $d = _str(_trim(_normalize_cps(COMPAT | WIDTH | KANJI, map { ord } split //, $s)));
    my ($best_len, $best_id) = (-1, 0);
    for my $v (@VARIANTS) {
        next unless $v->[2] eq 'A' || $v->[2] eq 'F';
        my $len = length $v->[0];
        next unless $len <= length $d && substr($d, 0, $len) eq $v->[0];
        if ($len > $best_len || ($len == $best_len && $v->[1] < $best_id)) { ($best_len, $best_id) = ($len, $v->[1]) }
    }
    if ($best_len >= 0) {
        return { type => $best_id, position => POSITION_FRONT,
                 body => _str(_trim(map { ord } split //, substr($d, $best_len))) };
    }
    for my $v (@VARIANTS) {
        next unless $v->[2] eq 'A' || $v->[2] eq 'B';
        my $len = length $v->[0];
        next unless $len <= length $d && substr($d, length($d) - $len) eq $v->[0];
        if ($len > $best_len || ($len == $best_len && $v->[1] < $best_id)) { ($best_len, $best_id) = ($len, $v->[1]) }
    }
    if ($best_len >= 0) {
        return { type => $best_id, position => POSITION_BACK,
                 body => _str(_trim(map { ord } split //, substr($d, 0, length($d) - $best_len))) };
    }
    return { type => 0, position => POSITION_NONE, body => $d };
}

sub normalize_company {
    my ($s, $flags, $mode) = @_;
    _checkflags($flags);
    HikariKit::Error->throw(kind => 'INVALID', message => 'corp_mode は 0〜2', error_code => HikariKit::ComErrorCodes::BAD_ENUM)
        unless defined $mode && $mode =~ /\A[0-9]+\z/ && $mode <= 2;
    return normalize_text($s, $flags) if $mode == CORP_KEEP;
    my $p = company_parts($s);
    my $body = $p->{body};
    if ($mode == CORP_UNIFY && $p->{type} != 0) {
        my $formal = $CORP_FORMAL{ $p->{type} };
        $body = $p->{position} == POSITION_FRONT ? $formal . $body : $body . $formal;
    }
    return normalize_text($body, $flags);
}

# ---------------------------------------------------------------- 個人・カナ・住所

sub normalize_person {
    my ($s, $flags) = @_;
    _checkflags($flags);
    return _str(_normalize_cps($flags, _trim(map { ord } split //, $s)));
}

sub normalize_kana {
    my ($s, $flags) = @_;
    _checkflags($flags);
    my @c = map { my $c = ord; (($c >= 0x3041 && $c <= 0x3096) || $c == 0x309D || $c == 0x309E) ? $c + 0x60 : $c } split //, $s;
    return _str(_normalize_cps($flags | WIDTH, @c));
}

my %KDIGIT; @KDIGIT{ map { ord } split //, '〇一二三四五六七八九' } = (0 .. 9);
my %KUNIT = (ord('十') => 10, ord('百') => 100, ord('千') => 1000);

sub _is_knum { return exists $KDIGIT{ $_[0] } || exists $KUNIT{ $_[0] } }
sub _is_digit { return $_[0] >= 0x30 && $_[0] <= 0x39 }
sub _is_no { return $_[0] == ord('の') || $_[0] == ord('ノ') || $_[0] == ord('之') }

# $t（配列リファレンス）の $i 以降が文字列 $lit に一致するか
sub _has {
    my ($t, $i, $lit) = @_;
    my @l = map { ord } split //, $lit;
    return 0 if $i + @l > @$t;
    for my $k (0 .. $#l) { return 0 if $t->[$i + $k] != $l[$k] }
    return 1;
}

sub _kanji_number {
    my ($t, $from, $to) = @_;
    my $pos = 0;
    for my $i ($from .. $to - 1) { $pos = 1 if $KUNIT{ $t->[$i] } }
    return join '', map { $KDIGIT{ $t->[$_] } } $from .. $to - 1 unless $pos;
    my ($total, $cur, $last) = (0, -1, 10000);
    for my $i ($from .. $to - 1) {
        my $c = $t->[$i];
        my $u = $KUNIT{$c} || 0;
        if (!$u) {
            return undef if $cur != -1;
            $cur = $KDIGIT{$c};
        } else {
            return undef if $u >= $last;
            $total += ($cur == -1 ? 1 : $cur) * $u;
            $cur = -1;
            $last = $u;
        }
    }
    $total += $cur if $cur != -1;
    return "$total";
}

sub _after_hyphen {
    my ($out) = @_;
    my $k = @$out;
    $k-- while $k > 0 && _is_digit($out->[$k - 1]);
    return $k > 0 && $out->[$k - 1] == 0x2D;
}

sub _address_rules {
    my @t = @_;
    my ($CHO, $BAN, $BCH) = ('丁目', '番', '番地');
    # 1. 漢数字 → 算用数字
    my @out;
    my $i = 0;
    while ($i < @t) {
        if (_is_knum($t[$i])) {
            my $j = $i;
            $j++ while $j < @t && _is_knum($t[$j]);
            my $conv;
            my $n = @out;
            my $after_no = $n >= 2 && _is_no($out[-1])
                && ($out[-2] == ord('番')
                    || ($n >= 3 && $out[-3] == ord('丁') && $out[-2] == ord('目'))
                    || ($n >= 3 && $out[-3] == ord('番') && $out[-2] == ord('地')));
            if ($after_no) {
                $conv = _kanji_number(\@t, $i, $j);
            } elsif (_has(\@t, $j, '丁目') || _has(\@t, $j, '番地') || _has(\@t, $j, '号') || _has(\@t, $j, '階')) {
                $conv = _kanji_number(\@t, $i, $j);
            } elsif (_has(\@t, $j, '番') && !($j - $i == 1 && $t[$i] == ord('十'))) {
                if ($j + 1 < @t && (_is_digit($t[$j + 1]) || _is_knum($t[$j + 1]))) {
                    $conv = _kanji_number(\@t, $i, $j);
                }
            }
            if (defined $conv) { push @out, map { ord } split //, $conv }
            else               { push @out, @t[$i .. $j - 1] }
            $i = $j;
        } else {
            push @out, $t[$i];
            $i++;
        }
    }
    @t = @out;
    # 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
    @out = ();
    $i = 0;
    while ($i < @t) {
        my $c = $t[$i];
        if ($i > 0 && _is_digit($t[$i - 1])) {
            my $unit;
            if    (_has(\@t, $i, '丁目')) { $unit = '丁目' }
            elsif (_has(\@t, $i, '番地')) { $unit = '番地' }
            elsif (_has(\@t, $i, '番'))   { $unit = '番' }
            if (defined $unit) {
                my $k = $i + length $unit;
                if ($k < @t && _is_digit($t[$k])) { push @out, 0x2D; $i = $k; next }
                if ($k + 1 < @t && _is_no($t[$k]) && _is_digit($t[$k + 1])) { push @out, 0x2D; $i = $k + 1; next }
            }
            if (_is_no($c) && $i + 1 < @t && _is_digit($t[$i + 1])) { push @out, 0x2D; $i++; next }
            if ($c == ord('号') && ($i + 1 == @t || ($t[$i + 1] != ord('室') && _after_hyphen(\@out)))) { $i++; next }
        }
        push @out, $c;
        $i++;
    }
    @t = @out;
    # 3. ヶ・ケ・が、之・の・ノ
    @out = ();
    for $i (0 .. $#t) {
        my $c = $t[$i];
        my $pk = $i > 0 && _is_kanji($t[$i - 1]);
        my $nk = $i + 1 < @t && _is_kanji($t[$i + 1]);
        if    ($c == ord('ヶ') || $c == ord('ゖ'))   { push @out, ord('ケ') }
        elsif ($c == ord('が') && $pk && $nk)        { push @out, ord('ケ') }
        elsif (_is_no($c) && $pk && $nk)             { push @out, ord('ノ') }
        else                                         { push @out, $c }
    }
    return @out;
}

sub normalize_address {
    my ($s, $flags) = @_;
    _checkflags($flags);
    return _str(_address_rules(_normalize_cps($flags | WIDTH | COMPAT | HYPHEN, map { ord } split //, $s)));
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Nayose',
    normalize_address => [HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_ADDRESS, HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_ADDRESS_T],
    normalize_company => [HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_COMPANY, HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_COMPANY_T],
    normalize_kana => [HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_KANA, HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_KANA_T],
    normalize_person => [HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_PERSON, HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_PERSON_T],
    normalize_text => [HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_TEXT, HikariKit::Nayose::ErrorCodes::LOOK_NAYOSE_NORMALIZE_TEXT_T],
);

1;
