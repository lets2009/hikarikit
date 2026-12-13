package hiercode

import (
	"testing"

	"mileage-techno.com/hikarikit/bizcore/bz"
)

func TestSegStrNonPositive(t *testing.T) {
	defer func() {
		if e, ok := recover().(error); !ok || bz.Kind(e) != "INVALID" {
			t.Error("segStr")
		}
	}()
	segStr(0, 1, &cfg{})
}
