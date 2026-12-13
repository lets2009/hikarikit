/*
 * JP Hikari Kit 日付モジュール（C 版）
 *
 *   和暦 / 祝日 / 営業日 / 締め日・支払日 / 年齢
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（内部に状態を持たない）。
 * - 文字列はすべて UTF-8。
 * - 戻り値が int の関数は、成功で UF_OK(0) か真偽(1/0)、失敗で負のエラー番号を返す。
 * - 年月日は (年, 月, 日) の 3 つの int で受け渡す。
 *
 * 対応範囲
 *   日付全般 : 1873-01-01 〜 9999-12-31（明治6年＝グレゴリオ暦の採用から）
 *   祝日     : 1955-01-01 〜 2099-12-31
 *              （1955〜内閣府の公表済みの年までは内閣府の表と全日照合済み。
 *                それより先は現行法と春分・秋分の近似式による予測）
 */
#ifndef UF_DATE_H
#define UF_DATE_H

#include <stddef.h>

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* エラー番号（UF_OK, UF_ERR_RANGE, UF_ERR_INVALID, UF_ERR_BUFFER, UF_ERR_PARSE）は uf_common.h */

/* ---- 基本 ---------------------------------------------------------- */

/* 存在する日付なら 1、しなければ 0（範囲 1〜9999 年） */
int  uf_date_valid(int y, int m, int d);

/* うるう年なら 1 */
int  uf_is_leap_year(int y);

/* その月の日数（28〜31）。月が不正なら UF_ERR_INVALID */
int  uf_days_in_month(int y, int m);

/* 曜日。0=日 1=月 … 6=土。日付が不正なら UF_ERR_INVALID */
int  uf_weekday(int y, int m, int d);

/* 1970-01-01 を 0 とする通算日 ⇔ 年月日。正しい日付を渡すこと（正しくない日付の答えは決めていない。ただし表の外は読まず、落ちない） */
long uf_to_serial(int y, int m, int d);
void uf_from_serial(long serial, int *y, int *m, int *d);

/* n 日後（負なら前）。結果が 1〜9999 年を外れると UF_ERR_RANGE */
int  uf_add_days(int y, int m, int d, long n, int *oy, int *om, int *od);

/* ---- 和暦 ---------------------------------------------------------- */

enum uf_era {
    UF_ERA_MEIJI  = 1, /* 明治 M 1868-01-25〜（本ライブラリは 1873-01-01 から） */
    UF_ERA_TAISHO = 2, /* 大正 T 1912-07-30〜 */
    UF_ERA_SHOWA  = 3, /* 昭和 S 1926-12-25〜 */
    UF_ERA_HEISEI = 4, /* 平成 H 1989-01-08〜 */
    UF_ERA_REIWA  = 5  /* 令和 R 2019-05-01〜 */
};

/* 書式 */
enum uf_wareki_style {
    UF_WAREKI_KANJI     = 0, /* 令和元年5月1日 */
    UF_WAREKI_KANJI_NUM = 1, /* 令和1年5月1日  */
    UF_WAREKI_ALPHA     = 2, /* R1.5.1         */
    UF_WAREKI_ALPHA_PAD = 3  /* R01.05.01      */
};

/* 西暦 → 元号と和暦年。範囲外は UF_ERR_RANGE */
int uf_wareki_from_date(int y, int m, int d, int *era, int *era_year);

/* 元号・和暦年・月・日 → 西暦。
 * その元号の期間に無い日付（平成31年5月1日、昭和64年1月8日 など）は UF_ERR_INVALID */
int uf_date_from_wareki(int era, int era_year, int m, int d, int *oy, int *om, int *od);

/* 元号名（"令和"）と英字 1 文字（'R'）。不正な元号なら NULL / 0 */
const char *uf_era_name(int era);
char        uf_era_letter(int era);

/* 和暦の文字列にする。buf には終端の '\0' を含めて書く。
 * 32 バイトあれば必ず足りる。 */
int uf_wareki_format(int y, int m, int d, int style, char *buf, size_t bufsize);

/* 和暦の文字列を読む。受け付ける形の例:
 *   令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
 *   R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1
 *   全角の数字・英字・記号（Ｒ１．５．１）も可。空白は無視。
 * 元号の期間外の日付は UF_ERR_INVALID、読めない形は UF_ERR_PARSE */
int uf_wareki_parse(const char *s, int *oy, int *om, int *od);

/* ---- 祝日 ---------------------------------------------------------- */

#define UF_HOLIDAY_MIN_YEAR 1955
#define UF_HOLIDAY_MAX_YEAR 2099

/* 祝日・休日の名称（内閣府の表と同じ表記。振替休日・国民の休日は "休日"）。
 * 祝日でなければ NULL。範囲外・不正な日付でも NULL（区別したいときは uf_is_holiday） */
const char *uf_holiday_name(int y, int m, int d);

/* 祝日・休日なら 1、そうでなければ 0。範囲外は UF_ERR_RANGE、不正な日付は UF_ERR_INVALID */
int uf_is_holiday(int y, int m, int d);

/* ---- 営業日 -------------------------------------------------------- */

/* 休みにする日の組み合わせ（ビットの OR） */
#define UF_OFF_SAT       0x01 /* 土曜 */
#define UF_OFF_SUN       0x02 /* 日曜 */
#define UF_OFF_HOLIDAY   0x04 /* 祝日・休日 */
#define UF_OFF_YEAREND   0x08 /* 12/29〜1/3（官公庁・多くの会社） */
#define UF_OFF_BANK      0x10 /* 12/31〜1/3（銀行） */

#define UF_CAL_STANDARD   (UF_OFF_SAT | UF_OFF_SUN | UF_OFF_HOLIDAY)
#define UF_CAL_GOVERNMENT (UF_CAL_STANDARD | UF_OFF_YEAREND)
#define UF_CAL_BANK       (UF_CAL_STANDARD | UF_OFF_BANK)

/* 営業日の決め方。
 *   flags    : 上の UF_OFF_* の組み合わせ
 *   is_closed: 会社独自の休み（創立記念日・夏季休業など）を判定する関数。不要なら NULL。
 *              休みなら 1 を返す。ctx はそのまま渡される。 */
typedef struct uf_calendar {
    unsigned flags;
    int (*is_closed)(int y, int m, int d, void *ctx);
    void *ctx;
} uf_calendar;

#define UF_CALENDAR_INIT(f) { (f), NULL, NULL }

/* 日付の寄せ方 */
enum uf_adjust {
    UF_ADJ_NONE               = 0, /* 寄せない */
    UF_ADJ_FOLLOWING          = 1, /* 翌営業日 */
    UF_ADJ_PRECEDING          = 2, /* 前営業日 */
    UF_ADJ_MODIFIED_FOLLOWING = 3, /* 翌営業日。ただし月をまたぐなら前営業日 */
    UF_ADJ_MODIFIED_PRECEDING = 4  /* 前営業日。ただし月をまたぐなら翌営業日 */
};

/* 営業日なら 1、休みなら 0 */
int uf_is_business_day(const uf_calendar *cal, int y, int m, int d);

/* n 営業日後（負なら前）。起点の日は数えない。n=0 なら起点をそのまま返す。
 * Excel の WORKDAY 関数と同じ考え方。 */
int uf_add_business_days(const uf_calendar *cal, int y, int m, int d, int n,
                         int *oy, int *om, int *od);

/* 休みの日を営業日に寄せる。営業日ならそのまま。 */
int uf_adjust_business_day(const uf_calendar *cal, int y, int m, int d, int mode,
                           int *oy, int *om, int *od);

/* from〜to（両端を含む）の営業日数を *count に入れる。
 * from が to より後なら負の数（Excel の NETWORKDAYS と同じ）。 */
int uf_count_business_days(const uf_calendar *cal,
                           int fy, int fm, int fd, int ty, int tm, int td, long *count);

/* 締め日・支払日の計算（例: 20日締め翌月10日払い、月末締め翌々月末払い）。
 *   (y,m,d)     : 取引日（納品日・請求日など）
 *   closing_day : 締め日。0 なら月末。月の日数より大きければ月末とみなす
 *   months_after: 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
 *   pay_day     : 支払日。0 なら月末。月の日数より大きければ月末
 *   adjust      : 支払日が休みのときの寄せ方（uf_adjust）
 */
int uf_payment_date(const uf_calendar *cal, int y, int m, int d,
                    int closing_day, int months_after, int pay_day, int adjust,
                    int *oy, int *om, int *od);

/* その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
 * n=0 や、その月の営業日の数を超える n は UF_ERR_INVALID。
 * 例: 第 5 営業日払い → n=5、月末の営業日 → n=-1 */
int uf_nth_business_day(const uf_calendar *cal, int y, int m, int n,
                        int *oy, int *om, int *od);

/* ---- 年齢 ---------------------------------------------------------- */

/* 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
 * 基準日が生年月日より前なら UF_ERR_INVALID */
int uf_age(int by, int bm, int bd, int y, int m, int d);

/* 小学校に入学する年（その年の 4 月に入学）。
 * 4/1 生まれは「早生まれ」側（前の学年）になる点に注意。 */
int uf_school_entry_year(int by, int bm, int bd);

#ifdef __cplusplus
}
#endif

#endif /* UF_DATE_H */
