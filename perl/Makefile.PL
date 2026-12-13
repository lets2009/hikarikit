use strict;
use warnings;
use ExtUtils::MakeMaker;

WriteMakefile(
    NAME         => 'HikariKit',
    VERSION_FROM => 'lib/HikariKit.pm',
    ABSTRACT     => '日本の業務でよく使う定番処理のソースコード集（日付・文字・番号・金額・全銀ファイル・税金・法律・医療・金融）',
    AUTHOR       => 'Mileage Techno',
    LICENSE      => 'unrestricted',
    MIN_PERL_VERSION => '5.016',
    PREREQ_PM    => {
        'Carp'        => 0,
        'Config'       => 0,
        'Digest::SHA' => 0,
        'MIME::Base64' => 0,
        'Math::BigInt' => 0,
    },
    TEST_REQUIRES => {
        'Test::More' => 0,
    },
    test => { TESTS => 't/*.t' },
);
