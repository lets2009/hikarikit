package HikariKit::Error;
# JP Hikari Kit の例外。Java 版の HikariKitDateException / HikariKitTextException / HikariKitNumberException に当たる。
use strict;
use warnings;

use overload
    '""'     => sub { $_[0]->{message} },
    'bool'   => sub { 1 },
    fallback => 1;

=head1 NAME

HikariKit::Error - JP Hikari Kit の例外オブジェクト

=head1 説明

エラーは C<die> で、このクラスのオブジェクトを投げます。

    my $d = eval { HikariKit::Dates::wareki_parse('平成31年5月1日') };
    if (my $e = $@) {
        print $e->kind;     # INVALID
        print $e->message;
    }

C<kind> は次のとおりです（Java 版の Kind と同じ）。

=over

=item RANGE   対応範囲の外（日付モジュール）

=item INVALID 存在しない日付・元号の期間外・不正な引数・使えない文字・桁数違い など

=item PARSE   文字列を読み取れない（日付モジュール）

=back

全銀ファイルの例外（C<HikariKit::ZenginFile>）には C<record>（何レコード目か。1 始まり）と C<field>（項目名。C<receiver_name> など）が付きます。

会社のカレンダーの定義の誤り（C<HikariKit::DatesCalendar>）には C<where>（誤りの場所。C<yearly:2> や C<weekly> など。無ければ undef。名前が空のときは空文字）が付きます。

文字モジュールの例外には C<index>（変換できなかった文字の位置。コードポイント単位・0 始まり）が付きます。

=cut

# HikariKit::Error->throw(kind => 'RANGE', message => '...', index => 3)
sub throw {
    my ($class, %a) = @_;
    die bless {
        kind    => $a{kind}    // 'INVALID',
        message => $a{message} // '',
        index   => $a{index},
        record  => $a{record},
        field   => $a{field},
        where   => $a{where},
    }, $class;
}

sub kind    { $_[0]->{kind} }
sub message { $_[0]->{message} }
sub index   { $_[0]->{index} }
sub record  { $_[0]->{record} }
sub field   { $_[0]->{field} }
sub where   { $_[0]->{where} }

1;
