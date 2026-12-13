//! 文字モジュールを、全言語共通の正解表（tests/vectors/text_*.tsv）で照合する。

mod common;

use common::{read_tsv, Ng};
use hikarikit::text::cp932;
use hikarikit::text::kana;
use hikarikit::text::zengin;
use hikarikit::text::TextError;

/// 成功なら結果、TextError なら "!INVALID@位置"
fn run(r: Result<String, TextError>) -> String {
    match r {
        Ok(s) => s,
        Err(e) => format!("!INVALID@{}", e.index()),
    }
}

fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{:02X}", x)).collect()
}

fn pos(p: Option<usize>) -> String {
    p.map_or("-1".to_string(), |i| i.to_string())
}

#[test]
fn 全角から半角() {
    let mut ng = Ng::new();
    for r in read_tsv("text_hankaku.tsv") {
        let flags: u32 = r[1].parse().unwrap();
        ng.check(&r[2], &kana::to_hankaku(&r[0], flags), &format!("hankaku [{}] flags={}", r[0], r[1]));
    }
    ng.finish();
}

#[test]
fn 半角から全角() {
    let mut ng = Ng::new();
    for r in read_tsv("text_zenkaku.tsv") {
        let flags: u32 = r[1].parse().unwrap();
        ng.check(&r[2], &kana::to_zenkaku(&r[0], flags), &format!("zenkaku [{}] flags={}", r[0], r[1]));
    }
    ng.finish();
}

#[test]
fn ひらがなとカタカナ() {
    let mut ng = Ng::new();
    for r in read_tsv("text_kana.tsv") {
        ng.check(&r[1], &kana::hiragana_to_katakana(&r[0]), &format!("hira→kata [{}]", r[0]));
        ng.check(&r[2], &kana::katakana_to_hiragana(&r[0]), &format!("kata→hira [{}]", r[0]));
    }
    ng.finish();
}

#[test]
fn 全銀カナ() {
    let mut ng = Ng::new();
    for r in read_tsv("text_zengin.tsv") {
        let ext = r[1] == "1";
        ng.check(&r[2], &run(zengin::to_zengin(&r[0], ext)), &format!("zengin [{}] ext={}", r[0], r[1]));
        ng.check(
            &r[3],
            &run(zengin::to_zengin_bytes(&r[0], ext).map(|b| hex(&b))),
            &format!("zenginBytes [{}]", r[0]),
        );
    }
    ng.finish();
}

#[test]
fn 口座名義の略語() {
    let mut ng = Ng::new();
    for r in read_tsv("text_zengin_name.tsv") {
        let ext = r[1] == "1";
        ng.check(&r[2], &run(zengin::account_name(&r[0], ext)), &format!("accountName [{}] ext={}", r[0], r[1]));
    }
    ng.finish();
}

#[test]
fn cp932() {
    let mut ng = Ng::new();
    for r in read_tsv("text_cp932.tsv") {
        ng.check(&r[1], &pos(cp932::find_non_cp932(&r[0])), &format!("find [{}]", r[0]));
        let safe = cp932::to_cp932_safe(&r[0]);
        ng.check(&r[2], &safe, &format!("safe [{}]", r[0]));
        ng.check(&r[3], &pos(cp932::find_non_cp932(&safe)), &format!("safe→find [{}]", r[0]));
        ng.check(
            &(r[1] == "-1").to_string(),
            &cp932::is_cp932(&r[0]).to_string(),
            &format!("is [{}]", r[0]),
        );
    }
    ng.finish();
}

#[test]
fn cp932の表の中身() {
    // サロゲート（D800〜DFFF）と BMP の外は表せない
    for c in 0xD800..=0xDFFF {
        assert!(!cp932::is_cp932_char(c));
    }
    assert!(!cp932::is_cp932_char(0x10000));
    // 化けやすい 7 文字は表せないが、置き換え先は表せる
    for c in "〜−‖¢£¬—".chars() {
        assert!(!cp932::is_cp932_char(c as u32), "{}", c);
    }
    for c in "～－∥￠￡￢―".chars() {
        assert!(cp932::is_cp932_char(c as u32), "{}", c);
    }
    // 基本の文字
    for c in "aZ0 あア漢字①㈱髙ｱ".chars() {
        assert!(cp932::is_cp932_char(c as u32), "{}", c);
    }
    // Java 版が MS932 と全件照合済みの表と同じ中身（表せる文字数が同じ）
    let n = (0..=0xFFFFu32).filter(|&c| cp932::is_cp932_char(c)).count();
    assert_eq!(n, 9397, "表せる文字数");
}

#[test]
fn その他() {
    // タブは TSV に書けないのでここで
    assert_eq!(zengin::to_zengin("ﾔﾏﾀﾞ \tﾀﾛｳ", false).unwrap_err().index(), 5);
    // サロゲートペアを壊さない・位置はコードポイントで数える
    assert_eq!(kana::to_hankaku("𠮷ＡＢＣ", kana::ALL), "𠮷ABC");
    assert_eq!(zengin::to_zengin("ヤマ𠮷", false).unwrap_err().index(), 2);
    assert_eq!(cp932::find_non_cp932("あい𠮷う"), Some(2));
    // 略語表
    assert_eq!(zengin::find_abbreviation("株式会社").unwrap().kana(), "ｶ");
    assert_eq!(
        zengin::find_abbreviation("生命保険").unwrap().category(),
        zengin::Category::Business
    );
    assert!(zengin::find_abbreviation("株式").is_none());
    assert_eq!(zengin::abbreviations().len(), 64);
    // 全銀の結果は必ず半角の 1 バイト文字
    let b = zengin::to_zengin_bytes("ヤマダ￥タロウ", true).unwrap();
    assert_eq!(b.len(), 8);
    assert!(b.iter().all(|&x| x < 0x80 || (0xA1..=0xDF).contains(&x)));
    assert_eq!(kana::to_zenkaku("", kana::ALL), "");
}
