package decimalformat

import "testing"

func TestStoreMagnitudeBadOverflow(t *testing.T) {
	defer func() {
		if recover() == nil {
			t.Error("あふれの扱いが不正でも panic しない")
		}
	}()
	storeMagnitude(1, 3, true, 2)
}
