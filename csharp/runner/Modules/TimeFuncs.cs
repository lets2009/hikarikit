#if HAS_TIME
using System.Collections.Generic;
using MileageTechno.HikariKit.Time;

namespace HikariKitRunner
{
    internal static class TimeFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "time.clock.parse", "string", "string", a => Clock.Parse((string)a[0]));
            Program.Add(t, "time.clock.format", "string enum", "string", a => Clock.Format((string)a[0], (int)a[1]));
            Program.Add(t, "time.clock.to_minutes", "string", "int", a => Clock.ToMinutes((string)a[0]));
            Program.Add(t, "time.clock.from_minutes", "long", "string", a => Clock.FromMinutes((long)a[0]));
            Program.Add(t, "time.clock.diff_minutes", "string string bool", "int", a => Clock.DiffMinutes((string)a[0], (string)a[1], (bool)a[2]));
            Program.Add(t, "time.clock.add_minutes", "string long", "string", a => Clock.AddMinutes((string)a[0], (long)a[1]));
            Program.Add(t, "time.clock.overlap_minutes", "string string string string", "int",
                a => Clock.OverlapMinutes((string)a[0], (string)a[1], (string)a[2], (string)a[3]));
            Program.Add(t, "time.duration.parse", "string", "int", a => Duration.Parse((string)a[0]));
            Program.Add(t, "time.duration.format", "long enum", "string", a => Duration.Format((long)a[0], (int)a[1]));
            Program.Add(t, "time.duration.to_decimal", "long int enum", "string", a => Duration.ToDecimal((long)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "time.duration.from_decimal", "string enum", "int", a => Duration.FromDecimal((string)a[0], (int)a[1]));
            Program.Add(t, "time.duration.hms_to_seconds", "string", "int", a => Duration.HmsToSeconds((string)a[0]));
            Program.Add(t, "time.duration.seconds_to_hms", "long", "string", a => Duration.SecondsToHms((long)a[0]));
            Program.Add(t, "time.duration.round_minutes", "long int enum", "long", a => Duration.RoundMinutes((long)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "time.datetime.add_minutes", "string long", "string", a => ClockDateTime.AddMinutes((string)a[0], (long)a[1]));
            Program.Add(t, "time.datetime.diff_minutes", "string string", "long", a => ClockDateTime.DiffMinutes((string)a[0], (string)a[1]));
        }
    }
}
#endif
