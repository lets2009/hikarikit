//! コード変換表（codemap）: 旧コード → 新コードの表を引く・検査する・つなぐ・ひっくり返す。
//! 設計書 docs/migrate-design.md・説明書 docs/migrate.md。依存は bizcore・migrate。関数 id `codemap.map.apply` → [`map::apply`]。

pub mod error_codes;
pub mod map;
