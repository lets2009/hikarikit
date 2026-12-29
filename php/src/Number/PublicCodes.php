<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Number;

use MileageTechno\HikariKit\Number\ErrorCodes as NumberErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Number\ErrorCodes as LookCodes;

/**
 * 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
 *
 * isValid* は形式の検査だけ（実在するかは分からない）。不正な入力（null を含む）は false。
 * *CheckDigit は不正な入力（null を含む）に HikariKitNumberException。
 * 文字列以外（int など）を渡すと strict_types により TypeError になる。
 */
final class PublicCodes
{
    private const PREFECTURES = [
        '北海道', '青森県', '岩手県', '宮城県', '秋田県', '山形県', '福島県', '茨城県', '栃木県', '群馬県',
        '埼玉県', '千葉県', '東京都', '神奈川県', '新潟県', '富山県', '石川県', '福井県', '山梨県', '長野県',
        '岐阜県', '静岡県', '愛知県', '三重県', '滋賀県', '京都府', '大阪府', '兵庫県', '奈良県', '和歌山県',
        '鳥取県', '島根県', '岡山県', '広島県', '山口県', '徳島県', '香川県', '愛媛県', '高知県', '福岡県',
        '佐賀県', '長崎県', '熊本県', '大分県', '宮崎県', '鹿児島県', '沖縄県',
    ];

    /** 学校種（第 1〜2 桁）の 13 通り */
    private const SCHOOL_KINDS = ['A1', 'A2', 'B1', 'C1', 'C2', 'D1', 'D2', 'E1', 'F1', 'F2', 'G1', 'H1', 'H2'];

    private function __construct()
    {
    }

    // ---- 都道府県コード ---------------------------------------------------

    /** 都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら null */
    public static function prefectureName(?string $code): ?string
    {
        if (!self::isDigits($code, 2)) {
            return null;
        }
        $n = (int) $code;
        return ($n >= 1 && $n <= 47) ? self::PREFECTURES[$n - 1] : null;
    }

    // ---- 全国地方公共団体コード -------------------------------------------

    /**
     * 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。
     *
     * @param string|null $body 第 1〜5 桁
     * @throws HikariKitNumberException
     */
    public static function localGovernmentCodeCheckDigit(?string $body): int
    {
        try {
            if (!self::isDigits($body, 5)) {
                throw new HikariKitNumberException(
                    '地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください'
                , NumberErrorCodes::BAD_PUBLIC_CODE_BODY);
            }
            $w = [6, 5, 4, 3, 2];
            $sum = 0;
            for ($i = 0; $i < 5; $i++) {
                $sum += (int) $body[$i] * $w[$i];
            }
            return (11 - $sum % 11) % 10;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT, [$body]);
        }
    }

    /** 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか */
    public static function isValidLocalGovernmentCode(?string $code): bool
    {
        if (!self::isDigits($code, 6) || self::prefectureName(substr($code, 0, 2)) === null) {
            return false;
        }
        return self::localGovernmentCodeCheckDigit(substr($code, 0, 5)) === (int) $code[5];
    }

    // ---- 学校コード -------------------------------------------------------

    /**
     * 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
     * 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
     *
     * @param string|null $body 先頭 12 桁（例 "B14821234567"）
     * @throws HikariKitNumberException
     */
    public static function schoolCodeCheckDigit(?string $body): int
    {
        try {
            if ($body === null || strlen($body) !== 12 || $body[0] < 'A' || $body[0] > 'H'
                || !self::isDigits(substr($body, 1), 11)) {
                throw new HikariKitNumberException('学校コードの先頭 12 桁が不正です', NumberErrorCodes::BAD_PUBLIC_CODE_BODY);
            }
            return self::schoolCd($body, true);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT, [$body]);
        }
    }

    /**
     * 学校コード（13 桁）として正しいか。
     *
     * @param bool $lenient true なら「積の桁を足さない計算」の検査数字も正しいとする。
     *     文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある（2023〜2026 年設定）。
     *     false（既定）なら資料どおりの計算だけを正しいとする。
     */
    public static function isValidSchoolCode(?string $code, bool $lenient = false): bool
    {
        if ($code === null || strlen($code) !== 13 || !self::schoolBodyOk(substr($code, 0, 12))) {
            return false;
        }
        $c = $code[12];
        if ($c < '0' || $c > '9') {
            return false;
        }
        $cd = (int) $c;
        return $cd === self::schoolCd($code, true) || ($lenient && $cd === self::schoolCd($code, false));
    }

    /** 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁） */
    private static function schoolBodyOk(string $b): bool
    {
        if (!in_array(substr($b, 0, 2), self::SCHOOL_KINDS, true)) {
            return false;
        }
        if (self::prefectureName(substr($b, 2, 2)) === null) {
            return false;
        }
        $div = $b[4];
        if ($div < '1' || $div > '3') {
            return false;
        }
        return self::isDigits(substr($b, 5, 7), 7) && $b[5] !== '0';
    }

    private static function schoolCd(string $code, bool $split): int
    {
        $digits = sprintf('%02d', ord($code[0]) - ord('A') + 1) . substr($code, 1, 11);
        $sum = 0;
        for ($i = 0; $i < strlen($digits); $i++) {
            $p = (int) $digits[$i] * ($i % 2 === 0 ? 1 : 2);
            $sum += $split ? intdiv($p, 10) + $p % 10 : $p;
        }
        return (10 - $sum % 10) % 10;
    }

    // ---- 保険者番号 -------------------------------------------------------

    /**
     * 保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）。
     *
     * @param string|null $body 検証番号を除いた 7 桁（国民健康保険は 5 桁）
     * @throws HikariKitNumberException
     */
    public static function insurerNumberCheckDigit(?string $body): int
    {
        try {
            if (!self::isDigits($body, 7) && !self::isDigits($body, 5)) {
                throw new HikariKitNumberException(
                    '保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください'
                , NumberErrorCodes::BAD_PUBLIC_CODE_BODY);
            }
            $len = strlen($body);
            $sum = 0;
            for ($n = 1; $n <= $len; $n++) {
                $p = (int) $body[$len - $n] * ($n % 2 === 1 ? 2 : 1);
                $sum += intdiv($p, 10) + $p % 10;
            }
            return (10 - $sum % 10) % 10;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT, [$body]);
        }
    }

    /** 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか */
    public static function isValidInsurerNumber(?string $code): bool
    {
        if (!self::isDigits($code, 8) && !self::isDigits($code, 6)) {
            return false;
        }
        $len = strlen($code);
        return self::insurerNumberCheckDigit(substr($code, 0, $len - 1)) === (int) $code[$len - 1];
    }

    private static function isDigits(?string $s, int $len): bool
    {
        return $s !== null && strlen($s) === $len && preg_match('/\A[0-9]+\z/', $s) === 1;
    }
}
