package com.mileagetechno.hikarikit.nayose;

/** JP Hikari Kit 名寄せモジュールの例外。flags・corp_mode が範囲外のときに投げる。 */
public class HikariKitNayoseException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    private final String errorCode;

    public HikariKitNayoseException(String message) {
        super(message);
        this.errorCode = null;
    }

    /** エラー番号（{@link NayoseErrorCodes}）つき。番号は文面の先頭にも付く */
    public HikariKitNayoseException(String errorCode, String message) {
        super("[" + errorCode + "] " + message);
        this.errorCode = errorCode;
    }

    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    public String getErrorCode() {
        return errorCode;
    }
}
