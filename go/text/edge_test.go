package text

import "testing"

func TestCombineOutOfRange(t *testing.T) {
	if combine('a', 'ﾞ') != 0 {
		t.Error("combine")
	}
}

func TestZenginErrorMessage(t *testing.T) {
	if (&Error{Index: 1, Message: "x"}).Error() != "x" {
		t.Error("Error()")
	}
}
