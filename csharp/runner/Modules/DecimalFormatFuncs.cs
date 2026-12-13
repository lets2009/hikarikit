#if HAS_DECIMALFORMAT
using System.Collections.Generic;
using MileageTechno.HikariKit.DecimalFormat;

namespace HikariKitRunner
{
    internal static class DecimalFormatFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "decimal_format.packed.encode", "long int bool enum enum", "bytes",
                a => Packed.Encode((long)a[0], (int)a[1], (bool)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "decimal_format.packed.decode", "bytes enum bool", "long", a => Packed.Decode((byte[])a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "decimal_format.packed.is_valid", "bytes enum bool", "bool", a => Packed.IsValid((byte[])a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "decimal_format.zoned.encode", "long int bool enum enum enum", "bytes",
                a => Zoned.Encode((long)a[0], (int)a[1], (bool)a[2], (int)a[3], (int)a[4], (int)a[5]));
            Program.Add(t, "decimal_format.zoned.decode", "bytes enum bool", "long", a => Zoned.Decode((byte[])a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "decimal_format.zoned.is_valid", "bytes enum bool", "bool", a => Zoned.IsValid((byte[])a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "decimal_format.binary.size", "int enum", "int", a => Binary.Size((int)a[0], (int)a[1]));
            Program.Add(t, "decimal_format.binary.encode", "long int bool enum enum enum", "bytes",
                a => Binary.Encode((long)a[0], (int)a[1], (bool)a[2], (int)a[3], (int)a[4], (int)a[5]));
            Program.Add(t, "decimal_format.binary.decode", "bytes int bool enum enum bool", "long",
                a => Binary.Decode((byte[])a[0], (int)a[1], (bool)a[2], (int)a[3], (int)a[4], (bool)a[5]));
        }
    }
}
#endif
