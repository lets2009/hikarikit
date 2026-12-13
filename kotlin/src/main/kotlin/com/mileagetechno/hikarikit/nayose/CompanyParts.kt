package com.mileagetechno.hikarikit.nayose

/**
 * [Nayose.companyParts] の結果：法人格の種類（番号）・位置・本体。
 *
 * @property type 法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし
 * @property position 0 なし、1 前、2 後（[POSITION_NONE]・[POSITION_FRONT]・[POSITION_BACK]）
 * @property body 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形）
 */
class CompanyParts internal constructor(val type: Int, val position: Int, val body: String) {
    companion object {
        /** 位置：法人格が無い */
        const val POSITION_NONE = 0

        /** 位置：名前の前（株式会社サンプル） */
        const val POSITION_FRONT = 1

        /** 位置：名前の後ろ（サンプル株式会社） */
        const val POSITION_BACK = 2
    }
}
