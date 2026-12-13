package hktime

import "testing"

func TestDurationTooBig(t *testing.T) {
	if _, err := DurationParse("100000:00"); err == nil {
		t.Error("DurationParse")
	}
}
