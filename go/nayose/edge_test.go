package nayose

import "testing"

func TestKdigit(t *testing.T) {
	if kdigit('三') != 3 || kdigit('x') != -1 {
		t.Error("kdigit")
	}
}
