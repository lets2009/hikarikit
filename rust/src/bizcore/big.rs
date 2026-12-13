//! 小さな多倍長整数（符号つき・任意の長さ。32 ビットずつのリム）。docs/boundary-rules.md §3.3b。
//! 足す・引く・掛ける・割る（0 の方への切り捨てと床）・比べる・64 ビットへの変換・10 進の読み書き・整数の平方根。

use std::cmp::Ordering;
use std::fmt;

/// 符号つき多倍長整数。`mag` は絶対値（下位のリムが先。末尾に 0 を持たない）。0 は `neg == false`。
#[derive(Clone, Debug, PartialEq, Eq, Hash, Default)]
pub struct Big {
    neg: bool,
    mag: Vec<u32>,
}

fn trim(v: &mut Vec<u32>) {
    while v.last() == Some(&0) {
        v.pop();
    }
}

fn cmp_mag(a: &[u32], b: &[u32]) -> Ordering {
    if a.len() != b.len() {
        return a.len().cmp(&b.len());
    }
    for i in (0..a.len()).rev() {
        if a[i] != b[i] {
            return a[i].cmp(&b[i]);
        }
    }
    Ordering::Equal
}

fn add_mag(a: &[u32], b: &[u32]) -> Vec<u32> {
    let (a, b) = if a.len() >= b.len() { (a, b) } else { (b, a) };
    let mut out = Vec::with_capacity(a.len() + 1);
    let mut carry = 0u64;
    for i in 0..a.len() {
        let s = a[i] as u64 + if i < b.len() { b[i] as u64 } else { 0 } + carry;
        out.push(s as u32);
        carry = s >> 32;
    }
    if carry != 0 {
        out.push(carry as u32);
    }
    out
}

/// a − b（a ≥ b）
fn sub_mag(a: &[u32], b: &[u32]) -> Vec<u32> {
    let mut out = Vec::with_capacity(a.len());
    let mut borrow = 0i64;
    for i in 0..a.len() {
        let mut d = a[i] as i64 - borrow - if i < b.len() { b[i] as i64 } else { 0 };
        if d < 0 {
            d += 1 << 32;
            borrow = 1;
        } else {
            borrow = 0;
        }
        out.push(d as u32);
    }
    trim(&mut out);
    out
}

fn mul_mag(a: &[u32], b: &[u32]) -> Vec<u32> {
    if a.is_empty() || b.is_empty() {
        return Vec::new();
    }
    let mut out = vec![0u32; a.len() + b.len()];
    for (i, &x) in a.iter().enumerate() {
        let mut carry = 0u64;
        for (j, &y) in b.iter().enumerate() {
            let t = x as u64 * y as u64 + out[i + j] as u64 + carry;
            out[i + j] = t as u32;
            carry = t >> 32;
        }
        let mut k = i + b.len();
        while carry != 0 {
            let t = out[k] as u64 + carry;
            out[k] = t as u32;
            carry = t >> 32;
            k += 1;
        }
    }
    trim(&mut out);
    out
}

/// 1 リムで割る。(商, 余り)
fn divrem_small(a: &[u32], d: u32) -> (Vec<u32>, u32) {
    let mut q = vec![0u32; a.len()];
    let mut rem = 0u64;
    for i in (0..a.len()).rev() {
        let cur = (rem << 32) | a[i] as u64;
        q[i] = (cur / d as u64) as u32;
        rem = cur % d as u64;
    }
    trim(&mut q);
    (q, rem as u32)
}

fn shl_mag(a: &[u32], bits: usize) -> Vec<u32> {
    if a.is_empty() {
        return Vec::new();
    }
    let limbs = bits / 32;
    let sh = bits % 32;
    let mut out = vec![0u32; limbs];
    if sh == 0 {
        out.extend_from_slice(a);
    } else {
        let mut carry = 0u32;
        for &x in a {
            out.push((x << sh) | carry);
            carry = x >> (32 - sh);
        }
        if carry != 0 {
            out.push(carry);
        }
    }
    out
}

fn shr_mag(a: &[u32], bits: usize) -> Vec<u32> {
    let limbs = bits / 32;
    let sh = bits % 32;
    if limbs >= a.len() {
        return Vec::new();
    }
    let src = &a[limbs..];
    let mut out = Vec::with_capacity(src.len());
    if sh == 0 {
        out.extend_from_slice(src);
    } else {
        for i in 0..src.len() {
            let hi = if i + 1 < src.len() { src[i + 1] << (32 - sh) } else { 0 };
            out.push((src[i] >> sh) | hi);
        }
    }
    trim(&mut out);
    out
}

/// 商と余り（Knuth の アルゴリズム D）。b は 0 でない。
fn divrem_mag(a: &[u32], b: &[u32]) -> (Vec<u32>, Vec<u32>) {
    if cmp_mag(a, b) == Ordering::Less {
        return (Vec::new(), a.to_vec());
    }
    if b.len() == 1 {
        let (q, r) = divrem_small(a, b[0]);
        return (q, if r == 0 { Vec::new() } else { vec![r] });
    }
    let s = b[b.len() - 1].leading_zeros() as usize;
    let v = shl_mag(b, s);
    let mut u = shl_mag(a, s);
    if u.len() == a.len() {
        u.push(0);
    }
    let n = v.len();
    let m = u.len() - n - 1;
    let mut q = vec![0u32; m + 1];
    let base = 1u64 << 32;
    for j in (0..=m).rev() {
        let num = ((u[j + n] as u64) << 32) | u[j + n - 1] as u64;
        let mut qhat = num / v[n - 1] as u64;
        let mut rhat = num % v[n - 1] as u64;
        while qhat >= base || qhat * v[n - 2] as u64 > ((rhat << 32) | u[j + n - 2] as u64) {
            qhat -= 1;
            rhat += v[n - 1] as u64;
            if rhat >= base {
                break;
            }
        }
        // u[j..=j+n] -= qhat * v
        let mut borrow = 0i64;
        let mut carry = 0u64;
        for i in 0..n {
            let p = qhat * v[i] as u64 + carry;
            carry = p >> 32;
            let t = u[i + j] as i64 - borrow - (p & 0xFFFF_FFFF) as i64;
            if t < 0 {
                u[i + j] = (t + (1 << 32)) as u32;
                borrow = 1;
            } else {
                u[i + j] = t as u32;
                borrow = 0;
            }
        }
        let t = u[j + n] as i64 - borrow - carry as i64;
        if t < 0 {
            u[j + n] = (t + (1 << 32)) as u32;
            // 引きすぎたので 1 つ戻す
            qhat -= 1;
            let mut c = 0u64;
            for i in 0..n {
                let s2 = u[i + j] as u64 + v[i] as u64 + c;
                u[i + j] = s2 as u32;
                c = s2 >> 32;
            }
            u[j + n] = (u[j + n] as u64 + c) as u32;
        } else {
            u[j + n] = t as u32;
        }
        q[j] = qhat as u32;
    }
    trim(&mut q);
    u.truncate(n);
    trim(&mut u);
    let r = shr_mag(&u, s);
    (q, r)
}

impl Big {
    /// 0
    pub fn zero() -> Big {
        Big::default()
    }

    fn make(neg: bool, mut mag: Vec<u32>) -> Big {
        trim(&mut mag);
        let neg = neg && !mag.is_empty();
        Big { neg, mag }
    }

    /// i64 から
    pub fn from_i64(v: i64) -> Big {
        Big::from_i128(v as i128)
    }

    /// i128 から
    pub fn from_i128(v: i128) -> Big {
        let neg = v < 0;
        let a = v.unsigned_abs();
        Big::make(
            neg,
            vec![a as u32, (a >> 32) as u32, (a >> 64) as u32, (a >> 96) as u32],
        )
    }

    /// 0 か
    pub fn is_zero(&self) -> bool {
        self.mag.is_empty()
    }

    /// 負か
    pub fn is_neg(&self) -> bool {
        self.neg
    }

    /// 符号（−1・0・1）
    pub fn sign(&self) -> i32 {
        if self.mag.is_empty() {
            0
        } else if self.neg {
            -1
        } else {
            1
        }
    }

    /// 符号を変える
    pub fn neg(&self) -> Big {
        Big::make(!self.neg, self.mag.clone())
    }

    /// 絶対値
    pub fn abs(&self) -> Big {
        Big::make(false, self.mag.clone())
    }

    /// 足す
    pub fn add(&self, o: &Big) -> Big {
        if self.neg == o.neg {
            return Big::make(self.neg, add_mag(&self.mag, &o.mag));
        }
        match cmp_mag(&self.mag, &o.mag) {
            Ordering::Equal => Big::zero(),
            Ordering::Greater => Big::make(self.neg, sub_mag(&self.mag, &o.mag)),
            Ordering::Less => Big::make(o.neg, sub_mag(&o.mag, &self.mag)),
        }
    }

    /// 引く
    pub fn sub(&self, o: &Big) -> Big {
        self.add(&o.neg())
    }

    /// 掛ける
    pub fn mul(&self, o: &Big) -> Big {
        Big::make(self.neg != o.neg, mul_mag(&self.mag, &o.mag))
    }

    /// i64 を足す
    pub fn add_i64(&self, v: i64) -> Big {
        self.add(&Big::from_i64(v))
    }

    /// i64 を掛ける
    pub fn mul_i64(&self, v: i64) -> Big {
        self.mul(&Big::from_i64(v))
    }

    /// 0 の方への切り捨ての商と、被除数と同じ符号の余り。割る数が 0 のときは panic（呼ぶ側が 0 を除く）
    pub fn quo_rem(&self, d: &Big) -> (Big, Big) {
        assert!(!d.is_zero(), "0 で割ります");
        let (q, r) = divrem_mag(&self.mag, &d.mag);
        (Big::make(self.neg != d.neg, q), Big::make(self.neg, r))
    }

    /// 床の割り算の商と余り（余りは割る数と同じ符号。割る数が正なら 0 以上）
    pub fn div_mod_floor(&self, d: &Big) -> (Big, Big) {
        let (q, r) = self.quo_rem(d);
        if !r.is_zero() && (r.neg != d.neg) {
            (q.sub(&Big::from_i64(1)), r.add(d))
        } else {
            (q, r)
        }
    }

    /// 2^bits 倍
    pub fn shl(&self, bits: usize) -> Big {
        Big::make(self.neg, shl_mag(&self.mag, bits))
    }

    /// 10^k
    pub fn pow10(k: usize) -> Big {
        let mut r = Big::from_i64(1);
        let mut left = k;
        let ten9 = Big::from_i64(1_000_000_000);
        while left >= 9 {
            r = r.mul(&ten9);
            left -= 9;
        }
        let mut t = 1i64;
        for _ in 0..left {
            t *= 10;
        }
        r.mul_i64(t)
    }

    /// 絶対値のビットの数（0 は 0）
    pub fn bit_length(&self) -> usize {
        match self.mag.last() {
            None => 0,
            Some(&top) => self.mag.len() * 32 - top.leading_zeros() as usize,
        }
    }

    /// 絶対値の最下位のビットが立っているか
    pub fn is_odd(&self) -> bool {
        self.mag.first().is_some_and(|x| x & 1 == 1)
    }

    /// i64 に入れば返す（−2^63 も入る）
    pub fn to_i64(&self) -> Option<i64> {
        if self.mag.len() > 2 {
            return None;
        }
        let a = self.mag.first().copied().unwrap_or(0) as u64 | (self.mag.get(1).copied().unwrap_or(0) as u64) << 32;
        if self.neg {
            if a <= 1u64 << 63 {
                Some((a as i128).wrapping_neg() as i64)
            } else {
                None
            }
        } else if a <= i64::MAX as u64 {
            Some(a as i64)
        } else {
            None
        }
    }

    /// 10 進の文字列（ASCII の数字だけ。符号なし）から。空・数字以外は None
    pub fn parse_digits(s: &str) -> Option<Big> {
        if s.is_empty() || !s.bytes().all(|b| b.is_ascii_digit()) {
            return None;
        }
        let mut r = Big::zero();
        let b = s.as_bytes();
        let mut i = 0;
        let ten9 = Big::from_i64(1_000_000_000);
        while i < b.len() {
            let end = (i + 9).min(b.len());
            let mut chunk = 0i64;
            let mut scale = 1i64;
            for &c in &b[i..end] {
                chunk = chunk * 10 + (c - b'0') as i64;
                scale *= 10;
            }
            r = if end - i == 9 { r.mul(&ten9) } else { r.mul_i64(scale) };
            r = r.add_i64(chunk);
            i = end;
        }
        Some(r)
    }

    /// 平方根の整数部（負は None）
    pub fn isqrt(&self) -> Option<Big> {
        if self.neg {
            return None;
        }
        if self.is_zero() {
            return Some(Big::zero());
        }
        let mut x = Big::from_i64(1).shl((self.bit_length() + 1) / 2);
        loop {
            let (q, _) = self.quo_rem(&x);
            let (y, _) = x.add(&q).quo_rem(&Big::from_i64(2));
            if y.cmp(&x) != Ordering::Less {
                return Some(x);
            }
            x = y;
        }
    }
}

impl PartialOrd for Big {
    fn partial_cmp(&self, o: &Big) -> Option<Ordering> {
        Some(self.cmp(o))
    }
}

impl Ord for Big {
    fn cmp(&self, o: &Big) -> Ordering {
        match (self.neg, o.neg) {
            (false, true) => Ordering::Greater,
            (true, false) => Ordering::Less,
            (false, false) => cmp_mag(&self.mag, &o.mag),
            (true, true) => cmp_mag(&o.mag, &self.mag),
        }
    }
}

impl std::ops::Add for &Big {
    type Output = Big;
    fn add(self, o: &Big) -> Big {
        Big::add(self, o)
    }
}

impl std::ops::Sub for &Big {
    type Output = Big;
    fn sub(self, o: &Big) -> Big {
        Big::sub(self, o)
    }
}

impl std::ops::Mul for &Big {
    type Output = Big;
    fn mul(self, o: &Big) -> Big {
        Big::mul(self, o)
    }
}

impl fmt::Display for Big {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        if self.mag.is_empty() {
            return f.write_str("0");
        }
        let mut parts = Vec::new();
        let mut cur = self.mag.clone();
        while !cur.is_empty() {
            let (q, r) = divrem_small(&cur, 1_000_000_000);
            parts.push(r);
            cur = q;
        }
        let mut s = String::new();
        if self.neg {
            s.push('-');
        }
        s.push_str(&parts.pop().unwrap_or(0).to_string());
        while let Some(p) = parts.pop() {
            s.push_str(&format!("{:09}", p));
        }
        f.write_str(&s)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn lcg(s: &mut u64) -> u64 {
        *s = s.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        *s >> 11
    }

    fn rnd(s: &mut u64) -> i128 {
        let bits = (lcg(s) % 100) as u32;
        let a = (((lcg(s) as u128) << 64) | ((lcg(s) as u128) << 20) | lcg(s) as u128) & ((1u128 << bits) - 1);
        if lcg(s) & 1 == 1 {
            -(a as i128)
        } else {
            a as i128
        }
    }

    #[test]
    fn matches_i128() {
        let mut s = 12345u64;
        for _ in 0..30000 {
            let (x, y) = (rnd(&mut s), rnd(&mut s));
            let (bx, by) = (Big::from_i128(x), Big::from_i128(y));
            assert_eq!(bx.add(&by).to_string(), (x + y).to_string());
            assert_eq!(bx.sub(&by).to_string(), (x - y).to_string());
            assert_eq!(bx.cmp(&by), x.cmp(&y));
            if y != 0 {
                let (q, r) = bx.quo_rem(&by);
                assert_eq!(q.to_string(), (x / y).to_string(), "{} / {}", x, y);
                assert_eq!(r.to_string(), (x % y).to_string());
            }
            if y > 0 {
                let (q, r) = bx.div_mod_floor(&by);
                assert_eq!(q.to_string(), x.div_euclid(y).to_string());
                assert_eq!(r.to_string(), x.rem_euclid(y).to_string());
            }
            let (a, b) = (x >> 50, y >> 50);
            assert_eq!(Big::from_i128(a).mul(&Big::from_i128(b)).to_string(), (a * b).to_string());
            assert_eq!(Big::parse_digits(&x.unsigned_abs().to_string()).unwrap().to_string(), x.unsigned_abs().to_string());
        }
    }

    #[test]
    fn big_division_roundtrip() {
        let mut s = 99u64;
        for _ in 0..5000 {
            let mut a = Big::from_i64(1);
            let mut b = Big::from_i64(1);
            for _ in 0..(lcg(&mut s) % 8 + 1) {
                a = a.mul(&Big::from_i128(rnd(&mut s) | 1));
            }
            for _ in 0..(lcg(&mut s) % 5 + 1) {
                b = b.mul(&Big::from_i128(rnd(&mut s) | 1));
            }
            let (q, r) = a.quo_rem(&b);
            assert_eq!(q.mul(&b).add(&r), a);
            assert!(r.abs() < b.abs());
            let t = Big::parse_digits(&a.abs().to_string()).unwrap();
            assert_eq!(t, a.abs());
            let rt = a.abs().isqrt().unwrap();
            assert!(rt.mul(&rt) <= a.abs());
            let n1 = rt.add_i64(1);
            assert!(n1.mul(&n1) > a.abs());
        }
    }

    #[test]
    fn i64_edges() {
        assert_eq!(Big::from_i64(i64::MIN).to_i64(), Some(i64::MIN));
        assert_eq!(Big::from_i64(i64::MAX).add_i64(1).to_i64(), None);
        assert_eq!(Big::from_i64(i64::MIN).add_i64(-1).to_i64(), None);
        assert_eq!(Big::pow10(30).to_string(), format!("1{}", "0".repeat(30)));
    }
}
