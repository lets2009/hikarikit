package com.mileagetechno.hikarikit.nayose;

/** {@link Nayose#companyParts(String)} の結果：法人格の種類（番号）・位置・本体。 */
public final class CompanyParts {
    /** 位置：法人格が無い */
    public static final int POSITION_NONE = 0;
    /** 位置：名前の前（株式会社サンプル） */
    public static final int POSITION_FRONT = 1;
    /** 位置：名前の後ろ（サンプル株式会社） */
    public static final int POSITION_BACK = 2;

    private final int type;
    private final int position;
    private final String body;

    CompanyParts(int type, int position, String body) {
        this.type = type;
        this.position = position;
        this.body = body;
    }

    /** 法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし */
    public int getType() {
        return type;
    }

    /** 0 なし、1 前、2 後 */
    public int getPosition() {
        return position;
    }

    /** 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形） */
    public String getBody() {
        return body;
    }
}
