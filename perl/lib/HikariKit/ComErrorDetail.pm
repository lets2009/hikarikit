package HikariKit::ComErrorDetail;
# エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用）。
#
# 公開の関数の出入口に付ける（各モジュールの末尾で install を呼ぶ）。エラー番号から見る引数を選び、
# 「（引数 taxable_income: 負の数）」を文の末尾に足す。金額・日付・文字列は個人情報になり得るので、
# 値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。区分の番号・日数・桁数・年などは値を書く。
# 指定の書き方は tools/error_look.py、書く形は docs/error-detail.md。手本は python/hikarikit/com_error_detail.py。
#
# Perl は数と文字列を区別しないので、引数の型は指定（LOOK_…）と別の文字列（LOOK_…_T。引数 1 つにつき 1 字）で渡す:
#   i 整数  s 文字列  d 日付  a 一覧・表  b 真偽  y バイト列
# この部品は、どの分野の型も参照しない（例外は「error_code と message を持つ blessed なハッシュ」として扱う）。
use strict;
use warnings;
use utf8;
use Scalar::Util ();

# 値の書き方。$show が真なら値、偽なら形だけ。
sub shape {
    my ($v, $type, $show) = @_;
    return '値なし' unless defined $v;
    if ($type eq 'i') {
        my $s = ref $v ? "$v" : $v;
        unless ($s =~ /\A[+-]?[0-9]+\z/) {
            return '値' unless Scalar::Util::looks_like_number($s);
            $s = sprintf('%.0f', $s);
        }
        $s =~ s/\A\+//;
        if ($show) {
            return '0' if $s =~ /\A-?0+\z/;
            $s =~ s/\A(-?)0+(?=[0-9])/$1/;
            return $s;
        }
        return '負の数' if $s =~ /\A-/ && $s !~ /\A-0+\z/;
        $s =~ s/\A-//;
        $s =~ s/\A0+(?=[0-9])//;
        return $s eq '0' ? '0' : length($s) . ' 桁の数';
    }
    if ($type eq 'b') {
        return $show ? ($v ? 'true' : 'false') : '値';
    }
    if ($type eq 's') {
        return '値' if ref $v;
        return length($v) ? length($v) . ' 文字' : '空の文字列';
    }
    if ($type eq 'y') {
        return '値' if ref $v;
        my $n = do { use bytes; length $v };
        return $n . ' バイト';
    }
    return '日付' if $type eq 'd';
    my $r = ref $v;
    return scalar(@$v) . ' 件' if $r eq 'ARRAY';
    return scalar(keys %$v) . ' 件' if $r eq 'HASH';
    return '値';
}

# 足す文（見る引数が分からなければ空文字）。候補が 2 つ以上でも、エラーの場所が引数の名前（table:3 など）ならその 1 つにする。
sub detail {
    my ($spec, $types, $code, $args, $where) = @_;
    my ($head, $tail) = split /\|/, $spec, 2;
    my $at;
    for my $x (split / /, $tail // '') {
        my ($c, $v) = split /=/, $x, 2;
        if ($c eq $code) { $at = $v; last }
    }
    return '' unless defined $at;
    my @names = split /,/, $head;
    my @idx = split /\./, $at;
    if (defined $where && !ref $where) {
        (my $w = $where) =~ s/:.*\z//s;
        my @hit = grep { (my $n = $names[$_]) =~ s/[=-]+\z//; $n eq $w } @idx;
        @idx = @hit if @hit;
    }
    my @out;
    for my $i (@idx) {
        my $n = $names[$i];
        my $last = substr($n, -1);
        if ($last eq '-') {
            chop $n;
            push @out, $n;
        } else {
            my $show = $last eq '=';
            $n =~ s/=+\z//;
            push @out, $n . ': ' . shape($args->[$i], substr($types, $i, 1), $show);
        }
    }
    return '（引数 ' . join('、', @out) . '）';
}

# 例外の文を書き直す（例外の番号・種類・場所は変えない。同じオブジェクトの message だけを変える）。
sub look {
    my ($e, $spec, $types, $args) = @_;
    return $e unless Scalar::Util::blessed($e) && Scalar::Util::reftype($e) eq 'HASH';
    my $code = $e->{error_code};
    my $msg = $e->{message};
    return $e unless defined $code && length $code && defined $msg && !ref $msg;
    my $i = index($msg, '（引数 ');
    $msg = substr($msg, 0, $i) if $i >= 0;
    $e->{message} = $msg . detail($spec, $types, $code, $args, $e->{where});
    return $e;
}

# パッケージ $pkg の公開の関数を包む。%t は 関数の名前 => [指定, 型, 引数を取り出す関数（省略可）]。
# 取り出す関数は、公開の関数の引数（@_）から「見る引数」の並び（指定の ｜ の左の順）を返す。省略すると @_ の先頭から順に取る。
# 呼び出しの文脈（スカラー・リスト・無し）をそのまま本体に渡し、$@ は壊さない。エラーの起きないときは値の形を組み立てない。
sub install {
    my ($pkg, %t) = @_;
    no strict 'refs';
    no warnings 'redefine';
    for my $name (keys %t) {
        my ($spec, $types, $pick) = @{ $t{$name} };
        die "HikariKit::ComErrorDetail: ${pkg}::$name がありません" unless defined &{"${pkg}::$name"};
        my $body = \&{"${pkg}::$name"};
        *{"${pkg}::$name"} = sub {
            my $want = wantarray;
            my $saved = $@;
            my @r;
            my $ok = eval {
                if ($want) { @r = $body->(@_) }
                elsif (defined $want) { $r[0] = $body->(@_) }
                else { $body->(@_) }
                1;
            };
            if ($ok) {
                $@ = $saved;
                return $want ? @r : $r[0];
            }
            my $e = $@;
            $@ = $saved;
            die look($e, $spec, $types, $pick ? [ $pick->(@_) ] : \@_);
        };
    }
    return;
}

1;
