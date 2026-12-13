package com.mileagetechno.hikarikit.bizcore;

/**
 * 拡充の新しいモジュールの例外。{@link #getKind()} が種類、{@link #getWhere()} が場所（無ければ null）。
 * 実行役の取り決めでは {@code !INVALID@場所} と書く（場所が空文字でも {@code @} は付ける。null と空を区別する）。
 * 場所を付けるのは INVALID だけ（RANGE には付けない。docs/boundary-rules.md §1.2）。
 */
public class HikariKitError extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    private final ErrorKind kind;
    private final String where;

    public HikariKitError(ErrorKind kind, String message, String where) {
        super(message == null || message.isEmpty() ? kind.name() : message);
        this.kind = kind;
        this.where = where;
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

    /** 不正な値（場所なし）。 */
    public static HikariKitError invalid() {
        return new HikariKitError(ErrorKind.INVALID, "不正な値です", null);
    }

    /** 不正な値（メッセージだけ。場所なし）。 */
    public static HikariKitError invalidMsg(String message) {
        return new HikariKitError(ErrorKind.INVALID, message, null);
    }

    /** 不正な値（場所つき。where が null なら場所なし）。 */
    public static HikariKitError invalid(String where) {
        return new HikariKitError(ErrorKind.INVALID, "不正な値です" + (where != null && !where.isEmpty() ? "（" + where + "）" : ""), where);
    }

    public static HikariKitError invalid(String where, String message) {
        return new HikariKitError(ErrorKind.INVALID, message + (where != null && !where.isEmpty() ? "（" + where + "）" : ""), where);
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

    /** 表の列の数の誤り（!PROTOCOL）。 */
    public static HikariKitError shape(String message) {
        return new HikariKitError(ErrorKind.PROTOCOL, message, null);
    }
}
