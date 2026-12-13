#if HAS_NUMTEXT
using System.Collections.Generic;
using MileageTechno.HikariKit.Numtext;

namespace HikariKitRunner
{
    internal static class NumtextFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "numtext.parse.amount", "string enum", "long", a => Parse.Amount((string)a[0], (int)a[1]));
            Program.Add(t, "numtext.parse.fixed", "string int enum", "long", a => Parse.Fixed((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "numtext.kanji.parse", "string", "long", a => Kanji.Parse((string)a[0]));
            Program.Add(t, "numtext.kanji.to_positional", "long", "string", a => Kanji.ToPositional((long)a[0]));
            Program.Add(t, "numtext.format.fixed", "long int bool", "string", a => Format.Fixed((long)a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "numtext.format.negative", "long enum", "string", a => Format.Negative((long)a[0], (int)a[1]));
            Program.Add(t, "numtext.format.man_oku", "long enum", "string", a => Format.ManOku((long)a[0], (int)a[1]));
            Program.Add(t, "numtext.format.to_unit", "long enum int enum", "long", a => Format.ToUnit((long)a[0], (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "numtext.format.from_unit", "long int enum enum", "long", a => Format.FromUnit((long)a[0], (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "numtext.fixed.rescale", "long int int enum", "long", a => Fixed.Rescale((long)a[0], (int)a[1], (int)a[2], (int)a[3]));
        }
    }
}
#endif
