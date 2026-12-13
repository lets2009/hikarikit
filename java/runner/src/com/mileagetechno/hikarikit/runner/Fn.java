package com.mileagetechno.hikarikit.runner;

/** 関数 1 つの呼び出し。引数は型に応じて読み込み済み（省略は null）。 */
interface Fn {
    Object call(Object[] a) throws Exception;
}
