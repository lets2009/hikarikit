# JP Hikari Kit C 版
#   make        ライブラリ（libhikarikit.a）を作る
#   make test   テストを実行する
#   make runner 実行役（build/hikarikit-runner）を作る。取り決めは ../docs/runner-protocol.md
#   make clean
CC      ?= cc
CFLAGS  ?= -std=c99 -O2 -Wall -Wextra -Wpedantic -Wconversion -Wno-sign-conversion
CPPFLAGS = -Iinclude
VECTORS ?= ../tests/vectors

# 組み立てツールで一部のモジュールだけ取り出した場合にも通るよう、あるファイルだけを対象にする
SRCS = $(sort $(wildcard src/uf_*.c))
OBJS = $(SRCS:src/%.c=build/%.o)
TESTS = $(sort $(patsubst tests/test_%.c,build/test_%,$(wildcard tests/test_*.c)))
EXAMPLE = $(patsubst examples/example.c,build/example,$(wildcard examples/example.c))

all: build/libhikarikit.a

build/%.o: src/%.c include/*.h $(wildcard src/*.h)
	@mkdir -p build
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

build/libhikarikit.a: $(OBJS)
	ar rcs $@ $^

build/test_%: tests/test_%.c build/libhikarikit.a
	$(CC) $(CPPFLAGS) $(CFLAGS) $< build/libhikarikit.a -o $@

build/example: examples/example.c build/libhikarikit.a
	$(CC) $(CPPFLAGS) $(CFLAGS) $< build/libhikarikit.a -o $@

test: $(TESTS) $(EXAMPLE)
	@set -e; for t in $(TESTS); do echo "./$$t $(VECTORS)"; ./$$t $(VECTORS); done

# アドレス・未定義動作の検査つきで実行する
test-sanitize:
	@mkdir -p build
	@set -e; for f in $(filter-out tests/test_argfuzz.c,$(wildcard tests/test_*.c)); do \
	  n=$$(basename $$f .c); \
	  echo "$(CC) -fsanitize=address,undefined $$f"; \
	  $(CC) $(CPPFLAGS) -DHK_NO_OOM -std=c99 -g -O1 -fsanitize=address,undefined -fno-omit-frame-pointer $$f $(SRCS) -o build/$${n}_san; \
	  ./build/$${n}_san $(VECTORS); \
	done

# ---- 実行役（runner/）。c/src に uf_<名>.c があるモジュールだけ、runner/rn_<名>.c をビルドに入れる ----
RUNNER_NAMES = $(foreach s,$(SRCS),$(patsubst src/uf_%.c,%,$(s)))
RUNNER_MODS  = $(foreach n,$(RUNNER_NAMES),$(wildcard runner/rn_$(n).c))
RUNNER_OBJS  = $(RUNNER_MODS:runner/%.c=build/runner/%.o) build/runner/core.o build/runner/modules.o

build/runner/%.o: runner/%.c runner/rn.h include/*.h
	@mkdir -p build/runner
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

# モジュールの登録の一覧（ビルドに入るファイルから作る）
build/runner/modules.c: $(RUNNER_MODS) Makefile
	@mkdir -p build/runner
	@{ echo '/* 自動生成（make runner） */'; \
	   for f in $(RUNNER_MODS); do b=$$(basename $$f .c); echo "void rn_register_$${b#rn_}(void);"; done; \
	   echo 'void rn_register_all(void);'; \
	   echo 'void rn_register_all(void) {'; \
	   for f in $(RUNNER_MODS); do b=$$(basename $$f .c); echo "    rn_register_$${b#rn_}();"; done; \
	   echo '}'; } > $@

build/runner/modules.o: build/runner/modules.c
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

build/hikarikit-runner: $(RUNNER_OBJS) build/libhikarikit.a
	$(CC) $(RUNNER_OBJS) build/libhikarikit.a -o $@

runner: build/hikarikit-runner

clean:
	rm -rf build

.PHONY: all test test-sanitize runner clean
