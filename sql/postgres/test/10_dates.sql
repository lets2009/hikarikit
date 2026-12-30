-- tools/sql/gen_postgres.py で生成。手で編集しない。
\o /dev/null
select uf_test.chk('wareki', '明治6年1月1日', $uf$(hikarikit.dates_wareki_format(date '1873-01-01', 0))$uf$);
select uf_test.chk('wareki', '明治6年1月1日', $uf$(hikarikit.dates_wareki_format(date '1873-01-01', 1))$uf$);
select uf_test.chk('wareki', 'M6.1.1', $uf$(hikarikit.dates_wareki_format(date '1873-01-01', 2))$uf$);
select uf_test.chk('wareki', 'M06.01.01', $uf$(hikarikit.dates_wareki_format(date '1873-01-01', 3))$uf$);
select uf_test.chk('wareki', '明治45年7月29日', $uf$(hikarikit.dates_wareki_format(date '1912-07-29', 0))$uf$);
select uf_test.chk('wareki', '明治45年7月29日', $uf$(hikarikit.dates_wareki_format(date '1912-07-29', 1))$uf$);
select uf_test.chk('wareki', 'M45.7.29', $uf$(hikarikit.dates_wareki_format(date '1912-07-29', 2))$uf$);
select uf_test.chk('wareki', 'M45.07.29', $uf$(hikarikit.dates_wareki_format(date '1912-07-29', 3))$uf$);
select uf_test.chk('wareki', '大正元年7月30日', $uf$(hikarikit.dates_wareki_format(date '1912-07-30', 0))$uf$);
select uf_test.chk('wareki', '大正1年7月30日', $uf$(hikarikit.dates_wareki_format(date '1912-07-30', 1))$uf$);
select uf_test.chk('wareki', 'T1.7.30', $uf$(hikarikit.dates_wareki_format(date '1912-07-30', 2))$uf$);
select uf_test.chk('wareki', 'T01.07.30', $uf$(hikarikit.dates_wareki_format(date '1912-07-30', 3))$uf$);
select uf_test.chk('wareki', '大正15年12月24日', $uf$(hikarikit.dates_wareki_format(date '1926-12-24', 0))$uf$);
select uf_test.chk('wareki', '大正15年12月24日', $uf$(hikarikit.dates_wareki_format(date '1926-12-24', 1))$uf$);
select uf_test.chk('wareki', 'T15.12.24', $uf$(hikarikit.dates_wareki_format(date '1926-12-24', 2))$uf$);
select uf_test.chk('wareki', 'T15.12.24', $uf$(hikarikit.dates_wareki_format(date '1926-12-24', 3))$uf$);
select uf_test.chk('wareki', '昭和元年12月25日', $uf$(hikarikit.dates_wareki_format(date '1926-12-25', 0))$uf$);
select uf_test.chk('wareki', '昭和1年12月25日', $uf$(hikarikit.dates_wareki_format(date '1926-12-25', 1))$uf$);
select uf_test.chk('wareki', 'S1.12.25', $uf$(hikarikit.dates_wareki_format(date '1926-12-25', 2))$uf$);
select uf_test.chk('wareki', 'S01.12.25', $uf$(hikarikit.dates_wareki_format(date '1926-12-25', 3))$uf$);
select uf_test.chk('wareki', '昭和2年1月1日', $uf$(hikarikit.dates_wareki_format(date '1927-01-01', 0))$uf$);
select uf_test.chk('wareki', '昭和2年1月1日', $uf$(hikarikit.dates_wareki_format(date '1927-01-01', 1))$uf$);
select uf_test.chk('wareki', 'S2.1.1', $uf$(hikarikit.dates_wareki_format(date '1927-01-01', 2))$uf$);
select uf_test.chk('wareki', 'S02.01.01', $uf$(hikarikit.dates_wareki_format(date '1927-01-01', 3))$uf$);
select uf_test.chk('wareki', '昭和64年1月7日', $uf$(hikarikit.dates_wareki_format(date '1989-01-07', 0))$uf$);
select uf_test.chk('wareki', '昭和64年1月7日', $uf$(hikarikit.dates_wareki_format(date '1989-01-07', 1))$uf$);
select uf_test.chk('wareki', 'S64.1.7', $uf$(hikarikit.dates_wareki_format(date '1989-01-07', 2))$uf$);
select uf_test.chk('wareki', 'S64.01.07', $uf$(hikarikit.dates_wareki_format(date '1989-01-07', 3))$uf$);
select uf_test.chk('wareki', '平成元年1月8日', $uf$(hikarikit.dates_wareki_format(date '1989-01-08', 0))$uf$);
select uf_test.chk('wareki', '平成1年1月8日', $uf$(hikarikit.dates_wareki_format(date '1989-01-08', 1))$uf$);
select uf_test.chk('wareki', 'H1.1.8', $uf$(hikarikit.dates_wareki_format(date '1989-01-08', 2))$uf$);
select uf_test.chk('wareki', 'H01.01.08', $uf$(hikarikit.dates_wareki_format(date '1989-01-08', 3))$uf$);
select uf_test.chk('wareki', '平成12年2月29日', $uf$(hikarikit.dates_wareki_format(date '2000-02-29', 0))$uf$);
select uf_test.chk('wareki', '平成12年2月29日', $uf$(hikarikit.dates_wareki_format(date '2000-02-29', 1))$uf$);
select uf_test.chk('wareki', 'H12.2.29', $uf$(hikarikit.dates_wareki_format(date '2000-02-29', 2))$uf$);
select uf_test.chk('wareki', 'H12.02.29', $uf$(hikarikit.dates_wareki_format(date '2000-02-29', 3))$uf$);
select uf_test.chk('wareki', '平成31年4月30日', $uf$(hikarikit.dates_wareki_format(date '2019-04-30', 0))$uf$);
select uf_test.chk('wareki', '平成31年4月30日', $uf$(hikarikit.dates_wareki_format(date '2019-04-30', 1))$uf$);
select uf_test.chk('wareki', 'H31.4.30', $uf$(hikarikit.dates_wareki_format(date '2019-04-30', 2))$uf$);
select uf_test.chk('wareki', 'H31.04.30', $uf$(hikarikit.dates_wareki_format(date '2019-04-30', 3))$uf$);
select uf_test.chk('wareki', '令和元年5月1日', $uf$(hikarikit.dates_wareki_format(date '2019-05-01', 0))$uf$);
select uf_test.chk('wareki', '令和1年5月1日', $uf$(hikarikit.dates_wareki_format(date '2019-05-01', 1))$uf$);
select uf_test.chk('wareki', 'R1.5.1', $uf$(hikarikit.dates_wareki_format(date '2019-05-01', 2))$uf$);
select uf_test.chk('wareki', 'R01.05.01', $uf$(hikarikit.dates_wareki_format(date '2019-05-01', 3))$uf$);
select uf_test.chk('wareki', '令和元年12月31日', $uf$(hikarikit.dates_wareki_format(date '2019-12-31', 0))$uf$);
select uf_test.chk('wareki', '令和1年12月31日', $uf$(hikarikit.dates_wareki_format(date '2019-12-31', 1))$uf$);
select uf_test.chk('wareki', 'R1.12.31', $uf$(hikarikit.dates_wareki_format(date '2019-12-31', 2))$uf$);
select uf_test.chk('wareki', 'R01.12.31', $uf$(hikarikit.dates_wareki_format(date '2019-12-31', 3))$uf$);
select uf_test.chk('wareki', '令和2年1月1日', $uf$(hikarikit.dates_wareki_format(date '2020-01-01', 0))$uf$);
select uf_test.chk('wareki', '令和2年1月1日', $uf$(hikarikit.dates_wareki_format(date '2020-01-01', 1))$uf$);
select uf_test.chk('wareki', 'R2.1.1', $uf$(hikarikit.dates_wareki_format(date '2020-01-01', 2))$uf$);
select uf_test.chk('wareki', 'R02.01.01', $uf$(hikarikit.dates_wareki_format(date '2020-01-01', 3))$uf$);
select uf_test.chk('wareki', '令和8年12月8日', $uf$(hikarikit.dates_wareki_format(date '2026-12-08', 0))$uf$);
select uf_test.chk('wareki', '令和8年12月8日', $uf$(hikarikit.dates_wareki_format(date '2026-12-08', 1))$uf$);
select uf_test.chk('wareki', 'R8.12.8', $uf$(hikarikit.dates_wareki_format(date '2026-12-08', 2))$uf$);
select uf_test.chk('wareki', 'R08.12.08', $uf$(hikarikit.dates_wareki_format(date '2026-12-08', 3))$uf$);
select uf_test.chk('wareki', '令和100年1月1日', $uf$(hikarikit.dates_wareki_format(date '2118-01-01', 0))$uf$);
select uf_test.chk('wareki', '令和100年1月1日', $uf$(hikarikit.dates_wareki_format(date '2118-01-01', 1))$uf$);
select uf_test.chk('wareki', 'R100.1.1', $uf$(hikarikit.dates_wareki_format(date '2118-01-01', 2))$uf$);
select uf_test.chk('wareki', 'R100.01.01', $uf$(hikarikit.dates_wareki_format(date '2118-01-01', 3))$uf$);
select uf_test.chk('wareki', '!RANGE[HK-DATE-0003]', $uf$(hikarikit.dates_wareki_format(date '1872-12-31', 0))$uf$, '番号まで', array['1872-12-31']);
select uf_test.chk('wareki', '!RANGE[HK-DATE-0003]', $uf$(hikarikit.dates_wareki_format(date '1872-12-31', 1))$uf$, '番号まで', array['1872-12-31']);
select uf_test.chk('wareki', '!RANGE[HK-DATE-0003]', $uf$(hikarikit.dates_wareki_format(date '1872-12-31', 2))$uf$, '番号まで', array['1872-12-31']);
select uf_test.chk('wareki', '!RANGE[HK-DATE-0003]', $uf$(hikarikit.dates_wareki_format(date '1872-12-31', 3))$uf$, '番号まで', array['1872-12-31']);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('令和元年5月1日'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('令和1年5月1日'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('令和 1 年 5 月 1 日'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('R1.5.1'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('r01/05/01'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('R1-5-1'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('令1.5.1'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('Ｒ１．５．１'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('令和元年５月１日'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-04-30', $uf$(hikarikit.dates_wareki_parse('　平成31年4月30日　'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-04-30', $uf$(hikarikit.dates_wareki_parse('H31.4.30'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-04-30', $uf$(hikarikit.dates_wareki_parse('ｈ３１／０４／３０'))::text$uf$);
select uf_test.chk('wareki_parse', '1989-01-07', $uf$(hikarikit.dates_wareki_parse('昭和64年1月7日'))::text$uf$);
select uf_test.chk('wareki_parse', '1989-01-08', $uf$(hikarikit.dates_wareki_parse('平成元年1月8日'))::text$uf$);
select uf_test.chk('wareki_parse', '1926-12-24', $uf$(hikarikit.dates_wareki_parse('大正15年12月24日'))::text$uf$);
select uf_test.chk('wareki_parse', '1912-07-30', $uf$(hikarikit.dates_wareki_parse('T1.7.30'))::text$uf$);
select uf_test.chk('wareki_parse', '1912-07-29', $uf$(hikarikit.dates_wareki_parse('M45.7.29'))::text$uf$);
select uf_test.chk('wareki_parse', '1873-01-01', $uf$(hikarikit.dates_wareki_parse('M6.1.1'))::text$uf$);
select uf_test.chk('wareki_parse', '2026-12-08', $uf$(hikarikit.dates_wareki_parse('令和8年12月8日'))::text$uf$);
select uf_test.chk('wareki_parse', '!INVALID[HK-DATE-0004]', $uf$(hikarikit.dates_wareki_parse('平成31年5月1日'))::text$uf$, '番号まで', array['平成31年5月1日']);
select uf_test.chk('wareki_parse', '!INVALID[HK-DATE-0004]', $uf$(hikarikit.dates_wareki_parse('S64.1.8'))::text$uf$, '番号まで', array['S64.1.8']);
select uf_test.chk('wareki_parse', '!INVALID[HK-DATE-0004]', $uf$(hikarikit.dates_wareki_parse('平成元年1月7日'))::text$uf$, '番号まで', array['平成元年1月7日']);
select uf_test.chk('wareki_parse', '!INVALID[HK-COM-0002]', $uf$(hikarikit.dates_wareki_parse('令和2年2月30日'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!INVALID[HK-COM-0002]', $uf$(hikarikit.dates_wareki_parse('令和2年13月1日'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!INVALID[HK-COM-0002]', $uf$(hikarikit.dates_wareki_parse('令和2年0月1日'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!INVALID[HK-DATE-0005]', $uf$(hikarikit.dates_wareki_parse('令和0年1月1日'))::text$uf$, '番号まで', array['令和0年1月1日']);
select uf_test.chk('wareki_parse', '!RANGE[HK-DATE-0003]', $uf$(hikarikit.dates_wareki_parse('M5.12.31'))::text$uf$, '番号まで', array['M5.12.31']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('2019/5/1'))::text$uf$, '番号まで', array['2019/5/1']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和二年5月1日'))::text$uf$, '番号まで', array['令和二年5月1日']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('R1.5'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('R1年5.1'))::text$uf$, '番号まで', array['R1年5.1']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('R1.5.1日'))::text$uf$, '番号まで', array['R1.5.1日']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('X1.5.1'))::text$uf$, '番号まで', array['X1.5.1']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和元年5月1日です'))::text$uf$, '番号まで', array['令和元年5月1日です']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse(''))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和3x5月1日'))::text$uf$, '番号まで', array['令和3x5月1日']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和12345年5月1日'))::text$uf$, '番号まで', array['令和12345年5月1日']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('R12345.5.1'))::text$uf$, '番号まで', array['R12345.5.1']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和3年5月1x'))::text$uf$, '番号まで', array['令和3年5月1x']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和3.5年1日'))::text$uf$, '番号まで', array['令和3.5年1日']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('R'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('1'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('あ'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和1年月1日'))::text$uf$, '番号まで', array['令和1年月1日']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和1年5月日'))::text$uf$, '番号まで', array['令和1年5月日']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和1年5月1日。'))::text$uf$, '番号まで', array['令和1年5月1日。']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和1年5月1日ﾚ'))::text$uf$, '番号まで', array['令和1年5月1日ﾚ']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和1年5月1日｟'))::text$uf$, '番号まで', array['令和1年5月1日｟']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和1年5月1日＀'))::text$uf$, '番号まで', array['令和1年5月1日＀']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和1年5月1日1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111'))::text$uf$, '番号まで', array['令和1年5月1日1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111１'))::text$uf$, '番号まで', array['1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111１']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('令和1年5月1日１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１'))::text$uf$, '番号まで', array['令和1年5月1日１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１１']);
select uf_test.chk('wareki_parse', '2026-04-01', $uf$(hikarikit.dates_wareki_parse('5080401'))::text$uf$);
select uf_test.chk('wareki_parse', '2026-04-01', $uf$(hikarikit.dates_wareki_parse('５０８０４０１'))::text$uf$);
select uf_test.chk('wareki_parse', '2026-04-01', $uf$(hikarikit.dates_wareki_parse('508 04 01'))::text$uf$);
select uf_test.chk('wareki_parse', '2019-05-01', $uf$(hikarikit.dates_wareki_parse('5010501'))::text$uf$);
select uf_test.chk('wareki_parse', '!INVALID[HK-DATE-0004]', $uf$(hikarikit.dates_wareki_parse('5010430'))::text$uf$, '番号まで', array['5010430']);
select uf_test.chk('wareki_parse', '2019-04-30', $uf$(hikarikit.dates_wareki_parse('4310430'))::text$uf$);
select uf_test.chk('wareki_parse', '!INVALID[HK-DATE-0004]', $uf$(hikarikit.dates_wareki_parse('4310501'))::text$uf$, '番号まで', array['4310501']);
select uf_test.chk('wareki_parse', '1989-01-07', $uf$(hikarikit.dates_wareki_parse('3640107'))::text$uf$);
select uf_test.chk('wareki_parse', '1912-07-30', $uf$(hikarikit.dates_wareki_parse('2010730'))::text$uf$);
select uf_test.chk('wareki_parse', '1912-07-29', $uf$(hikarikit.dates_wareki_parse('1450729'))::text$uf$);
select uf_test.chk('wareki_parse', '1873-01-01', $uf$(hikarikit.dates_wareki_parse('1060101'))::text$uf$);
select uf_test.chk('wareki_parse', '!RANGE[HK-DATE-0003]', $uf$(hikarikit.dates_wareki_parse('1051231'))::text$uf$, '番号まで', array['1051231']);
select uf_test.chk('wareki_parse', '!INVALID[HK-COM-0002]', $uf$(hikarikit.dates_wareki_parse('5080230'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!INVALID[HK-COM-0002]', $uf$(hikarikit.dates_wareki_parse('5081301'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!INVALID[HK-COM-0002]', $uf$(hikarikit.dates_wareki_parse('5080001'))::text$uf$, '番号まで');
select uf_test.chk('wareki_parse', '!INVALID[HK-DATE-0005]', $uf$(hikarikit.dates_wareki_parse('5000401'))::text$uf$, '番号まで', array['5000401']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('0080401'))::text$uf$, '番号まで', array['0080401']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('6080401'))::text$uf$, '番号まで', array['6080401']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('508040'))::text$uf$, '番号まで', array['508040']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('50804010'))::text$uf$, '番号まで', array['50804010']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('20260401'))::text$uf$, '番号まで', array['20260401']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('508040a'))::text$uf$, '番号まで', array['508040a']);
select uf_test.chk('wareki_parse', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse('R080401'))::text$uf$, '番号まで', array['R080401']);
select uf_test.chk('age', '26', $uf$(hikarikit.dates_ages_age(date '2000-12-08', date '2026-12-08'))::text$uf$);
select uf_test.chk('age', '25', $uf$(hikarikit.dates_ages_age(date '2000-12-09', date '2026-12-08'))::text$uf$);
select uf_test.chk('age', '26', $uf$(hikarikit.dates_ages_age(date '2000-12-07', date '2026-12-08'))::text$uf$);
select uf_test.chk('age', '25', $uf$(hikarikit.dates_ages_age(date '2000-02-29', date '2026-02-28'))::text$uf$);
select uf_test.chk('age', '26', $uf$(hikarikit.dates_ages_age(date '2000-02-29', date '2026-03-01'))::text$uf$);
select uf_test.chk('age', '27', $uf$(hikarikit.dates_ages_age(date '2000-02-29', date '2028-02-28'))::text$uf$);
select uf_test.chk('age', '28', $uf$(hikarikit.dates_ages_age(date '2000-02-29', date '2028-02-29'))::text$uf$);
select uf_test.chk('age', '0', $uf$(hikarikit.dates_ages_age(date '2026-12-08', date '2026-12-08'))::text$uf$);
select uf_test.chk('age', '76', $uf$(hikarikit.dates_ages_age(date '1950-01-01', date '2026-12-31'))::text$uf$);
select uf_test.chk('age', '36', $uf$(hikarikit.dates_ages_age(date '1989-01-07', date '2026-01-06'))::text$uf$);
select uf_test.chk('age', '1998', $uf$(hikarikit.dates_ages_age(date '0001-01-01', date '1999-09-23'))::text$uf$);
select uf_test.chk('age', '9998', $uf$(hikarikit.dates_ages_age(date '0001-01-01', date '9999-12-31'))::text$uf$);
select uf_test.chk('school_entry', '2026', $uf$(hikarikit.dates_ages_school_entry_year(date '2020-04-01'))::text$uf$);
select uf_test.chk('school_entry', '2027', $uf$(hikarikit.dates_ages_school_entry_year(date '2020-04-02'))::text$uf$);
select uf_test.chk('school_entry', '2026', $uf$(hikarikit.dates_ages_school_entry_year(date '2020-01-01'))::text$uf$);
select uf_test.chk('school_entry', '2026', $uf$(hikarikit.dates_ages_school_entry_year(date '2019-12-31'))::text$uf$);
select uf_test.chk('school_entry', '2026', $uf$(hikarikit.dates_ages_school_entry_year(date '2020-03-31'))::text$uf$);
select uf_test.chk('school_entry', '2027', $uf$(hikarikit.dates_ages_school_entry_year(date '2020-12-31'))::text$uf$);
select uf_test.chk('school_entry', '2022', $uf$(hikarikit.dates_ages_school_entry_year(date '2016-02-29'))::text$uf$);
select uf_test.chk('school_entry', '7', $uf$(hikarikit.dates_ages_school_entry_year(date '0001-01-01'))::text$uf$);
select uf_test.chk('school_entry', '10006', $uf$(hikarikit.dates_ages_school_entry_year(date '9999-12-31'))::text$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-08', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-12', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-13', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-12', 6, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-11-23', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-11-23', 3, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-09-22', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-05-06', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-29', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-29', 15, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-29', 23, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-31', 23, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2027-01-04', 15, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-08-13', 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-08-12', 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2026-12-13', 0, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '0001-01-01', 0, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '!RANGE[HK-DATE-0001]', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '9999-12-31', 7, '{}'::date[]) then '1' else '0' end)$uf$, '番号まで');
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '1954-12-26', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '!RANGE[HK-DATE-0001]', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '1954-12-27', 7, '{}'::date[]) then '1' else '0' end)$uf$, '番号まで', array['1954-12-27']);
select uf_test.chk('bd_is', '0', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2100-01-02', 7, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_is', '!RANGE[HK-DATE-0001]', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2100-01-04', 7, '{}'::date[]) then '1' else '0' end)$uf$, '番号まで', array['2100-01-04']);
select uf_test.chk('bd_is', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2100-01-04', 3, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('bd_add', '2026-12-08', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-08', 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-13', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-13', 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-09', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-08', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-14', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-11', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-14', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-12', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-11', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-12', -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-22', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-08', 10, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-30', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-25', 3, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2027-01-05', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-25', 3, 15, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-30', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-25', 3, 23, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-04-30', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-04-28', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-05-01', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-04-30', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-05-07', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-05-01', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-05-01', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-05-07', -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-09-24', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-09-18', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-09-25', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-09-18', 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-08-17', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-08-12', 1, 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-08-18', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-08-10', 3, 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-28', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2027-01-05', -2, 15, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-03-03', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-01-30', 20, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-03-02', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-03-31', -20, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2024-02-29', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2024-02-28', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2019-05-07', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2019-04-26', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2019-04-26', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2019-05-07', -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '2026-12-13', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2026-12-08', 5, 0, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '9999-12-31', $uf$(hikarikit.dates_business_calendar_add_business_days(date '9999-12-30', 1, 0, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_add', '!RANGE[HK-DATE-0002]', $uf$(hikarikit.dates_business_calendar_add_business_days(date '9999-12-31', 1, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_add', '!RANGE[HK-DATE-0002]', $uf$(hikarikit.dates_business_calendar_add_business_days(date '0001-01-01', -1, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_add', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_add_business_days(date '1955-01-03', -1, 7, '{}'::date[]))::text$uf$, '番号まで', array['1955-01-03']);
select uf_test.chk('bd_adjust', '2026-12-08', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-08', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-12', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-12', 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-14', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-12', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-11', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-12', 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-06-01', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-05-31', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-05-29', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-05-31', 3, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-05-29', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-05-31', 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-02-02', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-02-01', 4, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-01-30', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-02-01', 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-05-07', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-05-03', 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-05-01', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-05-03', 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-01-30', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-01-31', 3, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-01-30', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-01-31', 3, 23, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2027-01-04', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-31', 1, 23, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-30', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-31', 3, 23, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-28', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-31', 3, 15, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-08-17', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-08-13', 1, 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-08-12', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-08-15', 2, 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-14', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-12', 3, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-11', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-12', 4, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-14', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-13', 3, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-11', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-13', 4, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-12', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-12', 3, 6, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '2026-12-12', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-13', 4, 6, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '1896-04-18', $uf$(hikarikit.dates_business_calendar_adjust(date '1896-04-18', 0, 22, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_adjust(date '1896-04-18', 1, 7, '{}'::date[]))::text$uf$, '番号まで', array['1896-04-18']);
select uf_test.chk('bd_adjust', '9999-12-31', $uf$(hikarikit.dates_business_calendar_adjust(date '9999-12-31', 1, 3, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '!RANGE[HK-DATE-0002]', $uf$(hikarikit.dates_business_calendar_adjust(date '9999-12-31', 1, 3, array[date '9999-12-31']::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_adjust', '9999-12-30', $uf$(hikarikit.dates_business_calendar_adjust(date '9999-12-31', 2, 3, array[date '9999-12-31']::date[]))::text$uf$);
select uf_test.chk('bd_adjust', '!RANGE[HK-DATE-0002]', $uf$(hikarikit.dates_business_calendar_adjust(date '0001-01-01', 2, 0, array[date '0001-01-01']::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_count', '23', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-12-01', date '2026-12-31', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '20', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-12-01', date '2026-12-31', 15, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '22', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-12-01', date '2026-12-31', 23, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '-23', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-12-31', date '2026-12-01', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '1', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-12-08', date '2026-12-08', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '0', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-12-12', date '2026-12-12', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '18', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-05-01', date '2026-05-31', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '19', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-09-01', date '2026-09-30', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '18', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-08-01', date '2026-08-31', 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]))::text$uf$);
select uf_test.chk('bd_count', '244', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-01-01', date '2026-12-31', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '240', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-01-01', date '2026-12-31', 15, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '19', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2024-02-01', date '2024-02-29', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '365', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2026-01-01', date '2026-12-31', 0, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '365', $uf$(hikarikit.dates_business_calendar_count_business_days(date '0001-01-01', date '0001-12-31', 0, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '5', $uf$(hikarikit.dates_business_calendar_count_business_days(date '9999-12-25', date '9999-12-31', 3, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '0', $uf$(hikarikit.dates_business_calendar_count_business_days(date '1954-12-25', date '1954-12-26', 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_count', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_count_business_days(date '1954-12-27', date '1955-01-05', 7, '{}'::date[]))::text$uf$, '番号まで', array['1954-12-27', '1955-01-05']);
select uf_test.chk('payment', '2027-01-31', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 1, 0, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-01-29', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 1, 0, 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-02-01', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 1, 0, 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-01-29', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 1, 0, 3, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-01-12', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-20', 20, 1, 10, 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-02-10', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-21', 20, 1, 10, 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-02-10', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-21', 20, 1, 10, 1, 23, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2026-01-30', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-01-15', 25, 0, 0, 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2026-03-31', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-01-31', 0, 2, 0, 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2026-02-27', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-01-31', 0, 1, 0, 2, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2024-02-29', $uf$(hikarikit.dates_business_calendar_payment_date(date '2024-01-31', 0, 1, 0, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2026-03-30', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-02-28', 30, 1, 30, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2026-04-30', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-03-30', 30, 1, 31, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2026-05-31', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-03-31', 30, 1, 31, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2026-12-25', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-11-25', 25, 1, 25, 3, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-01-25', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-11-26', 25, 1, 25, 3, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2026-08-17', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-07-10', 0, 1, 15, 1, 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]))::text$uf$);
select uf_test.chk('payment', '2026-12-30', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-01', 0, 0, 31, 4, 23, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-01-04', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-01', 0, 0, 31, 1, 23, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2102-03-06', $uf$(hikarikit.dates_business_calendar_payment_date(date '2101-04-04', 25, 11, 6, 0, 6, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2101-04-04', 25, 11, 6, 1, 6, '{}'::date[]))::text$uf$, '番号まで', array['2101-04-04']);
select uf_test.chk('payment', '!RANGE[HK-DATE-0002]', $uf$(hikarikit.dates_business_calendar_payment_date(date '9999-12-01', 0, 1, 0, 0, 0, '{}'::date[]))::text$uf$, '番号まで', array['9999-12-01']);
select uf_test.chk('payment', '9999-12-31', $uf$(hikarikit.dates_business_calendar_payment_date(date '9999-11-30', 0, 1, 0, 0, 0, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2036-12-31', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 120, 0, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 121, 0, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, -1, 0, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', -1, 1, 0, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 1, -1, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '2026-12-31', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 0, 0, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-01-31', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 31, 1, 31, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '2027-01-31', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 99, 1, 99, 0, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 32, 1, 0, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 98, 1, 0, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 100, 1, 0, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 1, 32, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 1, 98, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('payment', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-08', 0, 1, 100, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('bd_nth', '2026-12-01', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-12-31', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-12-28', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, -1, 15, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-12-30', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, -1, 23, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2027-01-04', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2027, 1, 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2027-01-04', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2027, 1, 1, 15, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-05-01', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 5, 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-05-12', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 5, 5, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-05-29', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 5, -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-01-30', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 1, -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-02-27', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 2, -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-08-31', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 8, -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-08-19', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 8, 10, 7, array[date '2026-08-13', date '2026-08-14', date '2026-12-28']::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-08-17', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 8, 10, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-09-24', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 9, 15, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-12-29', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, 21, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-12-30', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, 22, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-12-03', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, -21, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-12-02', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, -22, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '!INVALID[HK-DATE-0010]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, 0, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '2024-02-29', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2024, 2, -1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2019-05-07', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2019, 5, 1, 7, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '2026-12-31', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, 31, 0, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '!INVALID[HK-DATE-0012]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, 32, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '!RANGE[HK-DATE-0011]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(0, 1, 1, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '!RANGE[HK-DATE-0011]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(-1, 12, 15, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '!RANGE[HK-DATE-0011]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(10000, 1, 1, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '!RANGE[HK-DATE-0011]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(-2147483648, 1, 1, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '!INVALID[HK-DATE-0010]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(0, 13, 1, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '!INVALID[HK-DATE-0010]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(0, 1, 0, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '0001-01-01', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(1, 1, 1, 0, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '9999-12-31', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(9999, 12, -1, 0, '{}'::date[]))::text$uf$);
select uf_test.chk('bd_nth', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(1954, 12, 1, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bd_nth', '!INVALID[HK-DATE-0010]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 0, 1, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('date_misc', '5', $uf$(hikarikit.dates_wareki_era_code(date '2019-05-01'))::text$uf$);
select uf_test.chk('date_misc', '!RANGE', $uf$(hikarikit.dates_wareki_era_code(date '1872-12-31'))::text$uf$, '種類だけ（手本の実行役に無い関数）', array['1872-12-31']);
select uf_test.chk('date_misc', '1989-01-07', $uf$(hikarikit.dates_wareki_to_date(3, 64, 1, 7))::text$uf$);
select uf_test.chk('date_misc', '!INVALID', $uf$(hikarikit.dates_wareki_to_date(3, 64, 1, 8))::text$uf$, '種類だけ（手本の実行役に無い関数）');
select uf_test.chk('date_misc', '!INVALID', $uf$(hikarikit.dates_wareki_to_date(9, 1, 1, 1))::text$uf$, '種類だけ（手本の実行役に無い関数）');
select uf_test.chk('date_misc', '!PARSE', $uf$(hikarikit.dates_wareki_parse(null))::text$uf$, '種類だけ（NULL を渡す件。説明書で手本と違うと決めてある）');
select uf_test.chk('date_misc', '令和8年12月8日', $uf$(hikarikit.dates_wareki_format(date '2026-12-08'))$uf$);
select uf_test.chk('date_misc', '!INVALID[HK-COM-0001]', $uf$(hikarikit.dates_wareki_format(date '2026-12-08', 9))$uf$, '番号まで', array['2026-12-08']);
select uf_test.chk('date_misc', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_holidays_name_of(date '1954-12-31'))$uf$, '番号まで', array['1954-12-31']);
select uf_test.chk('date_misc', '!RANGE[HK-DATE-0001]', $uf$(case when hikarikit.dates_holidays_is_holiday(date '2100-01-01') then '1' else '0' end)$uf$, '番号まで', array['2100-01-01']);
select uf_test.chk('date_misc', '成人の日', $uf$(hikarikit.dates_holidays_name_of(date '2028-01-10'))$uf$);
select uf_test.chk('date_misc', '休日', $uf$(hikarikit.dates_holidays_name_of(date '2032-09-21'))$uf$);
select uf_test.chk('date_misc', '!RANGE[HK-DATE-0001]', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2100-01-04', 7, '{}'::date[]) then '1' else '0' end)$uf$, '番号まで', array['2100-01-04']);
select uf_test.chk('date_misc', '1', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '2100-01-04', 0, '{}'::date[]) then '1' else '0' end)$uf$);
select uf_test.chk('date_misc', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2099-12-30', 5, 7, '{}'::date[]))::text$uf$, '番号まで', array['2099-12-30']);
select uf_test.chk('date_misc', '!INVALID[HK-COM-0001]', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-12-12', 9, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-12']);
select uf_test.chk('date_misc', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-01-01', -1, 1, 0, 0, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-01-01']);
select uf_test.chk('date_misc', '!INVALID[HK-DATE-0008]', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2025-12-31', 1, 0, (select array_agg(g::date) from generate_series(date '2026-01-01', date '2027-01-01', interval '1 day') g)))::text$uf$, '番号まで', array['2025-12-31']);
select uf_test.chk('date_misc', '2026-12-28', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 12, -1, 15, '{}'::date[]))::text$uf$);
select uf_test.chk('date_misc', '2027-01-04', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2027, 1, 1, 15, '{}'::date[]))::text$uf$);
select uf_test.chk('date_misc', '!INVALID[HK-DATE-0007]', $uf$(hikarikit.dates_ages_age(date '2026-12-09', date '2026-12-08'))::text$uf$, '番号まで', array['2026-12-09', '2026-12-08']);
select uf_test.chk('errcode', '!RANGE[HK-DATE-0003]', $uf$(hikarikit.dates_wareki_parse('1051231'))::text$uf$, '番号まで', array['1051231']);
select uf_test.chk('errcode', '!INVALID[HK-DATE-0004]', $uf$(hikarikit.dates_wareki_parse('t元.2.1'))::text$uf$, '番号まで', array['t元.2.1']);
select uf_test.chk('errcode', '!INVALID[HK-DATE-0005]', $uf$(hikarikit.dates_wareki_parse('T0/0/0'))::text$uf$, '番号まで', array['T0/0/0']);
select uf_test.chk('errcode', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse(''))::text$uf$, '番号まで');
select uf_test.chk('errcode', '!INVALID[HK-DATE-0007]', $uf$(hikarikit.dates_ages_age(date '1861-11-29', date '1861-11-26'))::text$uf$, '番号まで', array['1861-11-29', '1861-11-26']);
select uf_test.chk('errcode', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '1874-11-29', 7, -1, 1, 1, 8, '{}'::date[]))::text$uf$, '番号まで', array['1874-11-29']);
select uf_test.chk('errcode', '!INVALID[HK-DATE-0010]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(0, 0, 1, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('errcode', '!INVALID[HK-DATE-0012]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(1, 1, 366, 0, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!INVALID[HK-DATE-0007]', $uf$(hikarikit.dates_ages_age(date '2000-02-29', date '0001-01-01'))::text$uf$, '番号まで', array['2000-02-29']);
select uf_test.chk('bad', '!INVALID[HK-DATE-0007]', $uf$(hikarikit.dates_ages_age(date '2100-01-01', date '2026-12-08'))::text$uf$, '番号まで', array['2100-01-01', '2026-12-08']);
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_add_business_days(date '0001-01-01', 1, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_add_business_days(date '2024-02-28', 1000000, 7, '{}'::date[]))::text$uf$, '番号まで', array['2024-02-28']);
select uf_test.chk('bad', '!RANGE[HK-DATE-0002]', $uf$(hikarikit.dates_business_calendar_add_business_days(date '9999-12-31', 1, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_adjust(date '0001-01-01', 3, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!INVALID[HK-COM-0001]', $uf$(hikarikit.dates_business_calendar_adjust(date '2026-01-31', 5, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-01-31']);
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_adjust(date '9999-12-31', 2, -1, array[date '9999-12-31']::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_count_business_days(date '0001-01-01', date '2024-02-29', 7, '{}'::date[]))::text$uf$, '番号まで', array['2024-02-29']);
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_count_business_days(date '2024-02-01', date '0001-01-01', 7, '{}'::date[]))::text$uf$, '番号まで', array['2024-02-01']);
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(case when hikarikit.dates_business_calendar_is_business_day(date '0001-01-01', 7, '{}'::date[]) then '1' else '0' end)$uf$, '番号まで');
select uf_test.chk('bad', '!RANGE[HK-DATE-0011]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(0, 8, 10, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!INVALID[HK-DATE-0010]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 0, 10, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!INVALID[HK-DATE-0010]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 8, 0, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!INVALID[HK-DATE-0012]', $uf$(hikarikit.dates_business_calendar_nth_business_day_of_month(2026, 8, 1000000, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_business_calendar_payment_date(date '0001-01-01', 20, 1, 10, 1, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-21', -1, 1, 10, 1, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-21']);
select uf_test.chk('bad', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-21', 20, -1, 10, 1, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-21']);
select uf_test.chk('bad', '!INVALID[HK-DATE-0009]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-21', 20, 1, -1, 1, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-21']);
select uf_test.chk('bad', '!INVALID[HK-COM-0001]', $uf$(hikarikit.dates_business_calendar_payment_date(date '2026-12-21', 20, 1, 10, 5, 7, '{}'::date[]))::text$uf$, '番号まで', array['2026-12-21']);
select uf_test.chk('bad', '!RANGE[HK-DATE-0002]', $uf$(hikarikit.dates_business_calendar_payment_date(date '9999-12-31', 20, 1, 10, 1, 7, '{}'::date[]))::text$uf$, '番号まで');
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(case when hikarikit.dates_holidays_is_holiday(date '0001-01-01') then '1' else '0' end)$uf$, '番号まで');
select uf_test.chk('bad', '!RANGE[HK-DATE-0001]', $uf$(hikarikit.dates_holidays_name_of(date '0001-01-01'))$uf$, '番号まで');
select uf_test.chk('bad', '!RANGE[HK-DATE-0003]', $uf$(hikarikit.dates_wareki_format(date '0001-01-01', 0))$uf$, '番号まで');
select uf_test.chk('bad', '!INVALID[HK-COM-0001]', $uf$(hikarikit.dates_wareki_format(date '1873-01-01', 4))$uf$, '番号まで');
select uf_test.chk('bad', '!PARSE[HK-DATE-0006]', $uf$(hikarikit.dates_wareki_parse(''))::text$uf$, '番号まで');
\o /dev/null
create table uf_test.holiday_expect (day date primary key, name text not null);
insert into uf_test.holiday_expect (day, name) values
  ('1955-01-01', '元日'),
  ('1955-01-15', '成人の日'),
  ('1955-03-21', '春分の日'),
  ('1955-04-29', '天皇誕生日'),
  ('1955-05-03', '憲法記念日'),
  ('1955-05-05', 'こどもの日'),
  ('1955-09-24', '秋分の日'),
  ('1955-11-03', '文化の日'),
  ('1955-11-23', '勤労感謝の日'),
  ('1956-01-01', '元日'),
  ('1956-01-15', '成人の日'),
  ('1956-03-21', '春分の日'),
  ('1956-04-29', '天皇誕生日'),
  ('1956-05-03', '憲法記念日'),
  ('1956-05-05', 'こどもの日'),
  ('1956-09-23', '秋分の日'),
  ('1956-11-03', '文化の日'),
  ('1956-11-23', '勤労感謝の日'),
  ('1957-01-01', '元日'),
  ('1957-01-15', '成人の日'),
  ('1957-03-21', '春分の日'),
  ('1957-04-29', '天皇誕生日'),
  ('1957-05-03', '憲法記念日'),
  ('1957-05-05', 'こどもの日'),
  ('1957-09-23', '秋分の日'),
  ('1957-11-03', '文化の日'),
  ('1957-11-23', '勤労感謝の日'),
  ('1958-01-01', '元日'),
  ('1958-01-15', '成人の日'),
  ('1958-03-21', '春分の日'),
  ('1958-04-29', '天皇誕生日'),
  ('1958-05-03', '憲法記念日'),
  ('1958-05-05', 'こどもの日'),
  ('1958-09-23', '秋分の日'),
  ('1958-11-03', '文化の日'),
  ('1958-11-23', '勤労感謝の日'),
  ('1959-01-01', '元日'),
  ('1959-01-15', '成人の日'),
  ('1959-03-21', '春分の日'),
  ('1959-04-10', '結婚の儀'),
  ('1959-04-29', '天皇誕生日'),
  ('1959-05-03', '憲法記念日'),
  ('1959-05-05', 'こどもの日'),
  ('1959-09-24', '秋分の日'),
  ('1959-11-03', '文化の日'),
  ('1959-11-23', '勤労感謝の日'),
  ('1960-01-01', '元日'),
  ('1960-01-15', '成人の日'),
  ('1960-03-20', '春分の日'),
  ('1960-04-29', '天皇誕生日'),
  ('1960-05-03', '憲法記念日'),
  ('1960-05-05', 'こどもの日'),
  ('1960-09-23', '秋分の日'),
  ('1960-11-03', '文化の日'),
  ('1960-11-23', '勤労感謝の日'),
  ('1961-01-01', '元日'),
  ('1961-01-15', '成人の日'),
  ('1961-03-21', '春分の日'),
  ('1961-04-29', '天皇誕生日'),
  ('1961-05-03', '憲法記念日'),
  ('1961-05-05', 'こどもの日'),
  ('1961-09-23', '秋分の日'),
  ('1961-11-03', '文化の日'),
  ('1961-11-23', '勤労感謝の日'),
  ('1962-01-01', '元日'),
  ('1962-01-15', '成人の日'),
  ('1962-03-21', '春分の日'),
  ('1962-04-29', '天皇誕生日'),
  ('1962-05-03', '憲法記念日'),
  ('1962-05-05', 'こどもの日'),
  ('1962-09-23', '秋分の日'),
  ('1962-11-03', '文化の日'),
  ('1962-11-23', '勤労感謝の日'),
  ('1963-01-01', '元日'),
  ('1963-01-15', '成人の日'),
  ('1963-03-21', '春分の日'),
  ('1963-04-29', '天皇誕生日'),
  ('1963-05-03', '憲法記念日'),
  ('1963-05-05', 'こどもの日'),
  ('1963-09-24', '秋分の日'),
  ('1963-11-03', '文化の日'),
  ('1963-11-23', '勤労感謝の日'),
  ('1964-01-01', '元日'),
  ('1964-01-15', '成人の日'),
  ('1964-03-20', '春分の日'),
  ('1964-04-29', '天皇誕生日'),
  ('1964-05-03', '憲法記念日'),
  ('1964-05-05', 'こどもの日'),
  ('1964-09-23', '秋分の日'),
  ('1964-11-03', '文化の日'),
  ('1964-11-23', '勤労感謝の日'),
  ('1965-01-01', '元日'),
  ('1965-01-15', '成人の日'),
  ('1965-03-21', '春分の日'),
  ('1965-04-29', '天皇誕生日'),
  ('1965-05-03', '憲法記念日'),
  ('1965-05-05', 'こどもの日'),
  ('1965-09-23', '秋分の日'),
  ('1965-11-03', '文化の日'),
  ('1965-11-23', '勤労感謝の日'),
  ('1966-01-01', '元日'),
  ('1966-01-15', '成人の日'),
  ('1966-03-21', '春分の日'),
  ('1966-04-29', '天皇誕生日'),
  ('1966-05-03', '憲法記念日'),
  ('1966-05-05', 'こどもの日'),
  ('1966-09-15', '敬老の日'),
  ('1966-09-23', '秋分の日'),
  ('1966-10-10', '体育の日'),
  ('1966-11-03', '文化の日'),
  ('1966-11-23', '勤労感謝の日'),
  ('1967-01-01', '元日'),
  ('1967-01-15', '成人の日'),
  ('1967-02-11', '建国記念の日'),
  ('1967-03-21', '春分の日'),
  ('1967-04-29', '天皇誕生日'),
  ('1967-05-03', '憲法記念日'),
  ('1967-05-05', 'こどもの日'),
  ('1967-09-15', '敬老の日'),
  ('1967-09-24', '秋分の日'),
  ('1967-10-10', '体育の日'),
  ('1967-11-03', '文化の日'),
  ('1967-11-23', '勤労感謝の日'),
  ('1968-01-01', '元日'),
  ('1968-01-15', '成人の日'),
  ('1968-02-11', '建国記念の日'),
  ('1968-03-20', '春分の日'),
  ('1968-04-29', '天皇誕生日'),
  ('1968-05-03', '憲法記念日'),
  ('1968-05-05', 'こどもの日'),
  ('1968-09-15', '敬老の日'),
  ('1968-09-23', '秋分の日'),
  ('1968-10-10', '体育の日'),
  ('1968-11-03', '文化の日'),
  ('1968-11-23', '勤労感謝の日'),
  ('1969-01-01', '元日'),
  ('1969-01-15', '成人の日'),
  ('1969-02-11', '建国記念の日'),
  ('1969-03-21', '春分の日'),
  ('1969-04-29', '天皇誕生日'),
  ('1969-05-03', '憲法記念日'),
  ('1969-05-05', 'こどもの日'),
  ('1969-09-15', '敬老の日'),
  ('1969-09-23', '秋分の日'),
  ('1969-10-10', '体育の日'),
  ('1969-11-03', '文化の日'),
  ('1969-11-23', '勤労感謝の日'),
  ('1970-01-01', '元日'),
  ('1970-01-15', '成人の日'),
  ('1970-02-11', '建国記念の日'),
  ('1970-03-21', '春分の日'),
  ('1970-04-29', '天皇誕生日'),
  ('1970-05-03', '憲法記念日'),
  ('1970-05-05', 'こどもの日'),
  ('1970-09-15', '敬老の日'),
  ('1970-09-23', '秋分の日'),
  ('1970-10-10', '体育の日'),
  ('1970-11-03', '文化の日'),
  ('1970-11-23', '勤労感謝の日'),
  ('1971-01-01', '元日'),
  ('1971-01-15', '成人の日'),
  ('1971-02-11', '建国記念の日'),
  ('1971-03-21', '春分の日'),
  ('1971-04-29', '天皇誕生日'),
  ('1971-05-03', '憲法記念日'),
  ('1971-05-05', 'こどもの日'),
  ('1971-09-15', '敬老の日'),
  ('1971-09-24', '秋分の日'),
  ('1971-10-10', '体育の日'),
  ('1971-11-03', '文化の日'),
  ('1971-11-23', '勤労感謝の日'),
  ('1972-01-01', '元日'),
  ('1972-01-15', '成人の日'),
  ('1972-02-11', '建国記念の日'),
  ('1972-03-20', '春分の日'),
  ('1972-04-29', '天皇誕生日'),
  ('1972-05-03', '憲法記念日'),
  ('1972-05-05', 'こどもの日'),
  ('1972-09-15', '敬老の日'),
  ('1972-09-23', '秋分の日'),
  ('1972-10-10', '体育の日'),
  ('1972-11-03', '文化の日'),
  ('1972-11-23', '勤労感謝の日'),
  ('1973-01-01', '元日'),
  ('1973-01-15', '成人の日'),
  ('1973-02-11', '建国記念の日'),
  ('1973-03-21', '春分の日'),
  ('1973-04-29', '天皇誕生日'),
  ('1973-04-30', '休日'),
  ('1973-05-03', '憲法記念日'),
  ('1973-05-05', 'こどもの日'),
  ('1973-09-15', '敬老の日'),
  ('1973-09-23', '秋分の日'),
  ('1973-09-24', '休日'),
  ('1973-10-10', '体育の日'),
  ('1973-11-03', '文化の日'),
  ('1973-11-23', '勤労感謝の日'),
  ('1974-01-01', '元日'),
  ('1974-01-15', '成人の日'),
  ('1974-02-11', '建国記念の日'),
  ('1974-03-21', '春分の日'),
  ('1974-04-29', '天皇誕生日'),
  ('1974-05-03', '憲法記念日'),
  ('1974-05-05', 'こどもの日'),
  ('1974-05-06', '休日'),
  ('1974-09-15', '敬老の日'),
  ('1974-09-16', '休日'),
  ('1974-09-23', '秋分の日'),
  ('1974-10-10', '体育の日'),
  ('1974-11-03', '文化の日'),
  ('1974-11-04', '休日'),
  ('1974-11-23', '勤労感謝の日'),
  ('1975-01-01', '元日'),
  ('1975-01-15', '成人の日'),
  ('1975-02-11', '建国記念の日'),
  ('1975-03-21', '春分の日'),
  ('1975-04-29', '天皇誕生日'),
  ('1975-05-03', '憲法記念日'),
  ('1975-05-05', 'こどもの日'),
  ('1975-09-15', '敬老の日'),
  ('1975-09-24', '秋分の日'),
  ('1975-10-10', '体育の日'),
  ('1975-11-03', '文化の日'),
  ('1975-11-23', '勤労感謝の日'),
  ('1975-11-24', '休日'),
  ('1976-01-01', '元日'),
  ('1976-01-15', '成人の日'),
  ('1976-02-11', '建国記念の日'),
  ('1976-03-20', '春分の日'),
  ('1976-04-29', '天皇誕生日'),
  ('1976-05-03', '憲法記念日'),
  ('1976-05-05', 'こどもの日'),
  ('1976-09-15', '敬老の日'),
  ('1976-09-23', '秋分の日'),
  ('1976-10-10', '体育の日'),
  ('1976-10-11', '休日'),
  ('1976-11-03', '文化の日'),
  ('1976-11-23', '勤労感謝の日'),
  ('1977-01-01', '元日'),
  ('1977-01-15', '成人の日'),
  ('1977-02-11', '建国記念の日'),
  ('1977-03-21', '春分の日'),
  ('1977-04-29', '天皇誕生日'),
  ('1977-05-03', '憲法記念日'),
  ('1977-05-05', 'こどもの日'),
  ('1977-09-15', '敬老の日'),
  ('1977-09-23', '秋分の日'),
  ('1977-10-10', '体育の日'),
  ('1977-11-03', '文化の日'),
  ('1977-11-23', '勤労感謝の日'),
  ('1978-01-01', '元日'),
  ('1978-01-02', '休日'),
  ('1978-01-15', '成人の日'),
  ('1978-01-16', '休日'),
  ('1978-02-11', '建国記念の日'),
  ('1978-03-21', '春分の日'),
  ('1978-04-29', '天皇誕生日'),
  ('1978-05-03', '憲法記念日'),
  ('1978-05-05', 'こどもの日'),
  ('1978-09-15', '敬老の日'),
  ('1978-09-23', '秋分の日'),
  ('1978-10-10', '体育の日'),
  ('1978-11-03', '文化の日'),
  ('1978-11-23', '勤労感謝の日'),
  ('1979-01-01', '元日'),
  ('1979-01-15', '成人の日'),
  ('1979-02-11', '建国記念の日'),
  ('1979-02-12', '休日'),
  ('1979-03-21', '春分の日'),
  ('1979-04-29', '天皇誕生日'),
  ('1979-04-30', '休日'),
  ('1979-05-03', '憲法記念日'),
  ('1979-05-05', 'こどもの日'),
  ('1979-09-15', '敬老の日'),
  ('1979-09-24', '秋分の日'),
  ('1979-10-10', '体育の日'),
  ('1979-11-03', '文化の日'),
  ('1979-11-23', '勤労感謝の日'),
  ('1980-01-01', '元日'),
  ('1980-01-15', '成人の日'),
  ('1980-02-11', '建国記念の日'),
  ('1980-03-20', '春分の日'),
  ('1980-04-29', '天皇誕生日'),
  ('1980-05-03', '憲法記念日'),
  ('1980-05-05', 'こどもの日'),
  ('1980-09-15', '敬老の日'),
  ('1980-09-23', '秋分の日'),
  ('1980-10-10', '体育の日'),
  ('1980-11-03', '文化の日'),
  ('1980-11-23', '勤労感謝の日'),
  ('1980-11-24', '休日'),
  ('1981-01-01', '元日'),
  ('1981-01-15', '成人の日'),
  ('1981-02-11', '建国記念の日'),
  ('1981-03-21', '春分の日'),
  ('1981-04-29', '天皇誕生日'),
  ('1981-05-03', '憲法記念日'),
  ('1981-05-04', '休日'),
  ('1981-05-05', 'こどもの日'),
  ('1981-09-15', '敬老の日'),
  ('1981-09-23', '秋分の日'),
  ('1981-10-10', '体育の日'),
  ('1981-11-03', '文化の日'),
  ('1981-11-23', '勤労感謝の日'),
  ('1982-01-01', '元日'),
  ('1982-01-15', '成人の日'),
  ('1982-02-11', '建国記念の日'),
  ('1982-03-21', '春分の日'),
  ('1982-03-22', '休日'),
  ('1982-04-29', '天皇誕生日'),
  ('1982-05-03', '憲法記念日'),
  ('1982-05-05', 'こどもの日'),
  ('1982-09-15', '敬老の日'),
  ('1982-09-23', '秋分の日'),
  ('1982-10-10', '体育の日'),
  ('1982-10-11', '休日'),
  ('1982-11-03', '文化の日'),
  ('1982-11-23', '勤労感謝の日'),
  ('1983-01-01', '元日'),
  ('1983-01-15', '成人の日'),
  ('1983-02-11', '建国記念の日'),
  ('1983-03-21', '春分の日'),
  ('1983-04-29', '天皇誕生日'),
  ('1983-05-03', '憲法記念日'),
  ('1983-05-05', 'こどもの日'),
  ('1983-09-15', '敬老の日'),
  ('1983-09-23', '秋分の日'),
  ('1983-10-10', '体育の日'),
  ('1983-11-03', '文化の日'),
  ('1983-11-23', '勤労感謝の日'),
  ('1984-01-01', '元日'),
  ('1984-01-02', '休日'),
  ('1984-01-15', '成人の日'),
  ('1984-01-16', '休日'),
  ('1984-02-11', '建国記念の日'),
  ('1984-03-20', '春分の日'),
  ('1984-04-29', '天皇誕生日'),
  ('1984-04-30', '休日'),
  ('1984-05-03', '憲法記念日'),
  ('1984-05-05', 'こどもの日'),
  ('1984-09-15', '敬老の日'),
  ('1984-09-23', '秋分の日'),
  ('1984-09-24', '休日'),
  ('1984-10-10', '体育の日'),
  ('1984-11-03', '文化の日'),
  ('1984-11-23', '勤労感謝の日'),
  ('1985-01-01', '元日'),
  ('1985-01-15', '成人の日'),
  ('1985-02-11', '建国記念の日'),
  ('1985-03-21', '春分の日'),
  ('1985-04-29', '天皇誕生日'),
  ('1985-05-03', '憲法記念日'),
  ('1985-05-05', 'こどもの日'),
  ('1985-05-06', '休日'),
  ('1985-09-15', '敬老の日'),
  ('1985-09-16', '休日'),
  ('1985-09-23', '秋分の日'),
  ('1985-10-10', '体育の日'),
  ('1985-11-03', '文化の日'),
  ('1985-11-04', '休日'),
  ('1985-11-23', '勤労感謝の日'),
  ('1986-01-01', '元日'),
  ('1986-01-15', '成人の日'),
  ('1986-02-11', '建国記念の日'),
  ('1986-03-21', '春分の日'),
  ('1986-04-29', '天皇誕生日'),
  ('1986-05-03', '憲法記念日'),
  ('1986-05-05', 'こどもの日'),
  ('1986-09-15', '敬老の日'),
  ('1986-09-23', '秋分の日'),
  ('1986-10-10', '体育の日'),
  ('1986-11-03', '文化の日'),
  ('1986-11-23', '勤労感謝の日'),
  ('1986-11-24', '休日'),
  ('1987-01-01', '元日'),
  ('1987-01-15', '成人の日'),
  ('1987-02-11', '建国記念の日'),
  ('1987-03-21', '春分の日'),
  ('1987-04-29', '天皇誕生日'),
  ('1987-05-03', '憲法記念日'),
  ('1987-05-04', '休日'),
  ('1987-05-05', 'こどもの日'),
  ('1987-09-15', '敬老の日'),
  ('1987-09-23', '秋分の日'),
  ('1987-10-10', '体育の日'),
  ('1987-11-03', '文化の日'),
  ('1987-11-23', '勤労感謝の日'),
  ('1988-01-01', '元日'),
  ('1988-01-15', '成人の日'),
  ('1988-02-11', '建国記念の日'),
  ('1988-03-20', '春分の日'),
  ('1988-03-21', '休日'),
  ('1988-04-29', '天皇誕生日'),
  ('1988-05-03', '憲法記念日'),
  ('1988-05-04', '休日'),
  ('1988-05-05', 'こどもの日'),
  ('1988-09-15', '敬老の日'),
  ('1988-09-23', '秋分の日'),
  ('1988-10-10', '体育の日'),
  ('1988-11-03', '文化の日'),
  ('1988-11-23', '勤労感謝の日'),
  ('1989-01-01', '元日'),
  ('1989-01-02', '休日'),
  ('1989-01-15', '成人の日'),
  ('1989-01-16', '休日'),
  ('1989-02-11', '建国記念の日'),
  ('1989-02-24', '大喪の礼'),
  ('1989-03-21', '春分の日'),
  ('1989-04-29', 'みどりの日'),
  ('1989-05-03', '憲法記念日'),
  ('1989-05-04', '休日'),
  ('1989-05-05', 'こどもの日'),
  ('1989-09-15', '敬老の日'),
  ('1989-09-23', '秋分の日'),
  ('1989-10-10', '体育の日'),
  ('1989-11-03', '文化の日'),
  ('1989-11-23', '勤労感謝の日'),
  ('1989-12-23', '天皇誕生日'),
  ('1990-01-01', '元日'),
  ('1990-01-15', '成人の日'),
  ('1990-02-11', '建国記念の日'),
  ('1990-02-12', '休日'),
  ('1990-03-21', '春分の日'),
  ('1990-04-29', 'みどりの日'),
  ('1990-04-30', '休日'),
  ('1990-05-03', '憲法記念日'),
  ('1990-05-04', '休日'),
  ('1990-05-05', 'こどもの日'),
  ('1990-09-15', '敬老の日'),
  ('1990-09-23', '秋分の日'),
  ('1990-09-24', '休日'),
  ('1990-10-10', '体育の日'),
  ('1990-11-03', '文化の日'),
  ('1990-11-12', '即位礼正殿の儀'),
  ('1990-11-23', '勤労感謝の日'),
  ('1990-12-23', '天皇誕生日'),
  ('1990-12-24', '休日'),
  ('1991-01-01', '元日'),
  ('1991-01-15', '成人の日'),
  ('1991-02-11', '建国記念の日'),
  ('1991-03-21', '春分の日'),
  ('1991-04-29', 'みどりの日'),
  ('1991-05-03', '憲法記念日'),
  ('1991-05-04', '休日'),
  ('1991-05-05', 'こどもの日'),
  ('1991-05-06', '休日'),
  ('1991-09-15', '敬老の日'),
  ('1991-09-16', '休日'),
  ('1991-09-23', '秋分の日'),
  ('1991-10-10', '体育の日'),
  ('1991-11-03', '文化の日'),
  ('1991-11-04', '休日'),
  ('1991-11-23', '勤労感謝の日'),
  ('1991-12-23', '天皇誕生日'),
  ('1992-01-01', '元日'),
  ('1992-01-15', '成人の日'),
  ('1992-02-11', '建国記念の日'),
  ('1992-03-20', '春分の日'),
  ('1992-04-29', 'みどりの日'),
  ('1992-05-03', '憲法記念日'),
  ('1992-05-04', '休日'),
  ('1992-05-05', 'こどもの日'),
  ('1992-09-15', '敬老の日'),
  ('1992-09-23', '秋分の日'),
  ('1992-10-10', '体育の日'),
  ('1992-11-03', '文化の日'),
  ('1992-11-23', '勤労感謝の日'),
  ('1992-12-23', '天皇誕生日'),
  ('1993-01-01', '元日'),
  ('1993-01-15', '成人の日'),
  ('1993-02-11', '建国記念の日'),
  ('1993-03-20', '春分の日'),
  ('1993-04-29', 'みどりの日'),
  ('1993-05-03', '憲法記念日'),
  ('1993-05-04', '休日'),
  ('1993-05-05', 'こどもの日'),
  ('1993-06-09', '結婚の儀'),
  ('1993-09-15', '敬老の日'),
  ('1993-09-23', '秋分の日'),
  ('1993-10-10', '体育の日'),
  ('1993-10-11', '休日'),
  ('1993-11-03', '文化の日'),
  ('1993-11-23', '勤労感謝の日'),
  ('1993-12-23', '天皇誕生日'),
  ('1994-01-01', '元日'),
  ('1994-01-15', '成人の日'),
  ('1994-02-11', '建国記念の日'),
  ('1994-03-21', '春分の日'),
  ('1994-04-29', 'みどりの日'),
  ('1994-05-03', '憲法記念日'),
  ('1994-05-04', '休日'),
  ('1994-05-05', 'こどもの日'),
  ('1994-09-15', '敬老の日'),
  ('1994-09-23', '秋分の日'),
  ('1994-10-10', '体育の日'),
  ('1994-11-03', '文化の日'),
  ('1994-11-23', '勤労感謝の日'),
  ('1994-12-23', '天皇誕生日'),
  ('1995-01-01', '元日'),
  ('1995-01-02', '休日'),
  ('1995-01-15', '成人の日'),
  ('1995-01-16', '休日'),
  ('1995-02-11', '建国記念の日'),
  ('1995-03-21', '春分の日'),
  ('1995-04-29', 'みどりの日'),
  ('1995-05-03', '憲法記念日'),
  ('1995-05-04', '休日'),
  ('1995-05-05', 'こどもの日'),
  ('1995-09-15', '敬老の日'),
  ('1995-09-23', '秋分の日'),
  ('1995-10-10', '体育の日'),
  ('1995-11-03', '文化の日'),
  ('1995-11-23', '勤労感謝の日'),
  ('1995-12-23', '天皇誕生日'),
  ('1996-01-01', '元日'),
  ('1996-01-15', '成人の日'),
  ('1996-02-11', '建国記念の日'),
  ('1996-02-12', '休日'),
  ('1996-03-20', '春分の日'),
  ('1996-04-29', 'みどりの日'),
  ('1996-05-03', '憲法記念日'),
  ('1996-05-04', '休日'),
  ('1996-05-05', 'こどもの日'),
  ('1996-05-06', '休日'),
  ('1996-07-20', '海の日'),
  ('1996-09-15', '敬老の日'),
  ('1996-09-16', '休日'),
  ('1996-09-23', '秋分の日'),
  ('1996-10-10', '体育の日'),
  ('1996-11-03', '文化の日'),
  ('1996-11-04', '休日'),
  ('1996-11-23', '勤労感謝の日'),
  ('1996-12-23', '天皇誕生日'),
  ('1997-01-01', '元日'),
  ('1997-01-15', '成人の日'),
  ('1997-02-11', '建国記念の日'),
  ('1997-03-20', '春分の日'),
  ('1997-04-29', 'みどりの日'),
  ('1997-05-03', '憲法記念日'),
  ('1997-05-05', 'こどもの日'),
  ('1997-07-20', '海の日'),
  ('1997-07-21', '休日'),
  ('1997-09-15', '敬老の日'),
  ('1997-09-23', '秋分の日'),
  ('1997-10-10', '体育の日'),
  ('1997-11-03', '文化の日'),
  ('1997-11-23', '勤労感謝の日'),
  ('1997-11-24', '休日'),
  ('1997-12-23', '天皇誕生日'),
  ('1998-01-01', '元日'),
  ('1998-01-15', '成人の日'),
  ('1998-02-11', '建国記念の日'),
  ('1998-03-21', '春分の日'),
  ('1998-04-29', 'みどりの日'),
  ('1998-05-03', '憲法記念日'),
  ('1998-05-04', '休日'),
  ('1998-05-05', 'こどもの日'),
  ('1998-07-20', '海の日'),
  ('1998-09-15', '敬老の日'),
  ('1998-09-23', '秋分の日'),
  ('1998-10-10', '体育の日'),
  ('1998-11-03', '文化の日'),
  ('1998-11-23', '勤労感謝の日'),
  ('1998-12-23', '天皇誕生日'),
  ('1999-01-01', '元日'),
  ('1999-01-15', '成人の日'),
  ('1999-02-11', '建国記念の日'),
  ('1999-03-21', '春分の日'),
  ('1999-03-22', '休日'),
  ('1999-04-29', 'みどりの日'),
  ('1999-05-03', '憲法記念日'),
  ('1999-05-04', '休日'),
  ('1999-05-05', 'こどもの日'),
  ('1999-07-20', '海の日'),
  ('1999-09-15', '敬老の日'),
  ('1999-09-23', '秋分の日'),
  ('1999-10-10', '体育の日'),
  ('1999-10-11', '休日'),
  ('1999-11-03', '文化の日'),
  ('1999-11-23', '勤労感謝の日'),
  ('1999-12-23', '天皇誕生日'),
  ('2000-01-01', '元日'),
  ('2000-01-10', '成人の日'),
  ('2000-02-11', '建国記念の日'),
  ('2000-03-20', '春分の日'),
  ('2000-04-29', 'みどりの日'),
  ('2000-05-03', '憲法記念日'),
  ('2000-05-04', '休日'),
  ('2000-05-05', 'こどもの日'),
  ('2000-07-20', '海の日'),
  ('2000-09-15', '敬老の日'),
  ('2000-09-23', '秋分の日'),
  ('2000-10-09', '体育の日'),
  ('2000-11-03', '文化の日'),
  ('2000-11-23', '勤労感謝の日'),
  ('2000-12-23', '天皇誕生日'),
  ('2001-01-01', '元日'),
  ('2001-01-08', '成人の日'),
  ('2001-02-11', '建国記念の日'),
  ('2001-02-12', '休日'),
  ('2001-03-20', '春分の日'),
  ('2001-04-29', 'みどりの日'),
  ('2001-04-30', '休日'),
  ('2001-05-03', '憲法記念日'),
  ('2001-05-04', '休日'),
  ('2001-05-05', 'こどもの日'),
  ('2001-07-20', '海の日'),
  ('2001-09-15', '敬老の日'),
  ('2001-09-23', '秋分の日'),
  ('2001-09-24', '休日'),
  ('2001-10-08', '体育の日'),
  ('2001-11-03', '文化の日'),
  ('2001-11-23', '勤労感謝の日'),
  ('2001-12-23', '天皇誕生日'),
  ('2001-12-24', '休日'),
  ('2002-01-01', '元日'),
  ('2002-01-14', '成人の日'),
  ('2002-02-11', '建国記念の日'),
  ('2002-03-21', '春分の日'),
  ('2002-04-29', 'みどりの日'),
  ('2002-05-03', '憲法記念日'),
  ('2002-05-04', '休日'),
  ('2002-05-05', 'こどもの日'),
  ('2002-05-06', '休日'),
  ('2002-07-20', '海の日'),
  ('2002-09-15', '敬老の日'),
  ('2002-09-16', '休日'),
  ('2002-09-23', '秋分の日'),
  ('2002-10-14', '体育の日'),
  ('2002-11-03', '文化の日'),
  ('2002-11-04', '休日'),
  ('2002-11-23', '勤労感謝の日'),
  ('2002-12-23', '天皇誕生日'),
  ('2003-01-01', '元日'),
  ('2003-01-13', '成人の日'),
  ('2003-02-11', '建国記念の日'),
  ('2003-03-21', '春分の日'),
  ('2003-04-29', 'みどりの日'),
  ('2003-05-03', '憲法記念日'),
  ('2003-05-05', 'こどもの日'),
  ('2003-07-21', '海の日'),
  ('2003-09-15', '敬老の日'),
  ('2003-09-23', '秋分の日'),
  ('2003-10-13', '体育の日'),
  ('2003-11-03', '文化の日'),
  ('2003-11-23', '勤労感謝の日'),
  ('2003-11-24', '休日'),
  ('2003-12-23', '天皇誕生日'),
  ('2004-01-01', '元日'),
  ('2004-01-12', '成人の日'),
  ('2004-02-11', '建国記念の日'),
  ('2004-03-20', '春分の日'),
  ('2004-04-29', 'みどりの日'),
  ('2004-05-03', '憲法記念日'),
  ('2004-05-04', '休日'),
  ('2004-05-05', 'こどもの日'),
  ('2004-07-19', '海の日'),
  ('2004-09-20', '敬老の日'),
  ('2004-09-23', '秋分の日'),
  ('2004-10-11', '体育の日'),
  ('2004-11-03', '文化の日'),
  ('2004-11-23', '勤労感謝の日'),
  ('2004-12-23', '天皇誕生日'),
  ('2005-01-01', '元日'),
  ('2005-01-10', '成人の日'),
  ('2005-02-11', '建国記念の日'),
  ('2005-03-20', '春分の日'),
  ('2005-03-21', '休日'),
  ('2005-04-29', 'みどりの日'),
  ('2005-05-03', '憲法記念日'),
  ('2005-05-04', '休日'),
  ('2005-05-05', 'こどもの日'),
  ('2005-07-18', '海の日'),
  ('2005-09-19', '敬老の日'),
  ('2005-09-23', '秋分の日'),
  ('2005-10-10', '体育の日'),
  ('2005-11-03', '文化の日'),
  ('2005-11-23', '勤労感謝の日'),
  ('2005-12-23', '天皇誕生日'),
  ('2006-01-01', '元日'),
  ('2006-01-02', '休日'),
  ('2006-01-09', '成人の日'),
  ('2006-02-11', '建国記念の日'),
  ('2006-03-21', '春分の日'),
  ('2006-04-29', 'みどりの日'),
  ('2006-05-03', '憲法記念日'),
  ('2006-05-04', '休日'),
  ('2006-05-05', 'こどもの日'),
  ('2006-07-17', '海の日'),
  ('2006-09-18', '敬老の日'),
  ('2006-09-23', '秋分の日'),
  ('2006-10-09', '体育の日'),
  ('2006-11-03', '文化の日'),
  ('2006-11-23', '勤労感謝の日'),
  ('2006-12-23', '天皇誕生日'),
  ('2007-01-01', '元日'),
  ('2007-01-08', '成人の日'),
  ('2007-02-11', '建国記念の日'),
  ('2007-02-12', '休日'),
  ('2007-03-21', '春分の日'),
  ('2007-04-29', '昭和の日'),
  ('2007-04-30', '休日'),
  ('2007-05-03', '憲法記念日'),
  ('2007-05-04', 'みどりの日'),
  ('2007-05-05', 'こどもの日'),
  ('2007-07-16', '海の日'),
  ('2007-09-17', '敬老の日'),
  ('2007-09-23', '秋分の日'),
  ('2007-09-24', '休日'),
  ('2007-10-08', '体育の日'),
  ('2007-11-03', '文化の日'),
  ('2007-11-23', '勤労感謝の日'),
  ('2007-12-23', '天皇誕生日'),
  ('2007-12-24', '休日'),
  ('2008-01-01', '元日'),
  ('2008-01-14', '成人の日'),
  ('2008-02-11', '建国記念の日'),
  ('2008-03-20', '春分の日'),
  ('2008-04-29', '昭和の日'),
  ('2008-05-03', '憲法記念日'),
  ('2008-05-04', 'みどりの日'),
  ('2008-05-05', 'こどもの日'),
  ('2008-05-06', '休日'),
  ('2008-07-21', '海の日'),
  ('2008-09-15', '敬老の日'),
  ('2008-09-23', '秋分の日'),
  ('2008-10-13', '体育の日'),
  ('2008-11-03', '文化の日'),
  ('2008-11-23', '勤労感謝の日'),
  ('2008-11-24', '休日'),
  ('2008-12-23', '天皇誕生日'),
  ('2009-01-01', '元日'),
  ('2009-01-12', '成人の日'),
  ('2009-02-11', '建国記念の日'),
  ('2009-03-20', '春分の日'),
  ('2009-04-29', '昭和の日'),
  ('2009-05-03', '憲法記念日'),
  ('2009-05-04', 'みどりの日'),
  ('2009-05-05', 'こどもの日'),
  ('2009-05-06', '休日'),
  ('2009-07-20', '海の日'),
  ('2009-09-21', '敬老の日'),
  ('2009-09-22', '休日'),
  ('2009-09-23', '秋分の日'),
  ('2009-10-12', '体育の日'),
  ('2009-11-03', '文化の日'),
  ('2009-11-23', '勤労感謝の日'),
  ('2009-12-23', '天皇誕生日'),
  ('2010-01-01', '元日'),
  ('2010-01-11', '成人の日'),
  ('2010-02-11', '建国記念の日'),
  ('2010-03-21', '春分の日'),
  ('2010-03-22', '休日'),
  ('2010-04-29', '昭和の日'),
  ('2010-05-03', '憲法記念日'),
  ('2010-05-04', 'みどりの日'),
  ('2010-05-05', 'こどもの日'),
  ('2010-07-19', '海の日'),
  ('2010-09-20', '敬老の日'),
  ('2010-09-23', '秋分の日'),
  ('2010-10-11', '体育の日'),
  ('2010-11-03', '文化の日'),
  ('2010-11-23', '勤労感謝の日'),
  ('2010-12-23', '天皇誕生日'),
  ('2011-01-01', '元日'),
  ('2011-01-10', '成人の日'),
  ('2011-02-11', '建国記念の日'),
  ('2011-03-21', '春分の日'),
  ('2011-04-29', '昭和の日'),
  ('2011-05-03', '憲法記念日'),
  ('2011-05-04', 'みどりの日'),
  ('2011-05-05', 'こどもの日'),
  ('2011-07-18', '海の日'),
  ('2011-09-19', '敬老の日'),
  ('2011-09-23', '秋分の日'),
  ('2011-10-10', '体育の日'),
  ('2011-11-03', '文化の日'),
  ('2011-11-23', '勤労感謝の日'),
  ('2011-12-23', '天皇誕生日'),
  ('2012-01-01', '元日'),
  ('2012-01-02', '休日'),
  ('2012-01-09', '成人の日'),
  ('2012-02-11', '建国記念の日'),
  ('2012-03-20', '春分の日'),
  ('2012-04-29', '昭和の日'),
  ('2012-04-30', '休日'),
  ('2012-05-03', '憲法記念日'),
  ('2012-05-04', 'みどりの日'),
  ('2012-05-05', 'こどもの日'),
  ('2012-07-16', '海の日'),
  ('2012-09-17', '敬老の日'),
  ('2012-09-22', '秋分の日'),
  ('2012-10-08', '体育の日'),
  ('2012-11-03', '文化の日'),
  ('2012-11-23', '勤労感謝の日'),
  ('2012-12-23', '天皇誕生日'),
  ('2012-12-24', '休日'),
  ('2013-01-01', '元日'),
  ('2013-01-14', '成人の日'),
  ('2013-02-11', '建国記念の日'),
  ('2013-03-20', '春分の日'),
  ('2013-04-29', '昭和の日'),
  ('2013-05-03', '憲法記念日'),
  ('2013-05-04', 'みどりの日'),
  ('2013-05-05', 'こどもの日'),
  ('2013-05-06', '休日'),
  ('2013-07-15', '海の日'),
  ('2013-09-16', '敬老の日'),
  ('2013-09-23', '秋分の日'),
  ('2013-10-14', '体育の日'),
  ('2013-11-03', '文化の日'),
  ('2013-11-04', '休日'),
  ('2013-11-23', '勤労感謝の日'),
  ('2013-12-23', '天皇誕生日'),
  ('2014-01-01', '元日'),
  ('2014-01-13', '成人の日'),
  ('2014-02-11', '建国記念の日'),
  ('2014-03-21', '春分の日'),
  ('2014-04-29', '昭和の日'),
  ('2014-05-03', '憲法記念日'),
  ('2014-05-04', 'みどりの日'),
  ('2014-05-05', 'こどもの日'),
  ('2014-05-06', '休日'),
  ('2014-07-21', '海の日'),
  ('2014-09-15', '敬老の日'),
  ('2014-09-23', '秋分の日'),
  ('2014-10-13', '体育の日'),
  ('2014-11-03', '文化の日'),
  ('2014-11-23', '勤労感謝の日'),
  ('2014-11-24', '休日'),
  ('2014-12-23', '天皇誕生日'),
  ('2015-01-01', '元日'),
  ('2015-01-12', '成人の日'),
  ('2015-02-11', '建国記念の日'),
  ('2015-03-21', '春分の日'),
  ('2015-04-29', '昭和の日'),
  ('2015-05-03', '憲法記念日'),
  ('2015-05-04', 'みどりの日'),
  ('2015-05-05', 'こどもの日'),
  ('2015-05-06', '休日'),
  ('2015-07-20', '海の日'),
  ('2015-09-21', '敬老の日'),
  ('2015-09-22', '休日'),
  ('2015-09-23', '秋分の日'),
  ('2015-10-12', '体育の日'),
  ('2015-11-03', '文化の日'),
  ('2015-11-23', '勤労感謝の日'),
  ('2015-12-23', '天皇誕生日'),
  ('2016-01-01', '元日'),
  ('2016-01-11', '成人の日'),
  ('2016-02-11', '建国記念の日'),
  ('2016-03-20', '春分の日'),
  ('2016-03-21', '休日'),
  ('2016-04-29', '昭和の日'),
  ('2016-05-03', '憲法記念日'),
  ('2016-05-04', 'みどりの日'),
  ('2016-05-05', 'こどもの日'),
  ('2016-07-18', '海の日'),
  ('2016-08-11', '山の日'),
  ('2016-09-19', '敬老の日'),
  ('2016-09-22', '秋分の日'),
  ('2016-10-10', '体育の日'),
  ('2016-11-03', '文化の日'),
  ('2016-11-23', '勤労感謝の日'),
  ('2016-12-23', '天皇誕生日'),
  ('2017-01-01', '元日'),
  ('2017-01-02', '休日'),
  ('2017-01-09', '成人の日'),
  ('2017-02-11', '建国記念の日'),
  ('2017-03-20', '春分の日'),
  ('2017-04-29', '昭和の日'),
  ('2017-05-03', '憲法記念日'),
  ('2017-05-04', 'みどりの日'),
  ('2017-05-05', 'こどもの日'),
  ('2017-07-17', '海の日'),
  ('2017-08-11', '山の日'),
  ('2017-09-18', '敬老の日'),
  ('2017-09-23', '秋分の日'),
  ('2017-10-09', '体育の日'),
  ('2017-11-03', '文化の日'),
  ('2017-11-23', '勤労感謝の日'),
  ('2017-12-23', '天皇誕生日'),
  ('2018-01-01', '元日'),
  ('2018-01-08', '成人の日'),
  ('2018-02-11', '建国記念の日'),
  ('2018-02-12', '休日'),
  ('2018-03-21', '春分の日'),
  ('2018-04-29', '昭和の日'),
  ('2018-04-30', '休日'),
  ('2018-05-03', '憲法記念日'),
  ('2018-05-04', 'みどりの日'),
  ('2018-05-05', 'こどもの日'),
  ('2018-07-16', '海の日'),
  ('2018-08-11', '山の日'),
  ('2018-09-17', '敬老の日'),
  ('2018-09-23', '秋分の日'),
  ('2018-09-24', '休日'),
  ('2018-10-08', '体育の日'),
  ('2018-11-03', '文化の日'),
  ('2018-11-23', '勤労感謝の日'),
  ('2018-12-23', '天皇誕生日'),
  ('2018-12-24', '休日'),
  ('2019-01-01', '元日'),
  ('2019-01-14', '成人の日'),
  ('2019-02-11', '建国記念の日'),
  ('2019-03-21', '春分の日'),
  ('2019-04-29', '昭和の日'),
  ('2019-04-30', '休日'),
  ('2019-05-01', '休日（祝日扱い）'),
  ('2019-05-02', '休日'),
  ('2019-05-03', '憲法記念日'),
  ('2019-05-04', 'みどりの日'),
  ('2019-05-05', 'こどもの日'),
  ('2019-05-06', '休日'),
  ('2019-07-15', '海の日'),
  ('2019-08-11', '山の日'),
  ('2019-08-12', '休日'),
  ('2019-09-16', '敬老の日'),
  ('2019-09-23', '秋分の日'),
  ('2019-10-14', '体育の日（スポーツの日）'),
  ('2019-10-22', '休日（祝日扱い）'),
  ('2019-11-03', '文化の日'),
  ('2019-11-04', '休日'),
  ('2019-11-23', '勤労感謝の日'),
  ('2020-01-01', '元日'),
  ('2020-01-13', '成人の日'),
  ('2020-02-11', '建国記念の日'),
  ('2020-02-23', '天皇誕生日'),
  ('2020-02-24', '休日'),
  ('2020-03-20', '春分の日'),
  ('2020-04-29', '昭和の日'),
  ('2020-05-03', '憲法記念日'),
  ('2020-05-04', 'みどりの日'),
  ('2020-05-05', 'こどもの日'),
  ('2020-05-06', '休日'),
  ('2020-07-23', '海の日'),
  ('2020-07-24', 'スポーツの日'),
  ('2020-08-10', '山の日'),
  ('2020-09-21', '敬老の日'),
  ('2020-09-22', '秋分の日'),
  ('2020-11-03', '文化の日'),
  ('2020-11-23', '勤労感謝の日'),
  ('2021-01-01', '元日'),
  ('2021-01-11', '成人の日'),
  ('2021-02-11', '建国記念の日'),
  ('2021-02-23', '天皇誕生日'),
  ('2021-03-20', '春分の日'),
  ('2021-04-29', '昭和の日'),
  ('2021-05-03', '憲法記念日'),
  ('2021-05-04', 'みどりの日'),
  ('2021-05-05', 'こどもの日'),
  ('2021-07-22', '海の日'),
  ('2021-07-23', 'スポーツの日'),
  ('2021-08-08', '山の日'),
  ('2021-08-09', '休日'),
  ('2021-09-20', '敬老の日'),
  ('2021-09-23', '秋分の日'),
  ('2021-11-03', '文化の日'),
  ('2021-11-23', '勤労感謝の日'),
  ('2022-01-01', '元日'),
  ('2022-01-10', '成人の日'),
  ('2022-02-11', '建国記念の日'),
  ('2022-02-23', '天皇誕生日'),
  ('2022-03-21', '春分の日'),
  ('2022-04-29', '昭和の日'),
  ('2022-05-03', '憲法記念日'),
  ('2022-05-04', 'みどりの日'),
  ('2022-05-05', 'こどもの日'),
  ('2022-07-18', '海の日'),
  ('2022-08-11', '山の日'),
  ('2022-09-19', '敬老の日'),
  ('2022-09-23', '秋分の日'),
  ('2022-10-10', 'スポーツの日'),
  ('2022-11-03', '文化の日'),
  ('2022-11-23', '勤労感謝の日'),
  ('2023-01-01', '元日'),
  ('2023-01-02', '休日'),
  ('2023-01-09', '成人の日'),
  ('2023-02-11', '建国記念の日'),
  ('2023-02-23', '天皇誕生日'),
  ('2023-03-21', '春分の日'),
  ('2023-04-29', '昭和の日'),
  ('2023-05-03', '憲法記念日'),
  ('2023-05-04', 'みどりの日'),
  ('2023-05-05', 'こどもの日'),
  ('2023-07-17', '海の日'),
  ('2023-08-11', '山の日'),
  ('2023-09-18', '敬老の日'),
  ('2023-09-23', '秋分の日'),
  ('2023-10-09', 'スポーツの日'),
  ('2023-11-03', '文化の日'),
  ('2023-11-23', '勤労感謝の日'),
  ('2024-01-01', '元日'),
  ('2024-01-08', '成人の日'),
  ('2024-02-11', '建国記念の日'),
  ('2024-02-12', '休日'),
  ('2024-02-23', '天皇誕生日'),
  ('2024-03-20', '春分の日'),
  ('2024-04-29', '昭和の日'),
  ('2024-05-03', '憲法記念日'),
  ('2024-05-04', 'みどりの日'),
  ('2024-05-05', 'こどもの日'),
  ('2024-05-06', '休日'),
  ('2024-07-15', '海の日'),
  ('2024-08-11', '山の日'),
  ('2024-08-12', '休日'),
  ('2024-09-16', '敬老の日'),
  ('2024-09-22', '秋分の日'),
  ('2024-09-23', '休日'),
  ('2024-10-14', 'スポーツの日'),
  ('2024-11-03', '文化の日'),
  ('2024-11-04', '休日'),
  ('2024-11-23', '勤労感謝の日'),
  ('2025-01-01', '元日'),
  ('2025-01-13', '成人の日'),
  ('2025-02-11', '建国記念の日'),
  ('2025-02-23', '天皇誕生日'),
  ('2025-02-24', '休日'),
  ('2025-03-20', '春分の日'),
  ('2025-04-29', '昭和の日'),
  ('2025-05-03', '憲法記念日'),
  ('2025-05-04', 'みどりの日'),
  ('2025-05-05', 'こどもの日'),
  ('2025-05-06', '休日'),
  ('2025-07-21', '海の日'),
  ('2025-08-11', '山の日'),
  ('2025-09-15', '敬老の日'),
  ('2025-09-23', '秋分の日'),
  ('2025-10-13', 'スポーツの日'),
  ('2025-11-03', '文化の日'),
  ('2025-11-23', '勤労感謝の日'),
  ('2025-11-24', '休日'),
  ('2026-01-01', '元日'),
  ('2026-01-12', '成人の日'),
  ('2026-02-11', '建国記念の日'),
  ('2026-02-23', '天皇誕生日'),
  ('2026-03-20', '春分の日'),
  ('2026-04-29', '昭和の日'),
  ('2026-05-03', '憲法記念日'),
  ('2026-05-04', 'みどりの日'),
  ('2026-05-05', 'こどもの日'),
  ('2026-05-06', '休日'),
  ('2026-07-20', '海の日'),
  ('2026-08-11', '山の日'),
  ('2026-09-21', '敬老の日'),
  ('2026-09-22', '休日'),
  ('2026-09-23', '秋分の日'),
  ('2026-10-12', 'スポーツの日'),
  ('2026-11-03', '文化の日'),
  ('2026-11-23', '勤労感謝の日'),
  ('2027-01-01', '元日'),
  ('2027-01-11', '成人の日'),
  ('2027-02-11', '建国記念の日'),
  ('2027-02-23', '天皇誕生日'),
  ('2027-03-21', '春分の日'),
  ('2027-03-22', '休日'),
  ('2027-04-29', '昭和の日'),
  ('2027-05-03', '憲法記念日'),
  ('2027-05-04', 'みどりの日'),
  ('2027-05-05', 'こどもの日'),
  ('2027-07-19', '海の日'),
  ('2027-08-11', '山の日'),
  ('2027-09-20', '敬老の日'),
  ('2027-09-23', '秋分の日'),
  ('2027-10-11', 'スポーツの日'),
  ('2027-11-03', '文化の日'),
  ('2027-11-23', '勤労感謝の日');
select uf_test.chk_holidays(2027);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2028-01-01', date '2028-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2029-01-01', date '2029-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2030-01-01', date '2030-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2031-01-01', date '2031-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2032-01-01', date '2032-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2033-01-01', date '2033-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2034-01-01', date '2034-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2035-01-01', date '2035-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2036-01-01', date '2036-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2037-01-01', date '2037-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2038-01-01', date '2038-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2039-01-01', date '2039-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2040-01-01', date '2040-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2041-01-01', date '2041-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2042-01-01', date '2042-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2043-01-01', date '2043-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2044-01-01', date '2044-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2045-01-01', date '2045-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2046-01-01', date '2046-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2047-01-01', date '2047-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2048-01-01', date '2048-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2049-01-01', date '2049-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2050-01-01', date '2050-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2051-01-01', date '2051-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2052-01-01', date '2052-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2053-01-01', date '2053-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2054-01-01', date '2054-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2055-01-01', date '2055-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2056-01-01', date '2056-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2057-01-01', date '2057-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2058-01-01', date '2058-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2059-01-01', date '2059-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2060-01-01', date '2060-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2061-01-01', date '2061-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2062-01-01', date '2062-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2063-01-01', date '2063-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2064-01-01', date '2064-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2065-01-01', date '2065-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2066-01-01', date '2066-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2067-01-01', date '2067-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2068-01-01', date '2068-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2069-01-01', date '2069-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2070-01-01', date '2070-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2071-01-01', date '2071-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2072-01-01', date '2072-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2073-01-01', date '2073-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2074-01-01', date '2074-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2075-01-01', date '2075-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2076-01-01', date '2076-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2077-01-01', date '2077-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2078-01-01', date '2078-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2079-01-01', date '2079-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2080-01-01', date '2080-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2081-01-01', date '2081-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2082-01-01', date '2082-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2083-01-01', date '2083-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2084-01-01', date '2084-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2085-01-01', date '2085-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2086-01-01', date '2086-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2087-01-01', date '2087-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2088-01-01', date '2088-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2089-01-01', date '2089-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2090-01-01', date '2090-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2091-01-01', date '2091-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2092-01-01', date '2092-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2093-01-01', date '2093-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2094-01-01', date '2094-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2095-01-01', date '2095-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2096-01-01', date '2096-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2097-01-01', date '2097-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2098-01-01', date '2098-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
select uf_test.chk('holidays_forecast', '1', $uf$(select case when count(*) between 16 and 22 then '1' else '0' end from generate_series(date '2099-01-01', date '2099-12-31', interval '1 day') g where hikarikit.dates_holidays_is_holiday(g::date))$uf$);
