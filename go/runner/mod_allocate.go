//go:build hikarikitrunner

package main

import (
	al "mileage-techno.com/hikarikit/allocate"
)

// 按分・単価モジュール（allocate）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("allocate.split.by_ratio", "long list:long enum", "list:long", func(a args) (any, error) {
		return al.SplitByRatio(a.l(0), a.ll(1), a.i(2))
	})
	addX("allocate.split.equal", "long int enum", "list:long", func(a args) (any, error) { return al.SplitEqual(a.l(0), a.i(1), a.i(2)) })
	addX("allocate.split.discount", "list:long long enum", "list:long", func(a args) (any, error) {
		return al.SplitDiscount(a.ll(0), a.l(1), a.i(2))
	})
	addX("allocate.split.tax_to_lines", "list:long int enum enum", "table", func(a args) (any, error) {
		return al.SplitTaxToLines(a.ll(0), a.i(1), a.i(2), a.i(3))
	})
	addX("allocate.price.line_total", "string string enum", "long", func(a args) (any, error) {
		return al.PriceLineTotal(a.s(0), a.s(1), a.i(2))
	})
	addX("allocate.price.apply_rate", "long string enum", "long", func(a args) (any, error) {
		return al.PriceApplyRate(a.l(0), a.s(1), a.i(2))
	})
	addX("allocate.price.discount", "long enum string enum", "long", func(a args) (any, error) {
		return al.PriceDiscount(a.l(0), a.i(1), a.s(2), a.i(3))
	})
	addX("allocate.price.margin_to_markup", "string int enum", "string", func(a args) (any, error) {
		return al.PriceMarginToMarkup(a.s(0), a.i(1), a.i(2))
	})
	addX("allocate.price.markup_to_margin", "string int enum", "string", func(a args) (any, error) {
		return al.PriceMarkupToMargin(a.s(0), a.i(1), a.i(2))
	})
	addX("allocate.price.price_from_cost", "long enum string enum", "long", func(a args) (any, error) {
		return al.PricePriceFromCost(a.l(0), a.i(1), a.s(2), a.i(3))
	})
	addX("allocate.average.weighted", "list:string list:string int enum", "string", func(a args) (any, error) {
		return al.AverageWeighted(a.sl(0), a.sl(1), a.i(2), a.i(3))
	})
	addX("allocate.average.moving", "table int enum", "table", func(a args) (any, error) {
		return al.AverageMoving(a.t(0), a.i(1), a.i(2))
	})
	addX("allocate.average.total", "table string int enum", "list:string", func(a args) (any, error) {
		return al.AverageTotal(a.t(0), a.s(1), a.i(2), a.i(3))
	})
}
