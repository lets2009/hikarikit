<?php

declare(strict_types=1);

use MileageTechno\HikariKit\TextCheck\Clean;
use MileageTechno\HikariKit\TextCheck\Kind;

return [
    'text_check.kind.is_zenkaku_kana' => ['string int', 'bool', function ($a, $b) {
        return Kind::isZenkakuKana($a, $b);
    }],
    'text_check.kind.is_hankaku_kana' => ['string int', 'bool', function ($a, $b) {
        return Kind::isHankakuKana($a, $b);
    }],
    'text_check.kind.is_hiragana' => ['string int', 'bool', function ($a, $b) {
        return Kind::isHiragana($a, $b);
    }],
    'text_check.kind.is_alnum' => ['string enum', 'bool', function ($a, $b) {
        return Kind::isAlnum($a, $b);
    }],
    'text_check.kind.is_digits' => ['string enum', 'bool', function ($a, $b) {
        return Kind::isDigits($a, $b);
    }],
    'text_check.kind.find_platform_dependent' => ['string', 'long', function ($a) {
        return Kind::findPlatformDependent($a);
    }],
    'text_check.kind.jis_level' => ['string', 'int', function ($a) {
        return Kind::jisLevel($a);
    }],
    'text_check.kind.is_jis_x0208' => ['string int bool', 'bool', function ($a, $b, $c) {
        return Kind::isJisX0208($a, $b, $c);
    }],
    'text_check.kind.find_nonbmp' => ['string', 'long', function ($a) {
        return Kind::findNonbmp($a);
    }],
    'text_check.kind.count_nonbmp' => ['string', 'long', function ($a) {
        return Kind::countNonbmp($a);
    }],
    'text_check.kind.find_control' => ['string int', 'long', function ($a, $b) {
        return Kind::findControl($a, $b);
    }],
    'text_check.kind.is_postal_code' => ['string enum', 'bool', function ($a, $b) {
        return Kind::isPostalCode($a, $b);
    }],
    'text_check.kind.format_postal_code' => ['string bool', 'string', function ($a, $b) {
        return Kind::formatPostalCode($a, $b);
    }],
    'text_check.kind.is_email' => ['string bool', 'bool', function ($a, $b) {
        return Kind::isEmail($a, $b);
    }],
    'text_check.kind.is_kana_name' => ['string enum enum', 'bool', function ($a, $b, $c) {
        return Kind::isKanaName($a, $b, $c);
    }],
    'text_check.clean.trim' => ['string enum enum', 'string', function ($a, $b, $c) {
        return Clean::trim($a, $b, $c);
    }],
    'text_check.clean.squeeze_spaces' => ['string enum enum', 'string', function ($a, $b, $c) {
        return Clean::squeezeSpaces($a, $b, $c);
    }],
    'text_check.clean.normalize_newline' => ['string enum', 'string', function ($a, $b) {
        return Clean::normalizeNewline($a, $b);
    }],
    'text_check.clean.has_bom' => ['string', 'bool', function ($a) {
        return Clean::hasBom($a);
    }],
    'text_check.clean.strip_bom' => ['string', 'string', function ($a) {
        return Clean::stripBom($a);
    }],
    'text_check.clean.add_bom' => ['string', 'string', function ($a) {
        return Clean::addBom($a);
    }],
    'text_check.clean.remove_control' => ['string int', 'string', function ($a, $b) {
        return Clean::removeControl($a, $b);
    }],
];
