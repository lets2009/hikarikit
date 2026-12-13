using System.Runtime.CompilerServices;

// 営業日の判定・次の営業日・営業時間・日時の読み取りなどの内部の部品を、これを使うモジュールにだけ見せる（docs/porting-guide-4.md §2）
[assembly: InternalsVisibleTo("HikariKit.DatesTerms")]
[assembly: InternalsVisibleTo("HikariKit.Kessai")]
[assembly: InternalsVisibleTo("HikariKit.Tsuhan")]
[assembly: InternalsVisibleTo("HikariKit.Yoyaku")]
