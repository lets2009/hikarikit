<?php

declare(strict_types=1);

namespace HikariKitRunner;

/** 型の誤り・形の誤り（!PROTOCOL） */
final class ProtocolError extends \Exception
{
}

/** 実行役が自分で返すエラー（表記 code は !INVALID など） */
final class RunnerError extends \Exception
{
    /** @var string */
    public $code2;

    /** 番号（HK-…）は共通の部品から定数で引かず文字列で書く（分野を選んで組み立てたとき、無い分野の定数を参照しないため） */
    public function __construct(string $code, string $message = '', ?string $errorCode = null)
    {
        parent::__construct($errorCode === null ? $message : '[' . $errorCode . '] ' . $message);
        $this->code2 = $code;
    }
}

/**
 * 値の読み書き（docs/runner-protocol.md「値の書き方」）。
 * 型は int long string bool date enum bytes table list:型。
 */
final class Values
{
    const NULL = '!NULL';

    /** 文字列の \t \n \\ をもどす（ほかの「\」はそのまま） */
    public static function unescape(string $s): string
    {
        if (strpos($s, '\\') === false) {
            return $s;
        }
        $out = '';
        $n = strlen($s);
        for ($i = 0; $i < $n; $i++) {
            $c = $s[$i];
            if ($c === '\\' && $i + 1 < $n && ($s[$i + 1] === 't' || $s[$i + 1] === 'n' || $s[$i + 1] === 'r' || $s[$i + 1] === '\\')) {
                $x = $s[$i + 1];
                $out .= $x === 't' ? "\t" : ($x === 'n' ? "\n" : ($x === 'r' ? "\r" : '\\'));
                $i++;
            } else {
                $out .= $c;
            }
        }
        return $out;
    }

    public static function escape(string $s): string
    {
        return str_replace(["\\", "\t", "\n", "\r"], ['\\\\', '\\t', '\\n', '\\r'], $s);
    }

    /** 表・リスト用: 「\」で始まる 2 文字（\; \| \\）を 1 つとして区切る。要素の「\」はまだ外さない */
    private static function splitUnescaped(string $s, string $sep): array
    {
        $parts = [];
        $cur = '';
        $n = strlen($s);
        $i = 0;
        while ($i < $n) {
            $c = $s[$i];
            if ($c === '\\' && $i + 1 < $n) {
                $cur .= substr($s, $i, 2);
                $i += 2;
            } elseif ($c === $sep) {
                $parts[] = $cur;
                $cur = '';
                $i++;
            } else {
                $cur .= $c;
                $i++;
            }
        }
        $parts[] = $cur;
        return $parts;
    }

    private static function cellUnescape(string $s): string
    {
        $out = '';
        $n = strlen($s);
        for ($i = 0; $i < $n; $i++) {
            $c = $s[$i];
            if ($c === '\\' && $i + 1 < $n && strpos(';|\\tnr', $s[$i + 1]) !== false) {
                $x = $s[$i + 1];
                $out .= $x === 't' ? "\t" : ($x === 'n' ? "\n" : ($x === 'r' ? "\r" : $x));
                $i++;
            } else {
                $out .= $c;
            }
        }
        return $out;
    }

    private static function cellEscape(string $s): string
    {
        return str_replace(['\\', ';', '|', "\t", "\n", "\r"], ['\\\\', '\;', '\\|', '\\t', '\\n', '\\r'], $s);
    }

    public static function parseTable(string $s): array
    {
        if ($s === '') {
            return [];
        }
        $rows = [];
        if (strpos($s, '\\') === false) {
            // 「\」が無い表（大量の入力はほぼこれ）: 行ごとに切り出して、行の配列を全部は抱えない
            // 空の行（項目 1 つの空文字）は同じ配列を使い回す（書くまで共有されるので、100 万行でもメモリを食わない）。
            // 行の入れ物は数えて先に確保する（PHP 7.4 は足すたびの倍々の拡張で一時的に 2 倍を使う）
            $empty = [''];
            $rows = array_fill(0, substr_count($s, ';') + 1, $empty);
            $k = 0;
            $pos = 0;
            while (true) {
                $end = strpos($s, ';', $pos);
                if ($end === false) {
                    $rows[$k] = explode('|', substr($s, $pos));
                    break;
                }
                if ($end !== $pos) {
                    $rows[$k] = explode('|', substr($s, $pos, $end - $pos));
                }
                $k++;
                $pos = $end + 1;
            }
            return $rows;
        }
        foreach (self::splitUnescaped($s, ';') as $r) {
            $row = [];
            foreach (self::splitUnescaped($r, '|') as $c) {
                $row[] = self::cellUnescape($c);
            }
            $rows[] = $row;
        }
        return $rows;
    }

    public static function formatTable(array $rows): string
    {
        $out = [];
        foreach ($rows as $r) {
            $cells = [];
            foreach ($r as $c) {
                $cells[] = self::cellEscape((string) $c);
            }
            $out[] = implode('|', $cells);
        }
        return implode(';', $out);
    }

    /** 数は ASCII の 0〜9 だけ。int は 32 ビット、long は 64 ビット（enum は 32 ビット）の符号付き整数に入る値だけ（外は !PROTOCOL。docs/boundary-rules.md の 2） */
    private static function parseInt(string $s, string $t = 'long'): int
    {
        if (!preg_match('/^-?[0-9]+$/D', $s)) {
            throw new ProtocolError('整数ではありません: ' . $s);
        }
        $neg = $s[0] === '-';
        $d = ltrim($neg ? substr($s, 1) : $s, '0');
        if ($d === '') {
            $d = '0';
        }
        $norm = ($neg && $d !== '0' ? '-' : '') . $d;
        $v = (int) $norm;
        if ((string) $v !== $norm) {
            throw new ProtocolError('整数が 64 ビットに入りません: ' . $s);
        }
        if ($t === 'int' && ($v < -2147483648 || $v > 2147483647)) {
            throw new ProtocolError('整数が 32 ビットに入りません: ' . $s);
        }
        return $v;
    }

    /** 表の欄の整数: 引数の long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ製品の引数の誤り !INVALID */
    public static function cellInt(string $s): int
    {
        try {
            return self::parseInt($s, 'long');
        } catch (ProtocolError $e) {
            throw new RunnerError('!INVALID', '税率・金額が整数ではありません: ' . $s, 'HK-MONEY-0006');
        }
    }

    private static function parseDate(string $s): \DateTimeImmutable
    {
        if (!preg_match('/^([0-9]{4})-([0-9]{2})-([0-9]{2})$/D', $s, $m)) {
            throw new ProtocolError('日付（YYYY-MM-DD）ではありません: ' . $s);
        }
        if ((int) $m[1] < 1 || !checkdate((int) $m[2], (int) $m[3], (int) $m[1])) {
            // 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29・0000-01-01）は、取り決めどおり !INVALID（!PROTOCOL ではない）
            throw new RunnerError('!INVALID', '存在しない日付です: ' . $s, 'HK-COM-0002');
        }
        return new \DateTimeImmutable($s, new \DateTimeZone('UTC'));
    }

    /** 型 t の文字列を値にする */
    public static function parse(string $t, string $s)
    {
        if (strncmp($t, 'list:', 5) === 0) {
            if ($s === '') {
                return [];
            }
            $out = [];
            foreach (self::splitUnescaped($s, '|') as $x) {
                $out[] = self::parse(substr($t, 5), self::cellUnescape($x));
            }
            return $out;
        }
        switch ($t) {
            case 'int':
            case 'enum':
                return self::parseInt($s, 'int');
            case 'long':
                return self::parseInt($s, 'long');
            case 'string':
                return self::unescape($s);
            case 'bool':
                if ($s !== 'true' && $s !== 'false') {
                    throw new ProtocolError('true / false ではありません: ' . $s);
                }
                return $s === 'true';
            case 'date':
                return self::parseDate($s);
            case 'bytes':
                if (!preg_match('/^(?:[0-9a-f]{2})*$/D', $s)) {
                    throw new ProtocolError('16 進（小文字・偶数桁）ではありません');
                }
                return $s === '' ? '' : (string) hex2bin($s);
            case 'table':
                return self::parseTable($s);
        }
        throw new ProtocolError('知らない型: ' . $t);
    }

    public static function format(string $t, $v): string
    {
        if ($v === null) {
            return self::NULL;
        }
        if (strncmp($t, 'list:', 5) === 0) {
            $out = [];
            foreach ($v as $x) {
                $out[] = self::format(substr($t, 5), $x);
            }
            return implode('|', $out);
        }
        switch ($t) {
            case 'int':
            case 'long':
            case 'enum':
                return (string) $v;
            case 'string':
                return self::escape((string) $v);
            case 'bool':
                return $v ? 'true' : 'false';
            case 'date':
                return $v->format('Y-m-d');
            case 'bytes':
                return bin2hex((string) $v);
            case 'table':
                return self::formatTable($v);
        }
        throw new ProtocolError('知らない型: ' . $t);
    }

    /** 列挙の番号が表に無ければ !INVALID */
    public static function enumOf(int $code, array $valid): int
    {
        if (!in_array($code, $valid, true)) {
            throw new RunnerError('!INVALID', '列挙の番号が不正です: ' . $code, 'HK-COM-0001');
        }
        return $code;
    }
}
