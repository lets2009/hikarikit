package com.mileagetechno.hikarikit.bizcore;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * 網羅率の測定（JaCoCo）から外す印。名前に Generated を含む注釈は JaCoCo が測定から外す。
 * 付けてよいのは、言語の仕様上いやおうなく書かされる、到達できない守り（検査例外の握りなど）を含む小さな部品だけ。
 * 付けるときは、同じ場所に理由のコメントを書き、build/verify/coverage_exclusions_java.txt に載せる。
 */
@Retention(RetentionPolicy.CLASS)
@Target({ElementType.METHOD, ElementType.CONSTRUCTOR, ElementType.TYPE})
public @interface UnreachableGenerated {
}
