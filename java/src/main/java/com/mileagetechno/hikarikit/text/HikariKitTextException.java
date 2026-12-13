package com.mileagetechno.hikarikit.text;

/**
 * JP Hikari Kit 文字モジュールの例外。
 * {@link #getIndex()} で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
 */
public class HikariKitTextException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    private final int index;

    public HikariKitTextException(int index, String message) {
        super(message);
        this.index = index;
    }

    /** 変換できなかった文字の位置（コードポイント単位・0 始まり） */
    public int getIndex() {
        return index;
    }
}
