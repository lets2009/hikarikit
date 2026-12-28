#!/usr/bin/env bash
# JP Hikari Kit SQL 版（MySQL）: Docker で MySQL を立てる → 関数を作る → 正解表のテストを流す → 片付ける。
#   sql/mysql/build.sh                       mysql:8.0 と mysql:latest（最新）を順に確かめる
#   sql/mysql/build.sh mysql:8.4             指定した版だけ確かめる（複数可）
# 環境変数: HIKARIKIT_VECTORS（正解表の場所。既定は ../../tests/vectors）、HIKARIKIT_TMP（作業用。既定は $TMPDIR か /tmp）、
#          HIKARIKIT_FUZZ（関数ごとの件数。手本の実行役に聞いて、止まる・止まらない・種類・番号を突き合わせる件を足す。既定は足さない）
# 終了コード: 全部合格なら 0、失敗・エラーがあれば 1。コンテナは終わったら必ず消す。
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
TMP="${HIKARIKIT_TMP:-${TMPDIR:-/tmp}}/hikarikit-mysql"
export HIKARIKIT_VECTORS="${HIKARIKIT_VECTORS:-$ROOT/tests/vectors}"
PASS="hikarikit-test-pw"
IMAGES=("$@")
[ ${#IMAGES[@]} -eq 0 ] && IMAGES=("mysql:8.0" "mysql:latest")
NAME="hikarikit-mysql-test-$$"
STATUS=0

cleanup() { docker rm -f "$NAME" >/dev/null 2>&1; }
trap cleanup EXIT

if ! command -v docker >/dev/null 2>&1; then echo "docker が見つかりません" >&2; exit 1; fi
mkdir -p "$TMP" || exit 1

echo "== テスト用 SQL を生成（正解表: $HIKARIKIT_VECTORS）"
# 書き出したモジュールだけ確かめる（組み立てツールで一部のモジュールだけ書き出したときは src/ にあるものだけ）
MODS="$(ls "$HERE"/src/[34][0-9]_*.sql | sed -e 's|.*/[34][0-9]_||' -e 's|\.sql$||' | paste -sd, -)"
python3 "$ROOT/tools/sql/mysql_gen_tests.py" --out "$TMP" --vectors "$HIKARIKIT_VECTORS" --modules "$MODS" ${HIKARIKIT_FUZZ:+--fuzz "$HIKARIKIT_FUZZ"} || exit 1

mysql_in() { docker exec -i -e MYSQL_PWD="$PASS" "$NAME" mysql -uroot -h127.0.0.1 --default-character-set=utf8mb4 "$@"; }

for IMG in "${IMAGES[@]}"; do
  echo
  echo "================ $IMG ================"
  cleanup
  # データは tmpfs に置く（終われば消える）。binlog は既定のまま（DETERMINISTIC などの宣言が正しいかも確かめる）
  if ! docker run -d --name "$NAME" -e MYSQL_ROOT_PASSWORD="$PASS" --tmpfs /var/lib/mysql "$IMG" >/dev/null; then
    echo "コンテナを起動できません: $IMG" >&2; STATUS=1; continue
  fi
  ready=0
  for _ in $(seq 1 90); do
    if mysql_in -N -e 'SELECT 1' >/dev/null 2>&1; then ready=1; break; fi
    sleep 2
  done
  if [ "$ready" -ne 1 ]; then
    echo "MySQL が起動しません" >&2; docker logs "$NAME" 2>&1 | tail -5 >&2; STATUS=1; cleanup; continue
  fi
  echo "版: $(mysql_in -N -e 'SELECT VERSION()')"

  echo "-- 関数の作成（src/*.sql）"
  if ! cat "$HERE"/src/*.sql | mysql_in; then
    echo "作成に失敗しました" >&2; STATUS=1; cleanup; continue
  fi
  echo "   公開の関数 $(mysql_in -N -e "SELECT COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA='hikarikit' AND ROUTINE_TYPE='FUNCTION' AND ROUTINE_NAME NOT LIKE '\\_%'") 個"

  echo "-- テスト"
  OUT="$TMP/result-$$.txt"
  if ! mysql_in -N -B < "$TMP/tests.sql" > "$OUT" 2> "$TMP/err-$$.txt"; then
    echo "テストの実行でエラー:" >&2; head -5 "$TMP/err-$$.txt" >&2
    STATUS=1
  fi
  cat "$OUT"
  TOTAL="$(grep '^TOTAL ' "$OUT" || true)"
  case "$TOTAL" in
    *"/ 失敗 0") ;;
    *) STATUS=1 ;;
  esac
  rm -f "$OUT" "$TMP/err-$$.txt"
  cleanup
done

echo
if [ "$STATUS" -eq 0 ]; then echo "すべて合格"; else echo "失敗あり"; fi
rm -f "$TMP/tests.sql"
exit "$STATUS"
