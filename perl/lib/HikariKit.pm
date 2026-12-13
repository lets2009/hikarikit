package HikariKit;
# JP Hikari Kit Perl 版。日付・文字・番号・金額・全銀ファイル・税金・法律・医療・金融のモジュールをまとめて読み込む。
use strict;
use warnings;
use utf8;

use HikariKit::Error;
use HikariKit::Dates;
use HikariKit::Dates::BusinessCalendar;
use HikariKit::Text;
use HikariKit::Number;
use HikariKit::Money;
use HikariKit::Nayose;
use HikariKit::Doitsu;
use HikariKit::Tsugo;
use HikariKit::DatesCalc;
use HikariKit::DatesText;
use HikariKit::DatesCalendar;

our $VERSION = '0.1.0';

=head1 NAME

JP Hikari Kit - 日本の業務でよく使う定番処理のソースコード集（Perl 版）

=head1 SYNOPSIS

    use utf8;
    use HikariKit;

    print HikariKit::Dates::wareki_format('2019-05-01');          # 令和元年5月1日
    print HikariKit::Number::format_phone('0312345678');          # 03-1234-5678
    print HikariKit::Text::to_zengin('ヤマダ タロウ');            # ﾔﾏﾀﾞ ﾀﾛｳ

=head1 モジュール

=over

=item L<HikariKit::Dates>  和暦・祝日・年齢（日付）

=item L<HikariKit::Dates::BusinessCalendar>  営業日・締め日／支払日

=item L<HikariKit::Text>   全角半角・かな変換・全銀カナ・CP932

=item L<HikariKit::Number> 検査用数字・電話番号・郵便番号・公的コード

=item L<HikariKit::Money>  消費税・端数処理・インボイス・漢数字・大字






=item L<HikariKit::Nayose> 名寄せ（全角半角・旧字体・法人格・カナ・住所のゆれをそろえる）

=item L<HikariKit::Doitsu> 同一判定（表の中の「同じ」を点数で見つけて束ねる）

=item L<HikariKit::Tsugo> 突合（2 つの表の突き合わせ・合算の組み合わせ探し）


=item L<HikariKit::DatesCalc> 日付の計算（曜日・足し引き・差・週・年度・期間・元号・干支・学年）

=item L<HikariKit::DatesText> 日付の読み書き（和暦・漢数字・曜日つきを読む、Excel の書式で書く）

=item L<HikariKit::DatesCalendar> 会社のカレンダー（文字で書いた定義の営業日・営業時間・祝日の一覧）


=item L<HikariKit::Error>  例外（C<kind> が RANGE / INVALID / PARSE）

=back

=cut

1;
