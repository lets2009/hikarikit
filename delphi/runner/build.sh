#!/bin/sh
# JP Hikari Kit Delphi（Object Pascal）版の実行役（runner）のビルド。取り決めは docs/runner-protocol.md。
#   sh runner/build.sh        → runner/build/hikarikit-runner を作る
#   起動: sh runner/run.sh    （ネイティブで作ったときはそのまま、Docker で作ったときは Docker の中で動かす）
# delphi/src/ にあるモジュールのユニットだけをビルドに入れる（Pascal の uses は静的なので、
# build/HikariKitRunner.dpr をここで作る）。組み立てで一部のモジュールだけ書き出したフォルダでも動く。
#   モジュール         delphi/src/ のユニット       runner/src/ の実行役のユニット
#   dates              HikariKit.Dates               RunnerDates
#   text               HikariKit.Text                RunnerText
#   number             HikariKit.Number              RunnerNumber
#   money              HikariKit.Money               RunnerMoney
#   file               HikariKit.ZenginFile          RunnerFile
#   tax                HikariKit.Tax                 RunnerTax
#   law                HikariKit.Law                 RunnerLaw
#   medical            HikariKit.Medical             RunnerMedical
#   finance            HikariKit.Finance             RunnerFinance
#   nayose             HikariKit.Nayose              RunnerNayose
#   tsugo              HikariKit.Tsugo               RunnerTsugo
#   shokomi            HikariKit.Shokomi             RunnerShokomi
#   doitsu             HikariKit.Doitsu              RunnerDoitsu
# （日付を使う実行役は RunnerDateConv を使う。HikariKit.Dates があれば自動で入る）
# Free Pascal（fpc 3.2 以上）は、環境変数 FPC・PATH の順に探し、
# 無ければ Docker（イメージ hikarikit-fpc:bookworm。delphi/build.sh と同じ）の中でビルドする。
set -eu
cd "$(dirname "$0")"
HERE=$(pwd)
DELPHI=$(cd .. && pwd)
ROOT=$(cd ../.. && pwd)

MODS="Dates:HikariKit.Dates Text:HikariKit.Text Number:HikariKit.Number Money:HikariKit.Money File:HikariKit.ZenginFile Tax:HikariKit.Tax Law:HikariKit.Law Medical:HikariKit.Medical Finance:HikariKit.Finance Nayose:HikariKit.Nayose Tsugo:HikariKit.Tsugo Shokomi:HikariKit.Shokomi Doitsu:HikariKit.Doitsu DatesCalc:HikariKit.DatesCalc DatesText:HikariKit.DatesText DatesCalendar:HikariKit.DatesCalendar Koyomi:HikariKit.Koyomi Bizcore:HikariKit.Bizcore Stats:HikariKit.Stats Ranking:HikariKit.Ranking Aggregate:HikariKit.Aggregate Ratio:HikariKit.Ratio Tree:HikariKit.Tree Bom:HikariKit.Bom Hiercode:HikariKit.Hiercode Report:HikariKit.Report KoumuinKyuyo:HikariKit.KoumuinKyuyo KoumuinTeate:HikariKit.KoumuinTeate KimatsuKinben:HikariKit.KimatsuKinben Kyousai:HikariKit.Kyousai TaishokuTeate:HikariKit.TaishokuTeate Tokubetsushoku:HikariKit.Tokubetsushoku Shaho:HikariKit.Shaho Zaiko:HikariKit.Zaiko Kessai:HikariKit.Kessai Tsuhan:HikariKit.Tsuhan Yoyaku:HikariKit.Yoyaku Compound:HikariKit.Compound Time:HikariKit.Time DatesTerms:HikariKit.DatesTerms Kintai:HikariKit.Kintai Encoding:HikariKit.Encoding TextCheck:HikariKit.TextCheck Fixed:HikariKit.Fixed Csv:HikariKit.Csv Numtext:HikariKit.Numtext Allocate:HikariKit.Allocate Kinshu:HikariKit.Kinshu DecimalFormat:HikariKit.DecimalFormat Units:HikariKit.Units Migrate:HikariKit.Migrate Codemap:HikariKit.Codemap ReconcileTotals:HikariKit.ReconcileTotals Delta:HikariKit.Delta Validate:HikariKit.Validate Chihouzei:HikariKit.Chihouzei Kokuho:HikariKit.Kokuho Fukushi:HikariKit.Fukushi Gyousei:HikariKit.Gyousei Shuunou:HikariKit.Shuunou"
# delphi/build.sh と同じ引数（-Mdelphi は Delphi 互換モード、-Cr -Co -Ct は範囲・あふれ・スタックの検査）
FPCFLAGS="-Mdelphi -Sh- -Cr -Co -Ct -gl -vewn -Fu../src -Fusrc -FEbuild -FUbuild/units -obuild/hikarikit-runner"

if [ "${1:-}" = "clean" ]; then
  rm -rf build
  exit 0
fi

# ビルドに入れるユニットの並びを作って build/HikariKitRunner.dpr に書く
write_dpr() {
  units="RunnerCore"
  if [ -f ../src/HikariKit.Dates.pas ]; then
    units="$units, RunnerDateConv"
  fi
  for pair in $MODS; do
    cls=${pair%%:*}
    unit=${pair##*:}
    if [ -f "../src/$unit.pas" ] && [ -f "src/Runner$cls.pas" ]; then
      units="$units, Runner$cls"
    fi
  done
  {
    echo "{ build.sh が作る（手で編集しない）。delphi/src/ にあるモジュールの実行役だけを含む。 }"
    echo "program HikariKitRunner;"
    echo ""
    echo "{\$APPTYPE CONSOLE}"
    echo ""
    echo "uses"
    echo "  {\$IFDEF UNIX}cwstring,{\$ENDIF}   { Unix の Free Pascal は、これが無いと UnicodeString と string の変換で日本語が ? になる }"
    echo "  $units;"
    echo ""
    echo "begin"
    echo "  RunStdio;"
    echo "end."
  } > build/HikariKitRunner.dpr
  echo "実行役に入れるユニット: $units"
}

build_native() {
  FPCBIN=$1
  "$FPCBIN" -iV | sed 's/^/Free Pascal /'
  rm -rf build
  mkdir -p build/units
  write_dpr
  "$FPCBIN" $FPCFLAGS build/HikariKitRunner.dpr
  echo native > build/mode
  echo "実行役を build/hikarikit-runner に作りました"
}

# 内側（Docker の中）で呼ばれたとき
if [ "${HIKARIKIT_RUNNER_INNER:-}" = "1" ]; then
  build_native "$(command -v fpc)"
  exit 0
fi

FPCBIN=""
if [ -n "${FPC:-}" ]; then
  FPCBIN=$FPC
elif command -v fpc >/dev/null 2>&1; then
  FPCBIN=$(command -v fpc)
fi
if [ -n "$FPCBIN" ]; then
  build_native "$FPCBIN"
  exit 0
fi

# Docker でビルドする（リポジトリは読み取り専用でマウントし、コンテナの中の作業用コピーでビルドする。
# できた実行ファイルだけを build/ に取り出す）
command -v docker >/dev/null 2>&1 || { echo "Free Pascal も Docker も見つかりません" >&2; exit 1; }
IMAGE=hikarikit-fpc:bookworm
if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  echo "Docker イメージ $IMAGE を作ります（debian:bookworm に fpc を入れる）"
  printf 'FROM debian:bookworm\nRUN apt-get update && apt-get install -y --no-install-recommends fpc && rm -rf /var/lib/apt/lists/*\n' \
    | docker build -q -t "$IMAGE" -
fi
rm -rf build
mkdir -p build
# 取り出し先は delphi/ の中（リポジトリの外に出さない）。コンテナの中の delphi/ は読み取り専用の /src からの写し
docker run --rm -v "$DELPHI:/src/delphi:ro" -v "$HERE/build:/out" -e HIKARIKIT_RUNNER_INNER=1 "$IMAGE" sh -c '
  set -eu
  mkdir -p /work && cp -R /src/delphi /work/delphi && cd /work/delphi/runner
  rm -rf build
  sh build.sh
  cp build/hikarikit-runner /out/hikarikit-runner
  cp build/HikariKitRunner.dpr /out/HikariKitRunner.dpr
'
echo docker > build/mode
echo "実行役を build/hikarikit-runner に作りました（Docker 用の Linux 版。sh runner/run.sh で起動）"
