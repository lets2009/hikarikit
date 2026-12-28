package com.mileagetechno.hikarikit.tsugo;

/** JP Hikari Kit 突合モジュールの例外。spec が不正・列が範囲外・金額が範囲外のときに投げる。 */
public class HikariKitTsugoException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    private final String errorCode;

    public HikariKitTsugoException(String message) {
        super(message);
        this.errorCode = null;
    }

    /** エラー番号（{@link TsugoErrorCodes}）つき。番号は文面の先頭にも付く */
    public HikariKitTsugoException(String errorCode, String message) {
        super("[" + errorCode + "] " + message);
        this.errorCode = errorCode;
    }

    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    public String getErrorCode() {
        return errorCode;
    }
}
