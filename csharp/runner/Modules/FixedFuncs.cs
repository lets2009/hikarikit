#if HAS_FIXED
using System.Collections.Generic;
using MileageTechno.HikariKit.Fixed;

namespace HikariKitRunner
{
    internal static class FixedFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "fixed.width.byte_length", "string enum", "long", a => Width.ByteLength((string)a[0], (int)a[1]));
            Program.Add(t, "fixed.width.fits", "string long enum", "bool", a => Width.Fits((string)a[0], (long)a[1], (int)a[2]));
            Program.Add(t, "fixed.width.truncate", "string long enum", "string", a => Width.Truncate((string)a[0], (long)a[1], (int)a[2]));
            Program.Add(t, "fixed.pad.ljust", "string long string enum enum", "string", a => Pad.Ljust((string)a[0], (long)a[1], (string)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "fixed.pad.rjust", "string long string enum enum", "string", a => Pad.Rjust((string)a[0], (long)a[1], (string)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "fixed.pad.zero_pad", "long long enum", "string", a => Pad.ZeroPad((long)a[0], (long)a[1], (int)a[2]));
            Program.Add(t, "fixed.record.record_length", "string", "long", a => FixedRecord.RecordLength((string)a[0]));
            Program.Add(t, "fixed.record.split", "string string", "table", a => FixedRecord.Split((string)a[0], (string)a[1]));
            Program.Add(t, "fixed.record.split_hex", "bytes string", "table", a => FixedRecord.SplitHex((byte[])a[0], (string)a[1]));
            Program.Add(t, "fixed.record.join_hex", "string table", "bytes", a => FixedRecord.JoinHex((string)a[0], ListArgs.Table(a[1])));
            Program.Add(t, "fixed.record.join", "string table", "string", a => FixedRecord.Join((string)a[0], ListArgs.Table(a[1])));
        }
    }
}
#endif
