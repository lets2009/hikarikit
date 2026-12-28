package nayose

import "testing"

func TestErrorKinds(t *testing.T) {
	if KindInvalid.String() != "INVALID" || Kind(0).String() != "UNKNOWN" {
		t.Error("Kind.String")
	}
	err := invalid("みす", "")
	if err.Error() != "みす" || KindOf(err) != KindInvalid {
		t.Error("Error / KindOf")
	}
	if KindOf(nil) != 0 {
		t.Error("KindOf(nil)")
	}
}
