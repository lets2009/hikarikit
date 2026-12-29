using System;
using System.Globalization;

namespace MileageTechno.HikariKit.Number
{
    /// <summary>
    /// 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
    /// <para><c>IsValid*</c> は形式の検査だけ（実在するかは分からない）。不正な入力は false。
    /// <c>*CheckDigit</c> は不正な入力に <see cref="HikariKitNumberException"/>。</para>
    /// </summary>
    public static class PublicCodes
    {
        private static readonly string[] Prefectures =
        {
            "北海道", "青森県", "岩手県", "宮城県", "秋田県", "山形県", "福島県", "茨城県", "栃木県", "群馬県",
            "埼玉県", "千葉県", "東京都", "神奈川県", "新潟県", "富山県", "石川県", "福井県", "山梨県", "長野県",
            "岐阜県", "静岡県", "愛知県", "三重県", "滋賀県", "京都府", "大阪府", "兵庫県", "奈良県", "和歌山県",
            "鳥取県", "島根県", "岡山県", "広島県", "山口県", "徳島県", "香川県", "愛媛県", "高知県", "福岡県",
            "佐賀県", "長崎県", "熊本県", "大分県", "宮崎県", "鹿児島県", "沖縄県"
        };

        private const string SchoolKinds = "A1A2B1C1C2D1D2E1F1F2G1H1H2";

        // ---- 都道府県コード ---------------------------------------------------

        /// <summary>都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら null</summary>
        public static string PrefectureName(string code)
        {
            if (!IsDigits(code, 2))
            {
                return null;
            }
            int n = int.Parse(code, CultureInfo.InvariantCulture);
            return n >= 1 && n <= 47 ? Prefectures[n - 1] : null;
        }

        // ---- 全国地方公共団体コード -------------------------------------------

        /// <summary>全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）</summary>
        /// <param name="body">第 1〜5 桁</param>
        public static int LocalGovernmentCodeCheckDigit(string body)
        {
            try
            {
                if (!IsDigits(body, 5))
                {
                    throw new HikariKitNumberException("地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください", NumberErrorCodes.BadPublicCodeBody);
                }
                int[] w = { 6, 5, 4, 3, 2 };
                int sum = 0;
                for (int i = 0; i < 5; i++)
                {
                    sum += (body[i] - '0') * w[i];
                }
                return (11 - sum % 11) % 10;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookPublicCodesLocalGovernmentCodeCheckDigit, new object[] { body }))
            {
                throw;
            }
        }

        /// <summary>全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか</summary>
        public static bool IsValidLocalGovernmentCode(string code)
        {
            if (!IsDigits(code, 6) || PrefectureName(code.Substring(0, 2)) == null)
            {
                return false;
            }
            return LocalGovernmentCodeCheckDigit(code.Substring(0, 5)) == code[5] - '0';
        }

        // ---- 学校コード -------------------------------------------------------

        /// <summary>
        /// 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
        /// 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
        /// </summary>
        /// <param name="body">先頭 12 桁（例 "B14821234567"）</param>
        public static int SchoolCodeCheckDigit(string body)
        {
            try
            {
                if (body == null || body.Length != 12 || body[0] < 'A' || body[0] > 'H'
                    || !IsDigits(body.Substring(1), 11))
                {
                    throw new HikariKitNumberException("学校コードの先頭 12 桁が不正です", NumberErrorCodes.BadPublicCodeBody);
                }
                return SchoolCd(body, true);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookPublicCodesSchoolCodeCheckDigit, new object[] { body }))
            {
                throw;
            }
        }

        /// <summary>学校コード（13 桁）として正しいか（文部科学省の資料どおりの計算だけを正しいとする）</summary>
        public static bool IsValidSchoolCode(string code)
        {
            return IsValidSchoolCode(code, false);
        }

        /// <summary>
        /// 学校コード（13 桁）として正しいか。
        /// </summary>
        /// <param name="code">学校コード</param>
        /// <param name="lenient">true なら「積の桁を足さない計算」の検査数字も正しいとする。
        /// 文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある（2023〜2026 年設定）</param>
        public static bool IsValidSchoolCode(string code, bool lenient)
        {
            if (code == null || code.Length != 13 || !SchoolBodyOk(code.Substring(0, 12)))
            {
                return false;
            }
            char c = code[12];
            if (c < '0' || c > '9')
            {
                return false;
            }
            int cd = c - '0';
            return cd == SchoolCd(code, true) || (lenient && cd == SchoolCd(code, false));
        }

        /// <summary>学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）</summary>
        private static bool SchoolBodyOk(string b)
        {
            int k = SchoolKinds.IndexOf(b.Substring(0, 2), System.StringComparison.Ordinal);
            if (k < 0 || k % 2 != 0)
            {
                return false;
            }
            if (PrefectureName(b.Substring(2, 2)) == null)
            {
                return false;
            }
            char div = b[4];
            if (div < '1' || div > '3')
            {
                return false;
            }
            return IsDigits(b.Substring(5, 7), 7) && b[5] != '0';
        }

        private static int SchoolCd(string code, bool split)
        {
            string digits = (code[0] - 'A' + 1).ToString("00", CultureInfo.InvariantCulture) + code.Substring(1, 11);
            int sum = 0;
            for (int i = 0; i < digits.Length; i++)
            {
                int p = (digits[i] - '0') * (i % 2 == 0 ? 1 : 2);
                sum += split ? p / 10 + p % 10 : p;
            }
            return (10 - sum % 10) % 10;
        }

        // ---- 保険者番号 -------------------------------------------------------

        /// <summary>保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）</summary>
        /// <param name="body">検証番号を除いた 7 桁（国民健康保険は 5 桁）</param>
        public static int InsurerNumberCheckDigit(string body)
        {
            try
            {
                if (!IsDigits(body, 7) && !IsDigits(body, 5))
                {
                    throw new HikariKitNumberException("保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください", NumberErrorCodes.BadPublicCodeBody);
                }
                int sum = 0;
                for (int n = 1; n <= body.Length; n++)
                {
                    int p = (body[body.Length - n] - '0') * (n % 2 == 1 ? 2 : 1);
                    sum += p / 10 + p % 10;
                }
                return (10 - sum % 10) % 10;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookPublicCodesInsurerNumberCheckDigit, new object[] { body }))
            {
                throw;
            }
        }

        /// <summary>保険者番号（8 桁。国民健康保険は 6 桁）として正しいか</summary>
        public static bool IsValidInsurerNumber(string code)
        {
            if (!IsDigits(code, 8) && !IsDigits(code, 6))
            {
                return false;
            }
            return InsurerNumberCheckDigit(code.Substring(0, code.Length - 1)) == code[code.Length - 1] - '0';
        }

        private static bool IsDigits(string s, int len)
        {
            if (s == null || s.Length != len)
            {
                return false;
            }
            foreach (char c in s)
            {
                if (c < '0' || c > '9')
                {
                    return false;
                }
            }
            return true;
        }
    }
}
