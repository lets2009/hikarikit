<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Tree;

/**
 * 読み込んだ親子の表（{@see Loader::load} の結果。tree と hiercode が使う内部の部品）。
 *
 * ids は出てきた順の id（重複は最初の行だけ）、par は親（根なら null）、kids は子（表の順）。
 * 注意: id が "1" のような整数の形だと PHP の配列のキーは int になるので、id の一覧は必ず ids（値）から取り、キーを id として読まない。
 *
 * @internal
 */
final class Loaded
{
    /** @var string[] */
    public $ids = [];
    /** @var array<string, array<int, string>> id => 行 */
    public $row = [];
    /** @var array<string, int> id => 出てきた回数（2 以上） */
    public $dups = [];
    /** @var array<string, string> id => 行の親の欄 */
    public $rawpar = [];
    /** @var array<string, string|null> id => 親（根なら null） */
    public $par = [];
    /** @var string[] 親が表に無い行 */
    public $orphans = [];
    /** @var array<string, bool> 循環に含まれる id */
    public $cyc = [];
    /** @var array<string, string[]> id => 子（表の順） */
    public $kids = [];
    /** @var string[] */
    public $roots = [];
}
