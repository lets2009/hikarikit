// 紹介動画（導入を検討している人向け）の台本。
// 1 場面 = ナレーション（narration）+ 画面の操作（action）。場面の長さは音声の長さで決まる。
// 文面を変えたら node video/make.mjs を実行し直せば、録画・音声・字幕・説明文がすべて作り直される。
// 書く内容は README.md にある事実だけにする。

export const meta = {
  name: 'intro',
  title: 'JP Hikari Kit 紹介｜日本の業務ロジックを 16 言語で同じ答えに',
  description: [
    '和暦・祝日・営業日、全角半角、番号の検査、端数処理と税額などの日本の業務ロジックを、',
    '16 言語で、同じ仕様・同じテストで同じ答えになるようにそろえた部品集「JP Hikari Kit」の紹介です。',
    '',
    'サイト・問い合わせ: https://hikarikit.mileage-techno.com/',
    'ソースコード: https://github.com/lets2009/hikarikit',
  ].join('\n'),
  tags: ['JP Hikari Kit', '和暦', '祝日', '営業日', '消費税', '全銀', 'COBOL', 'WebAssembly', '業務システム'],
};

// 音声合成に渡す前の読み替え（画面の字幕には影響しない）。読み間違いを見つけたらここに足す。
export const readings = [
  ['JP Hikari Kit', 'ジェイピーヒカリキット'],
  ['WebAssembly', 'ウェブアセンブリ'],
  ['TypeScript', 'タイプスクリプト'],
  ['Python', 'パイソン'],
  ['COBOL', 'コボル'],
  ['Java', 'ジャバ'],
  ['Rust', 'ラスト'],
  ['16', 'じゅうろく'],
  ['和暦', 'われき'],
  ['大字', 'だいじ'],
  ['全銀', 'ぜんぎん'],
  ['正解表', 'せいかいひょう'],
  ['全件', 'ぜんけん'],
  ['直し方', 'なおしかた'],
  ['半角', 'はんかく'],
  ['全角', 'ぜんかく'],
  ['入れる', 'いれる'],   // 「はいれる」と読まれるのを防ぐ
];

const slide = id => async page => {
  await page.goto(`/video/pages/slides.html#${id}`);
};

// 1 文字ずつ打つ（見ている人が追える速さ）
const type = (selector, value) => async page => {
  await page.click(selector);
  await page.waitForTimeout(400);
  await page.type(selector, value, { delay: 110 });
};

export const scenes = [
  {
    id: 'title', chapter: 'JP Hikari Kit とは',
    narration: 'JP Hikari Kit は、日本の業務ロジックを、16の言語で同じ答えになるようにそろえた部品集です。',
    action: slide('title'),
  },
  {
    id: 'problem',
    narration: '和暦や祝日、営業日。全角と半角。消費税の端数処理。番号の検査。日本の業務システムには、どの現場でも必要になる処理があります。けれども、言語ごとに作り直すと、結果が食い違いがちです。',
    action: slide('problem'),
  },
  {
    id: 'demo', chapter: 'ブラウザで動かす',
    narration: '実際に動かしてみます。これは、ブラウザで動く WebAssembly 版です。',
    action: async page => {
      await page.goto('/video/pages/demo.html');
      await page.waitForFunction(() => document.title === 'READY');
    },
  },
  {
    id: 'demo-date',
    narration: '日付を入れると、和暦に変換され、祝日の名前も分かります。',
    action: type('#date', '2027-01-01'),
  },
  {
    id: 'demo-amount',
    narration: '金額からは、消費税額と、漢数字の大字。',
    action: type('#amount', '19800'),
  },
  {
    id: 'demo-name',
    narration: '名前は、銀行振込で使う、全銀の半角カナに変換できます。',
    action: type('#name', 'ヤマダ タロウ'),
  },
  {
    id: 'demo-error',
    narration: '扱えない値には、エラー番号を付けて知らせます。',
    action: type('#bad', '1800-01-01'),
  },
  {
    id: 'errors',   // 10 秒に満たないので章は立てない（YouTube の章は 10 秒以上）
    narration: '番号で検索すれば、原因と直し方がすぐに分かります。',
    action: async page => {
      await page.goto('/docs/errors/');
      await page.evaluate(() => { document.body.style.zoom = '1.8'; });   // 録画で字が読める大きさにする
      await page.waitForTimeout(600);
      await page.type('#q', 'HK-DATE-0003', { delay: 110 });
      await page.waitForTimeout(500);
      // 見つかった 1 件が見える所まで、ゆっくり送る
      await page.evaluate(() => {
        const hit = document.getElementById('HK-DATE-0003');
        hit.style.scrollMarginTop = '90px';   // 上に張り付く検索欄の下に見出しが来るように
        hit.scrollIntoView({ block: 'start', behavior: 'smooth' });
      });
    },
    hold: 2.5,
  },
  {
    id: 'languages', chapter: '16 言語で同じ答え',
    narration: '対応する言語は、C や Java、COBOL から、Python、TypeScript、Rust まで16。関数の名前、引数、答えは、どの言語も同じです。共通の正解表で、全件を照合しています。実行時の外部ライブラリは不要で、お金の計算は整数だけで行います。',
    action: slide('languages'),
  },
  {
    id: 'closing', chapter: '利用条件',
    narration: '個人利用は無料、商用利用は有料です。詳しくは、サイトをご覧ください。',
    action: slide('closing'),
    hold: 2.5,   // 最後は少し長く見せる（秒）
  },
];
