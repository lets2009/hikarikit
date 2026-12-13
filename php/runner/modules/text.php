<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Text\Cp932;
use MileageTechno\HikariKit\Text\Kana;
use MileageTechno\HikariKit\Text\Zengin;

return [
    'text.kana.to_hankaku' => ['string int', 'string', function ($s, $f) {
        return Kana::toHankaku($s, $f);
    }],
    'text.kana.to_zenkaku' => ['string int', 'string', function ($s, $f) {
        return Kana::toZenkaku($s, $f);
    }],
    'text.kana.hiragana_to_katakana' => ['string', 'string', function ($s) {
        return Kana::hiraganaToKatakana($s);
    }],
    'text.kana.katakana_to_hiragana' => ['string', 'string', function ($s) {
        return Kana::katakanaToHiragana($s);
    }],
    'text.zengin.to_zengin' => ['string bool', 'string', function ($s, $e) {
        return Zengin::toZengin($s, $e);
    }],
    'text.zengin.to_zengin_bytes' => ['string bool', 'bytes', function ($s, $e) {
        return Zengin::toZenginBytes($s, $e);
    }],
    'text.zengin.account_name' => ['string bool', 'string', function ($s, $e) {
        return Zengin::accountName($s, $e);
    }],
    'text.cp932.find_non_cp932' => ['string', 'int', function ($s) {
        return Cp932::findNonCp932($s);
    }],
    'text.cp932.is_cp932' => ['string', 'bool', function ($s) {
        return Cp932::isCp932($s);
    }],
    'text.cp932.to_cp932_safe' => ['string', 'string', function ($s) {
        return Cp932::toCp932Safe($s);
    }],
];
