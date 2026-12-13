package com.mileagetechno.hikarikit.bizcore;

/** 拡充の新しいモジュールのエラーの種類。名前は実行役の書き方（{@code !} の後ろ）と同じ。 */
public enum ErrorKind {
    /** 扱える範囲の外（金額・件数・日付など） */
    RANGE,
    /** 値として意味をなさない（列挙の番号・負の人数・spec の誤り・表の欄の中身など） */
    INVALID,
    /** 文字列を読み取れない（書き方の誤り。時刻・数の文字の読み取りなど） */
    PARSE,
    /** 表（table）の引数の行の列の数が、関数の決まった形と違う（実行役では !PROTOCOL。docs/boundary-rules.md §2.1） */
    PROTOCOL
}
