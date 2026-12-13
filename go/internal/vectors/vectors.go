// Package vectors は、全言語共通の正解表（tests/vectors）を読むテスト用の道具。
package vectors

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// Dir は正解表のフォルダ。環境変数 HIKARIKIT_VECTORS があればそれ、
// 無ければ、カレントから親をたどって見つかる tests/vectors（go/ から見て ../tests/vectors）。
func Dir(t testing.TB) string {
	t.Helper()
	if d := os.Getenv("HIKARIKIT_VECTORS"); d != "" {
		return d
	}
	wd, err := os.Getwd()
	if err != nil {
		t.Fatal(err)
	}
	for dir := wd; ; dir = filepath.Dir(dir) {
		cand := filepath.Join(dir, "tests", "vectors")
		if st, err := os.Stat(cand); err == nil && st.IsDir() {
			return cand
		}
		if filepath.Dir(dir) == dir {
			break
		}
	}
	t.Fatal("正解表のフォルダが見つかりません（HIKARIKIT_VECTORS を指定してください）")
	return ""
}

// Read は見出しと「#」で始まる行を除いた行を、sep で分けた列の配列で返す。
// 末尾の空の列も残す。skipEmpty が true なら空行を飛ばす。
func Read(t testing.TB, name, sep string, skipEmpty bool) [][]string {
	t.Helper()
	b, err := os.ReadFile(filepath.Join(Dir(t), name))
	if err != nil {
		t.Fatal(err)
	}
	lines := strings.Split(string(b), "\n")
	if n := len(lines); n > 0 && lines[n-1] == "" {
		lines = lines[:n-1]
	}
	var rows [][]string
	header := true
	for _, line := range lines {
		line = strings.TrimSuffix(line, "\r")
		if strings.HasPrefix(line, "#") || (skipEmpty && line == "") {
			continue
		}
		if header {
			header = false
			continue
		}
		rows = append(rows, strings.Split(line, sep))
	}
	return rows
}

// CSV は CSV（カンマ区切り）の正解表を読む。
func CSV(t testing.TB, name string) [][]string { return Read(t, name, ",", true) }

// TSV は TSV（タブ区切り）の正解表を読む。
func TSV(t testing.TB, name string) [][]string { return Read(t, name, "\t", false) }
