// 日付モジュールのテストだけが使う補助（正解表の extra 列・カレンダー）。
// vectors.dart は日付モジュールに依存しないように、ここに分けてある。
import 'package:hikarikit/hikarikit.dart';

/// extra 列（`2026-08-13;2026-08-14`）を日付の集合に
Set<Ymd> extraDays(String s) =>
    s.isEmpty ? <Ymd>{} : s.split(';').map(Ymd.parse).toSet();

/// flags と extra 列からカレンダーを作る
BusinessCalendar calendar(String flags, String extra) =>
    BusinessCalendar.of(int.parse(flags)).withClosedDays(extraDays(extra));
