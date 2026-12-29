using System;

namespace MileageTechno.HikariKit.Dates
{
    /// <summary>年齢・学年。時刻は無視する。</summary>
    public static class Ages
    {
        /// <summary>
        /// 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
        /// 基準日が生年月日より前なら Invalid。
        /// </summary>
        public static int Age(DateTime birth, DateTime on)
        {
            var lookBirth = birth;
            var lookOn = on;
            try
            {
                birth = birth.Date;
                on = on.Date;
                if (on < birth)
                {
                    throw new HikariKitDateException(HikariKitDateErrorKind.Invalid, "基準日が生年月日より前です", DatesErrorCodes.BaseBeforeBirth);
                }
                int age = on.Year - birth.Year;
                if (on.Month * 100 + on.Day < birth.Month * 100 + birth.Day)
                {
                    age--;
                }
                return age;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookAgesAge, new object[] { lookBirth, lookOn }))
            {
                throw;
            }
        }

        /// <summary>小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる</summary>
        public static int SchoolEntryYear(DateTime birth)
        {
            try
            {
                int md = birth.Month * 100 + birth.Day;
                return md <= 401 ? birth.Year + 6 : birth.Year + 7;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookAgesSchoolEntryYear, new object[] { birth }))
            {
                throw;
            }
        }
    }
}
