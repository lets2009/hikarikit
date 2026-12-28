package com.mileagetechno.hikarikit.money;

/** 範囲外の金額・不正な税率や端数処理の指定 */
public class HikariKitMoneyException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    private final String errorCode;

    public HikariKitMoneyException(String message) {
        super(message);
        this.errorCode = null;
    }

    /** エラー番号（{@link MoneyErrorCodes}）つき。番号は文面の先頭にも付く */
    public HikariKitMoneyException(String errorCode, String message) {
        super("[" + errorCode + "] " + message);
        this.errorCode = errorCode;
    }

    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    public String getErrorCode() {
        return errorCode;
    }
}
