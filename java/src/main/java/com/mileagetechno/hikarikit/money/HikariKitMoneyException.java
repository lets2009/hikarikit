package com.mileagetechno.hikarikit.money;

/** 範囲外の金額・不正な税率や端数処理の指定 */
public class HikariKitMoneyException extends IllegalArgumentException implements com.mileagetechno.hikarikit.ComErrorDetail.Target {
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
