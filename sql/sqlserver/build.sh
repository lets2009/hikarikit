#!/usr/bin/env bash
# JP Hikari Kit SQL 版（SQL Server）のビルド・テスト。
#   1. tools/sql/gen_sqlserver.py で埋め込みデータ・全部入りの hikarikit.sql・テストの SQL を作る（リポジトリのとき。書き出したフォルダではそのまま使う）
#   2. Docker で SQL Server のコンテナを立てる（既定: 2019-latest と 2022-latest を順に。amd64 のみ。Mac では Rosetta で動く）
#   3. hikarikit.sql を流して作成 → テストを流す（最後に「成功 n / 失敗 n」。失敗があれば異常終了）
#   4. コンテナと作業用ファイルを片付ける
# 使い方:  sql/sqlserver/build.sh [イメージのタグ…]      例: sql/sqlserver/build.sh 2019-latest 2022-latest
# 環境変数: HIKARIKIT_TMP … 作業用の置き場（既定は $TMPDIR か /tmp。Docker から見える場所にすること）
#          HIKARIKIT_VECTORS … 正解表の場所（既定 tests/vectors）
#          HIKARIKIT_DB_COLLATION … テスト用データベースの照合順序（既定はサーバーの既定。例 Japanese_XJIS_140_CI_AS_SC）
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
TMPBASE="${HIKARIKIT_TMP:-${TMPDIR:-/tmp}}"
SA_PASSWORD='HikariKit_Test1!'
DB_COLLATION="${HIKARIKIT_DB_COLLATION:-}"

if [ "$#" -gt 0 ]; then VERSIONS=("$@"); else VERSIONS=(2019-latest 2022-latest); fi

command -v docker >/dev/null 2>&1 || { echo "docker が見つかりません" >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker が動いていません" >&2; exit 1; }
[ -d "$TMPBASE" ] || { echo "作業用の置き場 $TMPBASE がありません（外付け SSD が未マウントか確認）" >&2; exit 1; }

# 生成の道具と元データがあるとき（リポジトリ）だけ作り直す。組み立てツールで書き出したフォルダには
# 選んだモジュールだけの hikarikit.sql とテストの SQL が入っているので、そのまま使う。
if [ -f "$ROOT/tools/sql/gen_sqlserver.py" ] && [ -f "$ROOT/data/cp932_bmp.b64" ]; then
    python3 "$ROOT/tools/sql/gen_sqlserver.py" all
fi
if [ ! -f "$HERE/hikarikit.sql" ]; then
    # src/*.sql を順につなぐ（モジュールを選んで書き出したときは、あるものだけ）
    { echo "-- JP Hikari Kit SQL 版（SQL Server 2019 以上）: src/*.sql を順につないだもの"; echo
      for f in "$HERE"/src/*.sql; do echo "-- ==== $(basename "$f") ===="; cat "$f"; echo; done; } > "$HERE/hikarikit.sql"
fi

WORK="$(mktemp -d "$TMPBASE/hikarikit-sql-ss.XXXXXX")"
CONTAINER=""
cleanup() {
    if [ -n "$CONTAINER" ]; then docker rm -f "$CONTAINER" >/dev/null 2>&1 || true; fi
    rm -rf "$WORK"
}
trap cleanup EXIT

cp "$HERE/hikarikit.sql" "$HERE/drop.sql" "$WORK/"
mkdir "$WORK/test"
cp "$HERE"/test/*.sql "$WORK/test/"
chmod -R a+rX "$WORK"

FAILED=0
for ver in "${VERSIONS[@]}"; do
    IMAGE="mcr.microsoft.com/mssql/server:$ver"
    echo "=================== $IMAGE ==================="
    START=$(date +%s)
    CONTAINER="hikarikit-ss-${ver//[^A-Za-z0-9]/-}-$$"
    docker run -d --rm --name "$CONTAINER" --platform linux/amd64 \
        -e ACCEPT_EULA=Y -e "MSSQL_SA_PASSWORD=$SA_PASSWORD" -e MSSQL_MEMORY_LIMIT_MB=2048 \
        -v "$WORK:/work:ro" "$IMAGE" >/dev/null
    # sqlcmd の場所（イメージによって mssql-tools か mssql-tools18）
    SQLCMD=""
    for _ in $(seq 1 30); do
        SQLCMD="$(docker exec "$CONTAINER" sh -c 'ls /opt/mssql-tools18/bin/sqlcmd /opt/mssql-tools/bin/sqlcmd 2>/dev/null | head -1' || true)"
        [ -n "$SQLCMD" ] && break
        sleep 1
    done
    [ -n "$SQLCMD" ] || { echo "$IMAGE に sqlcmd がありません" >&2; FAILED=1; docker rm -f "$CONTAINER" >/dev/null 2>&1 || true; CONTAINER=""; continue; }
    # tools18 は証明書の検証を省くため -C が要る（tools 17 でも使える）
    SQL=(docker exec -i "$CONTAINER" "$SQLCMD" -S localhost -U sa -P "$SA_PASSWORD" -C -f 65001 -b -W)
    # 起動を待つ（初期化に 30 秒ほどかかる。Rosetta ではもう少し）
    ok=0
    for _ in $(seq 1 120); do
        if "${SQL[@]}" -Q "SELECT 1" >/dev/null 2>&1; then ok=1; break; fi
        sleep 2
    done
    [ "$ok" = 1 ] || { echo "$IMAGE が起動しませんでした" >&2; FAILED=1; docker rm -f "$CONTAINER" >/dev/null 2>&1 || true; CONTAINER=""; continue; }
    "${SQL[@]}" -h -1 -Q "SET NOCOUNT ON; SELECT CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(30)) + N' ' + CAST(SERVERPROPERTY('Edition') AS nvarchar(60))"
    if [ -n "$DB_COLLATION" ]; then
        "${SQL[@]}" -Q "CREATE DATABASE hikarikit_test COLLATE $DB_COLLATION"
    else
        "${SQL[@]}" -Q "CREATE DATABASE hikarikit_test"
    fi
    # 作成（エラーがあれば止まる）
    "${SQL[@]}" -d hikarikit_test -i /work/hikarikit.sql >/dev/null
    N=$("${SQL[@]}" -d hikarikit_test -h -1 -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.objects WHERE schema_id = SCHEMA_ID(N'hikarikit') AND type IN (N'FN', N'IF', N'TF') AND name NOT LIKE N'\\_%' ESCAPE N'\\'" | tr -d '[:space:]')
    echo "作成: 成功（スキーマ hikarikit に ${N} 個の関数）"
    # もう一度流しても通ること（CREATE OR ALTER・データの入れ直し）
    "${SQL[@]}" -d hikarikit_test -i /work/hikarikit.sql >/dev/null
    # テスト（ファイル名の順。最後の 99_report.sql が「成功 n / 失敗 n」。失敗があれば sqlcmd が異常終了する）
    for f in "$WORK"/test/*.sql; do
        if ! "${SQL[@]}" -d hikarikit_test -i "/work/test/$(basename "$f")"; then
            FAILED=1
            break
        fi
    done
    # 取り除く（drop.sql）
    "${SQL[@]}" -d hikarikit_test -i /work/drop.sql
    echo "所要時間: $(( $(date +%s) - START )) 秒"
    docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
    CONTAINER=""
done

[ "$FAILED" = 0 ] && echo "全部合格" || { echo "失敗あり" >&2; exit 1; }
