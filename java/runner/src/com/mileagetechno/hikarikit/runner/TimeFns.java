package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.l;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.time.Clock;
import com.mileagetechno.hikarikit.time.DateTime;
import com.mileagetechno.hikarikit.time.Duration;

/** time モジュール（hikarikit.time）の関数。 */
public final class TimeFns {
    private TimeFns() {
    }

    public static void register(Reg r) {
        r.add("time.clock.parse", "string", "string", a -> Clock.parse(s(a, 0)));
        r.add("time.clock.format", "string enum", "string", a -> Clock.format(s(a, 0), i(a, 1)));
        r.add("time.clock.to_minutes", "string", "int", a -> Clock.toMinutes(s(a, 0)));
        r.add("time.clock.from_minutes", "long", "string", a -> Clock.fromMinutes(l(a, 0)));
        r.add("time.clock.diff_minutes", "string string bool", "int", a -> Clock.diffMinutes(s(a, 0), s(a, 1), b(a, 2)));
        r.add("time.clock.add_minutes", "string long", "string", a -> Clock.addMinutes(s(a, 0), l(a, 1)));
        r.add("time.clock.overlap_minutes", "string string string string", "int",
                a -> Clock.overlapMinutes(s(a, 0), s(a, 1), s(a, 2), s(a, 3)));
        r.add("time.duration.parse", "string", "int", a -> Duration.parse(s(a, 0)));
        r.add("time.duration.format", "long enum", "string", a -> Duration.format(l(a, 0), i(a, 1)));
        r.add("time.duration.to_decimal", "long int enum", "string", a -> Duration.toDecimal(l(a, 0), i(a, 1), i(a, 2)));
        r.add("time.duration.from_decimal", "string enum", "int", a -> Duration.fromDecimal(s(a, 0), i(a, 1)));
        r.add("time.duration.hms_to_seconds", "string", "int", a -> Duration.hmsToSeconds(s(a, 0)));
        r.add("time.duration.seconds_to_hms", "long", "string", a -> Duration.secondsToHms(l(a, 0)));
        r.add("time.duration.round_minutes", "long int enum", "long", a -> Duration.roundMinutes(l(a, 0), i(a, 1), i(a, 2)));
        r.add("time.datetime.add_minutes", "string long", "string", a -> DateTime.addMinutes(s(a, 0), l(a, 1)));
        r.add("time.datetime.diff_minutes", "string string", "long", a -> DateTime.diffMinutes(s(a, 0), s(a, 1)));
    }
}
