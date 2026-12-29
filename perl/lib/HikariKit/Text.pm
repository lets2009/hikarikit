package HikariKit::Text;
# JP Hikari Kit 文字モジュール（Java 版 text パッケージ: Kana・Zengin・Cp932 の Perl 版）。
use strict;
use warnings;
use HikariKit::ComErrorDetail ();
use HikariKit::Text::ErrorCodes;
use utf8;

use MIME::Base64 ();
use HikariKit::Error;
use HikariKit::Text::Cp932Table;

=head1 NAME

HikariKit::Text - 全角半角・かな変換・全銀カナ・CP932 の検査（JP Hikari Kit 文字モジュール）

=head1 説明

文字列はすべて Perl の内部文字列（C<use utf8> のソースや C<decode> 済みの文字列）で扱います。
バイト列を渡す場合は先に C<Encode::decode('UTF-8', ...)> してください。
コードポイントで数えるので、サロゲートペア相当の文字（𠮷 など）も 1 文字です。

変換できない文字は C<HikariKit::Error>（kind は C<INVALID>、C<< $e->index >> が位置）を C<die> します。

=cut

# ---- 定数 ----------------------------------------------------------------

use constant {
    KANA_ALNUM  => 1,   # 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）
    KANA_SYMBOL => 2,   # 英数字以外の記号（！-～ ⇔ !-~）
    KANA_SPACE  => 4,   # 空白（全角空白 U+3000 ⇔ 半角空白）
    KANA_KANA   => 8,   # カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ …）
    KANA_ALL    => 15,  # 全部
};

# U+FF61〜U+FF9D の半角カナに対応する全角の文字
my $FULL_OF_HALF =
    "。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン";
my @FULL_OF_HALF = split //, $FULL_OF_HALF;
my %HALF_INDEX;
for my $i (reverse 0 .. $#FULL_OF_HALF) { $HALF_INDEX{ $FULL_OF_HALF[$i] } = $i }
my $HALF_DAKUTEN     = "\x{FF9E}";
my $HALF_HANDAKUTEN  = "\x{FF9F}";

sub _invalid {
    my ($index, $message, $code) = @_;
    HikariKit::Error->throw(kind => 'INVALID', message => $message, index => $index, error_code => $code);
}

# 全角の文字（コードポイント）に対応する半角カナ 1 文字。無ければ undef
sub _half_of {
    my ($full) = @_;
    my $i = $HALF_INDEX{ chr $full };
    return defined $i ? chr(0xFF61 + $i) : undef;
}

# カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
sub _is_voiced_ka {
    my ($c) = @_;
    return (($c - 0x30AB) % 2 == 1) if $c <= 0x30C2;
    return ($c == 0x30C5 || $c == 0x30C7 || $c == 0x30C9) ? 1 : 0;
}

# 全角カナ（コードポイント）を半角にする。濁点つきは 2 文字。変換できなければ undef
sub _half_kana {
    my ($c) = @_;
    my $h = _half_of($c);
    return $h if defined $h;
    return "\x{FF73}\x{FF9E}" if $c == 0x30F4;    # ヴ → ｳﾞ
    return "\x{FF9C}\x{FF9E}" if $c == 0x30F7;    # ヷ → ﾜﾞ
    return "\x{FF66}\x{FF9E}" if $c == 0x30FA;    # ヺ → ｦﾞ
    return $HALF_DAKUTEN if $c == 0x309B || $c == 0x3099;
    return $HALF_HANDAKUTEN if $c == 0x309C || $c == 0x309A;
    if ($c >= 0x30AC && $c <= 0x30C9 && _is_voiced_ka($c)) {
        return _half_of($c - 1) . $HALF_DAKUTEN;
    }
    if ($c >= 0x30CF && $c <= 0x30DD) {
        my $k = ($c - 0x30CF) % 3;
        my $base = $c - $k;
        return _half_of($base) . $HALF_DAKUTEN if $k == 1;
        return _half_of($base) . $HALF_HANDAKUTEN if $k == 2;
    }
    return undef;
}

# 半角カナ（文字）＋濁点・半濁点を 1 文字の全角にできればそのコードポイント、できなければ 0
sub _combine {
    my ($half, $mark) = @_;
    my $i = ord($half) - 0xFF61;
    return 0 if $i < 0 || $i >= @FULL_OF_HALF;
    my $full = ord $FULL_OF_HALF[$i];
    if ($mark eq $HALF_DAKUTEN) {
        return 0x30F4 if $full == 0x30A6;
        return 0x30F7 if $full == 0x30EF;
        return 0x30FA if $full == 0x30F2;
        if (($full >= 0x30AB && $full <= 0x30C1 && ($full - 0x30AB) % 2 == 0)
            || $full == 0x30C4 || $full == 0x30C6 || $full == 0x30C8) {
            return $full + 1;
        }
        return $full + 1 if $full >= 0x30CF && $full <= 0x30DB && ($full - 0x30CF) % 3 == 0;
    } elsif ($mark eq $HALF_HANDAKUTEN) {
        return $full + 2 if $full >= 0x30CF && $full <= 0x30DB && ($full - 0x30CF) % 3 == 0;
    }
    return 0;
}

sub _is_alnum { my $a = $_[0]; return ($a >= 0x30 && $a <= 0x39) || ($a >= 0x41 && $a <= 0x5A) || ($a >= 0x61 && $a <= 0x7A) }

# ---- 全角 ⇔ 半角 ------------------------------------------------------------

=head2 to_hankaku($s, $flags)

全角 → 半角。C<$flags> は C<KANA_ALNUM>・C<KANA_SYMBOL>・C<KANA_SPACE>・C<KANA_KANA> の組み合わせ（省略時は C<KANA_ALL>）。
変換の対象でない文字（漢字など）はそのまま残す。

=cut

sub to_hankaku {
    my ($s, $flags) = @_;
    $flags //= KANA_ALL;
    my $out = '';
    for my $ch (split //, $s) {
        my $c = ord $ch;
        if ($c >= 0xFF01 && $c <= 0xFF5E) {
            my $a = $c - 0xFEE0;
            my $alnum = _is_alnum($a);
            if (($alnum && ($flags & KANA_ALNUM)) || (!$alnum && ($flags & KANA_SYMBOL))) {
                $out .= chr $a;
                next;
            }
        } elsif ($c == 0x3000) {
            if ($flags & KANA_SPACE) { $out .= ' '; next }
        } elsif ($flags & KANA_KANA) {
            my $h = _half_kana($c);
            if (defined $h) { $out .= $h; next }
        }
        $out .= $ch;
    }
    return $out;
}

=head2 to_zenkaku($s, $flags)

半角 → 全角。C<$flags> は to_hankaku と同じ。ｶﾞ のような 2 文字は 1 文字にまとめる。

=cut

sub to_zenkaku {
    my ($s, $flags) = @_;
    $flags //= KANA_ALL;
    my @chars = split //, $s;
    my $out = '';
    for (my $i = 0; $i < @chars; $i++) {
        my $ch = $chars[$i];
        my $c = ord $ch;
        if ($c >= 0x21 && $c <= 0x7E) {
            my $alnum = _is_alnum($c);
            if (($alnum && ($flags & KANA_ALNUM)) || (!$alnum && ($flags & KANA_SYMBOL))) {
                $out .= chr($c + 0xFEE0);
                next;
            }
        } elsif ($c == 0x20) {
            if ($flags & KANA_SPACE) { $out .= "\x{3000}"; next }
        } elsif (($flags & KANA_KANA) && $c >= 0xFF61 && $c <= 0xFF9D) {
            if ($i + 1 < @chars) {
                my $m = $chars[$i + 1];
                if ($m eq $HALF_DAKUTEN || $m eq $HALF_HANDAKUTEN) {
                    my $comb = _combine($ch, $m);
                    if ($comb) {
                        $out .= chr $comb;
                        $i++;
                        next;
                    }
                }
            }
            $out .= $FULL_OF_HALF[$c - 0xFF61];
            next;
        } elsif (($flags & KANA_KANA) && $ch eq $HALF_DAKUTEN) {
            $out .= "\x{309B}";
            next;
        } elsif (($flags & KANA_KANA) && $ch eq $HALF_HANDAKUTEN) {
            $out .= "\x{309C}";
            next;
        }
        $out .= $ch;
    }
    return $out;
}

=head2 hiragana_to_katakana($s) / katakana_to_hiragana($s)

ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）／カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。半角カナにはしない。ヷヸヹヺ・半角カナはそのまま。

=cut

sub _hira_to_kata_code {
    my ($c) = @_;
    return ($c >= 0x3041 && $c <= 0x3096) || $c == 0x309D || $c == 0x309E ? $c + 0x60 : $c;
}

sub hiragana_to_katakana {
    my ($s) = @_;
    return join '', map { chr _hira_to_kata_code(ord) } split //, $s;
}

sub katakana_to_hiragana {
    my ($s) = @_;
    return join '', map {
        my $c = ord;
        chr(($c >= 0x30A1 && $c <= 0x30F6) || $c == 0x30FD || $c == 0x30FE ? $c - 0x60 : $c)
    } split //, $s;
}

# ---- 全銀フォーマット -----------------------------------------------------------

my %SMALL_TO_LARGE_FULL;
{
    my @s = split //, "ァィゥェォッャュョヮヵヶヰヱ";
    my @l = split //, "アイウエオツヤユヨワカケイエ";
    @SMALL_TO_LARGE_FULL{@s} = @l;
}
my %SMALL_TO_LARGE_HALF;
{
    my @s = split //, "ｧｨｩｪｫｯｬｭｮ";
    my @l = split //, "ｱｲｳｴｵﾂﾔﾕﾖ";
    @SMALL_TO_LARGE_HALF{@s} = @l;
}
# ー ｰ - ‐ ‑ – — ― −
my %DASH = map { $_ => 1 } map { chr } (0x30FC, 0xFF70, 0x2D, 0x2010, 0x2011, 0x2013, 0x2014, 0x2015, 0x2212);

sub _zengin_allowed {
    my ($x, $ext) = @_;
    my $c = ord $x;
    return 1 if ($c >= 0x30 && $c <= 0x39) || ($c >= 0x41 && $c <= 0x5A);
    return 1 if $x eq ' ' || $x eq '(' || $x eq ')' || $x eq '-' || $x eq '.';
    return 1 if $c >= 0xFF66 && $c <= 0xFF9F && $c != 0xFF70;
    return ($ext && ($x eq '\\' || $x eq '/' || $c == 0xFF62 || $c == 0xFF63)) ? 1 : 0;
}

# offset は account_name から呼ぶときの位置の補正
sub _zengin_convert {
    my ($s, $ext, $offset) = @_;
    my $out = '';
    my $idx = 0;
    for my $ch (split //, $s) {
        my $c = ord $ch;
        if ($c >= 0xFF01 && $c <= 0xFF5E) {
            $c -= 0xFEE0;
        } elsif ($c == 0x3000) {
            $c = 0x20;
        }
        $c -= 0x20 if $c >= 0x61 && $c <= 0x7A;
        $c = _hira_to_kata_code($c);
        my $cc = chr $c;
        if ($DASH{$cc}) { $out .= '-'; $idx++; next }
        if ($c == 0x30FB || $c == 0xFF65) { $out .= '.'; $idx++; next }
        if ($c == 0x5C || $c == 0xA5 || $c == 0xFFE5) {
            _invalid($offset + $idx, "全銀フォーマットで使えない文字です: 位置 " . ($offset + $idx) . " 「$cc」", HikariKit::Text::ErrorCodes::CHAR_NOT_ZENGIN) unless $ext;
            $out .= '\\';
            $idx++;
            next;
        }
        if ($c == 0x300C) { $c = 0xFF62 } elsif ($c == 0x300D) { $c = 0xFF63 }
        my $seq;
        if ($c == 0x30F8) {
            $seq = "\x{FF72}\x{FF9E}";
        } elsif ($c == 0x30F9) {
            $seq = "\x{FF74}\x{FF9E}";
        } else {
            my $large = $SMALL_TO_LARGE_FULL{ chr $c };
            $c = ord $large if defined $large;
            my $h = _half_kana($c);
            $seq = defined $h ? $h : chr $c;
        }
        for my $x (split //, $seq) {
            $x = $SMALL_TO_LARGE_HALF{$x} // $x;
            _invalid($offset + $idx, "全銀フォーマットで使えない文字です: 位置 " . ($offset + $idx) . " 「" . chr($c) . "」", HikariKit::Text::ErrorCodes::CHAR_NOT_ZENGIN)
                unless _zengin_allowed($x, $ext);
            $out .= $x;
        }
        $idx++;
    }
    return $out;
}

=head2 to_zengin($s, $ext)

全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナにする。
使える文字は数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
C<$ext> が真なら EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。

全角英数・ひらがな・全角カナ → 半角、英小文字 → 大文字、小さい字は大きい字に（ｯ → ﾂ など）、
長音・ハイフン類 → -、中黒 → .。それ以外（漢字・、。, & など）は INVALID（C<< $e->index >> が位置）。

=cut

sub to_zengin {
    my ($s, $ext) = @_;
    return _zengin_convert($s, $ext, 0);
}

=head2 to_zengin_bytes($s, $ext)

to_zengin の結果を JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す（Perl のバイト文字列）。

=cut

sub to_zengin_bytes {
    my ($s, $ext) = @_;
    my $z = to_zengin($s, $ext);
    return pack 'C*', map { my $c = ord; $c < 0x80 ? $c : $c - 0xFF61 + 0xA1 } split //, $z;
}

# ---- 口座名義の略語 ------------------------------------------------------------

=head2 略語表

C<abbreviations()> は略語表（ハッシュリファレンスの配列。C<category>・C<name>・C<kana>）。
C<category> は C<CORP>（法人略語。かっこを付ける）・C<OFFICE>（営業所略語。かっこを付ける）・
C<BUSINESS>（事業略語。かっこを付けない）。C<find_abbreviation($name)> は正式名称から探す（無ければ undef）。

=cut

my @TABLE = (
    [C => '株式会社', 'カ'], [C => '有限会社', 'ユ'], [C => '合名会社', 'メ'], [C => '合資会社', 'シ'],
    [C => '合同会社', 'ド'], [C => '医療法人', 'イ'], [C => '医療法人社団', 'イ'], [C => '医療法人財団', 'イ'],
    [C => '社会医療法人', 'イ'], [C => '財団法人', 'ザイ'], [C => '一般財団法人', 'ザイ'],
    [C => '公益財団法人', 'ザイ'], [C => '社団法人', 'シヤ'], [C => '一般社団法人', 'シヤ'],
    [C => '公益社団法人', 'シヤ'], [C => '宗教法人', 'シユウ'], [C => '学校法人', 'ガク'],
    [C => '社会福祉法人', 'フク'], [C => '更生保護法人', 'ホゴ'], [C => '相互会社', 'ソ'],
    [C => '特定非営利活動法人', 'トクヒ'], [C => '独立行政法人', 'ドク'], [C => '地方独立行政法人', 'チドク'],
    [C => '中期目標管理法人', 'モク'], [C => '国立研究開発法人', 'ケン'], [C => '行政執行法人', 'シツ'],
    [C => '弁護士法人', 'ベン'], [C => '有限責任中間法人', 'チユウ'], [C => '無限責任中間法人', 'チユウ'],
    [C => '行政書士法人', 'ギヨ'], [C => '司法書士法人', 'シホウ'], [C => '税理士法人', 'ゼイ'],
    [C => '国立大学法人', 'ダイ'], [C => '公立大学法人', 'ダイ'], [C => '農事組合法人', 'ノウ'],
    [C => '管理組合法人', 'カンリ'], [C => '社会保険労務士法人', 'ロウム'],
    [O => '営業所', 'エイ'], [O => '出張所', 'シユツ'],
    [B => '連合会', 'レン'], [B => '共済組合', 'キヨウサイ'], [B => '協同組合', 'キヨウクミ'],
    [B => '生命保険', 'セイメイ'], [B => '海上火災保険', 'カイジヨウ'], [B => '火災海上保険', 'カサイ'],
    [B => '健康保険組合', 'ケンポ'], [B => '国民健康保険組合', 'コクホ'],
    [B => '国民健康保険団体連合会', 'コクホレン'], [B => '社会保険診療報酬支払基金', 'シヤホ'],
    [B => '厚生年金基金', 'コウネン'], [B => '従業員組合', 'ジユウクミ'], [B => '労働組合', 'ロウクミ'],
    [B => '生活協同組合', 'セイキヨウ'], [B => '食糧販売協同組合', 'シヨクハンキヨウ'],
    [B => '国家公務員共済組合連合会', 'コクキヨウレン'], [B => '農業協同組合連合会', 'ノウキヨウレン'],
    [B => '経済農業協同組合連合会', 'ケイザイレン'], [B => '共済農業協同組合連合会', 'キヨウサイレン'],
    [B => '漁業協同組合', 'ギヨキヨウ'], [B => '漁業協同組合連合会', 'ギヨレン'],
    [B => '公共職業安定所', 'シヨクアン'], [B => '社会福祉協議会', 'シヤキヨウ'],
    [B => '特別養護老人ホーム', 'トクヨウ'], [B => '有限責任事業組合', 'ユウクミ'],
);

my %CATEGORY = (C => 'CORP', O => 'OFFICE', B => 'BUSINESS');
my @ABBREVIATIONS = map {
    +{ category => $CATEGORY{ $_->[0] }, name => $_->[1], kana => _zengin_convert($_->[2], 0, 0) }
} @TABLE;
# 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）。同じ長さは表の順
my @BY_LENGTH = map { $ABBREVIATIONS[$_] }
    sort { length($ABBREVIATIONS[$b]{name}) <=> length($ABBREVIATIONS[$a]{name}) || $a <=> $b } 0 .. $#ABBREVIATIONS;

# 略語の先頭の 1 文字（長い入力で、先頭が合わない位置を素早く飛ばす）
my %ABBR_FIRST = map { ((split //, $_->{name})[0] => 1) } @ABBREVIATIONS;

sub abbreviations { return [ map { +{%$_} } @ABBREVIATIONS ] }

sub find_abbreviation {
    my ($name) = @_;
    for my $a (@ABBREVIATIONS) {
        return {%$a} if $a->{name} eq $name;
    }
    return undef;
}

sub _is_space { return $_[0] eq ' ' || $_[0] eq "\x{3000}" }

sub _matches {
    my ($cps, $at, $end, $word) = @_;
    my @w = split //, $word;
    return 0 if $at + @w > $end;
    for my $k (0 .. $#w) {
        return 0 if $cps->[$at + $k] ne $w[$k];
    }
    return 1;
}

# cps[from, to) を全銀カナにして返す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
sub _append_text {
    my ($cps, $from, $to, $after_abbrev, $before_abbrev, $ext) = @_;
    if ($after_abbrev) {
        $from++ while $from < $to && _is_space($cps->[$from]);
    }
    if ($before_abbrev) {
        $to-- while $to > $from && _is_space($cps->[$to - 1]);
    }
    return _zengin_convert(join('', @$cps[$from .. $to - 1]), $ext, $from);
}

=head2 account_name($s, $ext)

口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。

    株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
    ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ

法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら INVALID。
漢字の名称（商事 など）が残っていても INVALID（名称部分はカナで渡す）。

=cut

sub account_name {
    my ($s, $ext) = @_;
    my @cps = split //, $s;
    my $start = 0;
    my $end = scalar @cps;
    $start++ while $start < $end && _is_space($cps[$start]);
    $end-- while $end > $start && _is_space($cps[$end - 1]);
    my $out = '';
    my %used;
    my $buf_start = $start;
    my $after = 0;
    my $i = $start;
    while ($i < $end) {
        my $hit;
        if (!$ABBR_FIRST{ $cps[$i] }) { $i++; next }
        for my $a (@BY_LENGTH) {
            if (_matches(\@cps, $i, $end, $a->{name})) { $hit = $a; last }
        }
        if (!$hit) { $i++; next }
        if ($used{ $hit->{category} }++) {
            _invalid($i, "同じ種類の略語が 2 回あります: 位置 $i 「$hit->{name}」", HikariKit::Text::ErrorCodes::DUPLICATE_ABBREVIATION);
        }
        $out .= _append_text(\@cps, $buf_start, $i, $after, 1, $ext);
        my $len = length $hit->{name};
        my $head = $i == $start;
        my $tail = $i + $len == $end;
        if ($hit->{category} eq 'BUSINESS') {
            $out .= $hit->{kana};
        } elsif ($head) {
            $out .= $hit->{kana} . ')';
        } elsif ($tail) {
            $out .= '(' . $hit->{kana};
        } else {
            $out .= '(' . $hit->{kana} . ')';
        }
        $i += $len;
        $buf_start = $i;
        $after = 1;
    }
    $out .= _append_text(\@cps, $buf_start, $end, $after, 0, $ext);
    return $out;
}

# ---- CP932 -----------------------------------------------------------------------

my $CP932_BITS = MIME::Base64::decode_base64($HikariKit::Text::Cp932Table::BITS_BASE64);
my %UNSAFE_TO_SAFE;
@UNSAFE_TO_SAFE{ map { chr } 0x301C, 0x2212, 0x2016, 0x00A2, 0x00A3, 0x00AC, 0x2014 }
    = map { chr } 0xFF5E, 0xFF0D, 0x2225, 0xFFE0, 0xFFE1, 0xFFE2, 0x2015;

=head2 is_cp932_char($codepoint)

そのコードポイントを CP932（Windows の Shift_JIS）で表せるなら 1。「表せる」とは、保存して読み戻しても同じ文字に戻ること。
〜（U+301C）や −（U+2212）は Windows で読み戻すと ～ や － に化けるので「表せない」。

=cut

sub is_cp932_char {
    my ($c) = @_;
    return 0 if $c < 0 || $c > 0xFFFF;
    return vec($CP932_BITS, $c, 1) ? 1 : 0;
}

=head2 find_non_cp932($s)

CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1。

=head2 is_cp932($s)

全部 CP932 で表せるなら 1。

=head2 to_cp932_safe($s)

化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える。

=cut

sub find_non_cp932 {
    my ($s) = @_;
    my $i = 0;
    for my $ch (split //, $s) {
        return $i unless is_cp932_char(ord $ch);
        $i++;
    }
    return -1;
}

sub is_cp932 { return find_non_cp932($_[0]) < 0 ? 1 : 0 }

sub to_cp932_safe {
    my ($s) = @_;
    return join '', map { $UNSAFE_TO_SAFE{$_} // $_ } split //, $s;
}

# エラーの文に「見る引数」を足す（docs/error-detail.md）
HikariKit::ComErrorDetail::install('HikariKit::Text',
    account_name => [HikariKit::Text::ErrorCodes::LOOK_ZENGIN_ACCOUNT_NAME, HikariKit::Text::ErrorCodes::LOOK_ZENGIN_ACCOUNT_NAME_T],
    to_zengin => [HikariKit::Text::ErrorCodes::LOOK_ZENGIN_TO_ZENGIN, HikariKit::Text::ErrorCodes::LOOK_ZENGIN_TO_ZENGIN_T],
    to_zengin_bytes => [HikariKit::Text::ErrorCodes::LOOK_ZENGIN_TO_ZENGIN_BYTES, HikariKit::Text::ErrorCodes::LOOK_ZENGIN_TO_ZENGIN_BYTES_T],
);

1;
