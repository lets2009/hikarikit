<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\DatesCalc;

use DateTimeImmutable;
use DateTimeInterface;
use DateTimeZone;
use MileageTechno\HikariKit\Dates\Holidays;
use MileageTechno\HikariKit\DatesCalc\ErrorCodes as DatesCalcErrorCodes;
use MileageTechno\HikariKit\ComErrorCodes;
use MileageTechno\HikariKit\Dates\DateErrorCodes;

/**
 * 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の共通の部品。内部用。
 *
 * 日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・地域設定には頼らない）。
 * 公開の関数は DateTimeInterface（年月日だけを見る）で受け、DateTimeImmutable（UTC の 0 時）で返す。
 * 境目（ordOf・dateOf）だけで通日と変換する。エラーは日付モジュールと同じ種類（RANGE / INVALID / PARSE）。
 */
final class Core
{
    /** 一覧の要素・営業日を探す日数の上限 */
    const LIST_LIMIT = 3700;
    /** 祝日の範囲（年） */
    const HOL_MIN = 1955;
    const HOL_MAX = 2099;
    /** 和暦の範囲（年） */
    const WAREKI_MIN_YEAR = 1873;
    const WAREKI_MAX_YEAR = 2099;

    const MIN_ORD = 1;
    /** 9999-12-31 */
    const MAX_ORD = 3652059;

    const WD_KANJI = ['月', '火', '水', '木', '金', '土', '日'];
    const WD_EN3 = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const WD_EN = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

    private const CUM = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];

    /** @var array<int, array{string, string, string, int, ?int}>|null */
    private static $eras = null;
    /** @var array<int, ?string> */
    private static $holCache = [];
    /** @var DateTimeZone|null */
    private static $utc = null;

    private function __construct()
    {
    }

    // ---- エラー
    public static function rangeError(string $message = '日付が範囲外です', ?string $errorCode = null): HikariKitCalcException
    {
        return new HikariKitCalcException(HikariKitCalcException::RANGE, $message, $errorCode ?? DateErrorCodes::DATE_OUT_OF_RANGE);
    }

    public static function invalid(string $message = '不正な値です', ?string $errorCode = null): HikariKitCalcException
    {
        return new HikariKitCalcException(HikariKitCalcException::INVALID, $message, $errorCode);
    }

    public static function parseError(string $message = '読み取れません', ?string $errorCode = null): HikariKitCalcException
    {
        return new HikariKitCalcException(HikariKitCalcException::PARSE, $message, $errorCode);
    }

    // ---- 整数の計算
    /** 割る数と同じ符号の余り（b > 0 なら 0 以上） */
    public static function mod(int $a, int $b): int
    {
        $r = $a % $b;
        return $r < 0 ? $r + $b : $r;
    }

    /** 切り下げの割り算（b > 0） */
    public static function fdiv(int $a, int $b): int
    {
        return intdiv($a - self::mod($a, $b), $b);
    }

    /** 0 の方へ切り捨てる割り算 */
    public static function tdiv(int $a, int $b): int
    {
        return intdiv($a, $b);
    }

    /** 範囲の外へ出る大きさの整数を、結果が変わらない大きさに丸める（64 ビットのあふれを避ける） */
    public static function sat(int $n, int $limit): int
    {
        return $n > $limit ? $limit : ($n < -$limit ? -$limit : $n);
    }

    public static function isLeap(int $y): bool
    {
        return ($y % 4 === 0 && $y % 100 !== 0) || $y % 400 === 0;
    }

    public static function dim(int $y, int $m): int
    {
        if ($m === 2) {
            return self::isLeap($y) ? 29 : 28;
        }
        return ($m === 4 || $m === 6 || $m === 9 || $m === 11) ? 30 : 31;
    }

    /** 年月日 → 通日（0001-01-01 = 1） */
    public static function toOrd(int $y, int $m, int $d): int
    {
        $y1 = $y - 1;
        return $y1 * 365 + self::fdiv($y1, 4) - self::fdiv($y1, 100) + self::fdiv($y1, 400) + self::CUM[$m - 1]
            + ($m > 2 && self::isLeap($y) ? 1 : 0) + $d;
    }

    /** 通日 → [年, 月, 日] */
    public static function fromOrd(int $n): array
    {
        $r = $n - 1;
        $q400 = self::fdiv($r, 146097);
        $r -= $q400 * 146097;
        $q100 = min(self::fdiv($r, 36524), 3);
        $r -= $q100 * 36524;
        $q4 = self::fdiv($r, 1461);
        $r -= $q4 * 1461;
        $q1 = min(self::fdiv($r, 365), 3);
        $r -= $q1 * 365;
        $y = $q400 * 400 + $q100 * 100 + $q4 * 4 + $q1 + 1;
        $m = 1;
        while ($r >= self::dim($y, $m)) {
            $r -= self::dim($y, $m);
            $m++;
        }
        return [$y, $m, $r + 1];
    }

    /** ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜 */
    public static function isoWd(int $n): int
    {
        return self::mod($n - 1, 7) + 1;
    }

    /** 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE） */
    public static function chk(int $n): int
    {
        if ($n < self::MIN_ORD || $n > self::MAX_ORD) {
            throw self::rangeError();
        }
        return $n;
    }

    // ---- 日付型との変換
    /** DateTimeInterface → 通日（時刻・タイムゾーンは見ず、その日付の年月日だけを使う。年が 1〜9999 の外は RANGE） */
    public static function ordOf(DateTimeInterface $date): int
    {
        $y = (int) $date->format('Y');
        if ($y < 1 || $y > 9999) {
            throw self::rangeError();
        }
        return self::toOrd($y, (int) $date->format('n'), (int) $date->format('j'));
    }

    /** 通日 → DateTimeImmutable（UTC の 0 時。範囲外は RANGE） */
    public static function dateOf(int $n): DateTimeImmutable
    {
        self::chk($n);
        list($y, $m, $d) = self::fromOrd($n);
        if (self::$utc === null) {
            self::$utc = new DateTimeZone('UTC');
        }
        return new DateTimeImmutable(sprintf('%04d-%02d-%02d 00:00:00', $y, $m, $d), self::$utc);
    }

    public static function fmtDate(int $n): string
    {
        list($y, $m, $d) = self::fromOrd($n);
        return sprintf('%04d-%02d-%02d', $y, $m, $d);
    }

    /** 半角数字だけの（空でない）文字列か（ASCII だけで判定） */
    public static function isDig(string $s): bool
    {
        return $s !== '' && preg_match('/\A[0-9]+\z/', $s) === 1;
    }

    /** `YYYY-MM-DD`（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。 */
    /**
     * 文字数（コードポイント）を、バイト数に揃える: ASCII でない 1 文字を 1 バイト（DEL）にする。
     * 形の検査（長さ・区切りの位置）を、手本（Python 版）の文字数のとおりに行うための部品。
     * 元の文字は数字でも区切りでもないので、検査の結果は変わらない（UTF-8 として読めない入力はそのまま返す）。
     */
    public static function cpFold(string $s): string
    {
        $r = preg_replace('/[^\x00-\x7F]/u', "\x7F", $s);
        return $r === null ? $s : $r;
    }

    public static function parseIso(string $s): int
    {
        if (strlen($s) !== 10 || $s[4] !== '-' || $s[7] !== '-' || !self::isDig(substr($s, 0, 4))
            || !self::isDig(substr($s, 5, 2)) || !self::isDig(substr($s, 8))) {
            throw self::invalid('YYYY-MM-DD の形ではありません', DatesCalcErrorCodes::DATE_FORMAT);
        }
        $y = (int) substr($s, 0, 4);
        $m = (int) substr($s, 5, 2);
        $d = (int) substr($s, 8);
        if ($y < 1 || $m < 1 || $m > 12 || $d < 1 || $d > self::dim($y, $m)) {
            throw self::invalid('存在しない日付です', ComErrorCodes::NO_SUCH_DATE);
        }
        return self::toOrd($y, $m, $d);
    }

    /** `YYYY-MM` → [年, 月]。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。 */
    public static function parseYm(string $s): array
    {
        if (strlen($s) !== 7 || $s[4] !== '-' || !self::isDig(substr($s, 0, 4)) || !self::isDig(substr($s, 5))) {
            throw self::invalid('YYYY-MM の形ではありません', DatesCalcErrorCodes::YEAR_MONTH_FORMAT);
        }
        $y = (int) substr($s, 0, 4);
        $m = (int) substr($s, 5);
        if ($m < 1 || $m > 12) {
            throw self::invalid('月は 1〜12 です', DatesCalcErrorCodes::BAD_MONTH);
        }
        if ($y < 1) {
            throw self::rangeError();
        }
        return [$y, $m];
    }

    public static function fmtYm(int $y, int $m): string
    {
        return sprintf('%04d-%02d', $y, $m);
    }

    /** 年月に k か月を足す → [年, 月]（年が 1〜9999 の外は RANGE） */
    public static function ymAdd(int $y, int $m, int $k): array
    {
        $k = self::sat($k, 200000);
        $t = $y * 12 + ($m - 1) + $k;
        $y2 = self::fdiv($t, 12);
        $m2 = self::mod($t, 12) + 1;
        if ($y2 < 1 || $y2 > 9999) {
            throw self::rangeError();
        }
        return [$y2, $m2];
    }

    public static function needYear(int $y): void
    {
        if ($y < 1 || $y > 9999) {
            throw self::rangeError('年は 1〜9999 です', DateErrorCodes::YEAR_OUT_OF_RANGE);
        }
    }

    public static function needMonth(int $m): void
    {
        if ($m < 1 || $m > 12) {
            throw self::invalid('月は 1〜12 です', DatesCalcErrorCodes::BAD_MONTH);
        }
    }

    // ---- 元号（[名前, 略記の英字, 1 文字, 初日, 末日 または null]）
    public static function eras(): array
    {
        if (self::$eras === null) {
            self::$eras = [
                ['明治', 'M', '明', self::toOrd(1868, 1, 25), self::toOrd(1912, 7, 29)],
                ['大正', 'T', '大', self::toOrd(1912, 7, 30), self::toOrd(1926, 12, 24)],
                ['昭和', 'S', '昭', self::toOrd(1926, 12, 25), self::toOrd(1989, 1, 7)],
                ['平成', 'H', '平', self::toOrd(1989, 1, 8), self::toOrd(2019, 4, 30)],
                ['令和', 'R', '令', self::toOrd(2019, 5, 1), null],
            ];
        }
        return self::$eras;
    }

    public static function warekiMinOrd(): int
    {
        return self::toOrd(self::WAREKI_MIN_YEAR, 1, 1);
    }

    public static function warekiMaxOrd(): int
    {
        return self::toOrd(self::WAREKI_MAX_YEAR, 12, 31);
    }

    /** 通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE） */
    public static function eraOfOrd(int $n): array
    {
        if ($n < self::warekiMinOrd() || $n > self::warekiMaxOrd()) {
            throw self::rangeError('和暦は 1873-01-01〜2099-12-31 だけです', DateErrorCodes::WAREKI_OUT_OF_RANGE);
        }
        $eras = self::eras();
        for ($i = count($eras) - 1; $i >= 0; $i--) {
            if ($n >= $eras[$i][3]) {
                return $eras[$i];
            }
        }
        throw new \LogicException('到達しない');
    }

    /** [元号の行, 元号の年] */
    public static function eraParts(int $n): array
    {
        $e = self::eraOfOrd($n);
        return [$e, self::fromOrd($n)[0] - self::fromOrd($e[3])[0] + 1];
    }

    // ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
    /** 祝日の名前。祝日でなければ null。1955〜2099 年の外は RANGE。 */
    public static function holidayName(int $n): ?string
    {
        if (array_key_exists($n, self::$holCache)) {
            return self::$holCache[$n];
        }
        list($y, $m, $d) = self::fromOrd($n);
        if ($y < self::HOL_MIN || $y > self::HOL_MAX) {
            throw self::rangeError('祝日は 1955〜2099 年だけです', DateErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE);
        }
        if (count(self::$holCache) > 20000) {
            self::$holCache = [];
        }
        self::$holCache[$n] = Holidays::nameOf(self::dateOf($n));
        return self::$holCache[$n];
    }
}
