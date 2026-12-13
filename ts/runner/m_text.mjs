// 文字モジュールの関数の表
export default function text({ Cp932, Kana, Zengin }) {
  return {
    'text.kana.to_hankaku': ['string int', 'string', (s, f) => Kana.toHankaku(s, f)],
    'text.kana.to_zenkaku': ['string int', 'string', (s, f) => Kana.toZenkaku(s, f)],
    'text.kana.hiragana_to_katakana': ['string', 'string', (s) => Kana.hiraganaToKatakana(s)],
    'text.kana.katakana_to_hiragana': ['string', 'string', (s) => Kana.katakanaToHiragana(s)],
    'text.zengin.to_zengin': ['string bool', 'string', (s, e) => Zengin.toZengin(s, e)],
    'text.zengin.to_zengin_bytes': ['string bool', 'bytes', (s, e) => Zengin.toZenginBytes(s, e)],
    'text.zengin.account_name': ['string bool', 'string', (s, e) => Zengin.accountName(s, e)],
    'text.cp932.find_non_cp932': ['string', 'int', (s) => Cp932.findNonCp932(s)],
    'text.cp932.is_cp932': ['string', 'bool', (s) => Cp932.isCp932(s)],
    'text.cp932.to_cp932_safe': ['string', 'string', (s) => Cp932.toCp932Safe(s)],
  };
}
