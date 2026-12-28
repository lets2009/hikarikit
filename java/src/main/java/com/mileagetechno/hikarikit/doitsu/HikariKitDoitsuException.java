package com.mileagetechno.hikarikit.doitsu;

/** JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が表の幅を超える・比べる組の数が max_pairs を超えるときに投げる。 */
public class HikariKitDoitsuException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    private final String errorCode;

    public HikariKitDoitsuException(String message) {
        super(message);
        this.errorCode = null;
    }

    /** エラー番号（{@link DoitsuErrorCodes}）つき。番号は文面の先頭にも付く */
    public HikariKitDoitsuException(String errorCode, String message) {
        super("[" + errorCode + "] " + message);
        this.errorCode = errorCode;
    }

    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    public String getErrorCode() {
        return errorCode;
    }
}
