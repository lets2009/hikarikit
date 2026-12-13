using System.Runtime.CompilerServices;

// 親子の表の読み込み（Loaded・TreeLoad）を、これを使う階層コード（hiercode）にだけ見せる
[assembly: InternalsVisibleTo("HikariKit.Hiercode")]
