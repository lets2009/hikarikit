package com.mileagetechno.hikarikit.date;

/**
 * JP Hikari Kit 日付モジュールの例外。
 * {@link #getKind()} で原因の種類が分かる（C 版のエラー番号と対応）。
 */
public class HikariKitDateException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    /** 原因の種類 */
    public enum Kind {
        /** 対応範囲の外（C 版 UF_ERR_RANGE） */
        RANGE,
        /** 存在しない日付・元号の期間外・不正な引数（C 版 UF_ERR_INVALID） */
        INVALID,
        /** 文字列を読み取れない（C 版 UF_ERR_PARSE） */
        PARSE
    }

    private final Kind kind;

    public HikariKitDateException(Kind kind, String message) {
        super(message);
        this.kind = kind;
    }

    public Kind getKind() {
        return kind;
    }
}
