<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Nayose\Nayose;

return [
    'nayose.nayose.normalize_text' => ['string int', 'string', function ($s, $f) {
        return Nayose::normalizeText($s, $f);
    }],
    'nayose.nayose.normalize_company' => ['string int enum', 'string', function ($s, $f, $m) {
        return Nayose::normalizeCompany($s, $f, $m);
    }],
    'nayose.nayose.company_parts' => ['string', 'table', function ($s) {
        $p = Nayose::companyParts($s);
        return [[$p->getType(), $p->getPosition(), $p->getBody()]];
    }],
    'nayose.nayose.normalize_person' => ['string int', 'string', function ($s, $f) {
        return Nayose::normalizePerson($s, $f);
    }],
    'nayose.nayose.normalize_kana' => ['string int', 'string', function ($s, $f) {
        return Nayose::normalizeKana($s, $f);
    }],
    'nayose.nayose.normalize_address' => ['string int', 'string', function ($s, $f) {
        return Nayose::normalizeAddress($s, $f);
    }],
    'nayose.nayose.standard_kanji' => ['string', 'string', function ($s) {
        return Nayose::standardKanji($s);
    }],
];
