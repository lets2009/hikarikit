//go:build hikarikitrunner

package main

import (
	"errors"

	"mileage-techno.com/hikarikit/bizcore"
)

// 拡充の新しいモジュールが共通で使う部品（bizcore）の、実行役側の部品。bizcore のエラーを !RANGE・!INVALID@場所 などにする。
func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var be *bizcore.Error
		if errors.As(err, &be) {
			return be.Code(), true
		}
		return "", false
	})
}

// nullable は (値, あるか, エラー) を、実行役の答え（無ければ nil = !NULL）にする。
func nullable[T any](v T, ok bool, err error) (any, error) {
	if err != nil {
		return nil, err
	}
	if !ok {
		return nil, nil
	}
	return v, nil
}
