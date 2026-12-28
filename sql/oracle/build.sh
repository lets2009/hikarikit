#!/usr/bin/env bash
# JP Hikari Kit SQL 版（Oracle）のビルド・テスト。
#   1. tools/sql/gen_oracle.py で埋め込みデータ・全部入りの hikarikit.sql・テストの SQL を作る（リポジトリのとき。書き出したフォルダではそのまま使う）
#   2. Docker で Oracle のコンテナを立てる（既定: gvenzl/oracle-xe:21-slim ＝ 21c XE と gvenzl/oracle-free:slim ＝ 23ai Free を順に。メモリ 2GB に制限）
#   3. hikarikit.sql を流して作成 → テストを流す（最後に「成功 n / 失敗 n」。失敗があれば異常終了）
#   4. コンテナと作業用ファイルを片付ける
# 使い方:  sql/oracle/build.sh [イメージ…]
#          例: sql/oracle/build.sh                              # 21c XE と 23ai Free を順に
#              sql/oracle/build.sh slim                         # gvenzl/oracle-free:slim（23ai）だけ
#              sql/oracle/build.sh gvenzl/oracle-xe:21-slim     # 21c（amd64 のみ。Mac では Rosetta で遅い）
#   イメージは「リポジトリ名:タグ」。タグだけ（slim など）を書くと gvenzl/oracle-free:<タグ> とみなす。
# 環境変数: HIKARIKIT_TMP … 作業用の置き場（既定は $TMPDIR か /tmp。Docker から見える場所にすること）
#          HIKARIKIT_MEMORY … コンテナのメモリ上限（既定 4g。21c XE は Rosetta 下で 2g だと起動しない）
#          HIKARIKIT_VECTORS … 正解表の場所（既定 tests/vectors）
#          HIKARIKIT_FUZZ … 関数ごとの入力の件数（手本の Python 版と、止まる・止まらない・種類・番号が同じかを乱数の入力でも確かめる。既定 0 = 流さない。リポジトリのときだけ）
#          失敗したときは、sqlplus の出力とコンテナのログを $HIKARIKIT_TMP/hikarikit-oracle-fail-<時刻>-<イメージ>.log に残す（make dist の中など出力を絞って流す場合の原因調べ用）
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
TMPBASE="${HIKARIKIT_TMP:-${TMPDIR:-/tmp}}"
MEMORY="${HIKARIKIT_MEMORY:-4g}"
PASS="HikariKit_Test_1"

if [ "$#" -gt 0 ]; then IMAGES=("$@"); else IMAGES=("gvenzl/oracle-xe:21-slim" "gvenzl/oracle-free:slim"); fi

command -v docker >/dev/null 2>&1 || { echo "docker が見つかりません" >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker が動いていません" >&2; exit 1; }
[ -d "$TMPBASE" ] || { echo "作業用の置き場 $TMPBASE がありません（外付け SSD が未マウントか確認）" >&2; exit 1; }

# 生成の道具と元データがあるとき（リポジトリ）だけ作り直す。組み立てツールで書き出したフォルダには
# 選んだモジュールだけの hikarikit.sql とテストの SQL が入っているので、そのまま使う。
if [ -f "$ROOT/tools/sql/gen_oracle.py" ] && [ -f "$ROOT/data/cp932_bmp.b64" ]; then
    python3 "$ROOT/tools/sql/gen_oracle.py" all ${HIKARIKIT_FUZZ:+--fuzz "$HIKARIKIT_FUZZ"}
fi
if [ ! -f "$HERE/hikarikit.sql" ]; then
    # src/*.sql を順につなぐ（モジュールを選んで書き出したときは、あるものだけ）
    { echo "-- JP Hikari Kit SQL 版（Oracle 19c 以上）: src/*.sql を順につないだもの"; echo
      for f in "$HERE"/src/*.sql; do echo "-- ==== $(basename "$f") ===="; cat "$f"; echo; done; } > "$HERE/hikarikit.sql"
fi

STAMP="$(date +%Y%m%d_%H%M%S)"
WORK="$(mktemp -d "$TMPBASE/hikarikit-sql-ora.XXXXXX")"
CONTAINER=""
cleanup() {
    if [ -n "$CONTAINER" ]; then docker rm -f -v "$CONTAINER" >/dev/null 2>&1 || true; fi
    rm -rf "$WORK"
}
trap cleanup EXIT

cp "$HERE/hikarikit.sql" "$WORK/"
mkdir "$WORK/test"
cp "$HERE"/test/*.sql "$WORK/test/"
cat > "$WORK/install.sql" <<'SQL'
whenever sqlerror exit failure rollback
whenever oserror exit failure
set echo off feedback off
@/work/hikarikit.sql
exit
SQL
# test/*.sql を名前順に（00_harness → 各モジュール → 99_report）。書き出したモジュールのぶんだけある
{
    echo "whenever sqlerror exit failure rollback"
    echo "whenever oserror exit failure"
    echo "set echo off feedback off"
    for t in "$HERE"/test/*.sql; do echo "@/work/test/$(basename "$t")"; done
    echo "exit"
} > "$WORK/test.sql"
chmod -R a+rX "$WORK"

FAILED=0
for image in "${IMAGES[@]}"; do
    case "$image" in
        *:*|*/*) ;;
        *) image="gvenzl/oracle-free:$image" ;;
    esac
    PLATFORM=()
    case "$image" in
        *oracle-xe*) SERVICE="XEPDB1"; PLATFORM=(--platform linux/amd64) ;;   # XE は amd64 だけ（arm64 の Mac では エミュレーション）
        *) SERVICE="FREEPDB1" ;;
    esac
    echo "=================== $image ==================="
    CONTAINER="hikarikit-ora-$$"
    docker run -d --name "$CONTAINER" --memory "$MEMORY" ${PLATFORM[@]+"${PLATFORM[@]}"} \
        -e ORACLE_PASSWORD="$PASS" -e APP_USER=hikarikit -e APP_USER_PASSWORD="$PASS" \
        -v "$WORK:/work:ro" "$image" >/dev/null
    # 初期化が終わるまで待つ（初回は 1〜3 分）
    ok=0
    for _ in $(seq 1 120); do
        if docker logs "$CONTAINER" 2>&1 | grep -q "DATABASE IS READY TO USE"; then ok=1; break; fi
        if [ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]; then break; fi
        sleep 3
    done
    SQLPLUS=(docker exec -i -e NLS_LANG=AMERICAN_AMERICA.AL32UTF8 "$CONTAINER" sqlplus -S -L)
    FAILLOG="$TMPBASE/hikarikit-oracle-fail-$STAMP-$(echo "$image" | tr '/:' '__').log"
    save_fail() {   # 失敗の原因調べ用に、コンテナのログと状態を残す
        { echo "== $image  $(date)  メモリ上限 $MEMORY"; echo "-- $1"
          docker inspect -f 'State: {{.State.Status}} exit={{.State.ExitCode}} oom={{.State.OOMKilled}}' "$CONTAINER" 2>&1
          docker stats --no-stream --format 'mem={{.MemUsage}}' "$CONTAINER" 2>&1
          echo "-- docker logs（末尾 200 行）"; docker logs "$CONTAINER" 2>&1 | tail -200; } >> "$FAILLOG" 2>&1
        echo "失敗の記録: $FAILLOG" >&2
    }
    if [ "$ok" = 1 ]; then
        # 「READY」の表示のあとも、リスナー・PDB（サービス）が受け付けるまで少しずれることがあるので、実際につながるまで待つ
        ok=0
        for _ in $(seq 1 40); do
            if [ "$("${SQLPLUS[@]}" "hikarikit/$PASS@//localhost:1521/$SERVICE" <<<"set heading off feedback off pagesize 0
select 1 from dual;
exit" 2>/dev/null | tr -dc '0-9')" = "1" ]; then ok=1; break; fi
            sleep 3
        done
    fi
    [ "$ok" = 1 ] || { echo "$image が起動しませんでした" >&2; save_fail "起動待ちで失敗"; docker logs "$CONTAINER" 2>&1 | tail -20 >&2; FAILED=1
                       docker rm -f -v "$CONTAINER" >/dev/null 2>&1 || true; CONTAINER=""; continue; }
    echo "$("${SQLPLUS[@]}" "hikarikit/$PASS@//localhost:1521/$SERVICE" <<<"set heading off feedback off
select banner_full from v\$version;
exit" | grep -i -m1 oracle || true)"
    # テスト用ユーザー（ハーネスの表・パッケージを置く）
    "${SQLPLUS[@]}" "system/$PASS@//localhost:1521/$SERVICE" >/dev/null <<SQL
whenever sqlerror exit failure
create user uf_test identified by "$PASS" quota unlimited on users;
grant create session, create table, create procedure, create type, create sequence to uf_test;
exit
SQL
    # 作成（エラーがあれば止まる）
    if ! "${SQLPLUS[@]}" "hikarikit/$PASS@//localhost:1521/$SERVICE" @/work/install.sql 2>&1 | tee "$WORK/step.log"; then
        echo "作成に失敗しました" >&2; FAILED=1; cp "$WORK/step.log" "$FAILLOG.install"; save_fail "作成に失敗（sqlplus の出力は $FAILLOG.install）"
    else
        echo "作成: 成功（スキーマ HIKARIKIT に関数 $("${SQLPLUS[@]}" "hikarikit/$PASS@//localhost:1521/$SERVICE" <<<"set heading off feedback off pagesize 0
select count(*) from user_objects where object_type = 'FUNCTION';
exit" | tr -d ' \r\n') 個）"
        # テスト（最後の行が「成功 n / 失敗 n」。失敗があれば異常終了）
        if ! "${SQLPLUS[@]}" "uf_test/$PASS@//localhost:1521/$SERVICE" @/work/test.sql 2>&1 | tee "$WORK/step.log"; then
            FAILED=1; cp "$WORK/step.log" "$FAILLOG.test"; save_fail "テストに失敗（sqlplus の出力は $FAILLOG.test）"
        fi
    fi
    docker rm -f -v "$CONTAINER" >/dev/null 2>&1 || true
    CONTAINER=""
done

[ "$FAILED" = 0 ] && echo "全部合格" || { echo "失敗あり" >&2; exit 1; }
