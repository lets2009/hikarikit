<?php

declare(strict_types=1);

/*
 * JP Hikari Kit PHP 版の実行役（ランナー）。取り決めは docs/runner-protocol.md。
 *
 * 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
 * 「ERR<TAB>!エラー<TAB>メッセージ」を返す。PHP 7.4 以上・composer の vendor は使わない。
 * php/src にあるモジュールの関数だけを表に入れる（無いモジュールの関数は !PROTOCOL で断る）。
 *
 * 使い方: php runner/runner.php        （php/ フォルダの中から。どこからでも可）
 */

namespace HikariKitRunner;

ini_set('display_errors', 'stderr');
ini_set('log_errors', '0');
ini_set('memory_limit', '1G');
error_reporting(E_ALL);

require __DIR__ . '/Values.php';

const VERSION = '1.0.0';

$srcDir = dirname(__DIR__) . '/src';

// 自前のオートロード（MileageTechno\HikariKit\<名前空間>\クラス → src/ の下のファイル）
spl_autoload_register(function ($class) use ($srcDir) {
    $prefix = 'MileageTechno\\HikariKit\\';
    if (strncmp($class, $prefix, strlen($prefix)) !== 0) {
        return;
    }
    $rest = substr($class, strlen($prefix));
    if (strncmp($rest, 'Dates\\', 6) === 0) {
        $rest = substr($rest, 6);   // 日付モジュールは src/ 直下
    }
    $file = $srcDir . '/' . str_replace('\\', '/', $rest) . '.php';
    if (is_file($file)) {
        require $file;
    }
});

/** モジュール名 → 「あるかどうか」を見るファイルかフォルダ（php/src の下） */
const MODULES = [
    'dates' => 'Wareki.php',
    'text' => 'Text',
    'number' => 'Number',
    'money' => 'Money',
    'file' => 'File',
    'tax' => 'Tax',
    'law' => 'Law',
    'medical' => 'Medical',
    'finance' => 'Finance',
    'nayose' => 'Nayose',
    'tsugo' => 'Tsugo',
    'shokomi' => 'Shokomi',
    'doitsu' => 'Doitsu',
    'dates_calc' => 'DatesCalc',
    'dates_text' => 'DatesText',
    'dates_calendar' => 'DatesCalendar',
    'koyomi' => 'Koyomi',
    // 拡充の新しいモジュール グループ A（PHP 担当 A）
    'time' => 'Time',
    'dates_terms' => 'DatesTerms',
    'kintai' => 'Kintai',
    'encoding' => 'Encoding',
    'text_check' => 'TextCheck',
    'fixed' => 'Fixed',
    'csv' => 'Csv',
    'numtext' => 'Numtext',
    'allocate' => 'Allocate',
    'kinshu' => 'Kinshu',
    'decimal_format' => 'DecimalFormat',
    'units' => 'Units',
    'migrate' => 'Migrate',
    'codemap' => 'Codemap',
    'reconcile_totals' => 'ReconcileTotals',
    'delta' => 'Delta',
    'validate' => 'Validate',
    'chihouzei' => 'Chihouzei',
    'kokuho' => 'Kokuho',
    'fukushi' => 'Fukushi',
    'gyousei' => 'Gyousei',
    'shuunou' => 'Shuunou',
    // 拡充の新しいモジュール（docs/porting-guide-4.md）。ソースのフォルダがあるものだけ表に入れる
    'stats' => 'Stats',
    'ranking' => 'Ranking',
    'aggregate' => 'Aggregate',
    'ratio' => 'Ratio',
    'tree' => 'Tree',
    'bom' => 'Bom',
    'hiercode' => 'Hiercode',
    'report' => 'Report',
    'koumuin_kyuyo' => 'KoumuinKyuyo',
    'koumuin_teate' => 'KoumuinTeate',
    'kimatsu_kinben' => 'KimatsuKinben',
    'kyousai' => 'Kyousai',
    'taishoku_teate' => 'TaishokuTeate',
    'tokubetsushoku' => 'Tokubetsushoku',
    'shaho' => 'Shaho',
    'zaiko' => 'Zaiko',
    'kessai' => 'Kessai',
    'tsuhan' => 'Tsuhan',
    'yoyaku' => 'Yoyaku',
    'compound' => 'Compound',
];

/** 拡充の新しいモジュールの関数 id（long の引数の −2^63 を !INVALID にする。docs/boundary-rules.md §3.1） */
$GLOBALS['hikarikitLongMinInvalid'] = [];
/** この名前より後ろのモジュールが拡充の新しいモジュール */
const EXPANSION_AFTER = 'koyomi';

/** 呼べる関数の表: id => [引数の型の配列, 戻り値の型, 関数] */
function loadFunctions(string $srcDir): array
{
    $funcs = [];
    foreach (MODULES as $name => $probe) {
        if (!file_exists($srcDir . '/' . $probe)) {
            continue;
        }
        if (!is_file(__DIR__ . '/modules/' . $name . '.php')) {
            continue;   // 表のファイルが無いモジュールは表に入れない
        }
        try {
            $table = require __DIR__ . '/modules/' . $name . '.php';
        } catch (\Throwable $e) {
            fwrite(STDERR, 'モジュール ' . $name . ' を読めません: ' . $e->getMessage() . "\n");
            continue;
        }
        $expansion = array_search($name, array_keys(MODULES), true) > array_search(EXPANSION_AFTER, array_keys(MODULES), true);
        foreach ($table as $id => $def) {
            $funcs[$id] = [preg_split('/\s+/', trim($def[0]), -1, PREG_SPLIT_NO_EMPTY), $def[1], $def[2]];
            if ($expansion) {
                $GLOBALS['hikarikitLongMinInvalid'][$id] = true;
            }
        }
    }
    return $funcs;
}

function oneLine(string $s): string
{
    return str_replace(["\t", "\r", "\n"], ' ', $s);
}

/** 例外から正解表と同じ書き方のエラー */
function errorCode(\Throwable $e): string
{
    if ($e instanceof RunnerError) {
        return $e->code2;
    }
    if ($e instanceof \MileageTechno\HikariKit\Bizcore\HikariKitError) {
        return $e->code();                                       // 拡充の新しいモジュール: !RANGE !INVALID@場所 !PROTOCOL
    }
    if ($e instanceof \MileageTechno\HikariKit\DatesCalendar\HikariKitCalendarException) {
        $where = $e->getWhere();                                 // 会社のカレンダーの定義の誤り: !INVALID@yearly:2
        return '!' . $e->getKind() . ($where !== null ? '@' . $where : '');
    }
    if ($e instanceof \MileageTechno\HikariKit\Dates\HikariKitDateException) {
        return '!' . $e->getKind();                              // !RANGE !INVALID !PARSE
    }
    if ($e instanceof \MileageTechno\HikariKit\File\HikariKitFileException) {
        return '!INVALID@' . $e->getRecord() . ':' . $e->getField(); // 全銀ファイル
    }
    if ($e instanceof \MileageTechno\HikariKit\Text\HikariKitTextException) {
        return '!INVALID@' . $e->getIndex();                      // 文字
    }
    return '!INVALID';
}

function isExpected(\Throwable $e): bool
{
    return $e instanceof RunnerError || $e instanceof \InvalidArgumentException;
}

/** 1 行を処理して、返す 1 行（改行なし）を返す。null は終了 */
function handle(string &$line, array $funcs): ?string
{
    if ($line === '!quit') {
        return null;
    }
    if ($line === '!hello') {
        return "OK\thikarikit-runner\tphp\t" . VERSION . "\t" . count($funcs);
    }
    if ($line === '!list') {
        $ids = array_keys($funcs);
        sort($ids, SORT_STRING);
        return "OK\t" . implode('|', $ids);
    }
    $fields = explode("\t", $line);
    $fid = $fields[0];
    if (!isset($funcs[$fid])) {
        return "ERR\t!PROTOCOL\t" . oneLine('この実行役にない関数です: ' . $fid);
    }
    list($types, $ret, $fn) = $funcs[$fid];
    $raw = array_slice($fields, 1);
    // 大きな入力（数十 MB の表）の写しを抱えたまま関数を呼ばない
    $line = '';
    $fields = [];
    $required = 0;
    foreach ($types as $i => $t) {
        if (substr($t, -1) !== '?') {
            $required = $i + 1;
        }
    }
    if (count($raw) < $required || count($raw) > count($types)) {
        return "ERR\t!PROTOCOL\t" . oneLine('引数の数が違います（' . $required . '〜' . count($types)
            . ' 個。受け取ったのは ' . count($raw) . ' 個）');
    }
    try {
        $args = [];
        $longMin = false;
        foreach ($types as $i => $t) {
            $optional = substr($t, -1) === '?';
            if ($optional) {
                $t = substr($t, 0, -1);
            }
            if ($i >= count($raw) || $raw[$i] === Values::NULL) {
                if (!$optional) {
                    throw new ProtocolError(($i + 1) . ' 番目の引数は省略できません');
                }
                $args[] = null;
            } else {
                $v = Values::parse($t, $raw[$i]);
                if ($t === 'long' && $v === PHP_INT_MIN) {
                    $longMin = true;
                }
                $args[] = $v;
            }
        }
        if ($longMin && isset($GLOBALS['hikarikitLongMinInvalid'][$fid])) {
            return "ERR\t!INVALID\t[HK-COM-0005] 64 ビットの最小値は受けません";
        }
        $raw = [];
        $value = $fn(...$args);
        return "OK\t" . Values::format($ret, $value);
    } catch (ProtocolError $e) {
        return "ERR\t!PROTOCOL\t" . oneLine($e->getMessage());
    } catch (\Throwable $e) {   // 1 行の失敗で止まらない
        if (isExpected($e)) {
            return "ERR\t" . oneLine(errorCode($e)) . "\t" . oneLine($e->getMessage());
        }
        return "ERR\t!INTERNAL\t" . oneLine(get_class($e) . ': ' . $e->getMessage());
    }
}

function main(string $srcDir): void
{
    $funcs = loadFunctions($srcDir);
    while (($raw = fgets(STDIN)) !== false) {
        $line = substr($raw, -1) === "\n" ? substr($raw, 0, -1) : $raw;
        $raw = '';
        $out = handle($line, $funcs);
        if ($out === null) {
            break;
        }
        fwrite(STDOUT, $out . "\n");
        fflush(STDOUT);
    }
}

main($srcDir);
