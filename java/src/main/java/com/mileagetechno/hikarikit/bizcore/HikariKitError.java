package com.mileagetechno.hikarikit.bizcore;

/**
 * 拡充の新しいモジュールの例外。{@link #getKind()} が種類、{@link #getWhere()} が場所（無ければ null）。
 * 実行役の取り決めでは {@code !INVALID@場所} と書く（場所が空文字でも {@code @} は付ける。null と空を区別する）。
 * 場所を付けるのは INVALID だけ（RANGE には付けない。docs/boundary-rules.md §1.2）。
 */
public class HikariKitError extends IllegalArgumentException implements com.mileagetechno.hikarikit.ComErrorDetail.Target {
    private static final long serialVersionUID = 1L;

    private final ErrorKind kind;
    private final String where;
    private final String errorCode;

    public HikariKitError(ErrorKind kind, String message, String where) {
        this(kind, message, where, null);
    }

    /** エラー番号（各分野の {@code XxxErrorCodes}）つき。番号は文面の先頭にも付く。 */
    public HikariKitError(ErrorKind kind, String message, String where, String errorCode) {
        super(withCode(errorCode, message == null || message.isEmpty() ? kind.name() : message));
        this.kind = kind;
        this.where = where;
        this.errorCode = errorCode;
    }

    private static String withCode(String errorCode, String text) {
        return errorCode == null ? text : "[" + errorCode + "] " + text;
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

    /** エラー番号（HK-CSV-0001 など。番号の無いエラーは null。一覧は docs/error-codes.md）。 */
    public String getErrorCode() {
        return errorCode;
    }

    public ErrorKind getKind() {
        return kind;
    }

    /** 場所。無ければ null。 */
    public String getWhere() {
        return where;
    }

    /** 実行役の書き方（{@code !RANGE}・{@code !INVALID@spec} など）。 */
    public String code() {
        return "!" + kind.name() + (where != null ? "@" + where : "");
    }

    /** 範囲の外。場所は付けない。 */
    public static HikariKitError range() {
        return new HikariKitError(ErrorKind.RANGE, "範囲の外です", null);
    }

    public static HikariKitError range(String message) {
        return new HikariKitError(ErrorKind.RANGE, message, null);
    }

    /** 範囲の外（エラー番号つき）。場所は付けない。 */
    public static HikariKitError range(String message, String errorCode) {
        return new HikariKitError(ErrorKind.RANGE, message, null, errorCode);
    }

    /** 不正な値（場所なし）。 */
    public static HikariKitError invalid() {
        return new HikariKitError(ErrorKind.INVALID, "不正な値です", null);
    }

    /** 不正な値（メッセージだけ。場所なし）。 */
    public static HikariKitError invalidMsg(String message) {
        return new HikariKitError(ErrorKind.INVALID, message, null);
    }

    /** 不正な値（メッセージとエラー番号。場所なし）。 */
    public static HikariKitError invalidMsg(String message, String errorCode) {
        return new HikariKitError(ErrorKind.INVALID, message, null, errorCode);
    }

    /** 不正な値（場所つき。where が null なら場所なし）。 */
    public static HikariKitError invalid(String where) {
        return new HikariKitError(ErrorKind.INVALID, "不正な値です" + (where != null && !where.isEmpty() ? "（" + where + "）" : ""), where);
    }

    public static HikariKitError invalid(String where, String message) {
        return new HikariKitError(ErrorKind.INVALID, message + (where != null && !where.isEmpty() ? "（" + where + "）" : ""), where);
    }

    /** 不正な値（場所・メッセージ・エラー番号）。 */
    public static HikariKitError invalid(String where, String message, String errorCode) {
        return new HikariKitError(ErrorKind.INVALID, message + (where != null && !where.isEmpty() ? "（" + where + "）" : ""), where, errorCode);
    }

    public static HikariKitError parse() {
        return new HikariKitError(ErrorKind.PARSE, "読み取れません", null);
    }

    public static HikariKitError parse(String message) {
        return new HikariKitError(ErrorKind.PARSE, message, null);
    }

    public static HikariKitError parse(String message, String where) {
        return new HikariKitError(ErrorKind.PARSE, message, where);
    }

    /** 読み取れない（メッセージ・場所・エラー番号。場所が無ければ null）。 */
    public static HikariKitError parse(String message, String where, String errorCode) {
        return new HikariKitError(ErrorKind.PARSE, message, where, errorCode);
    }

    /** 表の列の数の誤り（!PROTOCOL）。 */
    public static HikariKitError shape(String message) {
        return new HikariKitError(ErrorKind.PROTOCOL, message, null);
    }
}
