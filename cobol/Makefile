# JP Hikari Kit COBOL 版
#   make        サブプログラムをまとめたオブジェクトを作る
#   make test   GnuCOBOL でビルドして、あるテスト（日付・文字・番号・金額・振込ファイル・税金・法律・医療・金融・名寄せ）を全部実行する
#   make tables 文字の対応表（copy/UFTXT*.cpy）を作り直す（python3 が要る）
#   make runner 実行役（build/hikarikit-runner）を作る。取り決めは ../docs/runner-protocol.md、作りは runner/README.md
#   make clean
#
# 固定形式（7 桁目標識・8〜72 桁）。cobc は GnuCOBOL の変換器。
# NetCOBOL・Enterprise COBOL では src/*.cob と copy/*.cpy を
# そのままコンパイルして使う（copy を COPY 句の検索先に指定）。
COBC     ?= cobc
CBFLAGS  ?= -fixed -Wall -I copy
VECTORS  ?= ../tests/vectors

SRCS = $(wildcard src/*.cob)
OBJS = $(SRCS:src/%.cob=build/%.o)

all: $(OBJS)

build/%.o: src/%.cob copy/*.cpy
	@mkdir -p build
	$(COBC) $(CBFLAGS) -c -o $@ $<

# 番号モジュールの正解表（UTF-8）を CP932 に直したテストデータ
build/number_valid.sjis.tsv: $(wildcard $(VECTORS)/number_*.tsv) ../tools/gen_cobol_number_testdata.py
	@mkdir -p build
	python3 ../tools/gen_cobol_number_testdata.py $(VECTORS) build

# 公的なコードの正解表（UTF-8）を CP932 に直したテストデータ
build/code_lg.sjis.tsv: $(wildcard $(VECTORS)/code_*.tsv) ../tools/gen_cobol_code_testdata.py
	@mkdir -p build
	python3 ../tools/gen_cobol_code_testdata.py $(VECTORS) build

# 文字モジュールの正解表（UTF-8）を CP932 に直したテストデータ
build/text_zengin.sjis.tsv: $(wildcard $(VECTORS)/text_*.tsv) ../tools/gen_cobol_text_testdata.py
	@mkdir -p build
	python3 ../tools/gen_cobol_text_testdata.py $(VECTORS) build

# 金額モジュールの正解表（UTF-8）を CP932 に直したテストデータ
build/money_round.sjis.tsv: $(wildcard $(VECTORS)/money_*.tsv) ../tools/gen_cobol_money_testdata.py
	@mkdir -p build
	python3 ../tools/gen_cobol_money_testdata.py $(VECTORS) build

# 振込ファイルの正解表（UTF-8）を CP932 に直したテストデータ
build/zengin_write.sjis.tsv: $(wildcard $(VECTORS)/zengin_*.tsv) ../tools/gen_cobol_zengin_testdata.py
	@mkdir -p build
	python3 ../tools/gen_cobol_zengin_testdata.py $(VECTORS) build

# 名寄せモジュールの正解表（UTF-8）を CP932 に直したテストデータ
build/nayose_text.sjis.tsv: $(wildcard $(VECTORS)/nayose_*.tsv) ../tools/gen_cobol_nayose_testdata.py
	@mkdir -p build
	python3 ../tools/gen_cobol_nayose_testdata.py $(VECTORS) build

# 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の正解表（UTF-8）を CP932 に直したテストデータ
build/dates_calc.sjis.tsv: $(wildcard $(VECTORS)/dates_ext_*.tsv) $(wildcard $(VECTORS)/koyomi_*.tsv) ../tools/gen_cobol_dates_testdata.py
	@mkdir -p build
	python3 ../tools/gen_cobol_dates_testdata.py $(VECTORS) build
build/dates_text.sjis.tsv build/dates_calendar.sjis.tsv build/koyomi.sjis.tsv: build/dates_calc.sjis.tsv

# テスト: tests/ にあるものだけを作って流す（組み立てツールで一部のモジュールだけ取り出した場合にも通る）
#   各テストの「名前:実行ファイル:渡す引数」（dir = テストデータの置き場 build、vec = 正解表の場所）
TESTSPEC = UFTEST:uftest:vec UFTXTST:uftxtst:dir UFNUMTST:ufnumtst:dir UFMNYTST:ufmnytst:dir \
           UFZFTST:ufzftst:dir+vec UFTAXTST:uftaxtst:vec UFLAWTST:uflawtst:vec \
           UFMEDTST:ufmedtst:vec UFFINTST:uffintst:vec UFNYTST:ufnytst:dir \
           UFDCTST:ufdctst:dir UFDTTST:ufdttst:dir UFDKTST:ufdktst:dir UFKYTST:ufkytst:dir \
           UFERRTST:uferrtst:dir
PRESENT = $(foreach t,$(TESTSPEC),$(if $(wildcard tests/$(word 1,$(subst :, ,$(t))).cob),$(t)))
TESTBINS = $(foreach t,$(PRESENT),build/$(word 2,$(subst :, ,$(t))))

# 日付の拡充のテストは、実行役の部品（runner/）を経由して関数を呼ぶので、その分もいっしょにビルドする
EXTRA_UFDCTST = runner/RNLIB.cob runner/RNDLIB.cob runner/RNDCAL.cob
EXTRA_UFDTTST = runner/RNLIB.cob runner/RNDLIB.cob runner/RNDTXT.cob
EXTRA_UFDKTST = runner/RNLIB.cob runner/RNDLIB.cob runner/RNDKCL.cob
EXTRA_UFKYTST = runner/RNLIB.cob runner/RNDLIB.cob

# テストの実行ファイルのルール（tests/<名前>.cob → build/<実行ファイル>）
define TESTRULE
build/$(2): tests/$(1).cob $$(OBJS) copy/*.cpy $$(EXTRA_$(1))
	$$(COBC) $$(CBFLAGS) $$(RUNNER_NOWARN) -I runner -x -o $$@ tests/$(1).cob $$(EXTRA_$(1)) $$(OBJS)
endef
$(foreach t,$(PRESENT),$(eval $(call TESTRULE,$(word 1,$(subst :, ,$(t))),$(word 2,$(subst :, ,$(t))))))

# テストデータ（正解表を CP932 に直したもの）。使うテストがあるときだけ作る
DATAFILES = $(if $(wildcard tests/UFTXTST.cob),build/text_zengin.sjis.tsv) \
            $(if $(wildcard tests/UFNUMTST.cob),build/number_valid.sjis.tsv build/code_lg.sjis.tsv) \
            $(if $(wildcard tests/UFMNYTST.cob),build/money_round.sjis.tsv) \
            $(if $(wildcard tests/UFZFTST.cob),build/zengin_write.sjis.tsv) \
            $(if $(wildcard tests/UFNYTST.cob),build/nayose_text.sjis.tsv) \
            $(if $(wildcard tests/UFDCTST.cob),build/dates_calc.sjis.tsv) \
            $(if $(wildcard tests/UFDTTST.cob),build/dates_text.sjis.tsv) \
            $(if $(wildcard tests/UFDKTST.cob),build/dates_calendar.sjis.tsv) \
            $(if $(wildcard tests/UFKYTST.cob),build/koyomi.sjis.tsv)

test: $(TESTBINS) $(DATAFILES)
	@set -e; for t in $(PRESENT); do \
	  bin=$$(echo $$t | cut -d: -f2); arg=$$(echo $$t | cut -d: -f3); \
	  case $$arg in vec) a="$(VECTORS)";; dir) a="build";; *) a="build $(VECTORS)";; esac; \
	  echo "./build/$$bin $$a"; ./build/$$bin $$a; \
	done

# 文字モジュールの対応表（copy/UFTXT*.cpy）を作り直す（Java の規則から）
tables:
	python3 ../tools/gen_cobol_text_tables.py

# 名寄せの表（copy/UFNY*.cpy）を作り直す（Java 版と共通の tests/vectors/nayose_table_*.tsv から。python3 が要る）
nayose-tables:
	python3 ../tools/embed_nayose_cobol.py

# ---- 実行役（runner/）。モジュールの本体（src/ の印の 1 本）が揃っているものだけをビルドに入れる ----
#   「実行役のファイル:印にする src のプログラム」。分配の表（RNDISP.cob）は、入るモジュールから作る
RUNNER_SPEC = RNDATE:UFWDAY RNTEXT:UFTOHAN RNNUM:UFNUMVAL RNMONEY:UFMNRND \
              RNNAYO:UFNYTXT \
              RNDCAL:UFDCALC RNDTXT:UFDTEXT RNDKCL:UFDKCAL
RUNNER_MODS = $(foreach m,$(RUNNER_SPEC),$(if $(and $(wildcard runner/$(word 1,$(subst :, ,$(m))).cob),$(wildcard src/$(word 2,$(subst :, ,$(m))).cob)),$(word 1,$(subst :, ,$(m)))))
# 日付の拡充（RNDCAL・RNDTXT・RNDKCL）が 1 つでも入るときだけ、共通の部品 RNDLIB.cob も入れる
RUNNER_DEXT = $(filter RNDCAL RNDTXT RNDKCL ,$(RUNNER_MODS))
RUNNER_SRCS = runner/UFRUNNER.cob runner/RNLIB.cob build/runner/RNDISP.cob $(RUNNER_MODS:%=runner/%.cob) $(if $(RUNNER_DEXT),runner/RNDLIB.cob)
# -Wno-repository-checks は GnuCOBOL 3.2 から。受け付ける cobc のときだけ付ける（3.1 でも実行役を作れるように）
RUNNER_NOWARN := $(shell $(COBC) -Wno-repository-checks --version >/dev/null 2>&1 && echo -Wno-repository-checks)
RUNNER_FLAGS = -fixed -I copy -I runner $(RUNNER_NOWARN)

build/runner/RNDISP.cob: Makefile $(foreach m,$(RUNNER_MODS),runner/$(m).cob)
	@mkdir -p build/runner
	@{ echo '       IDENTIFICATION DIVISION.'; \
	   echo '       PROGRAM-ID. RNDISP.'; \
	   echo '       DATA DIVISION.'; \
	   echo '       LINKAGE SECTION.'; \
	   echo '       COPY RNCTX.'; \
	   echo '       PROCEDURE DIVISION USING RN-CTX.'; \
	   echo '       MAIN-PARA.'; \
	   echo '           MOVE "N" TO RN-FOUND'; \
	   for m in $(RUNNER_MODS); do \
	     echo "           CALL 'RNMOD' USING RN-CTX" | sed "s/RNMOD/$$m/"; \
	     echo '           IF RN-OP = "C" AND RN-FOUND = "Y"'; \
	     echo '               GOBACK'; \
	     echo '           END-IF'; \
	   done; \
	   echo '           GOBACK.'; } > $@

build/hikarikit-runner: $(RUNNER_SRCS) runner/*.cpy copy/*.cpy $(OBJS)
	$(COBC) -x $(RUNNER_FLAGS) -o $@ $(RUNNER_SRCS) $(OBJS)

runner: build/hikarikit-runner

clean:
	rm -rf build

.PHONY: all test clean tables nayose-tables runner
