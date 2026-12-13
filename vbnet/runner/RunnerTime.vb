Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.Time

Namespace HikariKitRunner

    Friend Module RunnerTime

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "time.clock.parse", "string", "string", Function(a) Clock.Parse(CStr(a(0))))
            Add(t, "time.clock.format", "string enum", "string", Function(a) Clock.Format(CStr(a(0)), CInt(a(1))))
            Add(t, "time.clock.to_minutes", "string", "int", Function(a) Clock.ToMinutes(CStr(a(0))))
            Add(t, "time.clock.from_minutes", "long", "string", Function(a) Clock.FromMinutes(CLng(a(0))))
            Add(t, "time.clock.diff_minutes", "string string bool", "int", Function(a) Clock.DiffMinutes(CStr(a(0)), CStr(a(1)), CBool(a(2))))
            Add(t, "time.clock.add_minutes", "string long", "string", Function(a) Clock.AddMinutes(CStr(a(0)), CLng(a(1))))
            Add(t, "time.clock.overlap_minutes", "string string string string", "int",
                Function(a) Clock.OverlapMinutes(CStr(a(0)), CStr(a(1)), CStr(a(2)), CStr(a(3))))
            Add(t, "time.duration.parse", "string", "int", Function(a) Duration.Parse(CStr(a(0))))
            Add(t, "time.duration.format", "long enum", "string", Function(a) Duration.Format(CLng(a(0)), CInt(a(1))))
            Add(t, "time.duration.to_decimal", "long int enum", "string", Function(a) Duration.ToDecimal(CLng(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "time.duration.from_decimal", "string enum", "int", Function(a) Duration.FromDecimal(CStr(a(0)), CInt(a(1))))
            Add(t, "time.duration.hms_to_seconds", "string", "int", Function(a) Duration.HmsToSeconds(CStr(a(0))))
            Add(t, "time.duration.seconds_to_hms", "long", "string", Function(a) Duration.SecondsToHms(CLng(a(0))))
            Add(t, "time.duration.round_minutes", "long int enum", "long", Function(a) Duration.RoundMinutes(CLng(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "time.datetime.add_minutes", "string long", "string", Function(a) ClockDateTime.AddMinutes(CStr(a(0)), CLng(a(1))))
            Add(t, "time.datetime.diff_minutes", "string string", "long", Function(a) ClockDateTime.DiffMinutes(CStr(a(0)), CStr(a(1))))
        End Sub
    End Module

End Namespace
