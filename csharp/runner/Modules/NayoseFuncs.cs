#if HAS_NAYOSE
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Nayose;

namespace HikariKitRunner
{
    internal static class NayoseFuncs
    {
        private static object Parts(string s)
        {
            CompanyParts p = Nayose.CompanyParts(s);
            var r = new List<string[]>();
            r.Add(Values.Row(p.Type, p.Position, p.Body));
            return r;
        }

        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "nayose.nayose.normalize_text", "string int", "string", a => Nayose.NormalizeText((string)a[0], (int)a[1]));
            Program.Add(t, "nayose.nayose.normalize_company", "string int enum", "string",
                a => Nayose.NormalizeCompany((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "nayose.nayose.company_parts", "string", "table", a => Parts((string)a[0]));
            Program.Add(t, "nayose.nayose.normalize_person", "string int", "string", a => Nayose.NormalizePerson((string)a[0], (int)a[1]));
            Program.Add(t, "nayose.nayose.normalize_kana", "string int", "string", a => Nayose.NormalizeKana((string)a[0], (int)a[1]));
            Program.Add(t, "nayose.nayose.normalize_address", "string int", "string", a => Nayose.NormalizeAddress((string)a[0], (int)a[1]));
            Program.Add(t, "nayose.nayose.standard_kanji", "string", "string", a => Nayose.StandardKanji((string)a[0]));
        }
    }
}
#endif
