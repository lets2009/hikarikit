package com.mileagetechno.hikarikit.text;

/**
 * JP Hikari Kit 文字モジュールの例外。
 * {@link #getIndex()} で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
 */
public class HikariKitTextException extends IllegalArgumentException implements com.mileagetechno.hikarikit.ComErrorDetail.Target {
    private static final long serialVersionUID = 1L;

    private final int index;
    private final String errorCode;

    public HikariKitTextException(int index, String message) {
        super(message);
        this.index = index;
        this.errorCode = null;
    }

    /** エラー番号（{@link TextErrorCodes}）つき。番号は文面の先頭にも付く */
    public HikariKitTextException(int index, String message, String errorCode) {
        super("[" + errorCode + "] " + message);
        this.index = index;
        this.errorCode = errorCode;
    }

    /** 変換できなかった文字の位置（コードポイント単位・0 始まり） */
    public int getIndex() {
        return index;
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
