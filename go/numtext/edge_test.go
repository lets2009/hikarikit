package numtext

import "testing"

func TestFirstRuneEmpty(t *testing.T) {
	if firstRune("") != 0 || firstRune("あい") != 'あ' {
		t.Error("firstRune")
	}
}
