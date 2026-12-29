package com.mileagetechno.hikarikit.number;

/** 検査用数字を計算できない入力（桁数違い・数字以外を含む など） */
public class HikariKitNumberException extends IllegalArgumentException implements com.mileagetechno.hikarikit.ComErrorDetail.Target {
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
