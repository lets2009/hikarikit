# 追加パックの紹介

JP Hikari Kit の追加パックの一覧です。**パックのソースコードはこのリポジトリには入っていません**（非公開・有料）。
ここには、どんな関数があるか（日本語名と関数名）だけを載せています。関数名は全言語で共通です（SQL 版では `.` を `_` にした名前）。

利用条件は [`LICENSE.md`](LICENSE.md)、導入・価格のお問い合わせは https://hikarikit.mileage-techno.com/ へ。

| パック | 内容 | 関数の数 |
|---|---|---|
| [銀行・経理パック](#bank) | 全銀ファイルの読み書きと、入金消込。 | 6 |
| [公務・自治体パック](#public) | 公務員の給与・手当・期末勤勉・共済・退職手当・特別職、地方税・国保・福祉・行政手続・収納（共通部品 jichitai を含む）。 | 151 |
| [商取引パック](#commerce) | 在庫・決済・通販・予約。 | 103 |
| [給与・労務パック](#payroll) | 勤怠の集計と、社会保険の計算。 | 51 |
| [税・法律・医療・金融パック](#legal) | 税金・法律（相続・時効など）・医療（診療報酬など）・金融（利息・ローン）・複利積立。 | 48 |
| [専門の小物パック](#extras) | 旧暦・暦注、単位換算、金種計算、部品表（BOM）。 | 32 |

## 銀行・経理パック <a id="bank"></a>

全銀ファイルの読み書きと、入金消込。

関数 6 個。

### ファイル形式（`file`）

| 日本語名 | 関数名 |
|---|---|
| 全銀協規定形式の振込ファイルを作る | `file.zengin_transfer_file.write` |
| 全銀協規定形式の振込ファイルを読む | `file.zengin_transfer_file.read` |

### 入金消込（`shokomi`）

| 日本語名 | 関数名 |
|---|---|
| 銀行の振込入金通知（全銀協規定形式）を読む | `shokomi.bank_file.read_deposit_notice` |
| 銀行の入出金取引明細（全銀協規定形式）を読む | `shokomi.bank_file.read_statement` |
| 振込依頼人名（半角カナ）を取引先と比べるキーにする | `shokomi.payer.normalize` |
| 入金を請求に消し込む（ぴったり・手数料差し引き・合算・名義違い） | `shokomi.match.apply` |

## 公務・自治体パック <a id="public"></a>

公務員の給与・手当・期末勤勉・共済・退職手当・特別職、地方税・国保・福祉・行政手続・収納（共通部品 jichitai を含む）。

関数 151 個。

### 公務員の給与（`koumuin_kyuyo`）

| 日本語名 | 関数名 |
|---|---|
| 国の俸給表の引き当て（俸給月額） | `koumuin_kyuyo.salary.lookup` |
| 級の最低・最高の号俸 | `koumuin_kyuyo.salary.step_range` |
| 定義で渡す給料表（地方公務員の条例の給料表）の引き当て | `koumuin_kyuyo.salary.grid_lookup` |
| 定年前再任用短時間勤務職員の基準俸給月額 | `koumuin_kyuyo.salary.reinin_base` |
| 定年前再任用短時間勤務職員の俸給月額 | `koumuin_kyuyo.salary.reinin_monthly` |
| 昇給の号俸数 | `koumuin_kyuyo.salary.raise_steps` |
| 昇給後の号俸 | `koumuin_kyuyo.salary.raise_apply` |
| 年の途中で職員となった者の昇給号俸数 | `koumuin_kyuyo.salary.raise_prorated` |
| 不勤務による昇給区分の上限 | `koumuin_kyuyo.salary.absence_grade` |
| 初任給の級と号俸（行政職俸給表（一）） | `koumuin_kyuyo.salary.initial_step` |
| 初任給の俸給月額（行政職俸給表（一）） | `koumuin_kyuyo.salary.initial_salary` |
| 昇格後の号俸（対応表を定義で受ける） | `koumuin_kyuyo.salary.promote_step` |
| 60 歳超の 7 割措置後の俸給月額 | `koumuin_kyuyo.salary.nanawari` |
| 7 割措置が始まる日（特定日） | `koumuin_kyuyo.salary.nanawari_start` |
| 国家公務員の定年年齢 | `koumuin_kyuyo.salary.teinen_age` |
| 勤務 1 時間あたりの給与額 | `koumuin_kyuyo.salary.hourly_rate` |
| 超過勤務手当 | `koumuin_kyuyo.salary.overtime_pay` |
| 夜勤手当・休日給 | `koumuin_kyuyo.salary.special_pay` |
| 欠勤・遅刻・早退の減額 | `koumuin_kyuyo.salary.absence_deduction` |
| 休職者の給与（月額） | `koumuin_kyuyo.salary.leave_pay` |
| 人事院勧告の遡及（4 月に遡った差額）の合計 | `koumuin_kyuyo.salary.retro_diff` |

### 公務員の手当（`koumuin_teate`）

| 日本語名 | 関数名 |
|---|---|
| 扶養手当 | `koumuin_teate.fuyo.amount` |
| 扶養親族の子の区分 | `koumuin_teate.fuyo.child_class` |
| 住居手当（借家・借間） | `koumuin_teate.juukyo.amount` |
| 通勤手当（自動車等の交通用具を使用する場合の月額） | `koumuin_teate.tsukin.car` |
| 通勤手当（交通機関を利用する場合）の 1 か月分への按分 | `koumuin_teate.tsukin.transit` |
| 地域手当の支給割合（%） | `koumuin_teate.chiiki.rate` |
| 地域手当の月額 | `koumuin_teate.chiiki.amount` |
| 広域異動手当の月額 | `koumuin_teate.kouiki.amount` |
| 単身赴任手当（月額） | `koumuin_teate.tanshin.amount` |
| 寒冷地手当（月額） | `koumuin_teate.kanrei.amount` |
| 教職調整額の率（%） | `koumuin_teate.kyoshoku.rate` |
| 教職調整額（月額） | `koumuin_teate.kyoshoku.amount` |
| 特殊勤務手当（教員特殊業務手当・警察・消防の手当など）の 1 回の額 | `koumuin_teate.tokushu.amount` |
| 特殊勤務手当の合計 | `koumuin_teate.tokushu.total` |
| 連続活動の加算（消防の活動手当） | `koumuin_teate.tokushu.continuous_add` |
| へき地学校の級 | `koumuin_teate.hekichi.grade` |
| へき地手当（月額） | `koumuin_teate.hekichi.amount` |
| 自衛官の航空手当（月額） | `koumuin_teate.jieikan.kouku` |
| 自衛官の乗組手当（月額） | `koumuin_teate.jieikan.norikumi` |
| 自衛官の落下傘隊員手当・特別警備隊員手当・特殊作戦隊員手当・航空管制官手当（月額） | `koumuin_teate.jieikan.rate_allowance` |
| 自衛官の営外手当（月額） | `koumuin_teate.jieikan.eigai` |
| 航空手当等の合計の上限 | `koumuin_teate.jieikan.cap` |

### 期末・勤勉手当（`kimatsu_kinben`）

| 日本語名 | 関数名 |
|---|---|
| 基準日 | `kimatsu_kinben.date.kijunbi` |
| 支給日 | `kimatsu_kinben.date.shikyubi` |
| 基準日に支給を受ける資格があるか | `kimatsu_kinben.period.eligible` |
| 在職期間の日数（30 日 = 1 か月に換算した日数。0〜180） | `kimatsu_kinben.period.days` |
| 期末手当の在職期間別割合（%） | `kimatsu_kinben.ratio.kimatsu` |
| 勤勉手当の期間率（%） | `kimatsu_kinben.ratio.kinben_period` |
| 職務段階別加算の割合（%）（行政職俸給表（一）） | `kimatsu_kinben.ratio.shokumu_pct` |
| 管理職加算の割合（%） | `kimatsu_kinben.ratio.kanri_pct` |
| 期末手当基礎額・勤勉手当基礎額 | `kimatsu_kinben.base.amount` |
| 期末手当の額 | `kimatsu_kinben.amount.kimatsu` |
| 勤勉手当の額 | `kimatsu_kinben.amount.kinben` |
| 支給割合の表の引き当て（%） | `kimatsu_kinben.rate.lookup` |

### 共済の掛金（`kyousai`）

| 日本語名 | 関数名 |
|---|---|
| 標準報酬の等級（短期給付等事務用・50 等級） | `kyousai.grade.short` |
| 標準報酬の等級（退職等年金給付・厚生年金用・32 等級） | `kyousai.grade.pension` |
| 標準期末手当等の額 | `kyousai.bonus.standard` |
| 掛金 1 項目の額 | `kyousai.premium.amount` |
| 月例給からの掛金（項目ごと） | `kyousai.premium.monthly` |
| 期末手当等からの掛金（項目ごと） | `kyousai.premium.bonus` |
| 組合の掛金率（千分率）の令和 8 年度の値 | `kyousai.rate.preset` |
| 給与からの控除を順に当てはめる | `kyousai.deduct.sequence` |
| 控除のあとの手取り額 | `kyousai.deduct.net` |
| 定時決定（7 月 1 日の前 3 か月の報酬の平均から標準報酬を決める） | `kyousai.teiji.decide` |
| 介護掛金の対象（介護保険の第 2 号被保険者）の月か | `kyousai.kaigo.applicable` |

### 退職手当（`taishoku_teate`）

| 日本語名 | 関数名 |
|---|---|
| 退職手当の勤続期間の月数 | `taishoku_teate.service.months` |
| 勤続年数（支給率の表の引き当てに使う年数） | `taishoku_teate.service.years` |
| 退職手当の支給率（退職日俸給月額の何か月分。調整率 83.7/100 を乗じた後） | `taishoku_teate.rate.lookup` |
| 退職手当の基本額 | `taishoku_teate.basic.amount` |
| 第 5 条該当者の最低保障額 | `taishoku_teate.basic.min_guarantee` |
| 調整額の職員の区分（行政職俸給表（一）。平成 18 年 4 月以降の期間） | `taishoku_teate.chosei.group_gyosei1` |
| 調整額の職員の区分（指定職俸給表） | `taishoku_teate.chosei.group_shitei` |
| 調整月額 | `taishoku_teate.chosei.month_amount` |
| 退職手当の調整額 | `taishoku_teate.chosei.amount` |
| 定年前早期退職特例の割増後の俸給月額 | `taishoku_teate.early.salary` |
| 若年定年退職者給付金の係数 | `taishoku_teate.jakunen.coef` |
| 若年定年退職者給付金の率 | `taishoku_teate.jakunen.rate` |
| 若年定年退職者給付金（第 1 回・第 2 回） | `taishoku_teate.jakunen.amount` |
| 若年定年退職者給付金の所得調整の下限額・上限額 | `taishoku_teate.jakunen.limits` |
| 任期満了金の日数 | `taishoku_teate.ninki.days` |
| 任期制自衛官の任期満了金（退職手当の特例） | `taishoku_teate.ninki.amount` |
| 消防団員の退職報償金の勤務年数の基礎となる月数 | `taishoku_teate.shoubou.service_months` |
| 消防団員の退職報償金 | `taishoku_teate.shoubou.hoshokin` |
| 首長・副首長・教育長の在職月数 | `taishoku_teate.choshu.months` |
| 首長・副首長・教育長の任期ごとの退職手当 | `taishoku_teate.choshu.amount` |

### 特別職（`tokubetsushoku`）

| 日本語名 | 関数名 |
|---|---|
| 議員・首長・副首長・教育長の期末手当 | `tokubetsushoku.kimatsu.amount` |
| 議員・委員などの費用弁償 | `tokubetsushoku.expense.benshou` |
| 報酬・給料の減額の条例を当てはめた額 | `tokubetsushoku.reduction.apply` |
| 議員・首長の任期満了日（任期 4 年） | `tokubetsushoku.term.end_date` |
| 選挙の期日の告示（公示）をする最も遅い日 | `tokubetsushoku.election.notice_latest` |
| 選挙を行わなければならない最後の日 | `tokubetsushoku.election.deadline` |
| 会計年度任用職員の時間額（給料表の月額から換算） | `tokubetsushoku.kaikei.hourly` |
| 期末手当・勤勉手当の支給の対象の目安 | `tokubetsushoku.kaikei.eligible` |
| 選挙長・投票管理者・立会人などの費用弁償の国の基準額（1 日あたり） | `tokubetsushoku.senkyo.kijun` |
| 消防団員の報酬の国の標準額 | `tokubetsushoku.dan.kijun` |
| 消防団員の報酬の合計 | `tokubetsushoku.dan.pay` |

### 地方税（`chihouzei`）

| 日本語名 | 関数名 |
|---|---|
| 課税標準額を千円未満切り捨てにする | `chihouzei.round.base` |
| 税額（確定金額）を百円未満切り捨てにする | `chihouzei.round.tax` |
| 併せて徴収する税を合算して百円未満切り捨てにする | `chihouzei.round.combined` |
| 年税額を期に分ける（端数を第 1 期に寄せる） | `chihouzei.installments.split` |
| 森林環境税の年額 | `chihouzei.resident.forest_tax` |
| 調整控除額を求める（市町村民税分・道府県民税分） | `chihouzei.resident.adjustment` |
| 寄附金税額控除の基本控除額を求める | `chihouzei.resident.donation_basic` |
| ふるさと納税の特例控除額を求める | `chihouzei.resident.furusato_special` |
| 所得割・均等割・森林環境税を合算して税額を求める | `chihouzei.resident.levy` |
| 住宅用地の課税標準を求める | `chihouzei.kotei.residential_base` |
| 新築住宅の固定資産税の減額後の税額を求める | `chihouzei.kotei.new_house` |
| 免税点に満たないか調べる | `chihouzei.kotei.exempt` |
| 軽自動車税（種別割）の年額を求める | `chihouzei.kei.vehicle_tax` |
| 延滞金の割合を求める（暦年） | `chihouzei.delay.rate` |
| 延滞金の額を求める | `chihouzei.delay.amount` |
| 納期限が休日のときの実際の期限を求める | `chihouzei.due.effective` |

### 国民健康保険（`kokuho`）

| 日本語名 | 関数名 |
|---|---|
| 国民健康保険税の賦課限度額を求める | `kokuho.limit.amount` |
| 課税額を賦課限度額で頭打ちにする | `kokuho.limit.apply` |
| 7・5・2 割軽減の割合を判定する | `kokuho.reduction.level` |
| 未就学児の均等割の軽減の対象か調べる | `kokuho.child.eligible` |
| 1 つの課税額（基礎・支援金等・介護納付金・子ども）を算定する | `kokuho.assess.category` |
| 介護保険料の段階（標準 13 段階）を判定する | `kokuho.kaigo.stage` |
| 介護保険料の年額を求める | `kokuho.kaigo.premium` |
| 後期高齢者医療の基礎賦課額の賦課限度額（国の上限）を求める | `kokuho.kouki.limit` |

### 福祉（`fukushi`）

| 日本語名 | 関数名 |
|---|---|
| 児童手当の年齢の区分を調べる | `fukushi.jidou.age_class` |
| 児童手当の月額を求める | `fukushi.jidou.amount` |
| 児童手当が支払われる月を求める | `fukushi.jidou.payment_month` |
| 児童扶養手当の月額を求める | `fukushi.fuyou.amount` |
| 所得に加える養育費の額を求める | `fukushi.fuyou.deemed_support` |
| 保育料の階層を判定する | `fukushi.hoiku.tier` |
| 保育料の月額を引く | `fukushi.hoiku.fee` |
| 保育の年齢区分（4 月 1 日現在の満年齢）を求める | `fukushi.hoiku.age_class` |
| 区分支給限度基準額に対する利用の状況を求める | `fukushi.kaigo.limit_status` |

### 行政手続（`gyousei`）

| 日本語名 | 関数名 |
|---|---|
| 開示決定等の期限を求める | `gyousei.disclosure.deadline` |
| 不服申立ての期間の末日を求める | `gyousei.appeal.deadline` |
| 満 n 歳に達する日を求める | `gyousei.suffrage.reach_date` |
| 年齢満 18 年以上か調べる（選挙権の年齢） | `gyousei.suffrage.age_met` |
| 引き続き 3 か月以上住所を有する要件を満たす最初の日を求める | `gyousei.suffrage.residency_date` |
| 地方選挙の選挙権があるか調べる | `gyousei.suffrage.local_right` |
| 次の文書番号を求める | `gyousei.docno.next` |
| 文書番号を書く（○○第 123 号） | `gyousei.docno.format` |

### 収納（`shuunou`）

| 日本語名 | 関数名 |
|---|---|
| バーコードの全体チェックデジットを求める | `shuunou.cvs.check_digit` |
| 44 桁のバーコード情報を作る | `shuunou.cvs.build` |
| 44 桁のバーコード情報が正しいか調べる | `shuunou.cvs.verify` |
| 44 桁のバーコード情報を分解する | `shuunou.cvs.parse` |
| ペイジーの番号の形式を調べて整える | `shuunou.payeasy.normalize` |
| eL-QR の CRC（10 進 5 桁）を求める | `shuunou.elqr.crc` |
| 83 桁情報を 15 項目に分ける | `shuunou.elqr.info83_split` |
| eL-QR の文字列（TLV）を作る | `shuunou.elqr.build` |
| eL-QR の文字列を読む | `shuunou.elqr.parse` |
| 口座振替のファイル（依頼・結果）を作る | `shuunou.koufuri.write` |
| 口座振替のファイルを読む | `shuunou.koufuri.read` |
| 振替結果コードの名前を求める | `shuunou.koufuri.result_name` |
| 振替結果の名前からコードを求める | `shuunou.koufuri.result_code` |

## 商取引パック <a id="commerce"></a>

在庫・決済・通販・予約。

関数 103 個。

### 在庫（`zaiko`）

| 日本語名 | 関数名 |
|---|---|
| 期末の在庫数量を求める | `zaiko.cost.ending_qty` |
| 期末の在庫の評価額を求める | `zaiko.cost.ending_value` |
| 払出原価（売上原価）を求める | `zaiko.cost.cogs` |
| 払出ごとの原価の一覧を求める | `zaiko.cost.issue_costs` |
| 単価（金額÷数量）を求める | `zaiko.cost.unit_price` |
| ロットの使う順を求める | `zaiko.allocate.lot_order` |
| 引き当てられる数量を求める | `zaiko.allocate.available` |
| 受注にロットを引き当てる | `zaiko.allocate.allocate` |
| 受注ごとの引当数と欠品を求める | `zaiko.allocate.shortage` |
| 納品期限・販売期限の日を求める | `zaiko.shelf.limit_date` |
| 期限の日までに間に合うか調べる | `zaiko.shelf.within_limit` |
| 納品・販売の段階を判定する | `zaiko.shelf.stage` |
| 賞味期限の年月表示を求める | `zaiko.shelf.display_ym` |
| 年月の末日を求める | `zaiko.shelf.ym_end_date` |
| ケース・ボール・バラをバラの合計にする | `zaiko.unit.to_bara` |
| バラの合計をケース・ボール・バラに分ける | `zaiko.unit.from_bara` |
| バラの数をケース数にする | `zaiko.unit.order_cases` |
| 日ごとの需要の標準偏差を求める | `zaiko.reorder.stddev` |
| 安全在庫を求める | `zaiko.reorder.safety_stock` |
| 発注点を求める | `zaiko.reorder.reorder_point` |
| 経済的発注量を求める | `zaiko.reorder.eoq` |
| 補充量を求める | `zaiko.reorder.replenish` |
| 日ごとの在庫の推移を求める | `zaiko.flow.daily` |
| 在庫の回転率を求める | `zaiko.flow.turnover_rate` |
| 在庫の回転日数を求める | `zaiko.flow.turnover_days` |
| 棚卸の差異を求める | `zaiko.flow.count_variance` |

### 決済（`kessai`）

| 日本語名 | 関数名 |
|---|---|
| カード番号からブランドを判定する（目安） | `kessai.card.brand` |
| ブランド判定の範囲の表を返す | `kessai.card.ranges` |
| カード番号を検査する | `kessai.card.check_number` |
| 有効期限（MM/YY）の形を検査する | `kessai.card.expiry_check` |
| 有効期限の最終日を求める | `kessai.card.expiry_last_day` |
| 有効期限が切れているか調べる | `kessai.card.is_expired` |
| セキュリティコードの桁数 | `kessai.card.cvc_length` |
| セキュリティコードの桁を検査する | `kessai.card.cvc_valid` |
| カード番号を伏せ字にする | `kessai.card.mask` |
| 決済手数料を求める（率＋固定） | `kessai.fee.fee` |
| 手数料を引いた入金額を求める | `kessai.fee.net` |
| 手取りから請求額を逆算する | `kessai.fee.gross_for_net` |
| 手数料率の表から手数料を求める | `kessai.fee.by_table` |
| 分割払いの実質年率を求める（別表第一 第一号） | `kessai.install.annual_rate` |
| 均等払いの実質年率を求める | `kessai.install.annual_rate_equal` |
| 総額を均等に分ける | `kessai.install.equal_payments` |
| 実質年率から手数料を逆算する | `kessai.install.fee_from_rate` |
| 実質年率を 0.1% の単位にする | `kessai.install.round_rate` |
| 100 円あたりの手数料額から手数料を求める | `kessai.install.fee_per100` |
| リボ払いの実質年率を求める（別表第一 第三号） | `kessai.install.revolving_rate` |
| リボ払いの返済予定を作る | `kessai.install.revolving_table` |
| 返金額を税率ごとの金額に按分する | `kessai.refund.allocate` |
| 部分返金の税込・本体・消費税を税率ごとに求める | `kessai.refund.partial` |
| 売上の締め日を求める | `kessai.settle.close_date` |
| 売上の入金日を求める（締めと支払いのサイクル） | `kessai.settle.pay_date` |
| 売上日から n 営業日後を求める | `kessai.settle.pay_date_bd` |
| 締めの時刻を過ぎた売上を翌日に回す | `kessai.settle.cutoff_date` |

### 通販（`tsuhan`）

| 日本語名 | 関数名 |
|---|---|
| 都道府県から配送の区分を求める | `tsuhan.ship.region_of` |
| 送料表から送料を求める | `tsuhan.ship.fee` |
| 区分ごとの所要日数を引く | `tsuhan.ship.lead_days` |
| 送料無料の境目を判定して送料を返す | `tsuhan.ship.free_fee` |
| 代引き手数料を求める | `tsuhan.ship.cod_fee` |
| お届け予定日を求める | `tsuhan.ship.delivery_date` |
| 選べる配達の時間帯を返す | `tsuhan.ship.slots_available` |
| 付与するポイントを求める | `tsuhan.point.earn` |
| 明細のポイントを合計する | `tsuhan.point.earn_lines` |
| ポイントの最後に使える日を求める | `tsuhan.point.expiry` |
| ポイントを期限の近い順に使う | `tsuhan.point.use_order` |
| 使えるポイントの合計を求める | `tsuhan.point.balance` |
| クーポンの値引き額を求める | `tsuhan.coupon.discount` |
| 複数のクーポンを順に適用する | `tsuhan.coupon.apply_all` |
| クーポンの対象になる金額を合計する | `tsuhan.coupon.target_amount` |
| まとめ買いの割引後の金額を求める | `tsuhan.discount.bulk` |
| セット割引の値引き額を求める | `tsuhan.discount.set_discount` |
| 値引きを明細に按分する | `tsuhan.discount.allocate` |
| 返品を受け付ける最後の日を求める | `tsuhan.return.deadline` |
| 返品の申し出が期限内か判定する | `tsuhan.return.is_allowed` |
| 定期購入の n 回目の日を求める | `tsuhan.subscribe.next_date` |
| 定期購入の n 回目の金額を求める | `tsuhan.subscribe.amount` |
| 定期購入の総額を求める | `tsuhan.subscribe.total` |
| 足りない表示項目を返す | `tsuhan.subscribe.missing_items` |
| 注文番号を作る | `tsuhan.order.number` |
| 注文番号から連番を取り出す | `tsuhan.order.parse_seq` |
| 次の連番を求める | `tsuhan.order.next_seq` |

### 予約（`yoyaku`）

| 日本語名 | 関数名 |
|---|---|
| 予約できる枠の一覧を作る | `yoyaku.slot.list` |
| 枠の空きの数を求める | `yoyaku.slot.remaining` |
| 枠ごとの空きの数の一覧を作る | `yoyaku.slot.availability` |
| 重なる予約を見つける | `yoyaku.slot.conflicts` |
| 連続した枠を確保する | `yoyaku.slot.find_run` |
| 繰り返しの予約の日付の一覧を作る | `yoyaku.slot.recurrence` |
| キャンセル待ちの繰り上げの順を求める | `yoyaku.slot.waitlist_promote` |
| 受付・キャンセルの締め切りを求める | `yoyaku.cancel.deadline` |
| まだ受け付けているか調べる | `yoyaku.cancel.is_open` |
| キャンセル料の率を求める | `yoyaku.cancel.tier_rate` |
| キャンセル料を求める | `yoyaku.cancel.fee` |
| 単位時間ごとの料金を求める | `yoyaku.fee.blocks` |
| 延長料金を求める | `yoyaku.fee.extension` |
| 時間帯・曜日・祝日の料金を求める | `yoyaku.fee.timed` |
| 人数・年齢ごとの料金を求める | `yoyaku.fee.by_age` |
| 泊数を求める | `yoyaku.stay.nights` |
| 休前日か調べる | `yoyaku.stay.is_eve` |
| 泊ごとの宿泊料金を求める | `yoyaku.stay.night_prices` |
| 宿泊税の課税の元になる宿泊料金を求める | `yoyaku.tax.base` |
| 宿泊税を求める（1 人 1 泊） | `yoyaku.tax.lodging` |
| 宿泊税を求める（複数泊・複数人） | `yoyaku.tax.lodging_stay` |
| 税率の表が正しいか確かめる | `yoyaku.tax.check_rules` |
| 入湯税を求める | `yoyaku.tax.bath` |

## 給与・労務パック <a id="payroll"></a>

勤怠の集計と、社会保険の計算。

関数 51 個。

### 勤怠（`kintai`）

| 日本語名 | 関数名 |
|---|---|
| 休憩を除いた実労働の分を求める | `kintai.work.net_minutes` |
| 深夜労働の分を求める | `kintai.work.night_minutes` |
| 1 日の勤務を所定内・法定内残業・法定外残業・休日・深夜に分ける | `kintai.work.split_day` |
| 始業・終業の打刻を単位で丸める（別々に） | `kintai.work.round_clock` |
| 法定の休憩の長さを求める | `kintai.work.break_required` |
| 休憩が法定を満たすか検査する | `kintai.work.break_check` |
| 時間外の上限（36 協定）を検査する | `kintai.limit.check_36` |
| 変形労働時間・フレックスの法定労働時間の総枠を求める | `kintai.limit.variable_frame` |
| 賃金から 1 時間あたりの額を求める | `kintai.pay.hourly_wage` |
| 割増率（法定の最低）を求める | `kintai.pay.premium_rate` |
| 割増賃金を求める | `kintai.pay.premium_pay` |
| 年次有給休暇の付与日数を求める | `kintai.leave.days` |
| 年次有給休暇の付与日（n 回目）を求める | `kintai.leave.grant_date` |
| 年休の出勤率（8 割）を満たすか調べる | `kintai.leave.eligible` |

### 社会保険・給与計算（`shaho`）

| 日本語名 | 関数名 |
|---|---|
| 報酬月額から等級を求める | `shaho.grade.of` |
| 報酬月額から標準報酬月額を求める | `shaho.grade.standard` |
| 等級から標準報酬月額を求める | `shaho.grade.amount` |
| 等級の報酬月額の範囲を求める | `shaho.grade.bounds` |
| 標準報酬月額の等級差を求める（随時改定の 2 等級差の判定） | `shaho.grade.diff` |
| 健康保険の等級から厚生年金の等級を求める | `shaho.grade.to_nenkin` |
| 協会けんぽの健康保険料率（都道府県別） | `shaho.rate.kenpo` |
| 介護保険料率 | `shaho.rate.kaigo` |
| 子ども・子育て支援金率 | `shaho.rate.shien` |
| 厚生年金保険料率 | `shaho.rate.nenkin` |
| 子ども・子育て拠出金率（事業主全額） | `shaho.rate.kyoshutsu` |
| 雇用保険料率（令和 8 年度） | `shaho.rate.koyo` |
| 保険料を折半して端数処理する | `shaho.premium.split` |
| 健康保険・介護・支援金の保険料（月額） | `shaho.premium.kenpo` |
| 厚生年金保険料（月額） | `shaho.premium.nenkin` |
| 子ども・子育て拠出金（事業主全額） | `shaho.premium.kyoshutsu` |
| 雇用保険料の労働者負担 | `shaho.premium.koyo` |
| 賞与の健康保険・介護・支援金の保険料 | `shaho.premium.kenpo_bonus` |
| 賞与の厚生年金保険料 | `shaho.premium.nenkin_bonus` |
| 標準賞与額を求める（上限を超えた分は 0） | `shaho.bonus.standard` |
| 源泉徴収税額（月額表 甲欄） | `shaho.tax.monthly` |
| 源泉徴収税額（月額表 乙欄） | `shaho.tax.monthly_otsu` |
| 源泉徴収税額（日額表 甲欄） | `shaho.tax.daily` |
| 源泉徴収税額（日額表 乙欄） | `shaho.tax.daily_otsu` |
| 源泉徴収税額（日額表 丙欄） | `shaho.tax.daily_hei` |
| 賞与の源泉徴収税額（算出率の表） | `shaho.tax.bonus` |
| 源泉徴収税額（電算機計算の特例。月額表の甲欄） | `shaho.tax.denshi` |
| 扶養親族等の数を数える | `shaho.tax.dependents` |
| 住民税の特別徴収の月割りを求める | `shaho.jumin.schedule` |
| 1 時間あたりの賃金を求める | `shaho.wage.hourly` |
| 時間外などの月合計の時間数を丸める | `shaho.wage.hours_round` |
| 割増率（%）を求める | `shaho.wage.premium_rate` |
| 割増賃金（割増の部分）を求める | `shaho.wage.premium_pay` |
| 平均賃金の算定期間を求める | `shaho.avgwage.period` |
| 平均賃金を求める（最低保障つき） | `shaho.avgwage.calc` |
| 年次有給休暇の付与日数 | `shaho.leave.annual_days` |
| 年 5 日の取得義務の日数 | `shaho.leave.must_take` |

## 税・法律・医療・金融パック <a id="legal"></a>

税金・法律（相続・時効など）・医療（診療報酬など）・金融（利息・ローン）・複利積立。

関数 48 個。

### 税金（`tax`）

| 日本語名 | 関数名 |
|---|---|
| 所得税額を求める（速算表） | `tax.income_tax.income_tax` |
| 復興特別所得税額を求める | `tax.income_tax.reconstruction_tax` |
| 報酬・料金の源泉徴収税額を求める | `tax.income_tax.withholding_on_remuneration` |
| 勤続年数を求める | `tax.retirement_income.service_years` |
| 退職所得控除額を求める | `tax.retirement_income.deduction` |
| 退職所得（課税退職所得金額）を求める | `tax.retirement_income.taxable_income` |
| 退職所得の源泉徴収税額を求める | `tax.retirement_income.withholding` |
| 贈与税額を求める（暦年課税） | `tax.gift_tax.gift_tax` |
| 延滞税を求める | `tax.late_tax.late_tax` |
| 印紙税額を求める | `tax.stamp_tax.stamp_tax` |
| 簡易課税のみなし仕入率（%）を調べる | `tax.simplified_tax.deemed_purchase_rate` |

### 法律（`law`）

| 日本語名 | 関数名 |
|---|---|
| 期間の満了日を求める（民法 138〜143 条） | `law.period.end` |
| n 日前までの最終日を求める | `law.period.deadline_before` |
| 法定相続分を求める | `law.inheritance.legal_shares` |
| 遺留分を求める | `law.inheritance.reserved_shares` |
| 法定利率を調べる（0.01% 単位） | `law.interest.legal_rate` |
| 利息・遅延損害金を求める | `law.interest.interest` |
| 利息制限法の利息の上限（0.01% 単位） | `law.interest.max_interest_rate` |
| 利息制限法の遅延損害金の上限（0.01% 単位） | `law.interest.max_delay_rate` |
| クーリング・オフの最終日を求める | `law.deadlines.cooling_off_deadline` |
| 製造委託等代金の支払期日の最終日を求める | `law.deadlines.subcontract_payment_deadline` |
| 訴え提起の手数料を求める | `law.court_fee.suit_fee` |
| 支払督促の手数料を求める | `law.court_fee.payment_order_fee` |

### 医療（`medical`）

| 日本語名 | 関数名 |
|---|---|
| 窓口の自己負担割合（%）を求める | `medical.copayment.ratio` |
| 窓口負担額を求める | `medical.copayment.copay` |
| 高額療養費の自己負担限度額を求める | `medical.high_cost_medical.limit` |
| 70 歳以上の外来（個人ごと）の月額限度額を求める | `medical.high_cost_medical.outpatient_limit` |
| 年間上限額を求める | `medical.high_cost_medical.annual_limit` |
| 医療機関コードの検証番号を計算する | `medical.medical_codes.facility_check_digit` |
| 医療機関コード（都道府県＋7 桁）として正しいか調べる | `medical.medical_codes.is_valid_facility_code` |
| 医療機関コード（10 桁）として正しいか調べる | `medical.medical_codes.is_valid_facility_code10` |
| 公費負担者番号（8 桁）として正しいか調べる | `medical.medical_codes.is_valid_public_expense_number` |
| 公費負担医療の受給者番号（7 桁）として正しいか調べる | `medical.medical_codes.is_valid_recipient_number` |

### 金融（`finance`）

| 日本語名 | 関数名 |
|---|---|
| 預金利息の国税（所得税＋復興特別所得税）を求める | `finance.deposit_tax.national_tax` |
| 預金利息の住民税（利子割）を求める | `finance.deposit_tax.local_tax` |
| 預金利息の手取りを求める | `finance.deposit_tax.net` |
| 日割り利息を求める | `finance.daily_interest.interest` |
| 元金均等返済の返済予定表を作る | `finance.loan.equal_principal` |
| 元利均等返済の毎月の返済額を求める | `finance.loan.annuity_payment` |
| 元利均等返済の返済予定表を作る | `finance.loan.annuity` |

### 複利・積立（`compound`）

| 日本語名 | 関数名 |
|---|---|
| 複利の元利合計を求める | `compound.interest.total` |
| 実質年利を求める | `compound.interest.effective_rate` |
| 将来の額の現在価値を求める | `compound.interest.present_value` |
| 預金の複利（税引後）の満期の受取額を求める | `compound.deposit.summary` |
| 預金の複利の期ごとの明細を作る | `compound.deposit.table` |
| 積立の満期額を求める | `compound.saving.future_value` |
| 目標額に届く毎期の積立額を逆算する | `compound.saving.required_payment` |
| 積立の期ごとの明細を作る | `compound.saving.table` |

## 専門の小物パック <a id="extras"></a>

旧暦・暦注、単位換算、金種計算、部品表（BOM）。

関数 32 個。

### 旧暦・六曜（`koyomi`）

| 日本語名 | 関数名 |
|---|---|
| 旧暦の年・月・閏・日を調べる | `dates.koyomi.lunar_date` |
| 六曜を調べる | `dates.koyomi.rokuyo` |
| 旧暦の月の名前を作る | `dates.koyomi.lunar_month_name` |
| その日の二十四節気を調べる | `dates.koyomi.solar_term` |
| 1 年の二十四節気の一覧 | `dates.koyomi.solar_terms_of_year` |
| 1 年の雑節の一覧 | `dates.koyomi.zassetsu_of_year` |

### 単位（`units`）

| 日本語名 | 関数名 |
|---|---|
| 坪を平方メートルにする | `units.area.tsubo_to_sqm` |
| 平方メートルを坪にする | `units.area.sqm_to_tsubo` |
| 尺をセンチメートルにする | `units.length.shaku_to_cm` |
| センチメートルを尺にする | `units.length.cm_to_shaku` |
| 貫をキログラムにする | `units.mass.kan_to_kg` |
| キログラムを貫にする | `units.mass.kg_to_kan` |
| 升をリットルにする | `units.volume.sho_to_liter` |
| リットルを升にする | `units.volume.liter_to_sho` |
| 畳を平方メートルにする | `units.area.jo_to_sqm` |
| 平方メートルを畳にする | `units.area.sqm_to_jo` |
| 広告で表示してよい最大の畳数 | `units.area.listing_jo` |

### 金種（`kinshu`）

| 日本語名 | 関数名 |
|---|---|
| 金額を金種ごとの枚数にする | `kinshu.count.calc` |
| 手持ちの枚数の範囲で金種に分ける | `kinshu.count.calc_limited` |
| 金種ごとの枚数から合計を求める（検算） | `kinshu.count.total` |
| 釣り銭の金種 | `kinshu.count.change` |
| 給与の金種表 | `kinshu.count.payroll` |
| 標準の金種の一覧 | `kinshu.denoms.standard` |

### 部品表（`bom`）

| 日本語名 | 関数名 |
|---|---|
| 部品表を展開する（全部品の必要数） | `bom.bom.explode` |
| 部品表を階層のまま展開する | `bom.bom.explode_tree` |
| 逆展開（この部品を使う製品） | `bom.bom.where_used` |
| 部品表に循環があるか | `bom.bom.has_cycle` |
| 循環に含まれる品目 | `bom.bom.cycle_members` |
| 最上位の品目（製品） | `bom.bom.roots` |
| 末端の品目（購入品） | `bom.bom.leaves` |
| ローレベルコード | `bom.bom.low_level_codes` |
| 原価の積み上げ | `bom.bom.cost_rollup` |
