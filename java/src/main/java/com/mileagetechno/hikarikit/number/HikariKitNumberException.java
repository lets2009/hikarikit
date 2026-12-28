package com.mileagetechno.hikarikit.number;

/** 検査用数字を計算できない入力（桁数違い・数字以外を含む など） */
public class HikariKitNumberException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    private final String errorCode;

    public HikariKitNumberException(String message) {
        super(message);
        this.errorCode = null;
    }

    /** エラー番号（{@link NumberErrorCodes}）つき。番号は文面の先頭にも付く */
    public HikariKitNumberException(String errorCode, String message) {
        super("[" + errorCode + "] " + message);
        this.errorCode = errorCode;
    }

    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    public String getErrorCode() {
        return errorCode;
    }
}
