//! エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用）。
//!
//! 公開の関数の出入口で、エラーのときだけ `.map_err(|e| e.look(指定, &[&引数, …]))` を呼ぶ。
//! エラー番号から見る引数を選び、`（引数 taxable_income: 負の数）` を文の末尾に足す（エラーが起きないときは何もしない）。
//! 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。
//! 区分の番号・日数・桁数・年などは値を書く。指定の書き方は `tools/error_look.py`、書く形は `docs/error-detail.md`。
//! 手本は Python 版の `python/hikarikit/com_error_detail.py`。

#![allow(dead_code, unused_imports, unused_macros)] // 選んだ分野だけで組み立てると、使わない部品が出る

/// 値の形（書き方は `show` が真なら値、偽なら形だけ）
pub(crate) trait Shape {
    fn shape(&self, show: bool) -> String;
}

macro_rules! shape_int {
    ($($t:ty),*) => {$(
        impl $crate::com_error_detail::Shape for $t {
            fn shape(&self, show: bool) -> String {
                if show {
                    self.to_string()
                } else if *self == 0 {
                    "0".to_string()
                } else if self.to_string().starts_with('-') {
                    "負の数".to_string()
                } else {
                    format!("{} 桁の数", self.to_string().len())
                }
            }
        }
    )*};
}
shape_int!(i8, i16, i32, i64, i128, isize, u8, u16, u32, u64, u128, usize);

impl Shape for bool {
    fn shape(&self, show: bool) -> String {
        if show {
            self.to_string()
        } else {
            "値".to_string()
        }
    }
}

impl Shape for str {
    fn shape(&self, _: bool) -> String {
        if self.is_empty() {
            "空の文字列".to_string()
        } else {
            format!("{} 文字", self.chars().count())
        }
    }
}

impl Shape for String {
    fn shape(&self, show: bool) -> String {
        self.as_str().shape(show)
    }
}

impl<T> Shape for [T] {
    fn shape(&self, _: bool) -> String {
        format!("{} 件", self.len())
    }
}

impl<T> Shape for Vec<T> {
    fn shape(&self, _: bool) -> String {
        format!("{} 件", self.len())
    }
}

impl<T: Shape> Shape for Option<T> {
    fn shape(&self, show: bool) -> String {
        match self {
            Some(v) => v.shape(show),
            None => "値なし".to_string(),
        }
    }
}

impl<T: Shape + ?Sized> Shape for &T {
    fn shape(&self, show: bool) -> String {
        (**self).shape(show)
    }
}

/// 区分（列挙）は番号（宣言の順が正解表の番号）。各分野が自分の列挙に付ける（部品は分野の型を参照しない）
macro_rules! shape_enum {
    ($($t:ty),*) => {$(
        impl $crate::com_error_detail::Shape for $t {
            fn shape(&self, _: bool) -> String {
                (*self as i64).to_string()
            }
        }
    )*};
}
pub(crate) use shape_enum;

/// バイト列（`N バイト`）
pub(crate) struct Bytes<'a>(pub &'a [u8]);

impl Shape for Bytes<'_> {
    fn shape(&self, _: bool) -> String {
        format!("{} バイト", self.0.len())
    }
}

/// 決まった書き方（日付の引数は `日付`、この言語の関数が持たない引数は `値なし`）
pub(crate) struct Lit(pub &'static str);

impl Shape for Lit {
    fn shape(&self, _: bool) -> String {
        self.0.to_string()
    }
}

/// 足す文（見る引数が分からなければ空文字）。候補が 2 つ以上でも、エラーの場所が引数の名前（`table:3` など）ならその 1 つにする。
fn detail(spec: &str, code: &str, args: &[&dyn Shape], at: Option<&str>) -> String {
    let (head, tail) = spec.split_once('|').unwrap_or((spec, ""));
    let pos = match tail.split(' ').filter_map(|x| x.split_once('=')).find(|(c, _)| *c == code) {
        Some((_, p)) => p,
        None => return String::new(),
    };
    let names: Vec<&str> = head.split(',').collect();
    let mut idx: Vec<usize> = pos.split('.').filter_map(|x| x.parse().ok()).collect();
    if let Some(w) = at {
        let w = w.split(':').next().unwrap_or("");
        let only: Vec<usize> = idx.iter().copied().filter(|&i| names[i].trim_end_matches(&['=', '-'][..]) == w).collect();
        if !only.is_empty() {
            idx = only;
        }
    }
    let out: Vec<String> = idx
        .iter()
        .map(|&i| {
            let n = names[i];
            match n.strip_suffix('-') {
                Some(name) => name.to_string(),
                None => format!("{}: {}", n.trim_end_matches('='), args[i].shape(n.ends_with('='))),
            }
        })
        .collect();
    format!("（引数 {}）", out.join("、"))
}

/// エラーの型に「見る引数」を足す手がかり。番号・場所・文面を持つ型が実装する（`impl_look!`）。
pub(crate) trait Look: Sized {
    /// エラー番号（無ければ None）
    fn look_code(&self) -> Option<&'static str>;
    /// エラーの場所（無ければ None）
    fn look_where(&self) -> Option<&str> {
        None
    }
    /// 文面（`（引数 …）` を足す・書き直すために使う）
    fn look_text(&mut self) -> &mut String;

    /// 公開の関数の出入口で、エラーのときだけ呼ぶ。中で別の公開の関数を呼んでいても、
    /// いちばん外側（利用者が呼んだ関数）の引数で書き直す。外側の指定に無い番号なら、切ったまま。
    fn look(mut self, spec: &str, args: &[&dyn Shape]) -> Self {
        if let Some(code) = self.look_code() {
            let add = detail(spec, code, args, self.look_where());
            let text = self.look_text();
            if let Some(i) = text.find("（引数 ") {
                text.truncate(i);
            }
            text.push_str(&add);
        }
        self
    }
}

/// `message: String`・`code: Option<&'static str>` を持つエラーの型に `Look` を付ける
macro_rules! impl_look {
    ($t:ty) => {
        impl crate::com_error_detail::Look for $t {
            fn look_code(&self) -> Option<&'static str> {
                self.code
            }
            fn look_text(&mut self) -> &mut String {
                &mut self.message
            }
        }
    };
    ($t:ty, location) => {
        impl crate::com_error_detail::Look for $t {
            fn look_code(&self) -> Option<&'static str> {
                self.code
            }
            fn look_where(&self) -> Option<&str> {
                self.location.as_deref()
            }
            fn look_text(&mut self) -> &mut String {
                &mut self.message
            }
        }
    };
}
pub(crate) use impl_look;
