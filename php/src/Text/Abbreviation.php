<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Text;

/** 口座名義の略語表の 1 行（Java 版の Zengin.Abbreviation） */
final class Abbreviation
{
    /** 法人略語（株式会社 → ｶ など）。かっこを付ける */
    const CORP = 'CORP';
    /** 営業所略語（営業所 → ｴｲ など）。かっこを付ける */
    const OFFICE = 'OFFICE';
    /** 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない */
    const BUSINESS = 'BUSINESS';

    /** @var string */
    private $category;
    /** @var string */
    private $name;
    /** @var string */
    private $kana;

    /** @internal */
    public function __construct(string $category, string $name, string $kana)
    {
        $this->category = $category;
        $this->name = $name;
        $this->kana = $kana;
    }

    /** 種類（CORP / OFFICE / BUSINESS） */
    public function getCategory(): string
    {
        return $this->category;
    }

    /** 正式名称（漢字） */
    public function getName(): string
    {
        return $this->name;
    }

    /** 略語（半角カナ） */
    public function getKana(): string
    {
        return $this->kana;
    }
}
