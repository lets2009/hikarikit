package com.mileagetechno.hikarikit.bizcore

/**
 * 網羅率の測定（JaCoCo）から外す印。名前に Generated を含む注釈は JaCoCo が測定から外す。
 * 付けてよいのは、到達できない守りを含む小さな部品だけ。付けるときは同じ場所に理由のコメントを書き、
 * build/verify/coverage_exclusions_kotlin.txt に載せる。
 */
@Retention(AnnotationRetention.BINARY)
@Target(AnnotationTarget.FUNCTION, AnnotationTarget.CONSTRUCTOR, AnnotationTarget.CLASS)
annotation class UnreachableGenerated
