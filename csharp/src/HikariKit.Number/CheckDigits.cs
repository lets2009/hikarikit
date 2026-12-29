using System;
using System.Text;

namespace MileageTechno.HikariKit.Number
{
    /// <summary>
    /// 番号の検査用数字（チェックデジット）。
    /// <para><c>IsValid*</c> は形式の検査だけを行う（実在する番号かどうかは分からない）。
    /// 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
    /// 必要なら先に <see cref="Normalize"/> を通す。</para>
    /// <para><c>*CheckDigit</c> は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
    /// 不正な入力は <see cref="HikariKitNumberException"/>。</para>
    /// </summary>
    public static class CheckDigits
    {
        // ---- 個人番号（マイナンバー） ------------------------------------------

        /// <summary>個人番号の検査用数字（番号法施行令 第 8 条）</summary>
        /// <param name="body">先頭 11 桁</param>
        public static int MyNumberCheckDigit(string body)
        {
            try
            {
                RequireDigits(body, 11, "個人番号の先頭 11 桁");
                int sum = 0;
                for (int n = 1; n <= 11; n++)
                {
                    int p = body[11 - n] - '0';
                    int q = n <= 6 ? n + 1 : n - 5;
                    sum += p * q;
                }
                int r = sum % 11;
                return r <= 1 ? 0 : 11 - r;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookCheckDigitsMyNumberCheckDigit, new object[] { body }))
            {
                throw;
            }
        }

        /// <summary>個人番号（12 桁）として正しいか</summary>
        public static bool IsValidMyNumber(string s)
        {
            return IsDigits(s, 12) && MyNumberCheckDigit(s.Substring(0, 11)) == s[11] - '0';
        }

        // ---- 法人番号 -----------------------------------------------------------

        /// <summary>法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる</summary>
        /// <param name="body">基礎番号 12 桁</param>
        public static int CorporateNumberCheckDigit(string body)
        {
            try
            {
                RequireDigits(body, 12, "法人番号の基礎番号 12 桁");
                int sum = 0;
                for (int n = 1; n <= 12; n++)
                {
                    int p = body[12 - n] - '0';
                    sum += p * (n % 2 == 1 ? 1 : 2);
                }
                return 9 - sum % 9;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookCheckDigitsCorporateNumberCheckDigit, new object[] { body }))
            {
                throw;
            }
        }

        /// <summary>法人番号（13 桁）として正しいか</summary>
        public static bool IsValidCorporateNumber(string s)
        {
            return IsDigits(s, 13) && CorporateNumberCheckDigit(s.Substring(1)) == s[0] - '0';
        }

        /// <summary>適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ</summary>
        public static bool IsValidInvoiceNumber(string s)
        {
            return s != null && s.Length == 14 && s[0] == 'T' && IsValidCorporateNumber(s.Substring(1));
        }

        // ---- GTIN（JAN など） ----------------------------------------------------

        /// <summary>GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字</summary>
        /// <param name="body">検査用数字を除いた 7・11・12・13 桁</param>
        public static int GtinCheckDigit(string body)
        {
            try
            {
                RequireDigits(body, -1, "GTIN");
                int len = body.Length;
                if (len != 7 && len != 11 && len != 12 && len != 13)
                {
                    throw new HikariKitNumberException("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）", NumberErrorCodes.BadGtinLength);
                }
                int sum = 0;
                for (int n = 1; n <= len; n++)
                {
                    int p = body[len - n] - '0';
                    sum += p * (n % 2 == 1 ? 3 : 1);
                }
                return (10 - sum % 10) % 10;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookCheckDigitsGtinCheckDigit, new object[] { body }))
            {
                throw;
            }
        }

        /// <summary>GTIN（8・12・13・14 桁）として正しいか</summary>
        public static bool IsValidGtin(string s)
        {
            if (!IsDigits(s, -1))
            {
                return false;
            }
            int len = s.Length;
            if (len != 8 && len != 12 && len != 13 && len != 14)
            {
                return false;
            }
            return GtinCheckDigit(s.Substring(0, len - 1)) == s[len - 1] - '0';
        }

        // ---- Luhn ---------------------------------------------------------------

        /// <summary>Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上</summary>
        public static int LuhnCheckDigit(string body)
        {
            try
            {
                RequireDigits(body, -1, "Luhn");
                int len = body.Length;
                int sum = 0;
                for (int n = 1; n <= len; n++)
                {
                    int x = body[len - n] - '0';
                    if (n % 2 == 1)
                    {
                        x *= 2;
                        if (x > 9)
                        {
                            x -= 9;
                        }
                    }
                    sum += x;
                }
                return (10 - sum % 10) % 10;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumberErrorCodes.LookCheckDigitsLuhnCheckDigit, new object[] { body }))
            {
                throw;
            }
        }

        /// <summary>Luhn で正しいか（2 桁以上）</summary>
        public static bool IsValidLuhn(string s)
        {
            if (!IsDigits(s, -1) || s.Length < 2)
            {
                return false;
            }
            return LuhnCheckDigit(s.Substring(0, s.Length - 1)) == s[s.Length - 1] - '0';
        }

        // ---- 正規化 ---------------------------------------------------------------

        /// <summary>全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。null は null</summary>
        public static string Normalize(string s)
        {
            if (s == null)
            {
                return null;
            }
            var sb = new StringBuilder(s.Length);
            foreach (char ch in s)
            {
                char c = ch;
                switch (c)
                {
                    case ' ':
                    case '　':
                    case '-':
                    case '‐':
                    case '−':
                    case 'ー':
                    case '－':
                    case '―':
                        continue;
                    default:
                        break;
                }
                if ((c >= '０' && c <= '９') || (c >= 'Ａ' && c <= 'Ｚ') || (c >= 'ａ' && c <= 'ｚ'))
                {
                    c = (char)(c - 0xFEE0);
                }
                sb.Append(c);
            }
            return sb.ToString();
        }

        // ---- 内部 -----------------------------------------------------------------

        /// <summary>半角数字だけで、len 桁（len&lt;0 なら 1 桁以上）</summary>
        private static bool IsDigits(string s, int len)
        {
            if (string.IsNullOrEmpty(s) || (len >= 0 && s.Length != len))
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

        private static void RequireDigits(string s, int len, string what)
        {
            if (!IsDigits(s, len))
            {
                throw new HikariKitNumberException(what + "は半角数字" + (len >= 0 ? len + " 桁" : "") + "で指定してください", NumberErrorCodes.BadDigits);
            }
        }
    }
}
