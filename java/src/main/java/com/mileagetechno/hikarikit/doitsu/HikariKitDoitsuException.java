package com.mileagetechno.hikarikit.doitsu;

/** JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が表の幅を超える・比べる組の数が max_pairs を超えるときに投げる。 */
public class HikariKitDoitsuException extends IllegalArgumentException implements com.mileagetechno.hikarikit.ComErrorDetail.Target {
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
