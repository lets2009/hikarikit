#!/bin/sh
# 実行役のソースの一覧（runner/ からの相対パス）を標準出力へ。
# src/main/java に無いモジュールの実行役（XxxFns.java）は入れない（組み立てで一部のモジュールだけ書き出したフォルダでも動く）。
set -eu
cd "$(dirname "$0")"
MAIN=../src/main/java/com/mileagetechno/hikarikit
SRC=src/com/mileagetechno/hikarikit/runner
for f in Fn Err ProtocolException Reg Args Codec Runner; do echo "$SRC/$f.java"; done
# クラス名の前半:パッケージのフォルダ
for pair in Dates:date Text:text Number:number Money:money File:file Tax:tax Law:law Medical:medical Finance:finance Nayose:nayose Tsugo:tsugo Shokomi:shokomi Doitsu:doitsu DatesCalc:datescalc DatesText:datestext DatesCalendar:datescalendar Koyomi:koyomi \
  Bizcore:bizcore Time:time DatesTerms:datesterms Kintai:kintai Encoding:encoding TextCheck:textcheck Fixed:fixed Csv:csv Numtext:numtext Allocate:allocate Kinshu:kinshu DecimalFormat:decimalformat Units:units Migrate:migrate Codemap:codemap ReconcileTotals:reconciletotals Delta:delta Validate:validate \
  Stats:stats Ranking:ranking Aggregate:aggregate Ratio:ratio Tree:tree Bom:bom Hiercode:hiercode Report:report Chihouzei:chihouzei Kokuho:kokuho Fukushi:fukushi Gyousei:gyousei Shuunou:shuunou KoumuinKyuyo:koumuinkyuyo KoumuinTeate:koumuinteate KimatsuKinben:kimatsukinben Kyousai:kyousai TaishokuTeate:taishokuteate Tokubetsushoku:tokubetsushoku Shaho:shaho Zaiko:zaiko Kessai:kessai Tsuhan:tsuhan Yoyaku:yoyaku Compound:compound; do
  cls=${pair%%:*}
  dir=${pair##*:}
  if [ -d "$MAIN/$dir" ] && [ -f "$SRC/${cls}Fns.java" ]; then
    echo "$SRC/${cls}Fns.java"
  fi
done
