/*
 * JP Hikari Kit 公的なコードの検査（C 版）の実装
 *
 * 仕様は uf_public_codes.h。Java 版 PublicCodes と 1 対 1 で対応する。
 */
#include "uf_public_codes.h"

#include <string.h>
#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_number_errors.h"
#include "uf_look.h"
#include "uf_number_look.h"

static const char *const PREFECTURES[47] = {
    "北海道", "青森県", "岩手県", "宮城県", "秋田県", "山形県", "福島県", "茨城県", "栃木県", "群馬県",
    "埼玉県", "千葉県", "東京都", "神奈川県", "新潟県", "富山県", "石川県", "福井県", "山梨県", "長野県",
    "岐阜県", "静岡県", "愛知県", "三重県", "滋賀県", "京都府", "大阪府", "兵庫県", "奈良県", "和歌山県",
    "鳥取県", "島根県", "岡山県", "広島県", "山口県", "徳島県", "香川県", "愛媛県", "高知県", "福岡県",
    "佐賀県", "長崎県", "熊本県", "大分県", "宮崎県", "鹿児島県", "沖縄県"};

/* 学校種（第 1〜2 桁）。A1 A2 B1 C1 C2 D1 D2 E1 F1 F2 G1 H1 H2 の 13 通り */
static const char SCHOOL_KINDS[] = "A1A2B1C1C2D1D2E1F1F2G1H1H2";

/* s の先頭 len 桁がすべて半角数字なら 1（s は len 文字以上あること） */
static int digits_at(const char *s, size_t len)
{
    size_t i;
    for (i = 0; i < len; i++) {
        if (s[i] < '0' || s[i] > '9') return 0;
    }
    return 1;
}

/* s が ちょうど len 桁の半角数字なら 1 */
static int is_digits(const char *s, size_t len)
{
    return s && strlen(s) == len && digits_at(s, len);
}

/* ---- 都道府県コード --------------------------------------------------- */

const char *uf_prefecture_name(const char *code)
{
    int n;
    if (!is_digits(code, 2)) return NULL;
    n = (code[0] - '0') * 10 + (code[1] - '0');
    return (n >= 1 && n <= 47) ? PREFECTURES[n - 1] : NULL;
}

/* ---- 全国地方公共団体コード ------------------------------------------- */

static int uf_local_government_code_check_digit_body(const char *body)
{
    static const int w[5] = {6, 5, 4, 3, 2};
    int sum = 0, i;
    if (!body) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!is_digits(body, 5)) return uf_fail(UF_ERR_INVALID, UF_NUMBER_E_BAD_PUBLIC_CODE_BODY);
    for (i = 0; i < 5; i++) sum += (body[i] - '0') * w[i];
    return (11 - sum % 11) % 10;
}

int uf_local_government_code_check_digit(const char *body)
{
    int rc = uf_local_government_code_check_digit_body(body);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT, "s", body);
    return rc;
}

int uf_is_valid_local_government_code(const char *code)
{
    char pref[3], body[6];
    if (!is_digits(code, 6)) return 0;
    pref[0] = code[0];
    pref[1] = code[1];
    pref[2] = '\0';
    if (!uf_prefecture_name(pref)) return 0;
    memcpy(body, code, 5);
    body[5] = '\0';
    return uf_local_government_code_check_digit(body) == code[5] - '0' ? 1 : 0;
}

/* ---- 学校コード ------------------------------------------------------- */

/* 先頭 12 桁の形（先頭が A〜H・残り 11 桁が数字） */
static int school_shape_ok(const char *b)
{
    return b[0] >= 'A' && b[0] <= 'H' && digits_at(b + 1, 11);
}

/* 先頭 12 桁から検査数字。split が 0 以外なら積の桁を足す（資料どおり）、0 なら足さない */
static int school_cd(const char *b, int split)
{
    char digits[13];
    int sum = 0, i;
    int letter = b[0] - 'A' + 1;
    digits[0] = (char)('0' + letter / 10);
    digits[1] = (char)('0' + letter % 10);
    memcpy(digits + 2, b + 1, 11);
    for (i = 0; i < 13; i++) {
        int p = (digits[i] - '0') * (i % 2 == 0 ? 1 : 2);
        sum += split ? p / 10 + p % 10 : p;
    }
    return (10 - sum % 10) % 10;
}

static int uf_school_code_check_digit_body(const char *body)
{
    if (!body) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (strlen(body) != 12 || !school_shape_ok(body)) return uf_fail(UF_ERR_INVALID, UF_NUMBER_E_BAD_PUBLIC_CODE_BODY);
    return school_cd(body, 1);
}

int uf_school_code_check_digit(const char *body)
{
    int rc = uf_school_code_check_digit_body(body);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT, "s", body);
    return rc;
}

/* 学校種（A1〜H2 の組）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁） */
static int school_body_ok(const char *b)
{
    char pref[3];
    size_t k;
    int found = 0;
    for (k = 0; k + 1 < sizeof SCHOOL_KINDS - 1; k += 2) {
        if (b[0] == SCHOOL_KINDS[k] && b[1] == SCHOOL_KINDS[k + 1]) {
            found = 1;
            break;
        }
    }
    if (!found) return 0;
    pref[0] = b[2];
    pref[1] = b[3];
    pref[2] = '\0';
    if (!uf_prefecture_name(pref)) return 0;
    if (b[4] < '1' || b[4] > '3') return 0;
    return digits_at(b + 5, 7) && b[5] != '0';
}

int uf_is_valid_school_code(const char *code, int lenient)
{
    int cd;
    if (!code || strlen(code) != 13) return 0;
    if (!school_shape_ok(code) || !school_body_ok(code)) return 0;
    if (code[12] < '0' || code[12] > '9') return 0;
    cd = code[12] - '0';
    return (cd == school_cd(code, 1) || (lenient && cd == school_cd(code, 0))) ? 1 : 0;
}

/* ---- 保険者番号 ------------------------------------------------------- */

static int uf_insurer_number_check_digit_body(const char *body)
{
    size_t len, n;
    int sum = 0;
    if (!body) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!is_digits(body, 7) && !is_digits(body, 5)) return uf_fail(UF_ERR_INVALID, UF_NUMBER_E_BAD_PUBLIC_CODE_BODY);
    len = strlen(body);
    for (n = 1; n <= len; n++) {
        int p = (body[len - n] - '0') * (n % 2 == 1 ? 2 : 1);
        sum += p / 10 + p % 10;
    }
    return (10 - sum % 10) % 10;
}

int uf_insurer_number_check_digit(const char *body)
{
    int rc = uf_insurer_number_check_digit_body(body);
    if (rc < 0) UF_LOOK(UF_NUMBER_LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT, "s", body);
    return rc;
}

int uf_is_valid_insurer_number(const char *code)
{
    char body[8];
    size_t len;
    if (!is_digits(code, 8) && !is_digits(code, 6)) return 0;
    len = strlen(code);
    memcpy(body, code, len - 1);
    body[len - 1] = '\0';
    return uf_insurer_number_check_digit(body) == code[len - 1] - '0' ? 1 : 0;
}
