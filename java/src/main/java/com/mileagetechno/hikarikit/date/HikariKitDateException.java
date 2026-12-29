package com.mileagetechno.hikarikit.date;

/**
 * JP Hikari Kit 日付モジュールの例外。
 * {@link #getKind()} で原因の種類が分かる（C 版のエラー番号と対応）。
 */
public class HikariKitDateException extends IllegalArgumentException implements com.mileagetechno.hikarikit.ComErrorDetail.Target {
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
    private final String errorCode;

    public HikariKitDateException(Kind kind, String message) {
        super(message);
        this.kind = kind;
        this.errorCode = null;
    }

    /** エラー番号（{@link DateErrorCodes}）つき。番号は文面の先頭にも付く */
    public HikariKitDateException(Kind kind, String errorCode, String message) {
        super("[" + errorCode + "] " + message);
        this.kind = kind;
        this.errorCode = errorCode;
    }

    /** エラー番号（HK-DATE-0001 など。まだ番号の無いエラーは null。一覧は docs/error-codes.md） */
    public String getErrorCode() {
        return errorCode;
    }

    public Kind getKind() {
        return kind;
    }

    /** エラーの文の末尾に足す「（引数 名前: 形）」（ComErrorDetail が置く。無ければ null） */
    private String look;

    /** 【内部用】利用者は呼ばない。エラーの文に見る引数を足す（ComErrorDetail が使う）。 */
    @Override
    public void internalSetLook(String detail) {
        this.look = detail;
    }

    @Override
    public String getMessage() {
        String m = super.getMessage();
        return look == null || look.isEmpty() ? m : m + look;
    }
}
