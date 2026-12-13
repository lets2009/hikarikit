package number

import "testing"

func TestSchoolBodyShort(t *testing.T) {
	if schoolBodyOK("") || schoolBodyOK("A") {
		t.Error("schoolBodyOK")
	}
}

func TestErrorMessage(t *testing.T) {
	if (&Error{Message: "x"}).Error() != "x" {
		t.Error("Error()")
	}
}
