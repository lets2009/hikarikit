<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Validate;

use MileageTechno\HikariKit\Bizcore\Err;
use MileageTechno\HikariKit\Bizcore\N;
use MileageTechno\HikariKit\Migrate\Core;
use MileageTechno\HikariKit\Validate\ErrorCodes as ValidateErrorCodes;
use MileageTechno\HikariKit\ComErrorDetail;
use MileageTechno\HikariKit\Validate\ErrorCodes as LookCodes;

/**
 * 表の検査: 規則による誤りの一覧と集計、キーの重複、参照先の有無、行の中の列の間、合計と明細
 * （関数 id `validate.table.*`。Python 版 validate/table.py の移植。仕様は 説明書_入力の検査モジュール.md）。
 */
final class TableCheck
{
    const ROW_KINDS = ['le', 'lt', 'eq', 'ne', 'sumeq', 'prodeq', 'reqif', 'reqany'];

    private function __construct()
    {
    }

    /**
     * @return array{0: int, 1: int, 2: int, 3: int, 4: int}
     */
    private static function optsCheck(string $options): array
    {
        $o = Core::parseOpts($options, ['header', 'trim', 'nulls', 'all', 'max_errors']);
        return [Core::optInt($o, 'header', 0, 1, 0), Core::optInt($o, 'trim', 0, 1, 0), Core::optInt($o, 'nulls', 0, 1, 0),
            Core::optInt($o, 'all', 0, 1, 0), Core::optInt($o, 'max_errors', 1, 10000000, 1000000)];
    }

    /**
     * @param string[] $cols
     * @return int[]
     */
    private static function keyCols(array $cols): array
    {
        if (count($cols) === 0 || count($cols) > 20) {
            throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_KEY_COLUMNS);
        }
        $out = [];
        foreach ($cols as $c) {
            if (!Core::isDig($c) || strlen($c) > 4 || $c[0] === '0' || (int) $c > Core::MAX_COLS || in_array((int) $c, $out, true)) {
                throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_KEY_COLUMNS);
            }
            $out[] = (int) $c;
        }
        return $out;
    }

    /** 列の番号 1〜1000（先頭 0 なし）を読む。誤りは !INVALID@w */
    private static function colNum(string $x, string $w, string $errorCode = ValidateErrorCodes::BAD_RULE_ROW): int
    {
        if (!Core::isDig($x) || strlen($x) > 4 || $x[0] === '0' || (int) $x > Core::MAX_COLS) {
            throw Err::invalid($w, '不正な値です', $errorCode);
        }
        return (int) $x;
    }

    /**
     * 行の間の規則を読む。誤りは !INVALID@rules:何番目。
     *
     * @param array<int, string[]> $rr
     * @return array<int, array{0: string, 1: int[], 2: ?string}>
     */
    private static function prepRowRules(array $rr): array
    {
        if (count($rr) > 10000) {
            throw Err::range('範囲の外です', ValidateErrorCodes::TOO_MANY_RULES);
        }
        $out = [];
        $i = 0;
        foreach ($rr as $r) {
            $i++;
            $w = 'rules:' . $i;
            $n = count($r);
            if ($n === 0 || !in_array($r[0], self::ROW_KINDS, true)) {
                throw Err::invalid($w, '不正な値です', ValidateErrorCodes::BAD_RULE_ROW);
            }
            $k = $r[0];
            if ($k === 'le' || $k === 'lt' || $k === 'eq' || $k === 'ne') {
                if (($n !== 3 && $n !== 4) || ($n === 4 && $r[3] !== 'n' && $r[3] !== 'd' && $r[3] !== 's')) {
                    throw Err::invalid($w, '不正な値です', ValidateErrorCodes::BAD_RULE_ROW);
                }
                $out[] = [$k, [self::colNum($r[1], $w), self::colNum($r[2], $w)], $n === 4 ? $r[3] : 'n'];
            } elseif ($k === 'sumeq') {
                if ($n < 3) {
                    throw Err::invalid($w, '不正な値です', ValidateErrorCodes::BAD_RULE_ROW);
                }
                $cs = [];
                for ($j = 1; $j < $n; $j++) {
                    $cs[] = self::colNum($r[$j], $w);
                }
                $out[] = [$k, $cs, null];
            } elseif ($k === 'prodeq') {
                if ($n !== 4) {
                    throw Err::invalid($w, '不正な値です', ValidateErrorCodes::BAD_RULE_ROW);
                }
                $out[] = [$k, [self::colNum($r[1], $w), self::colNum($r[2], $w), self::colNum($r[3], $w)], null];
            } elseif ($k === 'reqif') {
                if ($n !== 4) {
                    throw Err::invalid($w, '不正な値です', ValidateErrorCodes::BAD_RULE_ROW);
                }
                $out[] = [$k, [self::colNum($r[1], $w), self::colNum($r[3], $w)], $r[2]];
            } else {
                if ($n < 3) {
                    throw Err::invalid($w, '不正な値です', ValidateErrorCodes::BAD_RULE_ROW);
                }
                $cs = [];
                for ($j = 1; $j < $n; $j++) {
                    $cs[] = self::colNum($r[$j], $w);
                }
                $out[] = [$k, $cs, null];
            }
        }
        return $out;
    }

    /**
     * 比べるための値にする。n 数・d 日付・s 文字列。読めなければ null。
     *
     * @return mixed
     */
    private static function readCmp(string $v, string $t)
    {
        if ($t === 'n') {
            try {
                return Core::readNumber($v, 0);
            } catch (\Throwable $e) {
                if (!Core::isCatch($e)) {
                    throw $e;
                }
                return null;
            }
        }
        if ($t === 'd') {
            return RuleCheck::dateIso($v);
        }
        return $v;
    }

    /** @param mixed $a @param mixed $b */
    private static function cmpVals($a, $b, string $t): int
    {
        if ($t === 'n') {
            return Core::decCmp($a, $b);
        }
        return strcmp($a, $b) <=> 0;
    }

    /**
     * 表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語）を返す
     *
     * @param array<int, string[]> $table
     * @param array<int, string[]> $rules
     * @return array<int, string[]>
     */
    public static function check(array $table, array $rules, string $options): array
    {
        try {
            list($header, $trim, $nulls, $allf, $maxe) = self::optsCheck($options);
            $cols = RuleCheck::prepRules($rules);
            Core::checkTable($table);
            ksort($cols);
            $reasons = RuleCheck::REASONS;
            $ruleTable = RuleCheck::rules();
            $out = [];
            $ri = 0;
            foreach ($table as $row) {
                $ri++;
                if ($header === 1 && $ri === 1) {
                    continue;
                }
                foreach ($cols as $col => $list) {
                    $raw = Core::cell($row, $col);
                    $v = $trim === 1 ? Core::strip($raw) : $raw;
                    $blank = $nulls === 1 ? Core::isBlank($v) : Core::strip($v) === '';
                    foreach ($list as $kp) {
                        $kind = $kp[0];
                        $code = $ruleTable[$kind][1];
                        if ($kind === 'required') {
                            $bad = $blank;
                        } elseif ($blank) {
                            continue;
                        } else {
                            try {
                                $bad = !RuleCheck::runRule($kind, $v, $kp[1]);
                            } catch (\Throwable $e) {
                                if (!Core::isCatch($e)) {
                                    throw $e;
                                }
                                $bad = true;
                            }
                        }
                        if ($bad) {
                            $out[] = [(string) $ri, (string) $col, (string) $code, $reasons[$code], $raw];
                            if (count($out) >= $maxe) {
                                return $out;
                            }
                            if ($allf === 0) {
                                break;
                            }
                            if ($kind === 'required') {
                                break;
                            }
                        }
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TABLE_CHECK, [$table, $rules, $options]);
        }
    }

    /**
     * 誤りの一覧を理由ごとに数える
     *
     * @param array<int, string[]> $errors
     * @return array<int, string[]>
     */
    public static function summary(array $errors): array
    {
        try {
            foreach ($errors as $r) {
                if (count($r) !== 5) {
                    throw Err::shape();          // 誤りの一覧は 行|列|番号|理由|値 の 5 列（boundary-rules §2.1）
                }
            }
            $cnt = [];
            foreach ($errors as $r) {
                if (!Core::isDig($r[2])) {
                    throw Err::invalid(null, '不正な値です', ValidateErrorCodes::BAD_ERROR_LIST);
                }
                $d = ltrim($r[2], '0');
                $k = 'k' . ($d === '' ? '0' : $d);
                $cnt[$k] = ($cnt[$k] ?? 0) + 1;
            }
            $keys = array_keys($cnt);
            usort($keys, function ($a, $b) {
                $la = strlen($a);
                $lb = strlen($b);
                return $la !== $lb ? $la <=> $lb : (strcmp($a, $b) <=> 0);
            });
            $out = [];
            foreach ($keys as $k) {
                $n = substr($k, 1);
                $reason = (strlen($n) <= 4 && isset(RuleCheck::REASONS[(int) $n])) ? RuleCheck::REASONS[(int) $n] : '';
                $out[] = [$n, $reason, (string) $cnt[$k]];
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TABLE_SUMMARY, [$errors]);
        }
    }

    /**
     * キー（セルの並び）を比べのための文字列にする（長さつきなので区切りの衝突がない）
     *
     * @param string[] $cells
     */
    private static function keyOf(array $cells, int $fold): string
    {
        $s = '';
        foreach ($cells as $x) {
            $f = Core::foldKey($x, $fold);
            $s .= strlen($f) . ':' . $f;
        }
        return $s;
    }

    /**
     * キーの重複を見つける
     *
     * @param array<int, string[]> $table
     * @param string[] $keys
     * @return array<int, string[]>
     */
    public static function findDuplicates(array $table, array $keys, string $options): array
    {
        try {
            $o = Core::parseOpts($options, ['header', 'fold', 'skip_blank']);
            $header = Core::optInt($o, 'header', 0, 1, 0) === 1;
            $fold = Core::optInt($o, 'fold', 0, 7, 0);
            $skip = Core::optInt($o, 'skip_blank', 0, 1, 0) === 1;
            $kc = self::keyCols($keys);
            $seen = [];
            $out = [];
            foreach (Core::dataRows($table, $header) as $ir) {
                $cs = [];
                foreach ($kc as $c) {
                    $cs[] = Core::cell($ir[1], $c);
                }
                if ($skip && self::allBlank($cs)) {
                    continue;
                }
                $k = self::keyOf($cs, $fold);
                if (isset($seen[$k])) {
                    $out[] = array_merge([(string) $ir[0], (string) $seen[$k]], $cs);
                } else {
                    $seen[$k] = $ir[0];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TABLE_FIND_DUPLICATES, [$table, $keys, $options]);
        }
    }

    /** @param string[] $cs */
    private static function allBlank(array $cs): bool
    {
        foreach ($cs as $x) {
            if (Core::strip($x) !== '') {
                return false;
            }
        }
        return true;
    }

    /**
     * コードが別の表にあるか調べる（参照の検査）
     *
     * @param array<int, string[]> $table
     * @param string[] $cols
     * @param array<int, string[]> $ref
     * @param string[] $refcols
     * @return array<int, string[]>
     */
    public static function checkRef(array $table, array $cols, array $ref, array $refcols, string $options): array
    {
        try {
            $o = Core::parseOpts($options, ['header', 'ref_header', 'fold', 'skip_blank']);
            $header = Core::optInt($o, 'header', 0, 1, 0) === 1;
            $rheader = Core::optInt($o, 'ref_header', 0, 1, 0) === 1;
            $fold = Core::optInt($o, 'fold', 0, 7, 0);
            $skip = Core::optInt($o, 'skip_blank', 0, 1, 1) === 1;
            $kc = self::keyCols($cols);
            $rc = self::keyCols($refcols);
            if (count($kc) !== count($rc)) {
                throw Err::invalid(null, '不正な値です', ValidateErrorCodes::KEY_COLUMN_COUNT_MISMATCH);
            }
            $keys = [];
            foreach (Core::dataRows($ref, $rheader) as $ir) {
                $cs = [];
                foreach ($rc as $c) {
                    $cs[] = Core::cell($ir[1], $c);
                }
                $keys[self::keyOf($cs, $fold)] = true;
            }
            $out = [];
            $label = implode('+', $kc);
            foreach (Core::dataRows($table, $header) as $ir) {
                $cs = [];
                foreach ($kc as $c) {
                    $cs[] = Core::cell($ir[1], $c);
                }
                if ($skip && self::allBlank($cs)) {
                    continue;
                }
                if (!isset($keys[self::keyOf($cs, $fold)])) {
                    $out[] = [(string) $ir[0], $label, '191', RuleCheck::REASONS[191], implode(',', $cs)];
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TABLE_CHECK_REF, [$table, $cols, $ref, $refcols, $options]);
        }
    }

    /**
     * 行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）
     *
     * @param array<int, string[]> $table
     * @param array<int, string[]> $rr
     * @return array<int, string[]>
     */
    public static function checkRows(array $table, array $rr, string $options): array
    {
        try {
            $o = Core::parseOpts($options, ['header', 'trim']);
            $header = Core::optInt($o, 'header', 0, 1, 0) === 1;
            $trim = Core::optInt($o, 'trim', 0, 1, 0) === 1;
            $rules = self::prepRowRules($rr);
            $out = [];
            $reasons = RuleCheck::REASONS;
            foreach (Core::dataRows($table, $header) as $ir) {
                $ri = $ir[0];
                $row = $ir[1];
                foreach ($rules as $rule) {
                    $k = $rule[0];
                    $cols = $rule[1];
                    $extra = $rule[2];
                    $vals = [];
                    foreach ($cols as $c) {
                        $v = Core::cell($row, $c);
                        $vals[] = $trim ? Core::strip($v) : $v;
                    }
                    $code = 0;
                    if ($k === 'le' || $k === 'lt' || $k === 'eq' || $k === 'ne') {
                        list($a, $b) = $vals;
                        if (Core::strip($a) === '' || Core::strip($b) === '') {
                            continue;
                        }
                        $x = self::readCmp($a, $extra);
                        $y = self::readCmp($b, $extra);
                        if ($x === null || $y === null) {
                            $code = 185;
                        } else {
                            $c = self::cmpVals($x, $y, $extra);
                            if ($k === 'le') {
                                $bad = $c > 0;
                            } elseif ($k === 'lt') {
                                $bad = $c >= 0;
                            } elseif ($k === 'eq') {
                                $bad = $c !== 0;
                            } else {
                                $bad = $c === 0;
                            }
                            if ($bad) {
                                $code = ['le' => 181, 'lt' => 182, 'eq' => 183, 'ne' => 184][$k];
                            }
                        }
                    } elseif ($k === 'sumeq') {
                        if (Core::strip($vals[0]) === '') {
                            continue;
                        }
                        try {
                            $tot = Core::readNumber($vals[0], 0);
                            $parts = [];
                            for ($j = 1, $n = count($vals); $j < $n; $j++) {
                                if (Core::strip($vals[$j]) !== '') {
                                    $parts[] = Core::readNumber($vals[$j], 0);
                                }
                            }
                        } catch (\Throwable $e) {
                            if (!Core::isCatch($e)) {
                                throw $e;
                            }
                            $out[] = self::errRow($ri, $cols, 185, $vals);
                            continue;
                        }
                        $parts[] = [0, 0];
                        list($s, $sc) = Core::sumScaled($parts, false);
                        if (Core::decCmp($tot, [$s, $sc]) !== 0) {
                            $code = 186;
                        }
                    } elseif ($k === 'prodeq') {
                        if (Core::strip($vals[0]) === '' || Core::strip($vals[1]) === '' || Core::strip($vals[2]) === '') {
                            continue;
                        }
                        try {
                            $tot = Core::readNumber($vals[0], 0);
                            $a = Core::readNumber($vals[1], 0);
                            $b = Core::readNumber($vals[2], 0);
                        } catch (\Throwable $e) {
                            if (!Core::isCatch($e)) {
                                throw $e;
                            }
                            $out[] = self::errRow($ri, $cols, 185, $vals);
                            continue;
                        }
                        if (Core::decCmp($tot, [N::mul($a[0], $b[0]), $a[1] + $b[1]]) !== 0) {
                            $code = 187;
                        }
                    } elseif ($k === 'reqif') {
                        if ($vals[0] === $extra && Core::strip($vals[1]) === '') {
                            $code = 188;
                        }
                    } else {
                        if (self::allBlank($vals)) {
                            $code = 189;
                        }
                    }
                    if ($code !== 0) {
                        $out[] = self::errRow($ri, $cols, $code, $vals);
                    }
                }
            }
            return $out;
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TABLE_CHECK_ROWS, [$table, $rr, $options]);
        }
    }

    /**
     * 複数列にまたがる誤りの 1 行（列は 1+2、値は a,b）
     *
     * @param int[] $cols
     * @param string[] $vals
     * @return string[]
     */
    private static function errRow(int $ri, array $cols, int $code, array $vals): array
    {
        return [(string) $ri, implode('+', $cols), (string) $code, RuleCheck::REASONS[$code], implode(',', $vals)];
    }

    /**
     * 合計が明細の和と合うか調べる
     *
     * @param array<int, string[]> $detail
     * @param array<int, string[]> $totals
     * @return array<int, string[]>
     */
    public static function checkSum(array $detail, array $totals, string $spec): array
    {
        try {
            $o = Core::parseOpts($spec, ['key', 'value', 'tkey', 'tvalue', 'header', 'total_header', 'trim'], ['key', 'value', 'tkey', 'tvalue']);
            $cs = [];
            foreach (['key', 'value', 'tkey', 'tvalue'] as $name) {
                $cs[] = self::colNum($o[$name], $name, ValidateErrorCodes::BAD_SUM_COLUMN);
            }
            list($kcol, $vcol, $tkcol, $tvcol) = $cs;
            $h = Core::optInt($o, 'header', 0, 1, 0) === 1;
            $th = Core::optInt($o, 'total_header', 0, 1, 0) === 1;
            $trim = Core::optInt($o, 'trim', 0, 1, 0) === 1;
            $reasons = RuleCheck::REASONS;

            $sums = [];       // キー => [桁数 => 和]
            $badRows = [];
            $drows = Core::dataRows($detail, $h);
            foreach ($drows as $ir) {
                $k = Core::cell($ir[1], $kcol);
                if ($trim) {
                    $k = Core::strip($k);
                }
                $v = Core::cell($ir[1], $vcol);
                if (Core::strip($v) === '') {
                    continue;
                }
                try {
                    list($nv, $ns) = Core::readNumber($v, 0);
                } catch (\Throwable $e) {
                    if (!Core::isCatch($e)) {
                        throw $e;
                    }
                    $badRows[] = $ir;
                    continue;
                }
                if (!isset($sums[$k])) {
                    $sums[$k] = [];
                }
                $sums[$k][$ns] = isset($sums[$k][$ns]) ? N::add($sums[$k][$ns], $nv) : $nv;
            }
            $out203 = [];
            foreach ($badRows as $ir) {
                $out203[] = [(string) $ir[0], (string) $vcol, '203', $reasons[203], Core::cell($ir[1], $vcol)];
            }
            $tkeys = [];
            $e201 = [];
            $t203 = [];
            foreach (Core::dataRows($totals, $th) as $ir) {
                $k = Core::cell($ir[1], $tkcol);
                if ($trim) {
                    $k = Core::strip($k);
                }
                $tkeys[$k] = true;
                $tv = Core::cell($ir[1], $tvcol);
                if (Core::strip($tv) === '') {
                    continue;
                }
                try {
                    $t = Core::readNumber($tv, 0);
                } catch (\Throwable $e) {
                    if (!Core::isCatch($e)) {
                        throw $e;
                    }
                    $t203[] = [(string) $ir[0], (string) $tvcol, '203', $reasons[203], $tv];
                    continue;
                }
                $pairs = [[0, 0]];
                if (isset($sums[$k])) {
                    foreach ($sums[$k] as $sc0 => $sv) {
                        $pairs[] = [$sv, (int) $sc0];
                    }
                }
                list($s, $sc) = Core::sumScaled($pairs, false);
                if (Core::decCmp($t, [$s, $sc]) !== 0) {
                    $e201[] = [(string) $ir[0], (string) $tvcol, '201', $reasons[201], $tv . '/' . Core::fmtDec($s, $sc)];
                }
            }
            $e202 = [];
            foreach ($drows as $ir) {
                $k = Core::cell($ir[1], $kcol);
                if ($trim) {
                    $k = Core::strip($k);
                }
                if (!isset($tkeys[$k])) {
                    $e202[] = [(string) $ir[0], (string) $kcol, '202', $reasons[202], Core::cell($ir[1], $kcol)];
                }
            }
            return array_merge($e201, $e202, $out203, $t203);
        } catch (\InvalidArgumentException $lookEx) {
            throw ComErrorDetail::look($lookEx, LookCodes::LOOK_TABLE_CHECK_SUM, [$detail, $totals, $spec]);
        }
    }
}
