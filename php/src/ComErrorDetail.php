<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit;

use Closure;
use Countable;
use DateTimeInterface;
use InvalidArgumentException;
use ReflectionClass;

/**
 * エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用。利用者は呼ばない）。
 *
 * 公開の関数の出入口で catch し、番号から見る引数を選んで `（引数 taxable_income: 負の数）` を文の末尾に足す。
 * 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。
 * 区分の番号・日数・桁数・年などは値を書く。指定の書き方は tools/error_look.py、書く形は docs/error-detail.md、手本は Python 版 com_error_detail.py。
 *
 * @internal
 */
final class ComErrorDetail
{
    private function __construct()
    {
    }

    /** バイト列として渡す（PHP ではバイト列も string なので、文字列と区別する）。エラーのときだけ呼ぶ。 */
    public static function bytes(string $data): ComErrorBytes
    {
        return new ComErrorBytes($data);
    }

    /** UTF-8 のコードポイントの数（mbstring が無くても動く。続きのバイトを数えない）。 */
    private static function length(string $s): int
    {
        return strlen($s) - (int) preg_match_all('/[\x80-\xBF]/', $s);
    }

    /**
     * 値の書き方。$show が真なら値、偽なら形だけ。
     *
     * @param mixed $value
     */
    public static function shape($value, bool $show): string
    {
        if ($value === null) {
            return '値なし';
        }
        if (is_bool($value)) {
            return $show ? ($value ? 'true' : 'false') : '値';
        }
        if (is_int($value)) {
            if ($show) {
                return (string) $value;
            }
            return $value < 0 ? '負の数' : ($value === 0 ? '0' : strlen((string) $value) . ' 桁の数');
        }
        if (is_string($value)) {
            return $value === '' ? '空の文字列' : self::length($value) . ' 文字';
        }
        if ($value instanceof ComErrorBytes) {
            return strlen($value->data) . ' バイト';
        }
        if ($value instanceof DateTimeInterface) {
            return '日付';
        }
        if (is_array($value) || $value instanceof Countable) {
            return count($value) . ' 件';
        }
        return '値';
    }

    /**
     * 足す文（見る引数が分からなければ空文字）。候補が 2 つ以上でも、エラーの場所が引数の名前（`table:3` など）ならその 1 つにする。
     *
     * @param array<int, mixed> $args
     */
    public static function detail(string $spec, string $code, array $args, ?string $where = null): string
    {
        $bar = strpos($spec, '|');
        if ($bar === false) {
            return '';
        }
        $at = null;
        foreach (explode(' ', substr($spec, $bar + 1)) as $x) {
            $kv = explode('=', $x, 2);
            if ($kv[0] === $code && isset($kv[1])) {
                $at = $kv[1];
            }
        }
        if ($at === null) {
            return '';
        }
        $names = explode(',', substr($spec, 0, $bar));
        $idx = array_map('intval', explode('.', $at));
        if ($where !== null) {
            $place = explode(':', $where, 2)[0];
            $hit = [];
            foreach ($idx as $i) {
                if (rtrim($names[$i], '=-') === $place) {
                    $hit[] = $i;
                }
            }
            if ($hit) {
                $idx = $hit;
            }
        }
        $out = [];
        foreach ($idx as $i) {
            $n = $names[$i];
            $last = substr($n, -1);
            $out[] = $last === '-' ? substr($n, 0, -1)
                : rtrim($n, '=') . ': ' . self::shape($args[$i] ?? null, $last === '=');
        }
        return '（引数 ' . implode('、', $out) . '）';
    }

    /**
     * 公開の関数の catch から呼ぶ。文の末尾に見る引数を足して、同じ例外を返す（型・番号・種類・場所・スタックは変えない）。
     * 中で別の公開の関数を呼んでいても、いちばん外側（利用者が呼んだ関数）の引数で書き直す。
     *
     * @param array<int, mixed> $args 指定の `|` の左と同じ順の引数
     */
    public static function look(InvalidArgumentException $e, string $spec, array $args): InvalidArgumentException
    {
        $code = method_exists($e, 'getErrorCode') ? $e->getErrorCode() : null;
        if (!is_string($code) || $code === '') {
            return $e;
        }
        $msg = $e->getMessage();
        $cut = strpos($msg, '（引数 ');
        $where = method_exists($e, 'getWhere') ? $e->getWhere() : null;
        $text = ($cut === false ? $msg : substr($msg, 0, $cut)) . self::detail($spec, $code, $args, $where);
        if ($text !== $msg && !(new ReflectionClass($e))->isInternal()) {
            // message は protected なので、例外の型の中に入り込んで差し替える（型を増やさない・元のスタックを残す）
            Closure::bind(function (string $m): void {
                $this->message = $m;
            }, $e, get_class($e))($text);
        }
        return $e;
    }
}

/** バイト列の目印（ComErrorDetail::bytes）。 */
final class ComErrorBytes
{
    /** @var string */
    public $data;

    public function __construct(string $data)
    {
        $this->data = $data;
    }
}
