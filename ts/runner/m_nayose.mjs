// 名寄せモジュールの関数の表
export default function nayose({ Nayose }) {
  return {
    'nayose.nayose.normalize_text': ['string int', 'string', (s, f) => Nayose.normalizeText(s, f)],
    'nayose.nayose.normalize_company': [
      'string int enum', 'string', (s, f, m) => Nayose.normalizeCompany(s, f, m)],
    'nayose.nayose.company_parts': ['string', 'table', (s) => {
      const p = Nayose.companyParts(s);
      return [[p.type, p.position, p.body]];
    }],
    'nayose.nayose.normalize_person': ['string int', 'string', (s, f) => Nayose.normalizePerson(s, f)],
    'nayose.nayose.normalize_kana': ['string int', 'string', (s, f) => Nayose.normalizeKana(s, f)],
    'nayose.nayose.normalize_address': ['string int', 'string', (s, f) => Nayose.normalizeAddress(s, f)],
    'nayose.nayose.standard_kanji': ['string', 'string', (s) => Nayose.standardKanji(s)],
  };
}
