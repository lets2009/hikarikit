<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Bizcore;

/**
 * 小さな多倍長整数（符号つき・任意の長さ。docs/boundary-rules.md §3.3b）。拡張（gmp・bcmath）に頼らない。浮動小数点を使わない。
 *
 * 10^9 を底とする 32 ビット未満の「けた」の配列で持つ（小さい位から。上位の 0 は持たない）。値は変えない（不変）。
 * 足す・引く・掛ける・割る（0 の方へ切り捨て tdiv / tmod と、床 fdiv / fmod）・比べる・64 ビットへの変換（入らなければ null）・10 進の文字列。
 * PHP の int は、あふれると float になるので、あふれうる計算はこの部品に渡す。
 *
 * @internal
 */
final class Big
{
    const BASE = 1000000000;
    const BASE_DIGITS = 9;

    /** @var int -1・0・1 */
    private $sign;
    /** @var int[] 小さい位から。上位の 0 は無い。0 は空 */
    private $mag;

    /** @var Big|null */
    private static $ZERO = null;
    /** @var Big|null */
    private static $INT_MAX = null;
    /** @var Big|null */
    private static $INT_MIN = null;

    /** @param int[] $mag */
    private function __construct(int $sign, array $mag)
    {
        $this->sign = $sign;
        $this->mag = $mag;
    }

    // ---- 作る
    public static function zero(): Big
    {
        if (self::$ZERO === null) {
            self::$ZERO = new Big(0, []);
        }
        return self::$ZERO;
    }

    public static function ofInt(int $v): Big
    {
        if ($v === 0) {
            return self::zero();
        }
        if ($v === PHP_INT_MIN) {
            return self::ofString('-9223372036854775808');
        }
        $neg = $v < 0;
        $a = $neg ? -$v : $v;
        $mag = [];
        while ($a > 0) {
            $mag[] = $a % self::BASE;
            $a = intdiv($a, self::BASE);
        }
        return new Big($neg ? -1 : 1, $mag);
    }

    /** int か Big を Big にする */
    public static function of($v): Big
    {
        return $v instanceof Big ? $v : self::ofInt($v);
    }

    /** `-?[0-9]+`（呼ぶ側が形を確かめておく。先頭の 0 はあってよい） */
    public static function ofString(string $s): Big
    {
        $neg = false;
        if ($s !== '' && $s[0] === '-') {
            $neg = true;
            $s = substr($s, 1);
        }
        $s = ltrim($s, '0');
        $n = strlen($s);
        if ($n === 0) {
            return self::zero();
        }
        $mag = [];
        for ($end = $n; $end > 0; $end -= self::BASE_DIGITS) {
            $start = $end - self::BASE_DIGITS;
            if ($start < 0) {
                $start = 0;
            }
            $mag[] = (int) substr($s, $start, $end - $start);
        }
        return new Big($neg ? -1 : 1, $mag);
    }

    /** 10^k（k >= 0） */
    public static function pow10(int $k): Big
    {
        $q = intdiv($k, self::BASE_DIGITS);
        $r = $k % self::BASE_DIGITS;
        $mag = array_fill(0, $q, 0);
        $mag[] = (int) str_pad('1', $r + 1, '0');
        return new Big(1, $mag);
    }

    // ---- 調べる
    public function sign(): int
    {
        return $this->sign;
    }

    public function isZero(): bool
    {
        return $this->sign === 0;
    }

    public function isNeg(): bool
    {
        return $this->sign < 0;
    }

    public function neg(): Big
    {
        return $this->sign === 0 ? $this : new Big(-$this->sign, $this->mag);
    }

    public function abs(): Big
    {
        return $this->sign < 0 ? new Big(1, $this->mag) : $this;
    }

    /** 偶数か */
    public function isEven(): bool
    {
        return $this->sign === 0 || ($this->mag[0] % 2) === 0;
    }

    /** 10 進の桁数（0 は 1。符号は数えない） */
    public function digits(): int
    {
        if ($this->sign === 0) {
            return 1;
        }
        $n = count($this->mag);
        return ($n - 1) * self::BASE_DIGITS + strlen((string) $this->mag[$n - 1]);
    }

    /** 64 ビットに入るなら int、入らなければ null（−2^63 も入る値として返す） */
    public function toInt(): ?int
    {
        if ($this->sign === 0) {
            return 0;
        }
        if (count($this->mag) > 3) {
            return null;
        }
        if ($this->sign > 0) {
            if (self::cmp($this, self::intMax()) > 0) {
                return null;
            }
            return $this->magToInt();
        }
        if (self::cmp($this, self::intMin()) < 0) {
            return null;
        }
        if (self::cmp($this, self::intMin()) === 0) {
            return PHP_INT_MIN;
        }
        return -$this->magToInt();
    }

    /** |v| <= 2^63-1 の絶対値を int にする（呼ぶ側が収まることを確かめている） */
    private function magToInt(): int
    {
        $v = 0;
        for ($i = count($this->mag) - 1; $i >= 0; $i--) {
            $v = $v * self::BASE + $this->mag[$i];
        }
        return $v;
    }

    /** 絶対値が 2^63−1 以下か（check_i64 に当たる。−2^63 は入らないものとする） */
    public function fitsI64(): bool
    {
        return count($this->mag) <= 3 && self::cmp($this->abs(), self::intMax()) <= 0;
    }

    private static function intMax(): Big
    {
        if (self::$INT_MAX === null) {
            self::$INT_MAX = self::ofString('9223372036854775807');
        }
        return self::$INT_MAX;
    }

    private static function intMin(): Big
    {
        if (self::$INT_MIN === null) {
            self::$INT_MIN = self::ofString('-9223372036854775808');
        }
        return self::$INT_MIN;
    }

    public function toString(): string
    {
        if ($this->sign === 0) {
            return '0';
        }
        $n = count($this->mag);
        $s = (string) $this->mag[$n - 1];
        for ($i = $n - 2; $i >= 0; $i--) {
            $s .= str_pad((string) $this->mag[$i], self::BASE_DIGITS, '0', STR_PAD_LEFT);
        }
        return ($this->sign < 0 ? '-' : '') . $s;
    }

    public function __toString(): string
    {
        return $this->toString();
    }

    // ---- 比べる
    /** 絶対値の比べ（-1・0・1） */
    private static function cmpMag(array $a, array $b): int
    {
        $na = count($a);
        $nb = count($b);
        if ($na !== $nb) {
            return $na < $nb ? -1 : 1;
        }
        for ($i = $na - 1; $i >= 0; $i--) {
            if ($a[$i] !== $b[$i]) {
                return $a[$i] < $b[$i] ? -1 : 1;
            }
        }
        return 0;
    }

    /** 比べる（-1・0・1）。引数は int でも Big でもよい */
    public static function cmp($a, $b): int
    {
        $a = self::of($a);
        $b = self::of($b);
        if ($a->sign !== $b->sign) {
            return $a->sign < $b->sign ? -1 : 1;
        }
        if ($a->sign === 0) {
            return 0;
        }
        $c = self::cmpMag($a->mag, $b->mag);
        return $a->sign > 0 ? $c : -$c;
    }

    // ---- 絶対値の計算
    private static function addMag(array $a, array $b): array
    {
        if (count($a) < count($b)) {
            $t = $a;
            $a = $b;
            $b = $t;
        }
        $out = [];
        $carry = 0;
        $nb = count($b);
        $na = count($a);
        for ($i = 0; $i < $na; $i++) {
            $s = $a[$i] + ($i < $nb ? $b[$i] : 0) + $carry;
            if ($s >= self::BASE) {
                $s -= self::BASE;
                $carry = 1;
            } else {
                $carry = 0;
            }
            $out[] = $s;
        }
        if ($carry > 0) {
            $out[] = $carry;
        }
        return $out;
    }

    /** a - b（|a| >= |b|） */
    private static function subMag(array $a, array $b): array
    {
        $out = [];
        $borrow = 0;
        $na = count($a);
        $nb = count($b);
        for ($i = 0; $i < $na; $i++) {
            $d = $a[$i] - ($i < $nb ? $b[$i] : 0) - $borrow;
            if ($d < 0) {
                $d += self::BASE;
                $borrow = 1;
            } else {
                $borrow = 0;
            }
            $out[] = $d;
        }
        return self::trim($out);
    }

    private static function trim(array $m): array
    {
        $n = count($m);
        while ($n > 0 && $m[$n - 1] === 0) {
            array_pop($m);
            $n--;
        }
        return $m;
    }

    private static function mulMag(array $a, array $b): array
    {
        $na = count($a);
        $nb = count($b);
        if ($na === 0 || $nb === 0) {
            return [];
        }
        $out = array_fill(0, $na + $nb, 0);
        for ($i = 0; $i < $na; $i++) {
            $ai = $a[$i];
            if ($ai === 0) {
                continue;
            }
            $carry = 0;
            for ($j = 0; $j < $nb; $j++) {
                $cur = $out[$i + $j] + $ai * $b[$j] + $carry;   // 最大でも約 10^18 + 2×10^9 で 64 ビットに入る
                $carry = intdiv($cur, self::BASE);
                $out[$i + $j] = $cur - $carry * self::BASE;
            }
            $k = $i + $nb;
            while ($carry > 0) {
                $cur = $out[$k] + $carry;
                $carry = intdiv($cur, self::BASE);
                $out[$k] = $cur - $carry * self::BASE;
                $k++;
            }
        }
        return self::trim($out);
    }

    /** 絶対値を 1 けたの数 d（0 < d < BASE）で割る → [商のけた, 余り] */
    private static function divSmall(array $a, int $d): array
    {
        $q = [];
        $rem = 0;
        for ($i = count($a) - 1; $i >= 0; $i--) {
            $cur = $rem * self::BASE + $a[$i];
            $qi = intdiv($cur, $d);
            $rem = $cur - $qi * $d;
            $q[$i] = $qi;
        }
        ksort($q);
        return [self::trim(array_values($q)), $rem];
    }

    /** 絶対値の割り算（b は 0 でない）→ [商, 余り] のけた配列（クヌースのアルゴリズム D） */
    private static function divMag(array $a, array $b): array
    {
        if (self::cmpMag($a, $b) < 0) {
            return [[], $a];
        }
        $n = count($b);
        if ($n === 1) {
            list($q, $r) = self::divSmall($a, $b[0]);
            return [$q, $r === 0 ? [] : [$r]];
        }
        // 正規化: 上位のけたが BASE/2 以上になるように d 倍する
        $d = intdiv(self::BASE, $b[$n - 1] + 1);
        $u = self::mulSmall($a, $d);
        $v = self::mulSmall($b, $d);
        $m = count($a) - $n;
        while (count($u) < count($a) + 1) {
            $u[] = 0;
        }
        $q = array_fill(0, $m + 1, 0);
        $vTop = $v[$n - 1];
        $vSec = $v[$n - 2];
        for ($j = $m; $j >= 0; $j--) {
            $num = $u[$j + $n] * self::BASE + $u[$j + $n - 1];
            $qhat = intdiv($num, $vTop);
            $rhat = $num - $qhat * $vTop;
            while ($qhat >= self::BASE || $qhat * $vSec > $rhat * self::BASE + $u[$j + $n - 2]) {
                $qhat--;
                $rhat += $vTop;
                if ($rhat >= self::BASE) {
                    break;
                }
            }
            // u[j .. j+n] -= qhat * v
            $borrow = 0;
            $carry = 0;
            for ($i = 0; $i < $n; $i++) {
                $p = $qhat * $v[$i] + $carry;
                $carry = intdiv($p, self::BASE);
                $sub = $u[$i + $j] - ($p - $carry * self::BASE) - $borrow;
                if ($sub < 0) {
                    $sub += self::BASE;
                    $borrow = 1;
                } else {
                    $borrow = 0;
                }
                $u[$i + $j] = $sub;
            }
            $sub = $u[$j + $n] - $carry - $borrow;
            if ($sub < 0) {
                $sub += self::BASE;
                $borrow = 1;
            } else {
                $borrow = 0;
            }
            $u[$j + $n] = $sub;
            if ($borrow !== 0) {
                // qhat が 1 大きかった: 足し戻す
                $qhat--;
                $carry = 0;
                for ($i = 0; $i < $n; $i++) {
                    $s = $u[$i + $j] + $v[$i] + $carry;
                    if ($s >= self::BASE) {
                        $s -= self::BASE;
                        $carry = 1;
                    } else {
                        $carry = 0;
                    }
                    $u[$i + $j] = $s;
                }
                $u[$j + $n] = ($u[$j + $n] + $carry) % self::BASE;
            }
            $q[$j] = $qhat;
        }
        // 余り = u[0..n-1] を d で割る
        $rem = self::trim(array_slice($u, 0, $n));
        if (count($rem) > 0) {
            list($rem, ) = self::divSmall($rem, $d);
        }
        return [self::trim($q), $rem];
    }

    private static function mulSmall(array $a, int $d): array
    {
        $out = [];
        $carry = 0;
        foreach ($a as $x) {
            $cur = $x * $d + $carry;
            $carry = intdiv($cur, self::BASE);
            $out[] = $cur - $carry * self::BASE;
        }
        if ($carry > 0) {
            $out[] = $carry;
        }
        return $out;
    }

    // ---- 四則
    /** @param int|Big $o */
    public function add($o): Big
    {
        $o = self::of($o);
        if ($o->sign === 0) {
            return $this;
        }
        if ($this->sign === 0) {
            return $o;
        }
        if ($this->sign === $o->sign) {
            return new Big($this->sign, self::addMag($this->mag, $o->mag));
        }
        $c = self::cmpMag($this->mag, $o->mag);
        if ($c === 0) {
            return self::zero();
        }
        if ($c > 0) {
            return new Big($this->sign, self::subMag($this->mag, $o->mag));
        }
        return new Big($o->sign, self::subMag($o->mag, $this->mag));
    }

    /** @param int|Big $o */
    public function sub($o): Big
    {
        return $this->add(self::of($o)->neg());
    }

    /** @param int|Big $o */
    public function mul($o): Big
    {
        $o = self::of($o);
        if ($this->sign === 0 || $o->sign === 0) {
            return self::zero();
        }
        return new Big($this->sign * $o->sign, self::mulMag($this->mag, $o->mag));
    }

    /** 10^k 倍（k >= 0） */
    public function mulPow10(int $k): Big
    {
        return $k === 0 ? $this : $this->mul(self::pow10($k));
    }

    /**
     * 0 の方へ切り捨てた商と、被除数と同じ符号の余り → [商, 余り]。割る数が 0 なら \DivisionByZeroError。
     *
     * @param int|Big $o
     * @return Big[]
     */
    public function tdivmod($o): array
    {
        $o = self::of($o);
        if ($o->sign === 0) {
            throw new \DivisionByZeroError('0 で割れません');
        }
        if ($this->sign === 0) {
            return [self::zero(), self::zero()];
        }
        list($q, $r) = self::divMag($this->mag, $o->mag);
        $qs = $this->sign * $o->sign;
        return [count($q) === 0 ? self::zero() : new Big($qs, $q),
            count($r) === 0 ? self::zero() : new Big($this->sign, $r)];
    }

    /**
     * 床（負の無限大の方）の商と、割る数と同じ符号の余り（Python の divmod と同じ）→ [商, 余り]
     *
     * @param int|Big $o
     * @return Big[]
     */
    public function fdivmod($o): array
    {
        $o = self::of($o);
        list($q, $r) = $this->tdivmod($o);
        if ($r->sign !== 0 && $r->sign !== $o->sign) {
            $q = $q->sub(1);
            $r = $r->add($o);
        }
        return [$q, $r];
    }

    /** @param int|Big $o */
    public function tdiv($o): Big
    {
        return $this->tdivmod($o)[0];
    }

    /** @param int|Big $o */
    public function tmod($o): Big
    {
        return $this->tdivmod($o)[1];
    }

    /** @param int|Big $o */
    public function fdiv($o): Big
    {
        return $this->fdivmod($o)[0];
    }

    /** @param int|Big $o */
    public function fmod($o): Big
    {
        return $this->fdivmod($o)[1];
    }

    /** 平方根の整数部（0 以上。ニュートン法。浮動小数点を使わない） */
    public function isqrt(): Big
    {
        if ($this->sign < 0) {
            throw new \InvalidArgumentException('負の数の平方根です');
        }
        if ($this->sign === 0) {
            return $this;
        }
        $x = self::pow10(intdiv($this->digits() + 1, 2));   // √n 以上
        while (true) {
            $y = $x->add($this->tdiv($x))->tdiv(2);
            if (self::cmp($y, $x) >= 0) {
                return $x;
            }
            $x = $y;
        }
    }

    /** n^e（e >= 0） */
    public function pow(int $e): Big
    {
        $r = self::ofInt(1);
        $b = $this;
        while ($e > 0) {
            if (($e & 1) === 1) {
                $r = $r->mul($b);
            }
            $e >>= 1;
            if ($e > 0) {
                $b = $b->mul($b);
            }
        }
        return $r;
    }
}
