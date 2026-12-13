#!/usr/bin/env bash
# JP Hikari Kit SQL 版（PostgreSQL）のビルド・テスト。
#   1. tools/sql/gen_postgres.py で埋め込みデータ・全部入りの hikarikit.sql・テストの SQL を作る
#   2. Docker で postgres のコンテナを立てる（既定: postgres:13 と 最新の postgres を順に）
#   3. hikarikit.sql を流して作成 → テストを流す（最後に「成功 n / 失敗 n」。失敗があれば異常終了）
#   4. コンテナと作業用ファイルを片付ける
# 使い方:  sql/postgres/build.sh [イメージのタグ…]      例: sql/postgres/build.sh 13 16 latest
# 環境変数: HIKARIKIT_TMP … 作業用の置き場（既定は $TMPDIR か /tmp。Docker から見える場所にすること）
#          HIKARIKIT_VECTORS … 正解表の場所（既定 tests/vectors）
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
TMPBASE="${HIKARIKIT_TMP:-${TMPDIR:-/tmp}}"

if [ "$#" -gt 0 ]; then VERSIONS=("$@"); else VERSIONS=(13 latest); fi

command -v docker >/dev/null 2>&1 || { echo "docker が見つかりません" >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker が動いていません" >&2; exit 1; }
[ -d "$TMPBASE" ] || { echo "作業用の置き場 $TMPBASE がありません（外付け SSD が未マウントか確認）" >&2; exit 1; }

# 生成の道具と元データがあるとき（リポジトリ）だけ作り直す。組み立てツールで書き出したフォルダには
# 選んだモジュールだけの hikarikit.sql とテストの SQL が入っているので、そのまま使う。
if [ -f "$ROOT/tools/sql/gen_postgres.py" ] && [ -f "$ROOT/data/cp932_bmp.b64" ]; then
    python3 "$ROOT/tools/sql/gen_postgres.py" all
fi
if [ ! -f "$HERE/hikarikit.sql" ]; then
    # src/*.sql を順につなぐ（モジュールを選んで書き出したときは、あるものだけ）
    { echo "-- JP Hikari Kit SQL 版（PostgreSQL 13 以上）: src/*.sql を順につないだもの"; echo
      for f in "$HERE"/src/*.sql; do echo "-- ==== $(basename "$f") ===="; cat "$f"; echo; done; } > "$HERE/hikarikit.sql"
fi

WORK="$(mktemp -d "$TMPBASE/hikarikit-sql-pg.XXXXXX")"
CONTAINER=""
cleanup() {
    if [ -n "$CONTAINER" ]; then docker rm -f "$CONTAINER" >/dev/null 2>&1 || true; fi
    rm -rf "$WORK"
}
trap cleanup EXIT

cp "$HERE/hikarikit.sql" "$WORK/"
mkdir "$WORK/test"
cp "$HERE"/test/*.sql "$WORK/test/"

FAILED=0
for ver in "${VERSIONS[@]}"; do
    if [ "$ver" = "latest" ]; then IMAGE="postgres:latest"; else IMAGE="postgres:$ver"; fi
    echo "=================== $IMAGE ==================="
    CONTAINER="hikarikit-pg-$ver-$$"
    docker run -d --rm --name "$CONTAINER" -e POSTGRES_PASSWORD=hikarikit -v "$WORK:/work:ro" "$IMAGE" >/dev/null
    # 初期化が終わって TCP で受け付けるまで待つ（初期化中の一時サーバーは TCP を開けない）
    ok=0
    for _ in $(seq 1 90); do
        if docker exec "$CONTAINER" pg_isready -q -h 127.0.0.1 -U postgres >/dev/null 2>&1; then ok=1; break; fi
        sleep 1
    done
    [ "$ok" = 1 ] || { echo "$IMAGE が起動しませんでした" >&2; FAILED=1; docker rm -f "$CONTAINER" >/dev/null 2>&1 || true; CONTAINER=""; continue; }
    PSQL=(docker exec -i "$CONTAINER" psql -X -q -U postgres -v ON_ERROR_STOP=1)
    "${PSQL[@]}" -t -A -c "select version()"
    "${PSQL[@]}" -c "create database hikarikit_test encoding 'UTF8' template template0"
    # 作成（エラーがあれば止まる）
    "${PSQL[@]}" -d hikarikit_test -f /work/hikarikit.sql >/dev/null
    echo "作成: 成功（スキーマ hikarikit に $("${PSQL[@]}" -d hikarikit_test -t -A -c "select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'hikarikit' and p.proname not like '\\_%'") 個の関数）"
    # テスト（最後の行が「成功 n / 失敗 n」。失敗があれば psql が異常終了する）
    # test/*.sql を名前順に（00_harness → 各モジュール → 99_report）。書き出したモジュールのぶんだけある
    TESTARGS=()
    for t in "$HERE"/test/*.sql; do TESTARGS+=(-f "/work/test/$(basename "$t")"); done
    if ! "${PSQL[@]}" -d hikarikit_test "${TESTARGS[@]}"; then
        FAILED=1
    fi
    docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
    CONTAINER=""
done

[ "$FAILED" = 0 ] && echo "全部合格" || { echo "失敗あり" >&2; exit 1; }
