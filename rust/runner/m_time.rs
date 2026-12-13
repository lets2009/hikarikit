//! 時刻モジュール（hikarikit::time）の関数の表。

use crate::proto::{escape, Entry};
use hikarikit::time::{clock, datetime, duration};

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("time.clock.parse", "string", |a| Ok(escape(&clock::parse(a[0].str())?))),
        e("time.clock.format", "string enum", |a| Ok(escape(&clock::format(a[0].str(), a[1].int())?))),
        e("time.clock.to_minutes", "string", |a| Ok(clock::to_minutes(a[0].str())?.to_string())),
        e("time.clock.from_minutes", "long", |a| Ok(escape(&clock::from_minutes(a[0].int())?))),
        e("time.clock.diff_minutes", "string string bool", |a| {
            Ok(clock::diff_minutes(a[0].str(), a[1].str(), a[2].bool())?.to_string())
        }),
        e("time.clock.add_minutes", "string long", |a| Ok(escape(&clock::add_minutes(a[0].str(), a[1].int())?))),
        e("time.clock.overlap_minutes", "string string string string", |a| {
            Ok(clock::overlap_minutes(a[0].str(), a[1].str(), a[2].str(), a[3].str())?.to_string())
        }),
        e("time.duration.parse", "string", |a| Ok(duration::parse(a[0].str())?.to_string())),
        e("time.duration.format", "long enum", |a| Ok(escape(&duration::format(a[0].int(), a[1].int())?))),
        e("time.duration.to_decimal", "long int enum", |a| {
            Ok(escape(&duration::to_decimal(a[0].int(), a[1].int(), a[2].int())?))
        }),
        e("time.duration.from_decimal", "string enum", |a| {
            Ok(duration::from_decimal(a[0].str(), a[1].int())?.to_string())
        }),
        e("time.duration.hms_to_seconds", "string", |a| Ok(duration::hms_to_seconds(a[0].str())?.to_string())),
        e("time.duration.seconds_to_hms", "long", |a| Ok(escape(&duration::seconds_to_hms(a[0].int())?))),
        e("time.duration.round_minutes", "long int enum", |a| {
            Ok(duration::round_minutes(a[0].int(), a[1].int(), a[2].int())?.to_string())
        }),
        e("time.datetime.add_minutes", "string long", |a| {
            Ok(escape(&datetime::add_minutes(a[0].str(), a[1].int())?))
        }),
        e("time.datetime.diff_minutes", "string string", |a| {
            Ok(datetime::diff_minutes(a[0].str(), a[1].str())?.to_string())
        }),
    ]
}
