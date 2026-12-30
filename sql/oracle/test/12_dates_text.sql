-- tools/sql/gen_oracle.py で生成。手で編集しない。
begin
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026/1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/1/5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/1/5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026.1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026.1.5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026.1.5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('20260105'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20260105'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''20260105'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026/01/05'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/01/05'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/01/05'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026.01.05'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026.01.05'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026.01.05'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-1-5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-1-5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-1-5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和8年1月5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年1月5日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年1月5日'')', null); end;
  begin t.chk('dates_text', '2019-05-01', nvl(to_char(hikarikit.dates_text_parse_date('令和元年5月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和元年5月1日'')', null);
  exception when others then t.err('dates_text', '2019-05-01', sqlcode, sqlerrm, 'dates.text.parse_date(''令和元年5月1日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('R8.1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R8.1.5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''R8.1.5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('R08.01.05'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R08.01.05'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''R08.01.05'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令8.1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令8.1.5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令8.1.5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('r8/1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''r8/1/5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''r8/1/5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和8.1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8.1.5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8.1.5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('R8-1-5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R8-1-5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''R8-1-5'')', null); end;
  begin t.chk('dates_text', '2019-05-01', nvl(to_char(hikarikit.dates_text_parse_date('R元年5月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R元年5月1日'')', null);
  exception when others then t.err('dates_text', '2019-05-01', sqlcode, sqlerrm, 'dates.text.parse_date(''R元年5月1日'')', null); end;
  begin t.chk('dates_text', '2019-05-01', nvl(to_char(hikarikit.dates_text_parse_date('令和01年5月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和01年5月1日'')', null);
  exception when others then t.err('dates_text', '2019-05-01', sqlcode, sqlerrm, 'dates.text.parse_date(''令和01年5月1日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和8年01月05日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年01月05日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年01月05日'')', null); end;
  begin t.chk('dates_text', '2019-04-30', nvl(to_char(hikarikit.dates_text_parse_date('平成31年4月30日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成31年4月30日'')', null);
  exception when others then t.err('dates_text', '2019-04-30', sqlcode, sqlerrm, 'dates.text.parse_date(''平成31年4月30日'')', null); end;
  begin t.chk('dates_text', '2019-04-30', nvl(to_char(hikarikit.dates_text_parse_date('H31.4.30'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''H31.4.30'')', null);
  exception when others then t.err('dates_text', '2019-04-30', sqlcode, sqlerrm, 'dates.text.parse_date(''H31.4.30'')', null); end;
  begin t.chk('dates_text', '2019-04-30', nvl(to_char(hikarikit.dates_text_parse_date('平31.4.30'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平31.4.30'')', null);
  exception when others then t.err('dates_text', '2019-04-30', sqlcode, sqlerrm, 'dates.text.parse_date(''平31.4.30'')', null); end;
  begin t.chk('dates_text', '1989-01-08', nvl(to_char(hikarikit.dates_text_parse_date('平成元年1月8日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成元年1月8日'')', null);
  exception when others then t.err('dates_text', '1989-01-08', sqlcode, sqlerrm, 'dates.text.parse_date(''平成元年1月8日'')', null); end;
  begin t.chk('dates_text', '1989-01-07', nvl(to_char(hikarikit.dates_text_parse_date('昭和64年1月7日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''昭和64年1月7日'')', null);
  exception when others then t.err('dates_text', '1989-01-07', sqlcode, sqlerrm, 'dates.text.parse_date(''昭和64年1月7日'')', null); end;
  begin t.chk('dates_text', '1989-01-07', nvl(to_char(hikarikit.dates_text_parse_date('S64.1.7'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''S64.1.7'')', null);
  exception when others then t.err('dates_text', '1989-01-07', sqlcode, sqlerrm, 'dates.text.parse_date(''S64.1.7'')', null); end;
  begin t.chk('dates_text', '1926-12-25', nvl(to_char(hikarikit.dates_text_parse_date('昭和元年12月25日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''昭和元年12月25日'')', null);
  exception when others then t.err('dates_text', '1926-12-25', sqlcode, sqlerrm, 'dates.text.parse_date(''昭和元年12月25日'')', null); end;
  begin t.chk('dates_text', '1926-12-24', nvl(to_char(hikarikit.dates_text_parse_date('大正15年12月24日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''大正15年12月24日'')', null);
  exception when others then t.err('dates_text', '1926-12-24', sqlcode, sqlerrm, 'dates.text.parse_date(''大正15年12月24日'')', null); end;
  begin t.chk('dates_text', '1926-12-24', nvl(to_char(hikarikit.dates_text_parse_date('T15.12.24'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''T15.12.24'')', null);
  exception when others then t.err('dates_text', '1926-12-24', sqlcode, sqlerrm, 'dates.text.parse_date(''T15.12.24'')', null); end;
  begin t.chk('dates_text', '1912-07-30', nvl(to_char(hikarikit.dates_text_parse_date('大正元年7月30日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''大正元年7月30日'')', null);
  exception when others then t.err('dates_text', '1912-07-30', sqlcode, sqlerrm, 'dates.text.parse_date(''大正元年7月30日'')', null); end;
  begin t.chk('dates_text', '1912-07-29', nvl(to_char(hikarikit.dates_text_parse_date('明治45年7月29日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明治45年7月29日'')', null);
  exception when others then t.err('dates_text', '1912-07-29', sqlcode, sqlerrm, 'dates.text.parse_date(''明治45年7月29日'')', null); end;
  begin t.chk('dates_text', '1912-07-29', nvl(to_char(hikarikit.dates_text_parse_date('M45.7.29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''M45.7.29'')', null);
  exception when others then t.err('dates_text', '1912-07-29', sqlcode, sqlerrm, 'dates.text.parse_date(''M45.7.29'')', null); end;
  begin t.chk('dates_text', '1873-01-01', nvl(to_char(hikarikit.dates_text_parse_date('明6.1.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明6.1.1'')', null);
  exception when others then t.err('dates_text', '1873-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''明6.1.1'')', null); end;
  begin t.chk('dates_text', '1873-01-01', nvl(to_char(hikarikit.dates_text_parse_date('明治6年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明治6年1月1日'')', null);
  exception when others then t.err('dates_text', '1873-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''明治6年1月1日'')', null); end;
  begin t.chk('dates_text', '1873-01-01', nvl(to_char(hikarikit.dates_text_parse_date('M06.01.01'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''M06.01.01'')', null);
  exception when others then t.err('dates_text', '1873-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''M06.01.01'')', null); end;
  begin t.chk('dates_text', '2099-12-31', nvl(to_char(hikarikit.dates_text_parse_date('令和81年12月31日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和81年12月31日'')', null);
  exception when others then t.err('dates_text', '2099-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''令和81年12月31日'')', null); end;
  begin t.chk('dates_text', '2099-12-31', nvl(to_char(hikarikit.dates_text_parse_date('R81.12.31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R81.12.31'')', null);
  exception when others then t.err('dates_text', '2099-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''R81.12.31'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月五日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月五日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('二千二十六年一月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二千二十六年一月五日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''二千二十六年一月五日'')', null); end;
  begin t.chk('dates_text', '2026-12-31', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年十二月三十一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年十二月三十一日'')', null);
  exception when others then t.err('dates_text', '2026-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年十二月三十一日'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和八年一月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和八年一月五日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和八年一月五日'')', null); end;
  begin t.chk('dates_text', '2019-05-01', nvl(to_char(hikarikit.dates_text_parse_date('令和元年五月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和元年五月一日'')', null);
  exception when others then t.err('dates_text', '2019-05-01', sqlcode, sqlerrm, 'dates.text.parse_date(''令和元年五月一日'')', null); end;
  begin t.chk('dates_text', '2030-12-25', nvl(to_char(hikarikit.dates_text_parse_date('令和十二年十二月二十五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和十二年十二月二十五日'')', null);
  exception when others then t.err('dates_text', '2030-12-25', sqlcode, sqlerrm, 'dates.text.parse_date(''令和十二年十二月二十五日'')', null); end;
  begin t.chk('dates_text', '2019-04-30', nvl(to_char(hikarikit.dates_text_parse_date('平成三十一年四月三十日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成三十一年四月三十日'')', null);
  exception when others then t.err('dates_text', '2019-04-30', sqlcode, sqlerrm, 'dates.text.parse_date(''平成三十一年四月三十日'')', null); end;
  begin t.chk('dates_text', '1989-01-07', nvl(to_char(hikarikit.dates_text_parse_date('昭和六十四年一月七日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''昭和六十四年一月七日'')', null);
  exception when others then t.err('dates_text', '1989-01-07', sqlcode, sqlerrm, 'dates.text.parse_date(''昭和六十四年一月七日'')', null); end;
  begin t.chk('dates_text', '2026-12-09', nvl(to_char(hikarikit.dates_text_parse_date('二千二十六年十二月九日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二千二十六年十二月九日'')', null);
  exception when others then t.err('dates_text', '2026-12-09', sqlcode, sqlerrm, 'dates.text.parse_date(''二千二十六年十二月九日'')', null); end;
  begin t.chk('dates_text', '1999-12-31', nvl(to_char(hikarikit.dates_text_parse_date('千九百九十九年十二月三十一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''千九百九十九年十二月三十一日'')', null);
  exception when others then t.err('dates_text', '1999-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''千九百九十九年十二月三十一日'')', null); end;
  begin t.chk('dates_text', '2026-10-10', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一〇月一〇日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一〇月一〇日'')', null);
  exception when others then t.err('dates_text', '2026-10-10', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一〇月一〇日'')', null); end;
  begin t.chk('dates_text', '2026-10-10', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年十月十日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年十月十日'')', null);
  exception when others then t.err('dates_text', '2026-10-10', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年十月十日'')', null); end;
  begin t.chk('dates_text', '2038-01-01', nvl(to_char(hikarikit.dates_text_parse_date('令和二十年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和二十年一月一日'')', null);
  exception when others then t.err('dates_text', '2038-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''令和二十年一月一日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026年一月5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年一月5日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年一月5日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和八年1月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和八年1月五日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和八年1月五日'')', null); end;
  begin t.chk('dates_text', '1000-01-01', nvl(to_char(hikarikit.dates_text_parse_date('千年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''千年一月一日'')', null);
  exception when others then t.err('dates_text', '1000-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''千年一月一日'')', null); end;
  begin t.chk('dates_text', '2000-02-29', nvl(to_char(hikarikit.dates_text_parse_date('二千年二月二十九日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二千年二月二十九日'')', null);
  exception when others then t.err('dates_text', '2000-02-29', sqlcode, sqlerrm, 'dates.text.parse_date(''二千年二月二十九日'')', null); end;
  begin t.chk('dates_text', '2000-02-29', nvl(to_char(hikarikit.dates_text_parse_date('二〇〇〇年二月二十九日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇〇〇年二月二十九日'')', null);
  exception when others then t.err('dates_text', '2000-02-29', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇〇〇年二月二十九日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('二千二十六年一月五日（月）'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二千二十六年一月五日（月）'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''二千二十六年一月五日（月）'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('２０２６年１月５日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''２０２６年１月５日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''２０２６年１月５日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('２０２６／１／５'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''２０２６／１／５'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''２０２６／１／５'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('２０２６－０１－０５'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''２０２６－０１－０５'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''２０２６－０１－０５'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('Ｒ８．１．５'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''Ｒ８．１．５'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''Ｒ８．１．５'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('ｒ８／１／５'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''ｒ８／１／５'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''ｒ８／１／５'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('２０２６０１０５'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''２０２６０１０５'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''２０２６０１０５'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和８年１月５日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和８年１月５日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和８年１月５日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('　2026-01-05　'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''\u30002026-01-05\u3000'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''\u30002026-01-05\u3000'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('  2026/1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''  2026/1/5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''  2026/1/5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(月)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(月)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05（月）'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05（月）'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05（月）'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05 (月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05 (月)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05 (月)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05　（月）'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05\u3000（月）'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05\u3000（月）'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5日(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5日(月)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5日(月)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5日月曜日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5日月曜日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5日月曜日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5日 月曜日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5日 月曜日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5日 月曜日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(月曜日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(月曜日)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(月曜日)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(Mon)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(Mon)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(Mon)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(mon)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(mon)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(mon)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(MONDAY)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(MONDAY)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(MONDAY)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05 (Monday)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05 (Monday)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05 (Monday)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和8年1月5日（月）'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年1月5日（月）'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年1月5日（月）'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('R8.1.5(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R8.1.5(月)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''R8.1.5(月)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和8年1月5日(Mon)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年1月5日(Mon)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年1月5日(Mon)'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('20260105(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20260105(月)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''20260105(月)'')', null); end;
  begin t.chk('dates_text', '2026-01-11', nvl(to_char(hikarikit.dates_text_parse_date('2026/1/11(日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/1/11(日)'')', null);
  exception when others then t.err('dates_text', '2026-01-11', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/1/11(日)'')', null); end;
  begin t.chk('dates_text', '2026-01-11', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月11日日曜日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月11日日曜日'')', null);
  exception when others then t.err('dates_text', '2026-01-11', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月11日日曜日'')', null); end;
  begin t.chk('dates_text', '2026-01-10', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-10(土)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-10(土)'')', null);
  exception when others then t.err('dates_text', '2026-01-10', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-10(土)'')', null); end;
  begin t.chk('dates_text', '2026-01-04', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-04(日曜日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-04(日曜日)'')', null);
  exception when others then t.err('dates_text', '2026-01-04', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-04(日曜日)'')', null); end;
  begin t.chk('dates_text', '0001-01-01', nvl(to_char(hikarikit.dates_text_parse_date('0001-01-01'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0001-01-01'')', null);
  exception when others then t.err('dates_text', '0001-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''0001-01-01'')', null); end;
  begin t.chk('dates_text', '0001-01-01', nvl(to_char(hikarikit.dates_text_parse_date('0001-01-01(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0001-01-01(月)'')', null);
  exception when others then t.err('dates_text', '0001-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''0001-01-01(月)'')', null); end;
  begin t.chk('dates_text', '9999-12-31', nvl(to_char(hikarikit.dates_text_parse_date('9999-12-31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''9999-12-31'')', null);
  exception when others then t.err('dates_text', '9999-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''9999-12-31'')', null); end;
  begin t.chk('dates_text', '9999-12-31', nvl(to_char(hikarikit.dates_text_parse_date('9999-12-31(金)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''9999-12-31(金)'')', null);
  exception when others then t.err('dates_text', '9999-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''9999-12-31(金)'')', null); end;
  begin t.chk('dates_text', '2000-02-29', nvl(to_char(hikarikit.dates_text_parse_date('2000-02-29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2000-02-29'')', null);
  exception when others then t.err('dates_text', '2000-02-29', sqlcode, sqlerrm, 'dates.text.parse_date(''2000-02-29'')', null); end;
  begin t.chk('dates_text', '2400-02-29', nvl(to_char(hikarikit.dates_text_parse_date('2400-02-29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2400-02-29'')', null);
  exception when others then t.err('dates_text', '2400-02-29', sqlcode, sqlerrm, 'dates.text.parse_date(''2400-02-29'')', null); end;
  begin t.chk('dates_text', '0004-02-29', nvl(to_char(hikarikit.dates_text_parse_date('0004-02-29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0004-02-29'')', null);
  exception when others then t.err('dates_text', '0004-02-29', sqlcode, sqlerrm, 'dates.text.parse_date(''0004-02-29'')', null); end;
  begin t.chk('dates_text', '1873-01-01', nvl(to_char(hikarikit.dates_text_parse_date('1873-01-01'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1873-01-01'')', null);
  exception when others then t.err('dates_text', '1873-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''1873-01-01'')', null); end;
  begin t.chk('dates_text', '1873-01-01', nvl(to_char(hikarikit.dates_text_parse_date('1873-01-01(水)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1873-01-01(水)'')', null);
  exception when others then t.err('dates_text', '1873-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''1873-01-01(水)'')', null); end;
  begin t.chk('dates_text', '2099-12-31', nvl(to_char(hikarikit.dates_text_parse_date('2099-12-31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2099-12-31'')', null);
  exception when others then t.err('dates_text', '2099-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''2099-12-31'')', null); end;
  begin t.chk('dates_text', '2099-12-31', nvl(to_char(hikarikit.dates_text_parse_date('R81.12.31(木)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R81.12.31(木)'')', null);
  exception when others then t.err('dates_text', '2099-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''R81.12.31(木)'')', null); end;
  begin t.chk('dates_text', '1989-01-08', nvl(to_char(hikarikit.dates_text_parse_date('平成1年1月8日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成1年1月8日'')', null);
  exception when others then t.err('dates_text', '1989-01-08', sqlcode, sqlerrm, 'dates.text.parse_date(''平成1年1月8日'')', null); end;
  begin t.chk('dates_text', '1989-01-08', nvl(to_char(hikarikit.dates_text_parse_date('H1.1.8'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''H1.1.8'')', null);
  exception when others then t.err('dates_text', '1989-01-08', sqlcode, sqlerrm, 'dates.text.parse_date(''H1.1.8'')', null); end;
  begin t.chk('dates_text', '1926-12-25', nvl(to_char(hikarikit.dates_text_parse_date('昭和1年12月25日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''昭和1年12月25日'')', null);
  exception when others then t.err('dates_text', '1926-12-25', sqlcode, sqlerrm, 'dates.text.parse_date(''昭和1年12月25日'')', null); end;
  begin t.chk('dates_text', '1912-07-30', nvl(to_char(hikarikit.dates_text_parse_date('T1.7.30'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''T1.7.30'')', null);
  exception when others then t.err('dates_text', '1912-07-30', sqlcode, sqlerrm, 'dates.text.parse_date(''T1.7.30'')', null); end;
  begin t.chk('dates_text', '2019-05-01', nvl(to_char(hikarikit.dates_text_parse_date('令和1年5月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和1年5月1日'')', null);
  exception when others then t.err('dates_text', '2019-05-01', sqlcode, sqlerrm, 'dates.text.parse_date(''令和1年5月1日'')', null); end;
  begin t.chk('dates_text', '2026-12-09', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-09'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-09'')', null);
  exception when others then t.err('dates_text', '2026-12-09', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-09'')', null); end;
  begin t.chk('dates_text', '2026-12-09', nvl(to_char(hikarikit.dates_text_parse_date('2026/12/9'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/12/9'')', null);
  exception when others then t.err('dates_text', '2026-12-09', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/12/9'')', null); end;
  begin t.chk('dates_text', '2026-12-09', nvl(to_char(hikarikit.dates_text_parse_date('2026.12.9'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026.12.9'')', null);
  exception when others then t.err('dates_text', '2026-12-09', sqlcode, sqlerrm, 'dates.text.parse_date(''2026.12.9'')', null); end;
  begin t.chk('dates_text', '2026-12-09', nvl(to_char(hikarikit.dates_text_parse_date('20261209'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20261209'')', null);
  exception when others then t.err('dates_text', '2026-12-09', sqlcode, sqlerrm, 'dates.text.parse_date(''20261209'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('26/1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''26/1/5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''26/1/5'')', '番号まで',
    sys.odcivarchar2list('26/1/5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1/5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''1/5'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026/1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/1'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/1'')', '番号まで',
    sys.odcivarchar2list('2026/1')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01'')', '番号まで',
    sys.odcivarchar2list('2026-01')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('202601'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''202601'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''202601'')', '番号まで',
    sys.odcivarchar2list('202601')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026010'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026010'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026010'')', '番号まで',
    sys.odcivarchar2list('2026010')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('202601050'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''202601050'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''202601050'')', '番号まで',
    sys.odcivarchar2list('202601050')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('20260'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20260'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''20260'')', '番号まで',
    sys.odcivarchar2list('20260')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月'')', '番号まで',
    sys.odcivarchar2list('2026年1月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5'')', '番号まで',
    sys.odcivarchar2list('2026年1月5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5日日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5日日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5日日'')', '番号まで',
    sys.odcivarchar2list('2026年1月5日日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5日です'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5日です'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5日です'')', '番号まで',
    sys.odcivarchar2list('2026年1月5日です')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026/1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/1.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/1.5'')', '番号まで',
    sys.odcivarchar2list('2026/1.5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-1/5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-1/5'')', '番号まで',
    sys.odcivarchar2list('2026-1/5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026.01-05'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026.01-05'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026.01-05'')', '番号まで',
    sys.odcivarchar2list('2026.01-05')); end;
end;
/
begin
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1/5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1/5'')', '番号まで',
    sys.odcivarchar2list('2026年1/5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026/1/5/'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/1/5/'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/1/5/'')', '番号まで',
    sys.odcivarchar2list('2026/1/5/')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('/2026/1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''/2026/1/5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''/2026/1/5'')', '番号まで',
    sys.odcivarchar2list('/2026/1/5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026//1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026//1/5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026//1/5'')', '番号まで',
    sys.odcivarchar2list('2026//1/5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-1-5-'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-1-5-'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-1-5-'')', '番号まで',
    sys.odcivarchar2list('2026-1-5-')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026 1 5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026 1 5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026 1 5'')', '番号まで',
    sys.odcivarchar2list('2026 1 5')); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026 年 1 月 5 日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026 年 1 月 5 日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026 年 1 月 5 日'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05 01:00'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05 01:00'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05 01:00'')', '番号まで',
    sys.odcivarchar2list('2026-01-05 01:00')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05T00:00'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05T00:00'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05T00:00'')', '番号まで',
    sys.odcivarchar2list('2026-01-05T00:00')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date(' '), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date('' '')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date('' '')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和8'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和8年'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和8年1月'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年1月'')', '番号まで',
    sys.odcivarchar2list('令和8年1月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和8年1月5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年1月5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年1月5'')', '番号まで',
    sys.odcivarchar2list('令和8年1月5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和8年1月5日です'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年1月5日です'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年1月5日です'')', '番号まで',
    sys.odcivarchar2list('令和8年1月5日です')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和八年一月五'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和八年一月五'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和八年一月五'')', '番号まで',
    sys.odcivarchar2list('令和八年一月五')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和二年5月'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和二年5月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和二年5月'')', '番号まで',
    sys.odcivarchar2list('令和二年5月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R1.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R1.5'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R1年5.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R1年5.1'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R1年5.1'')', '番号まで',
    sys.odcivarchar2list('R1年5.1')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R1.5.1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R1.5.1日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R1.5.1日'')', '番号まで',
    sys.odcivarchar2list('R1.5.1日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('X1.5.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''X1.5.1'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''X1.5.1'')', '番号まで',
    sys.odcivarchar2list('X1.5.1')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('Z8.1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''Z8.1.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''Z8.1.5'')', '番号まで',
    sys.odcivarchar2list('Z8.1.5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('8.1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''8.1.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''8.1.5'')', '番号まで',
    sys.odcivarchar2list('8.1.5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R.1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R.1.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R.1.5'')', '番号まで',
    sys.odcivarchar2list('R.1.5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R8..5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R8..5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R8..5'')', '番号まで',
    sys.odcivarchar2list('R8..5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和8年1月5日 月'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年1月5日 月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年1月5日 月'')', '番号まで',
    sys.odcivarchar2list('令和8年1月5日 月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和8.1.5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8.1.5日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8.1.5日'')', '番号まで',
    sys.odcivarchar2list('令和8.1.5日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R元.5.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R元.5.1'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R元.5.1'')', '番号まで',
    sys.odcivarchar2list('R元.5.1')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R元5.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R元5.1'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R元5.1'')', '番号まで',
    sys.odcivarchar2list('R元5.1')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和元.5.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和元.5.1'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和元.5.1'')', '番号まで',
    sys.odcivarchar2list('令和元.5.1')); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和 8 年 1 月 5 日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和 8 年 1 月 5 日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和 8 年 1 月 5 日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和8年 1月5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年 1月5日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年 1月5日'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月五日五'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月五日五'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月五日五'')', '番号まで',
    sys.odcivarchar2list('二〇二六年一月五日五')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年二千一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年二千一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年二千一月一日'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二千二〇二六年一月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二千二〇二六年一月五日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二千二〇二六年一月五日'')', '番号まで',
    sys.odcivarchar2list('二千二〇二六年一月五日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二十六年一月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二十六年一月五日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二十六年一月五日'')', '番号まで',
    sys.odcivarchar2list('二十六年一月五日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二六年一月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二六年一月五日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二六年一月五日'')', '番号まで',
    sys.odcivarchar2list('二六年一月五日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六一月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六一月五日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六一月五日'')', '番号まで',
    sys.odcivarchar2list('二〇二六一月五日')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二千年二〇月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二千年二〇月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二千年二〇月一日'')', '番号まで'); end;
end;
/
begin
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六.一.五'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六.一.五'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六.一.五'')', '番号まで',
    sys.odcivarchar2list('二〇二六.一.五')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六/1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六/1/5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六/1/5'')', '番号まで',
    sys.odcivarchar2list('二〇二六/1/5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月五日〇'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月五日〇'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月五日〇'')', '番号まで',
    sys.odcivarchar2list('二〇二六年一月五日〇')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年百千一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年百千一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年百千一月一日'')', '番号まで',
    sys.odcivarchar2list('二〇二六年百千一月一日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月十十日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月十十日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月十十日'')', '番号まで',
    sys.odcivarchar2list('二〇二六年一月十十日')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月〇五〇日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月〇五〇日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月〇五〇日'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月五十日の'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月五十日の'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月五十日の'')', '番号まで',
    sys.odcivarchar2list('二〇二六年一月五十日の')); end;
  begin t.chk('dates_text', '0123-01-01', nvl(to_char(hikarikit.dates_text_parse_date('〇一二三年〇一月〇一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''〇一二三年〇一月〇一日'')', null);
  exception when others then t.err('dates_text', '0123-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''〇一二三年〇一月〇一日'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('西暦2026年1月5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''西暦2026年1月5日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''西暦2026年1月5日'')', '番号まで',
    sys.odcivarchar2list('西暦2026年1月5日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5日(月曜)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5日(月曜)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5日(月曜)'')', '番号まで',
    sys.odcivarchar2list('2026年1月5日(月曜)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(月月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(月月)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(月月)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(月月)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(Mo)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(Mo)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(Mo)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(Mo)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(Mon'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(Mon'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(Mon'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(Mon')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05 Mon'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05 Mon'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05 Mon'')', '番号まで',
    sys.odcivarchar2list('2026-01-05 Mon')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05月'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05月'')', '番号まで',
    sys.odcivarchar2list('2026-01-05月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(火曜日曜)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(火曜日曜)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(火曜日曜)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(火曜日曜)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05()'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05()'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05()'')', '番号まで',
    sys.odcivarchar2list('2026-01-05()')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05 (月) 以降'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05 (月) 以降'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05 (月) 以降'')', '番号まで',
    sys.odcivarchar2list('2026-01-05 (月) 以降')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''(月)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''(月)'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('月曜日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''月曜日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''月曜日'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('(月)2026-01-05'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''(月)2026-01-05'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''(月)2026-01-05'')', '番号まで',
    sys.odcivarchar2list('(月)2026-01-05')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('２０２６年１月５日月'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''２０２６年１月５日月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''２０２６年１月５日月'')', '番号まで',
    sys.odcivarchar2list('２０２６年１月５日月')); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05（月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05（月)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05（月)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(月）'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(月）'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(月）'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R08.01.05.'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R08.01.05.'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R08.01.05.'')', '番号まで',
    sys.odcivarchar2list('R08.01.05.')); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和８年１月５日 '), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和８年１月５日 '')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和８年１月５日 '')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date(' 1月5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date('' 1月5日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date('' 1月5日'')', '番号まで',
    sys.odcivarchar2list(' 1月5日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R-8-1-5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R-8-1-5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R-8-1-5'')', '番号まで',
    sys.odcivarchar2list('R-8-1-5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R8-1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R8-1.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R8-1.5'')', '番号まで',
    sys.odcivarchar2list('R8-1.5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R8.1-5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R8.1-5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R8.1-5'')', '番号まで',
    sys.odcivarchar2list('R8.1-5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-1-5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-1-5日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-1-5日'')', '番号まで',
    sys.odcivarchar2list('2026-1-5日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年01月05日日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年01月05日日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年01月05日日'')', '番号まで',
    sys.odcivarchar2list('2026年01月05日日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月五日（月曜日曜日）'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月五日（月曜日曜日）'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月五日（月曜日曜日）'')', '番号まで',
    sys.odcivarchar2list('二〇二六年一月五日（月曜日曜日）')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('0000-00-00(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0000-00-00(月)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''0000-00-00(月)'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('abc'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''abc'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''abc'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('あいうえお'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''あいうえお'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''あいうえお'')', '番号まで',
    sys.odcivarchar2list('あいうえお')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(Foo)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(Foo)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(Foo)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(Foo)')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026/2/30'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/2/30'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/2/30'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-02-29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-02-29'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-02-29'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-04-31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-04-31'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-04-31'')', '番号まで'); end;
end;
/
begin
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-13-01'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-13-01'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-13-01'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-00-10'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-00-10'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-00-10'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-00'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-00'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-00'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-32'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-32'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-32'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2025-02-29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2025-02-29'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2025-02-29'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('1900-02-29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1900-02-29'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''1900-02-29'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2100-02-29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2100-02-29'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2100-02-29'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('20260230'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20260230'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''20260230'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('20261301'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20261301'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''20261301'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('20260100'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20260100'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''20260100'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026年2月30日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年2月30日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年2月30日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026年13月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年13月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年13月1日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026年0月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年0月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年0月1日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月0日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月0日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月0日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026/06/31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/06/31'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/06/31'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026/11/31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/11/31'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/11/31'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026/09/31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/09/31'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/09/31'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('平成32年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成32年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成32年1月1日'')', '番号まで',
    sys.odcivarchar2list('平成32年1月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('平成31年5月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成31年5月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成31年5月1日'')', '番号まで',
    sys.odcivarchar2list('平成31年5月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('平成31年4月31日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成31年4月31日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成31年4月31日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('平成元年1月7日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成元年1月7日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成元年1月7日'')', '番号まで',
    sys.odcivarchar2list('平成元年1月7日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('昭和64年1月8日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''昭和64年1月8日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''昭和64年1月8日'')', '番号まで',
    sys.odcivarchar2list('昭和64年1月8日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('S64.1.8'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''S64.1.8'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''S64.1.8'')', '番号まで',
    sys.odcivarchar2list('S64.1.8')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('昭和65年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''昭和65年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''昭和65年1月1日'')', '番号まで',
    sys.odcivarchar2list('昭和65年1月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('大正16年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''大正16年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''大正16年1月1日'')', '番号まで',
    sys.odcivarchar2list('大正16年1月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('大正元年7月29日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''大正元年7月29日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''大正元年7月29日'')', '番号まで',
    sys.odcivarchar2list('大正元年7月29日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('大正15年12月25日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''大正15年12月25日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''大正15年12月25日'')', '番号まで',
    sys.odcivarchar2list('大正15年12月25日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('明治45年7月30日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明治45年7月30日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''明治45年7月30日'')', '番号まで',
    sys.odcivarchar2list('明治45年7月30日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('明治46年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明治46年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''明治46年1月1日'')', '番号まで',
    sys.odcivarchar2list('明治46年1月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('令和元年4月30日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和元年4月30日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和元年4月30日'')', '番号まで',
    sys.odcivarchar2list('令和元年4月30日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0005]', nvl(to_char(hikarikit.dates_text_parse_date('令和0年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和0年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0005]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和0年1月1日'')', '番号まで',
    sys.odcivarchar2list('令和0年1月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0005]', nvl(to_char(hikarikit.dates_text_parse_date('令和0年5月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和0年5月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0005]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和0年5月1日'')', '番号まで',
    sys.odcivarchar2list('令和0年5月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('令和元年2月30日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和元年2月30日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和元年2月30日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('令和2年2月30日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和2年2月30日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和2年2月30日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('令和2年13月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和2年13月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和2年13月1日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('令和2年0月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和2年0月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和2年0月1日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0005]', nvl(to_char(hikarikit.dates_text_parse_date('R0.1.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R0.1.1'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0005]', sqlcode, sqlerrm, 'dates.text.parse_date(''R0.1.1'')', '番号まで',
    sys.odcivarchar2list('R0.1.1')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0005]', nvl(to_char(hikarikit.dates_text_parse_date('H0.1.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''H0.1.1'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0005]', sqlcode, sqlerrm, 'dates.text.parse_date(''H0.1.1'')', '番号まで',
    sys.odcivarchar2list('H0.1.1')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0005]', nvl(to_char(hikarikit.dates_text_parse_date('平成0年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成0年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0005]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成0年1月1日'')', '番号まで',
    sys.odcivarchar2list('平成0年1月1日')); end;
  begin t.chk('dates_text', '2020-02-29', nvl(to_char(hikarikit.dates_text_parse_date('令和2年2月29日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和2年2月29日'')', null);
  exception when others then t.err('dates_text', '2020-02-29', sqlcode, sqlerrm, 'dates.text.parse_date(''令和2年2月29日'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('令和8年2月29日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年2月29日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年2月29日'')', '番号まで'); end;
  begin t.chk('dates_text', '2024-02-29', nvl(to_char(hikarikit.dates_text_parse_date('令和6年2月29日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和6年2月29日'')', null);
  exception when others then t.err('dates_text', '2024-02-29', sqlcode, sqlerrm, 'dates.text.parse_date(''令和6年2月29日'')', null); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('M6.2.29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''M6.2.29'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''M6.2.29'')', '番号まで'); end;
  begin t.chk('dates_text', '2000-02-29', nvl(to_char(hikarikit.dates_text_parse_date('H12.2.29'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''H12.2.29'')', null);
  exception when others then t.err('dates_text', '2000-02-29', sqlcode, sqlerrm, 'dates.text.parse_date(''H12.2.29'')', null); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('令和1年13月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和1年13月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和1年13月1日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('昭和100年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''昭和100年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''昭和100年1月1日'')', '番号まで',
    sys.odcivarchar2list('昭和100年1月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('平成200年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成200年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成200年1月1日'')', '番号まで',
    sys.odcivarchar2list('平成200年1月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二千二十六年二月三十日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二千二十六年二月三十日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二千二十六年二月三十日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年十三月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年十三月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年十三月一日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年〇月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年〇月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年〇月一日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月〇日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月〇日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月〇日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二千二十六年一月三十二日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二千二十六年一月三十二日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二千二十六年一月三十二日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('令和二年二月三十日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和二年二月三十日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和二年二月三十日'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('平成三十二年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成三十二年一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成三十二年一月一日'')', '番号まで',
    sys.odcivarchar2list('平成三十二年一月一日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-06(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-06(月)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-06(月)'')', '番号まで',
    sys.odcivarchar2list('2026-01-06(月)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(火)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(火)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(火)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(火)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(火曜日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(火曜日)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(火曜日)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(火曜日)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(Tue)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(Tue)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(Tue)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(Tue)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05 日曜日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05 日曜日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05 日曜日'')', '番号まで',
    sys.odcivarchar2list('2026-01-05 日曜日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026年1月5日火曜日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年1月5日火曜日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年1月5日火曜日'')', '番号まで',
    sys.odcivarchar2list('2026年1月5日火曜日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('令和8年1月5日(火)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年1月5日(火)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年1月5日(火)'')', '番号まで',
    sys.odcivarchar2list('令和8年1月5日(火)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('R8.1.5(日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R8.1.5(日)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''R8.1.5(日)'')', '番号まで',
    sys.odcivarchar2list('R8.1.5(日)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('20260105(火)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20260105(火)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''20260105(火)'')', '番号まで',
    sys.odcivarchar2list('20260105(火)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月五日（火）'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月五日（火）'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月五日（火）'')', '番号まで',
    sys.odcivarchar2list('二〇二六年一月五日（火）')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026/2/30(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/2/30(月)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/2/30(月)'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-02-29(日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-02-29(日)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-02-29(日)'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('平成31年5月1日(水)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成31年5月1日(水)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成31年5月1日(水)'')', '番号まで',
    sys.odcivarchar2list('平成31年5月1日(水)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(Sun)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(Sun)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(Sun)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(Sun)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-05(Sunday)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-05(Sunday)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-05(Sunday)'')', '番号まで',
    sys.odcivarchar2list('2026-01-05(Sunday)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('0001-01-01(火)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0001-01-01(火)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''0001-01-01(火)'')', '番号まで',
    sys.odcivarchar2list('0001-01-01(火)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('9999-12-31(木)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''9999-12-31(木)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''9999-12-31(木)'')', '番号まで',
    sys.odcivarchar2list('9999-12-31(木)')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('1873-01-01(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1873-01-01(月)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''1873-01-01(月)'')', '番号まで',
    sys.odcivarchar2list('1873-01-01(月)')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2000-02-30'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2000-02-30'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2000-02-30'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('1900-02-29(木)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1900-02-29(木)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''1900-02-29(木)'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-09(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-09(月)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-09(月)'')', '番号まで',
    sys.odcivarchar2list('2026-12-09(月)')); end;
  begin t.chk('dates_text', '2026-12-09', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-09(水曜日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-09(水曜日)'')', null);
  exception when others then t.err('dates_text', '2026-12-09', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-09(水曜日)'')', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(to_char(hikarikit.dates_text_parse_date('0000-01-01'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0000-01-01'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_date(''0000-01-01'')', '番号まで',
    sys.odcivarchar2list('0000-01-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(to_char(hikarikit.dates_text_parse_date('0000-12-31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0000-12-31'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_date(''0000-12-31'')', '番号まで',
    sys.odcivarchar2list('0000-12-31')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(to_char(hikarikit.dates_text_parse_date('0000/1/1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0000/1/1'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_date(''0000/1/1'')', '番号まで',
    sys.odcivarchar2list('0000/1/1')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(to_char(hikarikit.dates_text_parse_date('00000101'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''00000101'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_date(''00000101'')', '番号まで',
    sys.odcivarchar2list('00000101')); end;
end;
/
begin
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(to_char(hikarikit.dates_text_parse_date('0000年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0000年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_date(''0000年1月1日'')', '番号まで',
    sys.odcivarchar2list('0000年1月1日')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0002]', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年二月三十日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年二月三十日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年二月三十日'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(to_char(hikarikit.dates_text_parse_date('0000-01-01(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''0000-01-01(月)'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_date(''0000-01-01(月)'')', '番号まで',
    sys.odcivarchar2list('0000-01-01(月)')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('明治1年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明治1年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''明治1年1月1日'')', '番号まで',
    sys.odcivarchar2list('明治1年1月1日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('M1.1.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''M1.1.1'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''M1.1.1'')', '番号まで',
    sys.odcivarchar2list('M1.1.1')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('明治5年12月31日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明治5年12月31日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''明治5年12月31日'')', '番号まで',
    sys.odcivarchar2list('明治5年12月31日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('M5.12.31'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''M5.12.31'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''M5.12.31'')', '番号まで',
    sys.odcivarchar2list('M5.12.31')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('明治元年12月31日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明治元年12月31日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''明治元年12月31日'')', '番号まで',
    sys.odcivarchar2list('明治元年12月31日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('明治5年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''明治5年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''明治5年1月1日'')', '番号まで',
    sys.odcivarchar2list('明治5年1月1日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('M5.1.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''M5.1.1'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''M5.1.1'')', '番号まで',
    sys.odcivarchar2list('M5.1.1')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('令和82年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和82年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和82年1月1日'')', '番号まで',
    sys.odcivarchar2list('令和82年1月1日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('R82.1.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R82.1.1'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''R82.1.1'')', '番号まで',
    sys.odcivarchar2list('R82.1.1')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('令和100年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和100年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和100年1月1日'')', '番号まで',
    sys.odcivarchar2list('令和100年1月1日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('令和99年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和99年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和99年1月1日'')', '番号まで',
    sys.odcivarchar2list('令和99年1月1日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('令和101年12月31日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和101年12月31日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和101年12月31日'')', '番号まで',
    sys.odcivarchar2list('令和101年12月31日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('令和82年1月1日(金)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和82年1月1日(金)'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和82年1月1日(金)'')', '番号まで',
    sys.odcivarchar2list('令和82年1月1日(金)')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('令和999年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和999年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和999年1月1日'')', '番号まで',
    sys.odcivarchar2list('令和999年1月1日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('令和八十二年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和八十二年一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和八十二年一月一日'')', '番号まで',
    sys.odcivarchar2list('令和八十二年一月一日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0005]', nvl(to_char(hikarikit.dates_text_parse_date('昭和0年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''昭和0年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0005]', sqlcode, sqlerrm, 'dates.text.parse_date(''昭和0年1月1日'')', '番号まで',
    sys.odcivarchar2list('昭和0年1月1日')); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和 8年 1月 5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和 8年 1月 5日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和 8年 1月 5日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026年 1月 5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年 1月 5日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年 1月 5日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和　8年　1月　5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和\u30008年\u30001月\u30005日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和\u30008年\u30001月\u30005日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026 年 1 月 5 日(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026 年 1 月 5 日(月)'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026 年 1 月 5 日(月)'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('R 8.1.5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R 8.1.5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''R 8.1.5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026/ 1/ 5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/ 1/ 5'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/ 1/ 5'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('令和  八年  一月  五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和  八年  一月  五日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''令和  八年  一月  五日'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('２０２６年　１月　５日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''２０２６年\u3000１月\u3000５日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''２０２６年\u3000１月\u3000５日'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('20 26/1/5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20 26/1/5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''20 26/1/5'')', '番号まで',
    sys.odcivarchar2list('20 26/1/5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026/1/ 5 5'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/1/ 5 5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/1/ 5 5'')', '番号まで',
    sys.odcivarchar2list('2026/1/ 5 5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和 1 2年1月5日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和 1 2年1月5日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和 1 2年1月5日'')', '番号まで',
    sys.odcivarchar2list('令和 1 2年1月5日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('二〇 二六年一月五日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇 二六年一月五日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇 二六年一月五日'')', '番号まで',
    sys.odcivarchar2list('二〇 二六年一月五日')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('2026年 1月 5日 (火)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年 1月 5日 (火)'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年 1月 5日 (火)'')', '番号まで',
    sys.odcivarchar2list('2026年 1月 5日 (火)')); end;
  begin t.chk('dates_text', '2026-01-05', nvl(to_char(hikarikit.dates_text_parse_date('2026年 1月 5日 月曜日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年 1月 5日 月曜日'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年 1月 5日 月曜日'')', null); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(to_char(hikarikit.dates_text_parse_date('平成一二三四五六七八年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''平成一二三四五六七八年一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_date(''平成一二三四五六七八年一月一日'')', '番号まで',
    sys.odcivarchar2list('平成一二三四五六七八年一月一日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(to_char(hikarikit.dates_text_parse_date('令和一二三四五六七八年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和一二三四五六七八年一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和一二三四五六七八年一月一日'')', '番号まで',
    sys.odcivarchar2list('令和一二三四五六七八年一月一日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和十十年1月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和十十年1月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和十十年1月1日'')', '番号まで',
    sys.odcivarchar2list('令和十十年1月1日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-01-十十'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-01-十十'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-01-十十'')', '番号まで',
    sys.odcivarchar2list('2026-01-十十')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026/1/十十'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/1/十十'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/1/十十'')', '番号まで',
    sys.odcivarchar2list('2026/1/十十')); end;
  begin t.chk('dates_text', '!PARSE', nvl(to_char(hikarikit.dates_text_parse_date(''), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date('''')', '種類だけ（空文字を渡す件。Oracle は空文字を NULL とみなす。説明書のとおり）');
  exception when others then t.err('dates_text', '!PARSE', sqlcode, sqlerrm, 'dates.text.parse_date('''')', '種類だけ（空文字を渡す件。Oracle は空文字を NULL とみなす。説明書のとおり）'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('   '), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''   '')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''   '')', '番号まで'); end;
end;
/
begin
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('　　'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''\u3000\u3000'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''\u3000\u3000'')', '番号まで'); end;
  begin t.chk('dates_text', '2066-08-12', nvl(to_char(hikarikit.dates_text_parse_date('2066/8/12'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2066/8/12'')', null);
  exception when others then t.err('dates_text', '2066-08-12', sqlcode, sqlerrm, 'dates.text.parse_date(''2066/8/12'')', null); end;
  begin t.chk('dates_text', '2032-09-07', nvl(to_char(hikarikit.dates_text_parse_date('2032/9/7'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2032/9/7'')', null);
  exception when others then t.err('dates_text', '2032-09-07', sqlcode, sqlerrm, 'dates.text.parse_date(''2032/9/7'')', null); end;
  begin t.chk('dates_text', '1977-04-28', nvl(to_char(hikarikit.dates_text_parse_date('1977-4-28(木)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1977-4-28(木)'')', null);
  exception when others then t.err('dates_text', '1977-04-28', sqlcode, sqlerrm, 'dates.text.parse_date(''1977-4-28(木)'')', null); end;
  begin t.chk('dates_text', '1923-06-22', nvl(to_char(hikarikit.dates_text_parse_date('1923.6.22'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1923.6.22'')', null);
  exception when others then t.err('dates_text', '1923-06-22', sqlcode, sqlerrm, 'dates.text.parse_date(''1923.6.22'')', null); end;
  begin t.chk('dates_text', '1996-09-19', nvl(to_char(hikarikit.dates_text_parse_date('1996-09-19'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1996-09-19'')', null);
  exception when others then t.err('dates_text', '1996-09-19', sqlcode, sqlerrm, 'dates.text.parse_date(''1996-09-19'')', null); end;
  begin t.chk('dates_text', '2066-01-09', nvl(to_char(hikarikit.dates_text_parse_date('2066/1/9'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2066/1/9'')', null);
  exception when others then t.err('dates_text', '2066-01-09', sqlcode, sqlerrm, 'dates.text.parse_date(''2066/1/9'')', null); end;
  begin t.chk('dates_text', '1922-10-01', nvl(to_char(hikarikit.dates_text_parse_date('1922-10-1(日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1922-10-1(日)'')', null);
  exception when others then t.err('dates_text', '1922-10-01', sqlcode, sqlerrm, 'dates.text.parse_date(''1922-10-1(日)'')', null); end;
  begin t.chk('dates_text', '2065-11-20', nvl(to_char(hikarikit.dates_text_parse_date('2065年11月20日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2065年11月20日'')', null);
  exception when others then t.err('dates_text', '2065-11-20', sqlcode, sqlerrm, 'dates.text.parse_date(''2065年11月20日'')', null); end;
  begin t.chk('dates_text', '2036-07-23', nvl(to_char(hikarikit.dates_text_parse_date('2036-07-23'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2036-07-23'')', null);
  exception when others then t.err('dates_text', '2036-07-23', sqlcode, sqlerrm, 'dates.text.parse_date(''2036-07-23'')', null); end;
  begin t.chk('dates_text', '1963-02-12', nvl(to_char(hikarikit.dates_text_parse_date('1963/2/12'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1963/2/12'')', null);
  exception when others then t.err('dates_text', '1963-02-12', sqlcode, sqlerrm, 'dates.text.parse_date(''1963/2/12'')', null); end;
  begin t.chk('dates_text', '1924-10-22', nvl(to_char(hikarikit.dates_text_parse_date('19241022'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''19241022'')', null);
  exception when others then t.err('dates_text', '1924-10-22', sqlcode, sqlerrm, 'dates.text.parse_date(''19241022'')', null); end;
  begin t.chk('dates_text', '2002-09-20', nvl(to_char(hikarikit.dates_text_parse_date('20020920'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20020920'')', null);
  exception when others then t.err('dates_text', '2002-09-20', sqlcode, sqlerrm, 'dates.text.parse_date(''20020920'')', null); end;
  begin t.chk('dates_text', '2058-08-31', nvl(to_char(hikarikit.dates_text_parse_date('2058-8-31(土)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2058-8-31(土)'')', null);
  exception when others then t.err('dates_text', '2058-08-31', sqlcode, sqlerrm, 'dates.text.parse_date(''2058-8-31(土)'')', null); end;
  begin t.chk('dates_text', '1896-07-17', nvl(to_char(hikarikit.dates_text_parse_date('1896-07-17'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1896-07-17'')', null);
  exception when others then t.err('dates_text', '1896-07-17', sqlcode, sqlerrm, 'dates.text.parse_date(''1896-07-17'')', null); end;
  begin t.chk('dates_text', '2087-09-16', nvl(to_char(hikarikit.dates_text_parse_date('2087.9.16'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2087.9.16'')', null);
  exception when others then t.err('dates_text', '2087-09-16', sqlcode, sqlerrm, 'dates.text.parse_date(''2087.9.16'')', null); end;
  begin t.chk('dates_text', '2036-11-27', nvl(to_char(hikarikit.dates_text_parse_date('20361127'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''20361127'')', null);
  exception when others then t.err('dates_text', '2036-11-27', sqlcode, sqlerrm, 'dates.text.parse_date(''20361127'')', null); end;
  begin t.chk('dates_text', '1874-09-23', nvl(to_char(hikarikit.dates_text_parse_date('18740923'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''18740923'')', null);
  exception when others then t.err('dates_text', '1874-09-23', sqlcode, sqlerrm, 'dates.text.parse_date(''18740923'')', null); end;
  begin t.chk('dates_text', '1999-11-16', nvl(to_char(hikarikit.dates_text_parse_date('19991116'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''19991116'')', null);
  exception when others then t.err('dates_text', '1999-11-16', sqlcode, sqlerrm, 'dates.text.parse_date(''19991116'')', null); end;
  begin t.chk('dates_text', '1939-05-15', nvl(to_char(hikarikit.dates_text_parse_date('1939-5-15(月)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1939-5-15(月)'')', null);
  exception when others then t.err('dates_text', '1939-05-15', sqlcode, sqlerrm, 'dates.text.parse_date(''1939-5-15(月)'')', null); end;
  begin t.chk('dates_text', '2030-09-15', nvl(to_char(hikarikit.dates_text_parse_date('2030-9-15(日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2030-9-15(日)'')', null);
  exception when others then t.err('dates_text', '2030-09-15', sqlcode, sqlerrm, 'dates.text.parse_date(''2030-9-15(日)'')', null); end;
  begin t.chk('dates_text', '2019-09-22', nvl(to_char(hikarikit.dates_text_parse_date('2019/9/22'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2019/9/22'')', null);
  exception when others then t.err('dates_text', '2019-09-22', sqlcode, sqlerrm, 'dates.text.parse_date(''2019/9/22'')', null); end;
  begin t.chk('dates_text', '1880-10-20', nvl(to_char(hikarikit.dates_text_parse_date('1880/10/20'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1880/10/20'')', null);
  exception when others then t.err('dates_text', '1880-10-20', sqlcode, sqlerrm, 'dates.text.parse_date(''1880/10/20'')', null); end;
  begin t.chk('dates_text', '2050-12-06', nvl(to_char(hikarikit.dates_text_parse_date('2050-12-06'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2050-12-06'')', null);
  exception when others then t.err('dates_text', '2050-12-06', sqlcode, sqlerrm, 'dates.text.parse_date(''2050-12-06'')', null); end;
  begin t.chk('dates_text', '1894-01-12', nvl(to_char(hikarikit.dates_text_parse_date('1894-1-12(金)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1894-1-12(金)'')', null);
  exception when others then t.err('dates_text', '1894-01-12', sqlcode, sqlerrm, 'dates.text.parse_date(''1894-1-12(金)'')', null); end;
  begin t.chk('dates_text', '1917-08-19', nvl(to_char(hikarikit.dates_text_parse_date('1917-8-19(日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1917-8-19(日)'')', null);
  exception when others then t.err('dates_text', '1917-08-19', sqlcode, sqlerrm, 'dates.text.parse_date(''1917-8-19(日)'')', null); end;
  begin t.chk('dates_text', '1940-07-30', nvl(to_char(hikarikit.dates_text_parse_date('19400730'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''19400730'')', null);
  exception when others then t.err('dates_text', '1940-07-30', sqlcode, sqlerrm, 'dates.text.parse_date(''19400730'')', null); end;
  begin t.chk('dates_text', '2089-10-25', nvl(to_char(hikarikit.dates_text_parse_date('2089-10-25(火)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2089-10-25(火)'')', null);
  exception when others then t.err('dates_text', '2089-10-25', sqlcode, sqlerrm, 'dates.text.parse_date(''2089-10-25(火)'')', null); end;
  begin t.chk('dates_text', '2024-06-08', nvl(to_char(hikarikit.dates_text_parse_date('2024-06-08'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2024-06-08'')', null);
  exception when others then t.err('dates_text', '2024-06-08', sqlcode, sqlerrm, 'dates.text.parse_date(''2024-06-08'')', null); end;
  begin t.chk('dates_text', '2011-10-11', nvl(to_char(hikarikit.dates_text_parse_date('2011/10/11'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2011/10/11'')', null);
  exception when others then t.err('dates_text', '2011-10-11', sqlcode, sqlerrm, 'dates.text.parse_date(''2011/10/11'')', null); end;
  begin t.chk('dates_text', '1988-02-18', nvl(to_char(hikarikit.dates_text_parse_date('1988-02-18'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1988-02-18'')', null);
  exception when others then t.err('dates_text', '1988-02-18', sqlcode, sqlerrm, 'dates.text.parse_date(''1988-02-18'')', null); end;
  begin t.chk('dates_text', '2079-06-13', nvl(to_char(hikarikit.dates_text_parse_date('2079-06-13'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2079-06-13'')', null);
  exception when others then t.err('dates_text', '2079-06-13', sqlcode, sqlerrm, 'dates.text.parse_date(''2079-06-13'')', null); end;
  begin t.chk('dates_text', '1942-03-02', nvl(to_char(hikarikit.dates_text_parse_date('19420302'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''19420302'')', null);
  exception when others then t.err('dates_text', '1942-03-02', sqlcode, sqlerrm, 'dates.text.parse_date(''19420302'')', null); end;
  begin t.chk('dates_text', '1987-02-10', nvl(to_char(hikarikit.dates_text_parse_date('1987/2/10'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1987/2/10'')', null);
  exception when others then t.err('dates_text', '1987-02-10', sqlcode, sqlerrm, 'dates.text.parse_date(''1987/2/10'')', null); end;
  begin t.chk('dates_text', '1909-10-25', nvl(to_char(hikarikit.dates_text_parse_date('19091025'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''19091025'')', null);
  exception when others then t.err('dates_text', '1909-10-25', sqlcode, sqlerrm, 'dates.text.parse_date(''19091025'')', null); end;
  begin t.chk('dates_text', '2071-11-13', nvl(to_char(hikarikit.dates_text_parse_date('2071年11月13日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2071年11月13日'')', null);
  exception when others then t.err('dates_text', '2071-11-13', sqlcode, sqlerrm, 'dates.text.parse_date(''2071年11月13日'')', null); end;
  begin t.chk('dates_text', '1994-04-25', nvl(to_char(hikarikit.dates_text_parse_date('1994-04-25'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1994-04-25'')', null);
  exception when others then t.err('dates_text', '1994-04-25', sqlcode, sqlerrm, 'dates.text.parse_date(''1994-04-25'')', null); end;
  begin t.chk('dates_text', '1962-10-16', nvl(to_char(hikarikit.dates_text_parse_date('1962年10月16日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1962年10月16日'')', null);
  exception when others then t.err('dates_text', '1962-10-16', sqlcode, sqlerrm, 'dates.text.parse_date(''1962年10月16日'')', null); end;
  begin t.chk('dates_text', '2098-07-09', nvl(to_char(hikarikit.dates_text_parse_date('2098年7月9日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2098年7月9日'')', null);
  exception when others then t.err('dates_text', '2098-07-09', sqlcode, sqlerrm, 'dates.text.parse_date(''2098年7月9日'')', null); end;
  begin t.chk('dates_text', '1927-03-20', nvl(to_char(hikarikit.dates_text_parse_date('1927/3/20'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''1927/3/20'')', null);
  exception when others then t.err('dates_text', '1927-03-20', sqlcode, sqlerrm, 'dates.text.parse_date(''1927/3/20'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '2075-12-14', nvl(to_char(hikarikit.dates_text_parse_date('2075年12月14日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2075年12月14日'')', null);
  exception when others then t.err('dates_text', '2075-12-14', sqlcode, sqlerrm, 'dates.text.parse_date(''2075年12月14日'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和2026年12月10日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和2026年12月10日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和2026年12月10日'')', '番号まで',
    sys.odcivarchar2list('令和2026年12月10日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('R2026.12.10'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R2026.12.10'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''R2026.12.10'')', '番号まで',
    sys.odcivarchar2list('R2026.12.10')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026.12.100'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026.12.100'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026.12.100'')', '番号まで',
    sys.odcivarchar2list('2026.12.100')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026/12/010'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/12/010'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/12/010'')', '番号まで',
    sys.odcivarchar2list('2026/12/010')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-10)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-10)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-10)'')', '番号まで',
    sys.odcivarchar2list('2026-12-10)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-10 )'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-10 )'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-10 )'')', '番号まで',
    sys.odcivarchar2list('2026-12-10 )')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和8年12月10日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年12月10日)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年12月10日)'')', '番号まで',
    sys.odcivarchar2list('令和8年12月10日)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('（月）'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''（月）'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''（月）'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date(')'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date('')'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date('')'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('　'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''\u3000'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''\u3000'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-10 (1)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-10 (1)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-10 (1)'')', '番号まで',
    sys.odcivarchar2list('2026-12-10 (1)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-10 (木 )'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-10 (木 )'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-10 (木 )'')', '番号まで',
    sys.odcivarchar2list('2026-12-10 (木 )')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-10 (1on)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-10 (1on)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-10 (1on)'')', '番号まで',
    sys.odcivarchar2list('2026-12-10 (1on)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-10 (M0n)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-10 (M0n)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-10 (M0n)'')', '番号まで',
    sys.odcivarchar2list('2026-12-10 (M0n)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-10 (-on)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-10 (-on)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-10 (-on)'')', '番号まで',
    sys.odcivarchar2list('2026-12-10 (-on)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年123月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年123月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年123月1日'')', '番号まで',
    sys.odcivarchar2list('2026年123月1日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026年12月100日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026年12月100日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026年12月100日'')', '番号まで',
    sys.odcivarchar2list('2026年12月100日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026.十二.10'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026.十二.10'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026.十二.10'')', '番号まで',
    sys.odcivarchar2list('2026.十二.10')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026.12.十'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026.12.十'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026.12.十'')', '番号まで',
    sys.odcivarchar2list('2026.12.十')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026/12/10/'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026/12/10/'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026/12/10/'')', '番号まで',
    sys.odcivarchar2list('2026/12/10/')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12'')', '番号まで',
    sys.odcivarchar2list('2026-12')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('2026-12-10-'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''2026-12-10-'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''2026-12-10-'')', '番号まで',
    sys.odcivarchar2list('2026-12-10-')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('一万年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''一万年一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''一万年一月一日'')', '番号まで',
    sys.odcivarchar2list('一万年一月一日')); end;
  begin t.chk('dates_text', '9999-12-31', nvl(to_char(hikarikit.dates_text_parse_date('九千九百九十九年十二月三十一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''九千九百九十九年十二月三十一日'')', null);
  exception when others then t.err('dates_text', '9999-12-31', sqlcode, sqlerrm, 'dates.text.parse_date(''九千九百九十九年十二月三十一日'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('一〇〇〇〇年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''一〇〇〇〇年一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''一〇〇〇〇年一月一日'')', '番号まで',
    sys.odcivarchar2list('一〇〇〇〇年一月一日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('九九九九九九九九九九九九九九年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''九九九九九九九九九九九九九九年一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''九九九九九九九九九九九九九九年一月一日'')', '番号まで',
    sys.odcivarchar2list('九九九九九九九九九九九九九九年一月一日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('一二三四五六七八九〇一二三四五年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''一二三四五六七八九〇一二三四五年一月一日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''一二三四五六七八九〇一二三四五年一月一日'')', '番号まで',
    sys.odcivarchar2list('一二三四五六七八九〇一二三四五年一月一日')); end;
  begin t.chk('dates_text', '2026-01-01', nvl(to_char(hikarikit.dates_text_parse_date('二〇二六年一月一日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''二〇二六年一月一日'')', null);
  exception when others then t.err('dates_text', '2026-01-01', sqlcode, sqlerrm, 'dates.text.parse_date(''二〇二六年一月一日'')', null); end;
  begin t.chk('dates_text', '2020-05-01', nvl(to_char(hikarikit.dates_text_parse_date('令和2年5月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和2年5月1日'')', null);
  exception when others then t.err('dates_text', '2020-05-01', sqlcode, sqlerrm, 'dates.text.parse_date(''令和2年5月1日'')', null); end;
  begin t.chk('dates_text', '2020-05-01', nvl(to_char(hikarikit.dates_text_parse_date('r2.5.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''r2.5.1'')', null);
  exception when others then t.err('dates_text', '2020-05-01', sqlcode, sqlerrm, 'dates.text.parse_date(''r2.5.1'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('x2.5.1'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''x2.5.1'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''x2.5.1'')', '番号まで',
    sys.odcivarchar2list('x2.5.1')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('令和年5月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和年5月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''令和年5月1日'')', '番号まで',
    sys.odcivarchar2list('令和年5月1日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('10000年12月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''10000年12月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''10000年12月1日'')', '番号まで',
    sys.odcivarchar2list('10000年12月1日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(to_char(hikarikit.dates_text_parse_date('99999年12月1日'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''99999年12月1日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_date(''99999年12月1日'')', '番号まで',
    sys.odcivarchar2list('99999年12月1日')); end;
  begin t.chk('dates_text', '2026-12-09', nvl(to_char(hikarikit.dates_text_parse_date('令和8年12月9日(水)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''令和8年12月9日(水)'')', null);
  exception when others then t.err('dates_text', '2026-12-09', sqlcode, sqlerrm, 'dates.text.parse_date(''令和8年12月9日(水)'')', null); end;
  begin t.chk('dates_text', 'Monday, 01/05/2026', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'dddd, mm/dd/yyyy'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''dddd, mm/dd/yyyy'')', null);
  exception when others then t.err('dates_text', 'Monday, 01/05/2026', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''dddd, mm/dd/yyyy'')', null); end;
  begin t.chk('dates_text', 'aa', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'aa'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''aa'')', null);
  exception when others then t.err('dates_text', 'aa', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''aa'')', null); end;
  begin t.chk('dates_text', '2026/1/5', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy/m/d'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy/m/d'')', null);
  exception when others then t.err('dates_text', '2026/1/5', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy/m/d'')', null); end;
  begin t.chk('dates_text', '2026-01-05', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2026-01-05', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy-mm-dd'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '令和8年1月5日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '令和8年1月5日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '令和8年1月5日 月曜日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '令和8年1月5日 月曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '2026/12/31', nvl(hikarikit.dates_text_format_date(date '2026-12-31', 'yyyy/m/d'), '!NULL'), 'dates.text.format_date(''2026-12-31'', ''yyyy/m/d'')', null);
  exception when others then t.err('dates_text', '2026/12/31', sqlcode, sqlerrm, 'dates.text.format_date(''2026-12-31'', ''yyyy/m/d'')', null); end;
  begin t.chk('dates_text', '2026-12-31 Thu', nvl(hikarikit.dates_text_format_date(date '2026-12-31', 'yyyy-mm-dd ddd'), '!NULL'), 'dates.text.format_date(''2026-12-31'', ''yyyy-mm-dd ddd'')', null);
  exception when others then t.err('dates_text', '2026-12-31 Thu', sqlcode, sqlerrm, 'dates.text.format_date(''2026-12-31'', ''yyyy-mm-dd ddd'')', null); end;
  begin t.chk('dates_text', '8', nvl(hikarikit.dates_text_format_date(date '2026-12-31', 'e'), '!NULL'), 'dates.text.format_date(''2026-12-31'', ''e'')', null);
  exception when others then t.err('dates_text', '8', sqlcode, sqlerrm, 'dates.text.format_date(''2026-12-31'', ''e'')', null); end;
  begin t.chk('dates_text', '2026-12-31', nvl(hikarikit.dates_text_format_date(date '2026-12-31', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2026-12-31'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2026-12-31', sqlcode, sqlerrm, 'dates.text.format_date(''2026-12-31'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '令和8年12月31日', nvl(hikarikit.dates_text_format_date(date '2026-12-31', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2026-12-31'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '令和8年12月31日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-12-31'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '令和8年12月31日 木曜日', nvl(hikarikit.dates_text_format_date(date '2026-12-31', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2026-12-31'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '令和8年12月31日 木曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-12-31'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '2019/4/30', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'yyyy/m/d'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''yyyy/m/d'')', null);
  exception when others then t.err('dates_text', '2019/4/30', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''yyyy/m/d'')', null); end;
  begin t.chk('dates_text', '20192019', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'yyyyyyyy'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''yyyyyyyy'')', null);
  exception when others then t.err('dates_text', '20192019', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''yyyyyyyy'')', null); end;
  begin t.chk('dates_text', '2019年04月30日(火)', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'yyyy年mm月dd日(aaa)'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''yyyy年mm月dd日(aaa)'')', null);
  exception when others then t.err('dates_text', '2019年04月30日(火)', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''yyyy年mm月dd日(aaa)'')', null); end;
  begin t.chk('dates_text', '2019-04-30', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2019-04-30', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '平成31年4月30日', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '平成31年4月30日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '平成31年4月30日 火曜日', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '平成31年4月30日 火曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '令和元年5月1日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'gggE年m月d日'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''gggE年m月d日'')', null);
  exception when others then t.err('dates_text', '令和元年5月1日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''gggE年m月d日'')', null); end;
  begin t.chk('dates_text', '20192019', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyyyyyy'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyyyyyy'')', null);
  exception when others then t.err('dates_text', '20192019', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyyyyyy'')', null); end;
  begin t.chk('dates_text', 'yyyy', nvl(hikarikit.dates_text_format_date(date '2019-05-01', '"yyyy"'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''"yyyy"'')', null);
  exception when others then t.err('dates_text', 'yyyy', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''"yyyy"'')', null); end;
  begin t.chk('dates_text', '2019-05-01', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2019-05-01', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '令和1年5月1日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '令和1年5月1日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '令和元年5月1日 水曜日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '令和元年5月1日 水曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', 'Saturday', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'dddd'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Saturday', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''dddd'')', null); end;
  begin t.chk('dates_text', 'a土d', nvl(hikarikit.dates_text_format_date(date '1989-01-07', '"a"aaa"d"'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''"a"aaa"d"'')', null);
  exception when others then t.err('dates_text', 'a土d', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''"a"aaa"d"'')', null); end;
  begin t.chk('dates_text', '昭和64', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'ggge'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''ggge'')', null);
  exception when others then t.err('dates_text', '昭和64', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''ggge'')', null); end;
  begin t.chk('dates_text', '1989-01-07', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '1989-01-07', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '昭和64年1月7日', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '昭和64年1月7日', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '昭和64年1月7日 土曜日', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '昭和64年1月7日 土曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', 'M', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'M'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''M'')', null);
  exception when others then t.err('dates_text', 'M', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''M'')', null); end;
  begin t.chk('dates_text', 'yyyy', nvl(hikarikit.dates_text_format_date(date '1989-01-08', '"yyyy"'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''"yyyy"'')', null);
  exception when others then t.err('dates_text', 'yyyy', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''"yyyy"'')', null); end;
  begin t.chk('dates_text', '平成', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'ggg'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''ggg'')', null);
  exception when others then t.err('dates_text', '平成', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''ggg'')', null); end;
  begin t.chk('dates_text', '1989-01-08', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '1989-01-08', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '平成1年1月8日', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '平成1年1月8日', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '平成元年1月8日 日曜日', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '平成元年1月8日 日曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', 'aa', nvl(hikarikit.dates_text_format_date(date '1873-01-01', 'aa'), '!NULL'), 'dates.text.format_date(''1873-01-01'', ''aa'')', null);
  exception when others then t.err('dates_text', 'aa', sqlcode, sqlerrm, 'dates.text.format_date(''1873-01-01'', ''aa'')', null); end;
  begin t.chk('dates_text', '1873年01月01日 水曜日', nvl(hikarikit.dates_text_format_date(date '1873-01-01', 'yyyy年mm月dd日 aaaa'), '!NULL'), 'dates.text.format_date(''1873-01-01'', ''yyyy年mm月dd日 aaaa'')', null);
  exception when others then t.err('dates_text', '1873年01月01日 水曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1873-01-01'', ''yyyy年mm月dd日 aaaa'')', null); end;
  begin t.chk('dates_text', 'Wednesday, 01/01/1873', nvl(hikarikit.dates_text_format_date(date '1873-01-01', 'dddd, mm/dd/yyyy'), '!NULL'), 'dates.text.format_date(''1873-01-01'', ''dddd, mm/dd/yyyy'')', null);
  exception when others then t.err('dates_text', 'Wednesday, 01/01/1873', sqlcode, sqlerrm, 'dates.text.format_date(''1873-01-01'', ''dddd, mm/dd/yyyy'')', null); end;
  begin t.chk('dates_text', '1873-01-01', nvl(hikarikit.dates_text_format_date(date '1873-01-01', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''1873-01-01'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '1873-01-01', sqlcode, sqlerrm, 'dates.text.format_date(''1873-01-01'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '明治6年1月1日', nvl(hikarikit.dates_text_format_date(date '1873-01-01', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''1873-01-01'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '明治6年1月1日', sqlcode, sqlerrm, 'dates.text.format_date(''1873-01-01'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '明治6年1月1日 水曜日', nvl(hikarikit.dates_text_format_date(date '1873-01-01', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''1873-01-01'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '明治6年1月1日 水曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1873-01-01'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '1912年07月29日(月)', nvl(hikarikit.dates_text_format_date(date '1912-07-29', 'yyyy年mm月dd日(aaa)'), '!NULL'), 'dates.text.format_date(''1912-07-29'', ''yyyy年mm月dd日(aaa)'')', null);
  exception when others then t.err('dates_text', '1912年07月29日(月)', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-29'', ''yyyy年mm月dd日(aaa)'')', null); end;
  begin t.chk('dates_text', '7/29', nvl(hikarikit.dates_text_format_date(date '1912-07-29', 'm/d'), '!NULL'), 'dates.text.format_date(''1912-07-29'', ''m/d'')', null);
  exception when others then t.err('dates_text', '7/29', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-29'', ''m/d'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '', hikarikit.dates_text_format_date(date '1912-07-29', ''), 'dates.text.format_date(''1912-07-29'', '''')', null);
  exception when others then t.err('dates_text', '', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-29'', '''')', null); end;
  begin t.chk('dates_text', '1912-07-29', nvl(hikarikit.dates_text_format_date(date '1912-07-29', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''1912-07-29'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '1912-07-29', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-29'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '明治45年7月29日', nvl(hikarikit.dates_text_format_date(date '1912-07-29', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''1912-07-29'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '明治45年7月29日', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-29'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '明治45年7月29日 月曜日', nvl(hikarikit.dates_text_format_date(date '1912-07-29', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''1912-07-29'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '明治45年7月29日 月曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-29'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', 'GT1', nvl(hikarikit.dates_text_format_date(date '1912-07-30', 'Gge'), '!NULL'), 'dates.text.format_date(''1912-07-30'', ''Gge'')', null);
  exception when others then t.err('dates_text', 'GT1', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-30'', ''Gge'')', null); end;
  begin t.chk('dates_text', '011', nvl(hikarikit.dates_text_format_date(date '1912-07-30', 'eee'), '!NULL'), 'dates.text.format_date(''1912-07-30'', ''eee'')', null);
  exception when others then t.err('dates_text', '011', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-30'', ''eee'')', null); end;
  begin t.chk('dates_text', '大', nvl(hikarikit.dates_text_format_date(date '1912-07-30', 'gg'), '!NULL'), 'dates.text.format_date(''1912-07-30'', ''gg'')', null);
  exception when others then t.err('dates_text', '大', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-30'', ''gg'')', null); end;
  begin t.chk('dates_text', '1912-07-30', nvl(hikarikit.dates_text_format_date(date '1912-07-30', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''1912-07-30'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '1912-07-30', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-30'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '大正1年7月30日', nvl(hikarikit.dates_text_format_date(date '1912-07-30', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''1912-07-30'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '大正1年7月30日', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-30'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '大正元年7月30日 火曜日', nvl(hikarikit.dates_text_format_date(date '1912-07-30', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''1912-07-30'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '大正元年7月30日 火曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1912-07-30'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '', hikarikit.dates_text_format_date(date '1926-12-24', '""'), 'dates.text.format_date(''1926-12-24'', ''""'')', null);
  exception when others then t.err('dates_text', '', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-24'', ''""'')', null); end;
  begin t.chk('dates_text', '1926年12月24日（金）', nvl(hikarikit.dates_text_format_date(date '1926-12-24', 'yyyy"年"mm"月"dd"日"（aaa）'), '!NULL'), 'dates.text.format_date(''1926-12-24'', ''yyyy"年"mm"月"dd"日"（aaa）'')', null);
  exception when others then t.err('dates_text', '1926年12月24日（金）', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-24'', ''yyyy"年"mm"月"dd"日"（aaa）'')', null); end;
  begin t.chk('dates_text', '[1926]', nvl(hikarikit.dates_text_format_date(date '1926-12-24', '[yyyy]'), '!NULL'), 'dates.text.format_date(''1926-12-24'', ''[yyyy]'')', null);
  exception when others then t.err('dates_text', '[1926]', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-24'', ''[yyyy]'')', null); end;
  begin t.chk('dates_text', '1926-12-24', nvl(hikarikit.dates_text_format_date(date '1926-12-24', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''1926-12-24'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '1926-12-24', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-24'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '大正15年12月24日', nvl(hikarikit.dates_text_format_date(date '1926-12-24', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''1926-12-24'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '大正15年12月24日', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-24'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '大正15年12月24日 金曜日', nvl(hikarikit.dates_text_format_date(date '1926-12-24', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''1926-12-24'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '大正15年12月24日 金曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-24'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', 'S元.12.25', nvl(hikarikit.dates_text_format_date(date '1926-12-25', 'gE.m.d'), '!NULL'), 'dates.text.format_date(''1926-12-25'', ''gE.m.d'')', null);
  exception when others then t.err('dates_text', 'S元.12.25', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-25'', ''gE.m.d'')', null); end;
  begin t.chk('dates_text', 'GS1', nvl(hikarikit.dates_text_format_date(date '1926-12-25', 'Gge'), '!NULL'), 'dates.text.format_date(''1926-12-25'', ''Gge'')', null);
  exception when others then t.err('dates_text', 'GS1', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-25'', ''Gge'')', null); end;
  begin t.chk('dates_text', '昭和1年12月25日', nvl(hikarikit.dates_text_format_date(date '1926-12-25', 'ggge"年"m"月"d"日"'), '!NULL'), 'dates.text.format_date(''1926-12-25'', ''ggge"年"m"月"d"日"'')', null);
  exception when others then t.err('dates_text', '昭和1年12月25日', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-25'', ''ggge"年"m"月"d"日"'')', null); end;
  begin t.chk('dates_text', '1926-12-25', nvl(hikarikit.dates_text_format_date(date '1926-12-25', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''1926-12-25'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '1926-12-25', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-25'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '昭和1年12月25日', nvl(hikarikit.dates_text_format_date(date '1926-12-25', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''1926-12-25'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '昭和1年12月25日', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-25'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '昭和元年12月25日 土曜日', nvl(hikarikit.dates_text_format_date(date '1926-12-25', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''1926-12-25'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '昭和元年12月25日 土曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1926-12-25'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', 'Thursday, 12/31/2099', nvl(hikarikit.dates_text_format_date(date '2099-12-31', 'dddd, mm/dd/yyyy'), '!NULL'), 'dates.text.format_date(''2099-12-31'', ''dddd, mm/dd/yyyy'')', null);
  exception when others then t.err('dates_text', 'Thursday, 12/31/2099', sqlcode, sqlerrm, 'dates.text.format_date(''2099-12-31'', ''dddd, mm/dd/yyyy'')', null); end;
  begin t.chk('dates_text', 'yyyy', nvl(hikarikit.dates_text_format_date(date '2099-12-31', '"yyyy"'), '!NULL'), 'dates.text.format_date(''2099-12-31'', ''"yyyy"'')', null);
  exception when others then t.err('dates_text', 'yyyy', sqlcode, sqlerrm, 'dates.text.format_date(''2099-12-31'', ''"yyyy"'')', null); end;
  begin t.chk('dates_text', 'R81.12.31', nvl(hikarikit.dates_text_format_date(date '2099-12-31', 'gE.m.d'), '!NULL'), 'dates.text.format_date(''2099-12-31'', ''gE.m.d'')', null);
  exception when others then t.err('dates_text', 'R81.12.31', sqlcode, sqlerrm, 'dates.text.format_date(''2099-12-31'', ''gE.m.d'')', null); end;
  begin t.chk('dates_text', '2099-12-31', nvl(hikarikit.dates_text_format_date(date '2099-12-31', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2099-12-31'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2099-12-31', sqlcode, sqlerrm, 'dates.text.format_date(''2099-12-31'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '令和81年12月31日', nvl(hikarikit.dates_text_format_date(date '2099-12-31', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2099-12-31'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '令和81年12月31日', sqlcode, sqlerrm, 'dates.text.format_date(''2099-12-31'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '令和81年12月31日 木曜日', nvl(hikarikit.dates_text_format_date(date '2099-12-31', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2099-12-31'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '令和81年12月31日 木曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2099-12-31'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', 'a', nvl(hikarikit.dates_text_format_date(date '2000-02-29', 'a'), '!NULL'), 'dates.text.format_date(''2000-02-29'', ''a'')', null);
  exception when others then t.err('dates_text', 'a', sqlcode, sqlerrm, 'dates.text.format_date(''2000-02-29'', ''a'')', null); end;
  begin t.chk('dates_text', '12', nvl(hikarikit.dates_text_format_date(date '2000-02-29', 'E'), '!NULL'), 'dates.text.format_date(''2000-02-29'', ''E'')', null);
  exception when others then t.err('dates_text', '12', sqlcode, sqlerrm, 'dates.text.format_date(''2000-02-29'', ''E'')', null); end;
  begin t.chk('dates_text', '00y', nvl(hikarikit.dates_text_format_date(date '2000-02-29', 'yyy'), '!NULL'), 'dates.text.format_date(''2000-02-29'', ''yyy'')', null);
  exception when others then t.err('dates_text', '00y', sqlcode, sqlerrm, 'dates.text.format_date(''2000-02-29'', ''yyy'')', null); end;
  begin t.chk('dates_text', '2000-02-29', nvl(hikarikit.dates_text_format_date(date '2000-02-29', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2000-02-29'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2000-02-29', sqlcode, sqlerrm, 'dates.text.format_date(''2000-02-29'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '平成12年2月29日', nvl(hikarikit.dates_text_format_date(date '2000-02-29', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2000-02-29'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '平成12年2月29日', sqlcode, sqlerrm, 'dates.text.format_date(''2000-02-29'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '平成12年2月29日 火曜日', nvl(hikarikit.dates_text_format_date(date '2000-02-29', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2000-02-29'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '平成12年2月29日 火曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2000-02-29'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '', hikarikit.dates_text_format_date(date '2026-11-23', ''), 'dates.text.format_date(''2026-11-23'', '''')', null);
  exception when others then t.err('dates_text', '', sqlcode, sqlerrm, 'dates.text.format_date(''2026-11-23'', '''')', null); end;
  begin t.chk('dates_text', 'aa', nvl(hikarikit.dates_text_format_date(date '2026-11-23', 'aa'), '!NULL'), 'dates.text.format_date(''2026-11-23'', ''aa'')', null);
  exception when others then t.err('dates_text', 'aa', sqlcode, sqlerrm, 'dates.text.format_date(''2026-11-23'', ''aa'')', null); end;
  begin t.chk('dates_text', 'R8.11.23', nvl(hikarikit.dates_text_format_date(date '2026-11-23', 'gE.m.d'), '!NULL'), 'dates.text.format_date(''2026-11-23'', ''gE.m.d'')', null);
  exception when others then t.err('dates_text', 'R8.11.23', sqlcode, sqlerrm, 'dates.text.format_date(''2026-11-23'', ''gE.m.d'')', null); end;
  begin t.chk('dates_text', '2026-11-23', nvl(hikarikit.dates_text_format_date(date '2026-11-23', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2026-11-23'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2026-11-23', sqlcode, sqlerrm, 'dates.text.format_date(''2026-11-23'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '令和8年11月23日', nvl(hikarikit.dates_text_format_date(date '2026-11-23', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2026-11-23'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '令和8年11月23日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-11-23'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '令和8年11月23日 月曜日', nvl(hikarikit.dates_text_format_date(date '2026-11-23', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2026-11-23'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '令和8年11月23日 月曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-11-23'', ''gggE年m月d日 aaaa'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '平成H', nvl(hikarikit.dates_text_format_date(date '2007-07-07', 'gggg'), '!NULL'), 'dates.text.format_date(''2007-07-07'', ''gggg'')', null);
  exception when others then t.err('dates_text', '平成H', sqlcode, sqlerrm, 'dates.text.format_date(''2007-07-07'', ''gggg'')', null); end;
  begin t.chk('dates_text', '2007 07 07', nvl(hikarikit.dates_text_format_date(date '2007-07-07', 'yyyy mm dd'), '!NULL'), 'dates.text.format_date(''2007-07-07'', ''yyyy mm dd'')', null);
  exception when others then t.err('dates_text', '2007 07 07', sqlcode, sqlerrm, 'dates.text.format_date(''2007-07-07'', ''yyyy mm dd'')', null); end;
  begin t.chk('dates_text', '第7日', nvl(hikarikit.dates_text_format_date(date '2007-07-07', '"第"d"日"'), '!NULL'), 'dates.text.format_date(''2007-07-07'', ''"第"d"日"'')', null);
  exception when others then t.err('dates_text', '第7日', sqlcode, sqlerrm, 'dates.text.format_date(''2007-07-07'', ''"第"d"日"'')', null); end;
  begin t.chk('dates_text', '2007-07-07', nvl(hikarikit.dates_text_format_date(date '2007-07-07', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2007-07-07'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2007-07-07', sqlcode, sqlerrm, 'dates.text.format_date(''2007-07-07'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '平成19年7月7日', nvl(hikarikit.dates_text_format_date(date '2007-07-07', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2007-07-07'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '平成19年7月7日', sqlcode, sqlerrm, 'dates.text.format_date(''2007-07-07'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '平成19年7月7日 土曜日', nvl(hikarikit.dates_text_format_date(date '2007-07-07', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2007-07-07'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '平成19年7月7日 土曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2007-07-07'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '20y', nvl(hikarikit.dates_text_format_date(date '2020-10-10', 'yyy'), '!NULL'), 'dates.text.format_date(''2020-10-10'', ''yyy'')', null);
  exception when others then t.err('dates_text', '20y', sqlcode, sqlerrm, 'dates.text.format_date(''2020-10-10'', ''yyy'')', null); end;
  begin t.chk('dates_text', '10/10', nvl(hikarikit.dates_text_format_date(date '2020-10-10', 'm/d'), '!NULL'), 'dates.text.format_date(''2020-10-10'', ''m/d'')', null);
  exception when others then t.err('dates_text', '10/10', sqlcode, sqlerrm, 'dates.text.format_date(''2020-10-10'', ''m/d'')', null); end;
  begin t.chk('dates_text', 'YYYY', nvl(hikarikit.dates_text_format_date(date '2020-10-10', 'YYYY'), '!NULL'), 'dates.text.format_date(''2020-10-10'', ''YYYY'')', null);
  exception when others then t.err('dates_text', 'YYYY', sqlcode, sqlerrm, 'dates.text.format_date(''2020-10-10'', ''YYYY'')', null); end;
  begin t.chk('dates_text', '2020-10-10', nvl(hikarikit.dates_text_format_date(date '2020-10-10', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2020-10-10'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2020-10-10', sqlcode, sqlerrm, 'dates.text.format_date(''2020-10-10'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '令和2年10月10日', nvl(hikarikit.dates_text_format_date(date '2020-10-10', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2020-10-10'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '令和2年10月10日', sqlcode, sqlerrm, 'dates.text.format_date(''2020-10-10'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '令和2年10月10日 土曜日', nvl(hikarikit.dates_text_format_date(date '2020-10-10', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2020-10-10'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '令和2年10月10日 土曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2020-10-10'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '令和R', nvl(hikarikit.dates_text_format_date(date '2099-01-01', 'gggg'), '!NULL'), 'dates.text.format_date(''2099-01-01'', ''gggg'')', null);
  exception when others then t.err('dates_text', '令和R', sqlcode, sqlerrm, 'dates.text.format_date(''2099-01-01'', ''gggg'')', null); end;
  begin t.chk('dates_text', '令和81年1月1日', nvl(hikarikit.dates_text_format_date(date '2099-01-01', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2099-01-01'', ''ggge年m月d日'')', null);
  exception when others then t.err('dates_text', '令和81年1月1日', sqlcode, sqlerrm, 'dates.text.format_date(''2099-01-01'', ''ggge年m月d日'')', null); end;
  begin t.chk('dates_text', '81', nvl(hikarikit.dates_text_format_date(date '2099-01-01', 'e'), '!NULL'), 'dates.text.format_date(''2099-01-01'', ''e'')', null);
  exception when others then t.err('dates_text', '81', sqlcode, sqlerrm, 'dates.text.format_date(''2099-01-01'', ''e'')', null); end;
  begin t.chk('dates_text', '2099-01-01', nvl(hikarikit.dates_text_format_date(date '2099-01-01', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2099-01-01'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2099-01-01', sqlcode, sqlerrm, 'dates.text.format_date(''2099-01-01'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '令和81年1月1日 木曜日', nvl(hikarikit.dates_text_format_date(date '2099-01-01', 'gggE年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2099-01-01'', ''gggE年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '令和81年1月1日 木曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2099-01-01'', ''gggE年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '2019/5/1', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy/m/d'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy/m/d'')', null);
  exception when others then t.err('dates_text', '2019/5/1', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy/m/d'')', null); end;
  begin t.chk('dates_text', '26/01/05', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yy/mm/dd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yy/mm/dd'')', null);
  exception when others then t.err('dates_text', '26/01/05', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yy/mm/dd'')', null); end;
  begin t.chk('dates_text', '19/05/01', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yy/mm/dd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yy/mm/dd'')', null);
  exception when others then t.err('dates_text', '19/05/01', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yy/mm/dd'')', null); end;
  begin t.chk('dates_text', '2026年1月5日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy年m月d日'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy年m月d日'')', null);
  exception when others then t.err('dates_text', '2026年1月5日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy年m月d日'')', null); end;
  begin t.chk('dates_text', '2019年5月1日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy年m月d日'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy年m月d日'')', null);
  exception when others then t.err('dates_text', '2019年5月1日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy年m月d日'')', null); end;
  begin t.chk('dates_text', '令和 8年1月5日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ggg e年m月d日'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ggg e年m月d日'')', null);
  exception when others then t.err('dates_text', '令和 8年1月5日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ggg e年m月d日'')', null); end;
  begin t.chk('dates_text', '令和 1年5月1日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ggg e年m月d日'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ggg e年m月d日'')', null);
  exception when others then t.err('dates_text', '令和 1年5月1日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ggg e年m月d日'')', null); end;
  begin t.chk('dates_text', '令和8年1月5日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'gggE年m月d日'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''gggE年m月d日'')', null);
  exception when others then t.err('dates_text', '令和8年1月5日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''gggE年m月d日'')', null); end;
  begin t.chk('dates_text', '令 08.01.05', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'gg ee.mm.dd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''gg ee.mm.dd'')', null);
  exception when others then t.err('dates_text', '令 08.01.05', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''gg ee.mm.dd'')', null); end;
  begin t.chk('dates_text', '令 01.05.01', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'gg ee.mm.dd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''gg ee.mm.dd'')', null);
  exception when others then t.err('dates_text', '令 01.05.01', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''gg ee.mm.dd'')', null); end;
  begin t.chk('dates_text', 'R 8.1.5', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'g e.m.d'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''g e.m.d'')', null);
  exception when others then t.err('dates_text', 'R 8.1.5', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''g e.m.d'')', null); end;
  begin t.chk('dates_text', 'R 1.5.1', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'g e.m.d'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''g e.m.d'')', null);
  exception when others then t.err('dates_text', 'R 1.5.1', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''g e.m.d'')', null); end;
  begin t.chk('dates_text', 'R8.1.5', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'gE.m.d'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''gE.m.d'')', null);
  exception when others then t.err('dates_text', 'R8.1.5', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''gE.m.d'')', null); end;
  begin t.chk('dates_text', 'R元.5.1', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'gE.m.d'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''gE.m.d'')', null);
  exception when others then t.err('dates_text', 'R元.5.1', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''gE.m.d'')', null); end;
  begin t.chk('dates_text', '令和8年1月5日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ggge"年"m"月"d"日"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ggge"年"m"月"d"日"'')', null);
  exception when others then t.err('dates_text', '令和8年1月5日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ggge"年"m"月"d"日"'')', null); end;
  begin t.chk('dates_text', '令和1年5月1日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ggge"年"m"月"d"日"'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ggge"年"m"月"d"日"'')', null);
  exception when others then t.err('dates_text', '令和1年5月1日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ggge"年"m"月"d"日"'')', null); end;
  begin t.chk('dates_text', '2026年01月05日(月)', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy年mm月dd日(aaa)'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy年mm月dd日(aaa)'')', null);
  exception when others then t.err('dates_text', '2026年01月05日(月)', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy年mm月dd日(aaa)'')', null); end;
  begin t.chk('dates_text', '2019年05月01日(水)', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy年mm月dd日(aaa)'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy年mm月dd日(aaa)'')', null);
  exception when others then t.err('dates_text', '2019年05月01日(水)', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy年mm月dd日(aaa)'')', null); end;
  begin t.chk('dates_text', '2026年01月05日 月曜日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy年mm月dd日 aaaa'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy年mm月dd日 aaaa'')', null);
  exception when others then t.err('dates_text', '2026年01月05日 月曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy年mm月dd日 aaaa'')', null); end;
  begin t.chk('dates_text', '2019年05月01日 水曜日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy年mm月dd日 aaaa'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy年mm月dd日 aaaa'')', null);
  exception when others then t.err('dates_text', '2019年05月01日 水曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy年mm月dd日 aaaa'')', null); end;
  begin t.chk('dates_text', 'Wednesday, 05/01/2019', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'dddd, mm/dd/yyyy'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''dddd, mm/dd/yyyy'')', null);
  exception when others then t.err('dates_text', 'Wednesday, 05/01/2019', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''dddd, mm/dd/yyyy'')', null); end;
  begin t.chk('dates_text', 'Mon', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ddd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ddd'')', null);
  exception when others then t.err('dates_text', 'Mon', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ddd'')', null); end;
  begin t.chk('dates_text', 'Wed', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ddd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ddd'')', null);
  exception when others then t.err('dates_text', 'Wed', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ddd'')', null); end;
end;
/
begin
  begin t.chk('dates_text', 'Monday', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'dddd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Monday', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''dddd'')', null); end;
  begin t.chk('dates_text', 'Wednesday', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'dddd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Wednesday', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''dddd'')', null); end;
  begin t.chk('dates_text', '月', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'aaa'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''aaa'')', null);
  exception when others then t.err('dates_text', '月', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''aaa'')', null); end;
  begin t.chk('dates_text', '水', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'aaa'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''aaa'')', null);
  exception when others then t.err('dates_text', '水', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''aaa'')', null); end;
  begin t.chk('dates_text', '月曜日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'aaaa'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''aaaa'')', null);
  exception when others then t.err('dates_text', '月曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''aaaa'')', null); end;
  begin t.chk('dates_text', '水曜日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'aaaa'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''aaaa'')', null);
  exception when others then t.err('dates_text', '水曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''aaaa'')', null); end;
  begin t.chk('dates_text', '2026-01-05 Mon', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy-mm-dd ddd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy-mm-dd ddd'')', null);
  exception when others then t.err('dates_text', '2026-01-05 Mon', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy-mm-dd ddd'')', null); end;
  begin t.chk('dates_text', '2019-05-01 Wed', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy-mm-dd ddd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy-mm-dd ddd'')', null);
  exception when others then t.err('dates_text', '2019-05-01 Wed', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy-mm-dd ddd'')', null); end;
  begin t.chk('dates_text', '第5日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"第"d"日"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"第"d"日"'')', null);
  exception when others then t.err('dates_text', '第5日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"第"d"日"'')', null); end;
  begin t.chk('dates_text', '第1日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', '"第"d"日"'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''"第"d"日"'')', null);
  exception when others then t.err('dates_text', '第1日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''"第"d"日"'')', null); end;
  begin t.chk('dates_text', 'yyyy', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"yyyy"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"yyyy"'')', null);
  exception when others then t.err('dates_text', 'yyyy', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"yyyy"'')', null); end;
  begin t.chk('dates_text', '', hikarikit.dates_text_format_date(date '2026-01-05', '""'), 'dates.text.format_date(''2026-01-05'', ''""'')', null);
  exception when others then t.err('dates_text', '', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''""'')', null); end;
  begin t.chk('dates_text', '', hikarikit.dates_text_format_date(date '2019-05-01', '""'), 'dates.text.format_date(''2019-05-01'', ''""'')', null);
  exception when others then t.err('dates_text', '', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''""'')', null); end;
  begin t.chk('dates_text', '', hikarikit.dates_text_format_date(date '2026-01-05', ''), 'dates.text.format_date(''2026-01-05'', '''')', null);
  exception when others then t.err('dates_text', '', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', '''')', null); end;
  begin t.chk('dates_text', '', hikarikit.dates_text_format_date(date '2019-05-01', ''), 'dates.text.format_date(''2019-05-01'', '''')', null);
  exception when others then t.err('dates_text', '', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', '''')', null); end;
  begin t.chk('dates_text', '20262026', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyyyyyy'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyyyyyy'')', null);
  exception when others then t.err('dates_text', '20262026', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyyyyyy'')', null); end;
  begin t.chk('dates_text', '26y', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyy'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyy'')', null);
  exception when others then t.err('dates_text', '26y', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyy'')', null); end;
  begin t.chk('dates_text', '19y', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyy'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyy'')', null);
  exception when others then t.err('dates_text', '19y', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyy'')', null); end;
  begin t.chk('dates_text', '2026y', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyyy'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyyy'')', null);
  exception when others then t.err('dates_text', '2026y', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyyy'')', null); end;
  begin t.chk('dates_text', '2019y', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyyy'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyyy'')', null);
  exception when others then t.err('dates_text', '2019y', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyyy'')', null); end;
  begin t.chk('dates_text', '011', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'mmm'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''mmm'')', null);
  exception when others then t.err('dates_text', '011', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''mmm'')', null); end;
  begin t.chk('dates_text', '055', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'mmm'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''mmm'')', null);
  exception when others then t.err('dates_text', '055', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''mmm'')', null); end;
  begin t.chk('dates_text', '0101', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'mmmm'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''mmmm'')', null);
  exception when others then t.err('dates_text', '0101', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''mmmm'')', null); end;
  begin t.chk('dates_text', '0505', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'mmmm'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''mmmm'')', null);
  exception when others then t.err('dates_text', '0505', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''mmmm'')', null); end;
  begin t.chk('dates_text', 'Monday5', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ddddd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ddddd'')', null);
  exception when others then t.err('dates_text', 'Monday5', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ddddd'')', null); end;
  begin t.chk('dates_text', 'Wednesday1', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ddddd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ddddd'')', null);
  exception when others then t.err('dates_text', 'Wednesday1', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ddddd'')', null); end;
  begin t.chk('dates_text', 'Monday05', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'dddddd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''dddddd'')', null);
  exception when others then t.err('dates_text', 'Monday05', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''dddddd'')', null); end;
  begin t.chk('dates_text', 'Wednesday01', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'dddddd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''dddddd'')', null);
  exception when others then t.err('dates_text', 'Wednesday01', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''dddddd'')', null); end;
  begin t.chk('dates_text', '088', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'eee'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''eee'')', null);
  exception when others then t.err('dates_text', '088', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''eee'')', null); end;
  begin t.chk('dates_text', '011', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'eee'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''eee'')', null);
  exception when others then t.err('dates_text', '011', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''eee'')', null); end;
  begin t.chk('dates_text', '令和R', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'gggg'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''gggg'')', null);
  exception when others then t.err('dates_text', '令和R', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''gggg'')', null); end;
  begin t.chk('dates_text', '令和R', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'gggg'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''gggg'')', null);
  exception when others then t.err('dates_text', '令和R', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''gggg'')', null); end;
  begin t.chk('dates_text', 'aa', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'aa'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''aa'')', null);
  exception when others then t.err('dates_text', 'aa', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''aa'')', null); end;
  begin t.chk('dates_text', 'a', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'a'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''a'')', null);
  exception when others then t.err('dates_text', 'a', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''a'')', null); end;
  begin t.chk('dates_text', 'a', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'a'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''a'')', null);
  exception when others then t.err('dates_text', 'a', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''a'')', null); end;
  begin t.chk('dates_text', 'y', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'y'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''y'')', null);
  exception when others then t.err('dates_text', 'y', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''y'')', null); end;
  begin t.chk('dates_text', 'y', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'y'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''y'')', null);
  exception when others then t.err('dates_text', 'y', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''y'')', null); end;
  begin t.chk('dates_text', 'YYYY', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'YYYY'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''YYYY'')', null);
  exception when others then t.err('dates_text', 'YYYY', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''YYYY'')', null); end;
  begin t.chk('dates_text', 'YYYY', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'YYYY'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''YYYY'')', null);
  exception when others then t.err('dates_text', 'YYYY', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''YYYY'')', null); end;
  begin t.chk('dates_text', 'M', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'M'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''M'')', null);
  exception when others then t.err('dates_text', 'M', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''M'')', null); end;
end;
/
begin
  begin t.chk('dates_text', 'M', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'M'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''M'')', null);
  exception when others then t.err('dates_text', 'M', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''M'')', null); end;
  begin t.chk('dates_text', 'D', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'D'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''D'')', null);
  exception when others then t.err('dates_text', 'D', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''D'')', null); end;
  begin t.chk('dates_text', 'D', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'D'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''D'')', null);
  exception when others then t.err('dates_text', 'D', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''D'')', null); end;
  begin t.chk('dates_text', 'GR8', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'Gge'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''Gge'')', null);
  exception when others then t.err('dates_text', 'GR8', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''Gge'')', null); end;
  begin t.chk('dates_text', 'GR1', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'Gge'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''Gge'')', null);
  exception when others then t.err('dates_text', 'GR1', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''Gge'')', null); end;
  begin t.chk('dates_text', '8', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'E'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''E'')', null);
  exception when others then t.err('dates_text', '8', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''E'')', null); end;
  begin t.chk('dates_text', '元', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'E'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''E'')', null);
  exception when others then t.err('dates_text', '元', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''E'')', null); end;
  begin t.chk('dates_text', '08', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ee'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ee'')', null);
  exception when others then t.err('dates_text', '08', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ee'')', null); end;
  begin t.chk('dates_text', '01', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ee'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ee'')', null);
  exception when others then t.err('dates_text', '01', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ee'')', null); end;
  begin t.chk('dates_text', '8', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'e'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''e'')', null);
  exception when others then t.err('dates_text', '8', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''e'')', null); end;
  begin t.chk('dates_text', '1', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'e'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''e'')', null);
  exception when others then t.err('dates_text', '1', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''e'')', null); end;
  begin t.chk('dates_text', '令', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'gg'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''gg'')', null);
  exception when others then t.err('dates_text', '令', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''gg'')', null); end;
  begin t.chk('dates_text', '令', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'gg'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''gg'')', null);
  exception when others then t.err('dates_text', '令', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''gg'')', null); end;
  begin t.chk('dates_text', 'R', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'g'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''g'')', null);
  exception when others then t.err('dates_text', 'R', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''g'')', null); end;
  begin t.chk('dates_text', 'R', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'g'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''g'')', null);
  exception when others then t.err('dates_text', 'R', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''g'')', null); end;
  begin t.chk('dates_text', '令和', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ggg'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ggg'')', null);
  exception when others then t.err('dates_text', '令和', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ggg'')', null); end;
  begin t.chk('dates_text', '令和', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ggg'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ggg'')', null);
  exception when others then t.err('dates_text', '令和', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ggg'')', null); end;
  begin t.chk('dates_text', '令和8', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ggge'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ggge'')', null);
  exception when others then t.err('dates_text', '令和8', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ggge'')', null); end;
  begin t.chk('dates_text', '令和1', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ggge'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ggge'')', null);
  exception when others then t.err('dates_text', '令和1', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ggge'')', null); end;
  begin t.chk('dates_text', '2026 01 05', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy mm dd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy mm dd'')', null);
  exception when others then t.err('dates_text', '2026 01 05', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy mm dd'')', null); end;
  begin t.chk('dates_text', '2019 05 01', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy mm dd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy mm dd'')', null);
  exception when others then t.err('dates_text', '2019 05 01', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy mm dd'')', null); end;
  begin t.chk('dates_text', '1/5', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'm/d'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''m/d'')', null);
  exception when others then t.err('dates_text', '1/5', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''m/d'')', null); end;
  begin t.chk('dates_text', '5/1', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'm/d'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''m/d'')', null);
  exception when others then t.err('dates_text', '5/1', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''m/d'')', null); end;
  begin t.chk('dates_text', '01-05', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'mm-dd'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''mm-dd'')', null);
  exception when others then t.err('dates_text', '01-05', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''mm-dd'')', null); end;
  begin t.chk('dates_text', '05-01', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'mm-dd'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''mm-dd'')', null);
  exception when others then t.err('dates_text', '05-01', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''mm-dd'')', null); end;
  begin t.chk('dates_text', '5.1.2026', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'd.m.yyyy'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''d.m.yyyy'')', null);
  exception when others then t.err('dates_text', '5.1.2026', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''d.m.yyyy'')', null); end;
  begin t.chk('dates_text', '1.5.2019', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'd.m.yyyy'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''d.m.yyyy'')', null);
  exception when others then t.err('dates_text', '1.5.2019', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''d.m.yyyy'')', null); end;
  begin t.chk('dates_text', '[2026]', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '[yyyy]'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''[yyyy]'')', null);
  exception when others then t.err('dates_text', '[2026]', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''[yyyy]'')', null); end;
  begin t.chk('dates_text', '[2019]', nvl(hikarikit.dates_text_format_date(date '2019-05-01', '[yyyy]'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''[yyyy]'')', null);
  exception when others then t.err('dates_text', '[2019]', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''[yyyy]'')', null); end;
  begin t.chk('dates_text', '2026\01', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy\mm'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy\\mm'')', null);
  exception when others then t.err('dates_text', '2026\01', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy\\mm'')', null); end;
  begin t.chk('dates_text', '2019\05', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy\mm'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy\\mm'')', null);
  exception when others then t.err('dates_text', '2019\05', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy\\mm'')', null); end;
  begin t.chk('dates_text', '令和26年', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '令和yy年'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''令和yy年'')', null);
  exception when others then t.err('dates_text', '令和26年', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''令和yy年'')', null); end;
  begin t.chk('dates_text', '令和19年', nvl(hikarikit.dates_text_format_date(date '2019-05-01', '令和yy年'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''令和yy年'')', null);
  exception when others then t.err('dates_text', '令和19年', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''令和yy年'')', null); end;
  begin t.chk('dates_text', '2026年01月05日（月）', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy"年"mm"月"dd"日"（aaa）'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy"年"mm"月"dd"日"（aaa）'')', null);
  exception when others then t.err('dates_text', '2026年01月05日（月）', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy"年"mm"月"dd"日"（aaa）'')', null); end;
  begin t.chk('dates_text', '2019年05月01日（水）', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy"年"mm"月"dd"日"（aaa）'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy"年"mm"月"dd"日"（aaa）'')', null);
  exception when others then t.err('dates_text', '2019年05月01日（水）', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy"年"mm"月"dd"日"（aaa）'')', null); end;
  begin t.chk('dates_text', '2026年年', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy年"年"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy年"年"'')', null);
  exception when others then t.err('dates_text', '2026年年', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy年"年"'')', null); end;
  begin t.chk('dates_text', '2019年年', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'yyyy年"年"'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''yyyy年"年"'')', null);
  exception when others then t.err('dates_text', '2019年年', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''yyyy年"年"'')', null); end;
  begin t.chk('dates_text', 'a月d', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"a"aaa"d"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"a"aaa"d"'')', null);
  exception when others then t.err('dates_text', 'a月d', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"a"aaa"d"'')', null); end;
  begin t.chk('dates_text', 'a水d', nvl(hikarikit.dates_text_format_date(date '2019-05-01', '"a"aaa"d"'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''"a"aaa"d"'')', null);
  exception when others then t.err('dates_text', 'a水d', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''"a"aaa"d"'')', null); end;
  begin t.chk('dates_text', 'y51R8a', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ydmgea'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ydmgea'')', null);
  exception when others then t.err('dates_text', 'y51R8a', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ydmgea'')', null); end;
end;
/
begin
  begin t.chk('dates_text', 'y15R1a', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ydmgea'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ydmgea'')', null);
  exception when others then t.err('dates_text', 'y15R1a', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ydmgea'')', null); end;
  begin t.chk('dates_text', '0001-01-01', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '0001-01-01', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''ggge年m月d日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''ggge年m月d日'')', '番号まで',
    sys.odcivarchar2list('ggge年m月d日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'gggE'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''gggE'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''gggE'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'g'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''g'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''g'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'ggg'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''ggg'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''ggg'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'ee'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''ee'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''ee'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'e'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''e'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''e'')', '番号まで'); end;
  begin t.chk('dates_text', '0001年1月1日 月曜日', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'yyyy年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''yyyy年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '0001年1月1日 月曜日', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''yyyy年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '令和', nvl(hikarikit.dates_text_format_date(date '0001-01-01', '"令和"'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''"令和"'')', null);
  exception when others then t.err('dates_text', '令和', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''"令和"'')', null); end;
  begin t.chk('dates_text', 'Monday', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'dddd'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Monday', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''dddd'')', null); end;
  begin t.chk('dates_text', '01', nvl(hikarikit.dates_text_format_date(date '0001-01-01', 'yy'), '!NULL'), 'dates.text.format_date(''0001-01-01'', ''yy'')', null);
  exception when others then t.err('dates_text', '01', sqlcode, sqlerrm, 'dates.text.format_date(''0001-01-01'', ''yy'')', null); end;
  begin t.chk('dates_text', '0001-12-31', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '0001-12-31', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''ggge年m月d日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''ggge年m月d日'')', '番号まで',
    sys.odcivarchar2list('0001-12-31', 'ggge年m月d日', '31-DEC-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'gggE'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''gggE'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''gggE'')', '番号まで',
    sys.odcivarchar2list('0001-12-31', '31-DEC-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'g'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''g'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''g'')', '番号まで',
    sys.odcivarchar2list('0001-12-31', '31-DEC-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'ggg'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''ggg'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''ggg'')', '番号まで',
    sys.odcivarchar2list('0001-12-31', '31-DEC-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'ee'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''ee'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''ee'')', '番号まで',
    sys.odcivarchar2list('0001-12-31', '31-DEC-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'e'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''e'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''e'')', '番号まで',
    sys.odcivarchar2list('0001-12-31', '31-DEC-01')); end;
  begin t.chk('dates_text', '0001年12月31日 月曜日', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'yyyy年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''yyyy年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '0001年12月31日 月曜日', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''yyyy年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '令和', nvl(hikarikit.dates_text_format_date(date '0001-12-31', '"令和"'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''"令和"'')', null);
  exception when others then t.err('dates_text', '令和', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''"令和"'')', null); end;
  begin t.chk('dates_text', 'Monday', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'dddd'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Monday', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''dddd'')', null); end;
  begin t.chk('dates_text', '01', nvl(hikarikit.dates_text_format_date(date '0001-12-31', 'yy'), '!NULL'), 'dates.text.format_date(''0001-12-31'', ''yy'')', null);
  exception when others then t.err('dates_text', '01', sqlcode, sqlerrm, 'dates.text.format_date(''0001-12-31'', ''yy'')', null); end;
  begin t.chk('dates_text', '1872-12-31', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '1872-12-31', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''ggge年m月d日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''ggge年m月d日'')', '番号まで',
    sys.odcivarchar2list('1872-12-31', 'ggge年m月d日', '31-DEC-72')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'gggE'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''gggE'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''gggE'')', '番号まで',
    sys.odcivarchar2list('1872-12-31', '31-DEC-72')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'g'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''g'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''g'')', '番号まで',
    sys.odcivarchar2list('1872-12-31', '31-DEC-72')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'ggg'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''ggg'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''ggg'')', '番号まで',
    sys.odcivarchar2list('1872-12-31', '31-DEC-72')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'ee'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''ee'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''ee'')', '番号まで',
    sys.odcivarchar2list('1872-12-31', '31-DEC-72')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'e'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''e'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''e'')', '番号まで',
    sys.odcivarchar2list('1872-12-31', '31-DEC-72')); end;
  begin t.chk('dates_text', '1872年12月31日 火曜日', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'yyyy年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''yyyy年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '1872年12月31日 火曜日', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''yyyy年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '令和', nvl(hikarikit.dates_text_format_date(date '1872-12-31', '"令和"'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''"令和"'')', null);
  exception when others then t.err('dates_text', '令和', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''"令和"'')', null); end;
  begin t.chk('dates_text', 'Tuesday', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'dddd'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Tuesday', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''dddd'')', null); end;
  begin t.chk('dates_text', '72', nvl(hikarikit.dates_text_format_date(date '1872-12-31', 'yy'), '!NULL'), 'dates.text.format_date(''1872-12-31'', ''yy'')', null);
  exception when others then t.err('dates_text', '72', sqlcode, sqlerrm, 'dates.text.format_date(''1872-12-31'', ''yy'')', null); end;
  begin t.chk('dates_text', '2100-01-01', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '2100-01-01', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''ggge年m月d日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''ggge年m月d日'')', '番号まで',
    sys.odcivarchar2list('2100-01-01', 'ggge年m月d日', '01-JAN-00')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'gggE'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''gggE'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''gggE'')', '番号まで',
    sys.odcivarchar2list('2100-01-01', '01-JAN-00')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'g'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''g'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''g'')', '番号まで',
    sys.odcivarchar2list('2100-01-01', '01-JAN-00')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'ggg'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''ggg'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''ggg'')', '番号まで',
    sys.odcivarchar2list('2100-01-01', '01-JAN-00')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'ee'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''ee'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''ee'')', '番号まで',
    sys.odcivarchar2list('2100-01-01', '01-JAN-00')); end;
end;
/
begin
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'e'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''e'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''e'')', '番号まで',
    sys.odcivarchar2list('2100-01-01', '01-JAN-00')); end;
  begin t.chk('dates_text', '2100年1月1日 金曜日', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'yyyy年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''yyyy年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '2100年1月1日 金曜日', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''yyyy年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '令和', nvl(hikarikit.dates_text_format_date(date '2100-01-01', '"令和"'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''"令和"'')', null);
  exception when others then t.err('dates_text', '令和', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''"令和"'')', null); end;
  begin t.chk('dates_text', 'Friday', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'dddd'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Friday', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''dddd'')', null); end;
  begin t.chk('dates_text', '00', nvl(hikarikit.dates_text_format_date(date '2100-01-01', 'yy'), '!NULL'), 'dates.text.format_date(''2100-01-01'', ''yy'')', null);
  exception when others then t.err('dates_text', '00', sqlcode, sqlerrm, 'dates.text.format_date(''2100-01-01'', ''yy'')', null); end;
  begin t.chk('dates_text', '9999-12-31', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '9999-12-31', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''ggge年m月d日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''ggge年m月d日'')', '番号まで',
    sys.odcivarchar2list('ggge年m月d日')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'gggE'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''gggE'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''gggE'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'g'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''g'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''g'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'ggg'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''ggg'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''ggg'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'ee'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''ee'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''ee'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'e'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''e'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''e'')', '番号まで'); end;
  begin t.chk('dates_text', '9999年12月31日 金曜日', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'yyyy年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''yyyy年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '9999年12月31日 金曜日', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''yyyy年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '令和', nvl(hikarikit.dates_text_format_date(date '9999-12-31', '"令和"'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''"令和"'')', null);
  exception when others then t.err('dates_text', '令和', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''"令和"'')', null); end;
  begin t.chk('dates_text', 'Friday', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'dddd'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Friday', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''dddd'')', null); end;
  begin t.chk('dates_text', '99', nvl(hikarikit.dates_text_format_date(date '9999-12-31', 'yy'), '!NULL'), 'dates.text.format_date(''9999-12-31'', ''yy'')', null);
  exception when others then t.err('dates_text', '99', sqlcode, sqlerrm, 'dates.text.format_date(''9999-12-31'', ''yy'')', null); end;
  begin t.chk('dates_text', '0999-09-09', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'yyyy-mm-dd'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''yyyy-mm-dd'')', null);
  exception when others then t.err('dates_text', '0999-09-09', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''yyyy-mm-dd'')', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'ggge年m月d日'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''ggge年m月d日'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''ggge年m月d日'')', '番号まで',
    sys.odcivarchar2list('0999-09-09', 'ggge年m月d日', '09-SEP-99')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'gggE'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''gggE'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''gggE'')', '番号まで',
    sys.odcivarchar2list('0999-09-09', '09-SEP-99')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'g'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''g'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''g'')', '番号まで',
    sys.odcivarchar2list('0999-09-09', '09-SEP-99')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'ggg'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''ggg'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''ggg'')', '番号まで',
    sys.odcivarchar2list('0999-09-09', '09-SEP-99')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'ee'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''ee'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''ee'')', '番号まで',
    sys.odcivarchar2list('0999-09-09', '09-SEP-99')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'e'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''e'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''e'')', '番号まで',
    sys.odcivarchar2list('0999-09-09', '09-SEP-99')); end;
  begin t.chk('dates_text', '0999年9月9日 月曜日', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'yyyy年m月d日 aaaa'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''yyyy年m月d日 aaaa'')', null);
  exception when others then t.err('dates_text', '0999年9月9日 月曜日', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''yyyy年m月d日 aaaa'')', null); end;
  begin t.chk('dates_text', '令和', nvl(hikarikit.dates_text_format_date(date '0999-09-09', '"令和"'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''"令和"'')', null);
  exception when others then t.err('dates_text', '令和', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''"令和"'')', null); end;
  begin t.chk('dates_text', 'Monday', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'dddd'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''dddd'')', null);
  exception when others then t.err('dates_text', 'Monday', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''dddd'')', null); end;
  begin t.chk('dates_text', '99', nvl(hikarikit.dates_text_format_date(date '0999-09-09', 'yy'), '!NULL'), 'dates.text.format_date(''0999-09-09'', ''yy'')', null);
  exception when others then t.err('dates_text', '99', sqlcode, sqlerrm, 'dates.text.format_date(''0999-09-09'', ''yy'')', null); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0003]', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy"年'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy"年'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy"年'')', '番号まで',
    sys.odcivarchar2list('2026-01-05', 'yyyy"年', '05-JAN-26')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0003]', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"'')', '番号まで',
    sys.odcivarchar2list('2026-01-05', '05-JAN-26')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0003]', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"""'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"""'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"""'')', '番号まで',
    sys.odcivarchar2list('2026-01-05', '05-JAN-26')); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0003]', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy"abc'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy"abc'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy"abc'')', '番号まで',
    sys.odcivarchar2list('2026-01-05', 'yyyy"abc', '05-JAN-26')); end;
  begin t.chk('dates_text', 'abcdef', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"abc""def"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"abc""def"'')', null);
  exception when others then t.err('dates_text', 'abcdef', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"abc""def"'')', null); end;
  begin t.chk('dates_text', '!INVALID[HK-DTEXT-0003]', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'm"d""'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''m"d""'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DTEXT-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''m"d""'')', '番号まで',
    sys.odcivarchar2list('2026-01-05', 'm"d""', '05-JAN-26')); end;
  begin t.chk('dates_text', '55', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'd""d'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''d""d'')', null);
  exception when others then t.err('dates_text', '55', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''d""d'')', null); end;
  begin t.chk('dates_text', '!INVALID', nvl(hikarikit.dates_text_format_date(to_date('2026-02-30', 'YYYY-MM-DD'), ''), '!NULL'), 'dates.text.format_date(''2026-02-30'', '''')', '種類だけ（日付型に入らない引数。データベースの入口で止まる）');
  exception when others then t.err('dates_text', '!INVALID', sqlcode, sqlerrm, 'dates.text.format_date(''2026-02-30'', '''')', '種類だけ（日付型に入らない引数。データベースの入口で止まる）',
    sys.odcivarchar2list('2026-02-30', '30-FEB-26')); end;
  begin t.chk('dates_text', '!INVALID', nvl(hikarikit.dates_text_format_date(to_date('2026-04-31', 'YYYY-MM-DD'), ''), '!NULL'), 'dates.text.format_date(''2026-04-31'', '''')', '種類だけ（日付型に入らない引数。データベースの入口で止まる）');
  exception when others then t.err('dates_text', '!INVALID', sqlcode, sqlerrm, 'dates.text.format_date(''2026-04-31'', '''')', '種類だけ（日付型に入らない引数。データベースの入口で止まる）',
    sys.odcivarchar2list('2026-04-31', '31-APR-26')); end;
  begin t.chk('dates_text', '令8年', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'ggE年'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''ggE年'')', null);
  exception when others then t.err('dates_text', '令8年', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''ggE年'')', null); end;
  begin t.chk('dates_text', '令8年1月5日', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'gge年m月d日'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''gge年m月d日'')', null);
  exception when others then t.err('dates_text', '令8年1月5日', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''gge年m月d日'')', null); end;
  begin t.chk('dates_text', '令元年', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'ggE年'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''ggE年'')', null);
  exception when others then t.err('dates_text', '令元年', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''ggE年'')', null); end;
  begin t.chk('dates_text', '令1年5月1日', nvl(hikarikit.dates_text_format_date(date '2019-05-01', 'gge年m月d日'), '!NULL'), 'dates.text.format_date(''2019-05-01'', ''gge年m月d日'')', null);
  exception when others then t.err('dates_text', '令1年5月1日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-05-01'', ''gge年m月d日'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '平成31年4月30日', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'gggE年m月d日'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''gggE年m月d日'')', null);
  exception when others then t.err('dates_text', '平成31年4月30日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''gggE年m月d日'')', null); end;
  begin t.chk('dates_text', 'H31.4.30', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'gE.m.d'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''gE.m.d'')', null);
  exception when others then t.err('dates_text', 'H31.4.30', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''gE.m.d'')', null); end;
  begin t.chk('dates_text', '平31年', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'ggE年'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''ggE年'')', null);
  exception when others then t.err('dates_text', '平31年', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''ggE年'')', null); end;
  begin t.chk('dates_text', '平31年4月30日', nvl(hikarikit.dates_text_format_date(date '2019-04-30', 'gge年m月d日'), '!NULL'), 'dates.text.format_date(''2019-04-30'', ''gge年m月d日'')', null);
  exception when others then t.err('dates_text', '平31年4月30日', sqlcode, sqlerrm, 'dates.text.format_date(''2019-04-30'', ''gge年m月d日'')', null); end;
  begin t.chk('dates_text', '平成元年1月8日', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'gggE年m月d日'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''gggE年m月d日'')', null);
  exception when others then t.err('dates_text', '平成元年1月8日', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''gggE年m月d日'')', null); end;
  begin t.chk('dates_text', 'H元.1.8', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'gE.m.d'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''gE.m.d'')', null);
  exception when others then t.err('dates_text', 'H元.1.8', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''gE.m.d'')', null); end;
  begin t.chk('dates_text', '平元年', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'ggE年'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''ggE年'')', null);
  exception when others then t.err('dates_text', '平元年', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''ggE年'')', null); end;
  begin t.chk('dates_text', '平1年1月8日', nvl(hikarikit.dates_text_format_date(date '1989-01-08', 'gge年m月d日'), '!NULL'), 'dates.text.format_date(''1989-01-08'', ''gge年m月d日'')', null);
  exception when others then t.err('dates_text', '平1年1月8日', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-08'', ''gge年m月d日'')', null); end;
  begin t.chk('dates_text', '昭和64年1月7日', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'gggE年m月d日'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''gggE年m月d日'')', null);
  exception when others then t.err('dates_text', '昭和64年1月7日', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''gggE年m月d日'')', null); end;
  begin t.chk('dates_text', 'S64.1.7', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'gE.m.d'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''gE.m.d'')', null);
  exception when others then t.err('dates_text', 'S64.1.7', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''gE.m.d'')', null); end;
  begin t.chk('dates_text', '昭64年', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'ggE年'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''ggE年'')', null);
  exception when others then t.err('dates_text', '昭64年', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''ggE年'')', null); end;
  begin t.chk('dates_text', '昭64年1月7日', nvl(hikarikit.dates_text_format_date(date '1989-01-07', 'gge年m月d日'), '!NULL'), 'dates.text.format_date(''1989-01-07'', ''gge年m月d日'')', null);
  exception when others then t.err('dates_text', '昭64年1月7日', sqlcode, sqlerrm, 'dates.text.format_date(''1989-01-07'', ''gge年m月d日'')', null); end;
  begin t.chk('dates_text', 'ああああああああああああああああああああああああああああああああああああああああ', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"ああああああああああああああああああああああああああああああああああああああああ"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"ああああああああああああああああああああああああああああああああああああああああ"'')', null);
  exception when others then t.err('dates_text', 'ああああああああああああああああああああああああああああああああああああああああ', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"ああああああああああああああああああああああああああああああああああああああああ"'')', null); end;
  begin t.chk('dates_text', 'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', null);
  exception when others then t.err('dates_text', 'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', null); end;
  begin t.chk('dates_text', 'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx 2026/1/5 yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy', nvl(hikarikit.dates_text_format_date(date '2026-01-05', '"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx" yyyy/m/d "yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy"'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', null);
  exception when others then t.err('dates_text', 'xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx 2026/1/5 yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''"xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', null); end;
  begin t.chk('dates_text', '2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5', nvl(hikarikit.dates_text_format_date(date '2026-01-05', 'yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d'), '!NULL'), 'dates.text.format_date(''2026-01-05'', ''yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d'')', null);
  exception when others then t.err('dates_text', '2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5 2026/1/5', sqlcode, sqlerrm, 'dates.text.format_date(''2026-01-05'', ''yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d yyyy/m/d'')', null); end;
  begin t.chk('dates_text', '令和8年12月9日(水)', nvl(hikarikit.dates_text_format_date(date '2026-12-09', 'ggge年m月d日(aaa)'), '!NULL'), 'dates.text.format_date(''2026-12-09'', ''ggge年m月d日(aaa)'')', null);
  exception when others then t.err('dates_text', '令和8年12月9日(水)', sqlcode, sqlerrm, 'dates.text.format_date(''2026-12-09'', ''ggge年m月d日(aaa)'')', null); end;
  begin t.chk('dates_text', '2026年4月1日〜2027年3月31日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2027-03-31', 0), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2027-03-31'', 0)', null);
  exception when others then t.err('dates_text', '2026年4月1日〜2027年3月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2027-03-31'', 0)', null); end;
  begin t.chk('dates_text', '2026年4月1日〜2027年3月31日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2027-03-31', 1), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2027-03-31'', 1)', null);
  exception when others then t.err('dates_text', '2026年4月1日〜2027年3月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2027-03-31'', 1)', null); end;
  begin t.chk('dates_text', '令和8年4月1日〜令和9年3月31日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2027-03-31', 2), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2027-03-31'', 2)', null);
  exception when others then t.err('dates_text', '令和8年4月1日〜令和9年3月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2027-03-31'', 2)', null); end;
  begin t.chk('dates_text', '令和8年4月1日〜令和9年3月31日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2027-03-31', 3), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2027-03-31'', 3)', null);
  exception when others then t.err('dates_text', '令和8年4月1日〜令和9年3月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2027-03-31'', 3)', null); end;
  begin t.chk('dates_text', '2026年4月1日〜2026年4月30日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-04-30', 0), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-04-30'', 0)', null);
  exception when others then t.err('dates_text', '2026年4月1日〜2026年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-04-30'', 0)', null); end;
  begin t.chk('dates_text', '2026年4月1日〜30日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-04-30', 1), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-04-30'', 1)', null);
  exception when others then t.err('dates_text', '2026年4月1日〜30日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-04-30'', 1)', null); end;
  begin t.chk('dates_text', '令和8年4月1日〜令和8年4月30日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-04-30', 2), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-04-30'', 2)', null);
  exception when others then t.err('dates_text', '令和8年4月1日〜令和8年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-04-30'', 2)', null); end;
  begin t.chk('dates_text', '令和8年4月1日〜30日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-04-30', 3), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-04-30'', 3)', null);
  exception when others then t.err('dates_text', '令和8年4月1日〜30日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-04-30'', 3)', null); end;
  begin t.chk('dates_text', '2026年4月1日〜2026年5月6日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-05-06', 0), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 0)', null);
  exception when others then t.err('dates_text', '2026年4月1日〜2026年5月6日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 0)', null); end;
  begin t.chk('dates_text', '2026年4月1日〜5月6日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-05-06', 1), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 1)', null);
  exception when others then t.err('dates_text', '2026年4月1日〜5月6日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 1)', null); end;
  begin t.chk('dates_text', '令和8年4月1日〜令和8年5月6日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-05-06', 2), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 2)', null);
  exception when others then t.err('dates_text', '令和8年4月1日〜令和8年5月6日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 2)', null); end;
  begin t.chk('dates_text', '令和8年4月1日〜5月6日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-05-06', 3), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 3)', null);
  exception when others then t.err('dates_text', '令和8年4月1日〜5月6日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 3)', null); end;
  begin t.chk('dates_text', '2026年4月1日〜2026年4月1日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-04-01', 0), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-04-01'', 0)', null);
  exception when others then t.err('dates_text', '2026年4月1日〜2026年4月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-04-01'', 0)', null); end;
  begin t.chk('dates_text', '2026年4月1日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-04-01', 1), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-04-01'', 1)', null);
  exception when others then t.err('dates_text', '2026年4月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-04-01'', 1)', null); end;
  begin t.chk('dates_text', '令和8年4月1日〜令和8年4月1日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-04-01', 2), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-04-01'', 2)', null);
  exception when others then t.err('dates_text', '令和8年4月1日〜令和8年4月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-04-01'', 2)', null); end;
  begin t.chk('dates_text', '令和8年4月1日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-04-01', 3), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-04-01'', 3)', null);
  exception when others then t.err('dates_text', '令和8年4月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-04-01'', 3)', null); end;
  begin t.chk('dates_text', '2026年4月30日〜2026年5月1日', nvl(hikarikit.dates_text_format_range(date '2026-04-30', date '2026-05-01', 0), '!NULL'), 'dates.text.format_range(''2026-04-30'', ''2026-05-01'', 0)', null);
  exception when others then t.err('dates_text', '2026年4月30日〜2026年5月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-30'', ''2026-05-01'', 0)', null); end;
  begin t.chk('dates_text', '2026年4月30日〜5月1日', nvl(hikarikit.dates_text_format_range(date '2026-04-30', date '2026-05-01', 1), '!NULL'), 'dates.text.format_range(''2026-04-30'', ''2026-05-01'', 1)', null);
  exception when others then t.err('dates_text', '2026年4月30日〜5月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-30'', ''2026-05-01'', 1)', null); end;
  begin t.chk('dates_text', '令和8年4月30日〜令和8年5月1日', nvl(hikarikit.dates_text_format_range(date '2026-04-30', date '2026-05-01', 2), '!NULL'), 'dates.text.format_range(''2026-04-30'', ''2026-05-01'', 2)', null);
  exception when others then t.err('dates_text', '令和8年4月30日〜令和8年5月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-30'', ''2026-05-01'', 2)', null); end;
  begin t.chk('dates_text', '令和8年4月30日〜5月1日', nvl(hikarikit.dates_text_format_range(date '2026-04-30', date '2026-05-01', 3), '!NULL'), 'dates.text.format_range(''2026-04-30'', ''2026-05-01'', 3)', null);
  exception when others then t.err('dates_text', '令和8年4月30日〜5月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-30'', ''2026-05-01'', 3)', null); end;
  begin t.chk('dates_text', '2026年12月31日〜2027年1月1日', nvl(hikarikit.dates_text_format_range(date '2026-12-31', date '2027-01-01', 0), '!NULL'), 'dates.text.format_range(''2026-12-31'', ''2027-01-01'', 0)', null);
  exception when others then t.err('dates_text', '2026年12月31日〜2027年1月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-31'', ''2027-01-01'', 0)', null); end;
  begin t.chk('dates_text', '2026年12月31日〜2027年1月1日', nvl(hikarikit.dates_text_format_range(date '2026-12-31', date '2027-01-01', 1), '!NULL'), 'dates.text.format_range(''2026-12-31'', ''2027-01-01'', 1)', null);
  exception when others then t.err('dates_text', '2026年12月31日〜2027年1月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-31'', ''2027-01-01'', 1)', null); end;
  begin t.chk('dates_text', '令和8年12月31日〜令和9年1月1日', nvl(hikarikit.dates_text_format_range(date '2026-12-31', date '2027-01-01', 2), '!NULL'), 'dates.text.format_range(''2026-12-31'', ''2027-01-01'', 2)', null);
  exception when others then t.err('dates_text', '令和8年12月31日〜令和9年1月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-31'', ''2027-01-01'', 2)', null); end;
end;
/
begin
  begin t.chk('dates_text', '令和8年12月31日〜令和9年1月1日', nvl(hikarikit.dates_text_format_range(date '2026-12-31', date '2027-01-01', 3), '!NULL'), 'dates.text.format_range(''2026-12-31'', ''2027-01-01'', 3)', null);
  exception when others then t.err('dates_text', '令和8年12月31日〜令和9年1月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-31'', ''2027-01-01'', 3)', null); end;
  begin t.chk('dates_text', '2026年1月1日〜2026年12月31日', nvl(hikarikit.dates_text_format_range(date '2026-01-01', date '2026-12-31', 0), '!NULL'), 'dates.text.format_range(''2026-01-01'', ''2026-12-31'', 0)', null);
  exception when others then t.err('dates_text', '2026年1月1日〜2026年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-01-01'', ''2026-12-31'', 0)', null); end;
  begin t.chk('dates_text', '2026年1月1日〜12月31日', nvl(hikarikit.dates_text_format_range(date '2026-01-01', date '2026-12-31', 1), '!NULL'), 'dates.text.format_range(''2026-01-01'', ''2026-12-31'', 1)', null);
  exception when others then t.err('dates_text', '2026年1月1日〜12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-01-01'', ''2026-12-31'', 1)', null); end;
  begin t.chk('dates_text', '令和8年1月1日〜令和8年12月31日', nvl(hikarikit.dates_text_format_range(date '2026-01-01', date '2026-12-31', 2), '!NULL'), 'dates.text.format_range(''2026-01-01'', ''2026-12-31'', 2)', null);
  exception when others then t.err('dates_text', '令和8年1月1日〜令和8年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-01-01'', ''2026-12-31'', 2)', null); end;
  begin t.chk('dates_text', '令和8年1月1日〜12月31日', nvl(hikarikit.dates_text_format_range(date '2026-01-01', date '2026-12-31', 3), '!NULL'), 'dates.text.format_range(''2026-01-01'', ''2026-12-31'', 3)', null);
  exception when others then t.err('dates_text', '令和8年1月1日〜12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-01-01'', ''2026-12-31'', 3)', null); end;
  begin t.chk('dates_text', '2025年4月1日〜2026年4月1日', nvl(hikarikit.dates_text_format_range(date '2025-04-01', date '2026-04-01', 0), '!NULL'), 'dates.text.format_range(''2025-04-01'', ''2026-04-01'', 0)', null);
  exception when others then t.err('dates_text', '2025年4月1日〜2026年4月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2025-04-01'', ''2026-04-01'', 0)', null); end;
  begin t.chk('dates_text', '2025年4月1日〜2026年4月1日', nvl(hikarikit.dates_text_format_range(date '2025-04-01', date '2026-04-01', 1), '!NULL'), 'dates.text.format_range(''2025-04-01'', ''2026-04-01'', 1)', null);
  exception when others then t.err('dates_text', '2025年4月1日〜2026年4月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2025-04-01'', ''2026-04-01'', 1)', null); end;
  begin t.chk('dates_text', '令和7年4月1日〜令和8年4月1日', nvl(hikarikit.dates_text_format_range(date '2025-04-01', date '2026-04-01', 2), '!NULL'), 'dates.text.format_range(''2025-04-01'', ''2026-04-01'', 2)', null);
  exception when others then t.err('dates_text', '令和7年4月1日〜令和8年4月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2025-04-01'', ''2026-04-01'', 2)', null); end;
  begin t.chk('dates_text', '令和7年4月1日〜令和8年4月1日', nvl(hikarikit.dates_text_format_range(date '2025-04-01', date '2026-04-01', 3), '!NULL'), 'dates.text.format_range(''2025-04-01'', ''2026-04-01'', 3)', null);
  exception when others then t.err('dates_text', '令和7年4月1日〜令和8年4月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2025-04-01'', ''2026-04-01'', 3)', null); end;
  begin t.chk('dates_text', '2019年4月30日〜2019年5月1日', nvl(hikarikit.dates_text_format_range(date '2019-04-30', date '2019-05-01', 0), '!NULL'), 'dates.text.format_range(''2019-04-30'', ''2019-05-01'', 0)', null);
  exception when others then t.err('dates_text', '2019年4月30日〜2019年5月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-30'', ''2019-05-01'', 0)', null); end;
  begin t.chk('dates_text', '2019年4月30日〜5月1日', nvl(hikarikit.dates_text_format_range(date '2019-04-30', date '2019-05-01', 1), '!NULL'), 'dates.text.format_range(''2019-04-30'', ''2019-05-01'', 1)', null);
  exception when others then t.err('dates_text', '2019年4月30日〜5月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-30'', ''2019-05-01'', 1)', null); end;
  begin t.chk('dates_text', '平成31年4月30日〜令和元年5月1日', nvl(hikarikit.dates_text_format_range(date '2019-04-30', date '2019-05-01', 2), '!NULL'), 'dates.text.format_range(''2019-04-30'', ''2019-05-01'', 2)', null);
  exception when others then t.err('dates_text', '平成31年4月30日〜令和元年5月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-30'', ''2019-05-01'', 2)', null); end;
  begin t.chk('dates_text', '平成31年4月30日〜令和元年5月1日', nvl(hikarikit.dates_text_format_range(date '2019-04-30', date '2019-05-01', 3), '!NULL'), 'dates.text.format_range(''2019-04-30'', ''2019-05-01'', 3)', null);
  exception when others then t.err('dates_text', '平成31年4月30日〜令和元年5月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-30'', ''2019-05-01'', 3)', null); end;
  begin t.chk('dates_text', '2019年4月1日〜2019年12月31日', nvl(hikarikit.dates_text_format_range(date '2019-04-01', date '2019-12-31', 0), '!NULL'), 'dates.text.format_range(''2019-04-01'', ''2019-12-31'', 0)', null);
  exception when others then t.err('dates_text', '2019年4月1日〜2019年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-01'', ''2019-12-31'', 0)', null); end;
  begin t.chk('dates_text', '2019年4月1日〜12月31日', nvl(hikarikit.dates_text_format_range(date '2019-04-01', date '2019-12-31', 1), '!NULL'), 'dates.text.format_range(''2019-04-01'', ''2019-12-31'', 1)', null);
  exception when others then t.err('dates_text', '2019年4月1日〜12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-01'', ''2019-12-31'', 1)', null); end;
  begin t.chk('dates_text', '平成31年4月1日〜令和元年12月31日', nvl(hikarikit.dates_text_format_range(date '2019-04-01', date '2019-12-31', 2), '!NULL'), 'dates.text.format_range(''2019-04-01'', ''2019-12-31'', 2)', null);
  exception when others then t.err('dates_text', '平成31年4月1日〜令和元年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-01'', ''2019-12-31'', 2)', null); end;
  begin t.chk('dates_text', '平成31年4月1日〜令和元年12月31日', nvl(hikarikit.dates_text_format_range(date '2019-04-01', date '2019-12-31', 3), '!NULL'), 'dates.text.format_range(''2019-04-01'', ''2019-12-31'', 3)', null);
  exception when others then t.err('dates_text', '平成31年4月1日〜令和元年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-01'', ''2019-12-31'', 3)', null); end;
  begin t.chk('dates_text', '2019年5月1日〜2020年4月30日', nvl(hikarikit.dates_text_format_range(date '2019-05-01', date '2020-04-30', 0), '!NULL'), 'dates.text.format_range(''2019-05-01'', ''2020-04-30'', 0)', null);
  exception when others then t.err('dates_text', '2019年5月1日〜2020年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-05-01'', ''2020-04-30'', 0)', null); end;
  begin t.chk('dates_text', '2019年5月1日〜2020年4月30日', nvl(hikarikit.dates_text_format_range(date '2019-05-01', date '2020-04-30', 1), '!NULL'), 'dates.text.format_range(''2019-05-01'', ''2020-04-30'', 1)', null);
  exception when others then t.err('dates_text', '2019年5月1日〜2020年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-05-01'', ''2020-04-30'', 1)', null); end;
  begin t.chk('dates_text', '令和元年5月1日〜令和2年4月30日', nvl(hikarikit.dates_text_format_range(date '2019-05-01', date '2020-04-30', 2), '!NULL'), 'dates.text.format_range(''2019-05-01'', ''2020-04-30'', 2)', null);
  exception when others then t.err('dates_text', '令和元年5月1日〜令和2年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-05-01'', ''2020-04-30'', 2)', null); end;
  begin t.chk('dates_text', '令和元年5月1日〜令和2年4月30日', nvl(hikarikit.dates_text_format_range(date '2019-05-01', date '2020-04-30', 3), '!NULL'), 'dates.text.format_range(''2019-05-01'', ''2020-04-30'', 3)', null);
  exception when others then t.err('dates_text', '令和元年5月1日〜令和2年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-05-01'', ''2020-04-30'', 3)', null); end;
  begin t.chk('dates_text', '2019年5月1日〜2019年5月31日', nvl(hikarikit.dates_text_format_range(date '2019-05-01', date '2019-05-31', 0), '!NULL'), 'dates.text.format_range(''2019-05-01'', ''2019-05-31'', 0)', null);
  exception when others then t.err('dates_text', '2019年5月1日〜2019年5月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-05-01'', ''2019-05-31'', 0)', null); end;
  begin t.chk('dates_text', '2019年5月1日〜31日', nvl(hikarikit.dates_text_format_range(date '2019-05-01', date '2019-05-31', 1), '!NULL'), 'dates.text.format_range(''2019-05-01'', ''2019-05-31'', 1)', null);
  exception when others then t.err('dates_text', '2019年5月1日〜31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-05-01'', ''2019-05-31'', 1)', null); end;
  begin t.chk('dates_text', '令和元年5月1日〜令和元年5月31日', nvl(hikarikit.dates_text_format_range(date '2019-05-01', date '2019-05-31', 2), '!NULL'), 'dates.text.format_range(''2019-05-01'', ''2019-05-31'', 2)', null);
  exception when others then t.err('dates_text', '令和元年5月1日〜令和元年5月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-05-01'', ''2019-05-31'', 2)', null); end;
  begin t.chk('dates_text', '令和元年5月1日〜31日', nvl(hikarikit.dates_text_format_range(date '2019-05-01', date '2019-05-31', 3), '!NULL'), 'dates.text.format_range(''2019-05-01'', ''2019-05-31'', 3)', null);
  exception when others then t.err('dates_text', '令和元年5月1日〜31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-05-01'', ''2019-05-31'', 3)', null); end;
  begin t.chk('dates_text', '1989年1月7日〜1989年1月8日', nvl(hikarikit.dates_text_format_range(date '1989-01-07', date '1989-01-08', 0), '!NULL'), 'dates.text.format_range(''1989-01-07'', ''1989-01-08'', 0)', null);
  exception when others then t.err('dates_text', '1989年1月7日〜1989年1月8日', sqlcode, sqlerrm, 'dates.text.format_range(''1989-01-07'', ''1989-01-08'', 0)', null); end;
  begin t.chk('dates_text', '1989年1月7日〜8日', nvl(hikarikit.dates_text_format_range(date '1989-01-07', date '1989-01-08', 1), '!NULL'), 'dates.text.format_range(''1989-01-07'', ''1989-01-08'', 1)', null);
  exception when others then t.err('dates_text', '1989年1月7日〜8日', sqlcode, sqlerrm, 'dates.text.format_range(''1989-01-07'', ''1989-01-08'', 1)', null); end;
  begin t.chk('dates_text', '昭和64年1月7日〜平成元年1月8日', nvl(hikarikit.dates_text_format_range(date '1989-01-07', date '1989-01-08', 2), '!NULL'), 'dates.text.format_range(''1989-01-07'', ''1989-01-08'', 2)', null);
  exception when others then t.err('dates_text', '昭和64年1月7日〜平成元年1月8日', sqlcode, sqlerrm, 'dates.text.format_range(''1989-01-07'', ''1989-01-08'', 2)', null); end;
  begin t.chk('dates_text', '昭和64年1月7日〜平成元年1月8日', nvl(hikarikit.dates_text_format_range(date '1989-01-07', date '1989-01-08', 3), '!NULL'), 'dates.text.format_range(''1989-01-07'', ''1989-01-08'', 3)', null);
  exception when others then t.err('dates_text', '昭和64年1月7日〜平成元年1月8日', sqlcode, sqlerrm, 'dates.text.format_range(''1989-01-07'', ''1989-01-08'', 3)', null); end;
  begin t.chk('dates_text', '1989年1月1日〜1989年12月31日', nvl(hikarikit.dates_text_format_range(date '1989-01-01', date '1989-12-31', 0), '!NULL'), 'dates.text.format_range(''1989-01-01'', ''1989-12-31'', 0)', null);
  exception when others then t.err('dates_text', '1989年1月1日〜1989年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''1989-01-01'', ''1989-12-31'', 0)', null); end;
  begin t.chk('dates_text', '1989年1月1日〜12月31日', nvl(hikarikit.dates_text_format_range(date '1989-01-01', date '1989-12-31', 1), '!NULL'), 'dates.text.format_range(''1989-01-01'', ''1989-12-31'', 1)', null);
  exception when others then t.err('dates_text', '1989年1月1日〜12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''1989-01-01'', ''1989-12-31'', 1)', null); end;
  begin t.chk('dates_text', '昭和64年1月1日〜平成元年12月31日', nvl(hikarikit.dates_text_format_range(date '1989-01-01', date '1989-12-31', 2), '!NULL'), 'dates.text.format_range(''1989-01-01'', ''1989-12-31'', 2)', null);
  exception when others then t.err('dates_text', '昭和64年1月1日〜平成元年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''1989-01-01'', ''1989-12-31'', 2)', null); end;
  begin t.chk('dates_text', '昭和64年1月1日〜平成元年12月31日', nvl(hikarikit.dates_text_format_range(date '1989-01-01', date '1989-12-31', 3), '!NULL'), 'dates.text.format_range(''1989-01-01'', ''1989-12-31'', 3)', null);
  exception when others then t.err('dates_text', '昭和64年1月1日〜平成元年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''1989-01-01'', ''1989-12-31'', 3)', null); end;
  begin t.chk('dates_text', '1912年7月29日〜1912年7月30日', nvl(hikarikit.dates_text_format_range(date '1912-07-29', date '1912-07-30', 0), '!NULL'), 'dates.text.format_range(''1912-07-29'', ''1912-07-30'', 0)', null);
  exception when others then t.err('dates_text', '1912年7月29日〜1912年7月30日', sqlcode, sqlerrm, 'dates.text.format_range(''1912-07-29'', ''1912-07-30'', 0)', null); end;
  begin t.chk('dates_text', '1912年7月29日〜30日', nvl(hikarikit.dates_text_format_range(date '1912-07-29', date '1912-07-30', 1), '!NULL'), 'dates.text.format_range(''1912-07-29'', ''1912-07-30'', 1)', null);
  exception when others then t.err('dates_text', '1912年7月29日〜30日', sqlcode, sqlerrm, 'dates.text.format_range(''1912-07-29'', ''1912-07-30'', 1)', null); end;
  begin t.chk('dates_text', '明治45年7月29日〜大正元年7月30日', nvl(hikarikit.dates_text_format_range(date '1912-07-29', date '1912-07-30', 2), '!NULL'), 'dates.text.format_range(''1912-07-29'', ''1912-07-30'', 2)', null);
  exception when others then t.err('dates_text', '明治45年7月29日〜大正元年7月30日', sqlcode, sqlerrm, 'dates.text.format_range(''1912-07-29'', ''1912-07-30'', 2)', null); end;
  begin t.chk('dates_text', '明治45年7月29日〜大正元年7月30日', nvl(hikarikit.dates_text_format_range(date '1912-07-29', date '1912-07-30', 3), '!NULL'), 'dates.text.format_range(''1912-07-29'', ''1912-07-30'', 3)', null);
  exception when others then t.err('dates_text', '明治45年7月29日〜大正元年7月30日', sqlcode, sqlerrm, 'dates.text.format_range(''1912-07-29'', ''1912-07-30'', 3)', null); end;
  begin t.chk('dates_text', '1926年12月24日〜1926年12月25日', nvl(hikarikit.dates_text_format_range(date '1926-12-24', date '1926-12-25', 0), '!NULL'), 'dates.text.format_range(''1926-12-24'', ''1926-12-25'', 0)', null);
  exception when others then t.err('dates_text', '1926年12月24日〜1926年12月25日', sqlcode, sqlerrm, 'dates.text.format_range(''1926-12-24'', ''1926-12-25'', 0)', null); end;
  begin t.chk('dates_text', '1926年12月24日〜25日', nvl(hikarikit.dates_text_format_range(date '1926-12-24', date '1926-12-25', 1), '!NULL'), 'dates.text.format_range(''1926-12-24'', ''1926-12-25'', 1)', null);
  exception when others then t.err('dates_text', '1926年12月24日〜25日', sqlcode, sqlerrm, 'dates.text.format_range(''1926-12-24'', ''1926-12-25'', 1)', null); end;
  begin t.chk('dates_text', '大正15年12月24日〜昭和元年12月25日', nvl(hikarikit.dates_text_format_range(date '1926-12-24', date '1926-12-25', 2), '!NULL'), 'dates.text.format_range(''1926-12-24'', ''1926-12-25'', 2)', null);
  exception when others then t.err('dates_text', '大正15年12月24日〜昭和元年12月25日', sqlcode, sqlerrm, 'dates.text.format_range(''1926-12-24'', ''1926-12-25'', 2)', null); end;
end;
/
begin
  begin t.chk('dates_text', '大正15年12月24日〜昭和元年12月25日', nvl(hikarikit.dates_text_format_range(date '1926-12-24', date '1926-12-25', 3), '!NULL'), 'dates.text.format_range(''1926-12-24'', ''1926-12-25'', 3)', null);
  exception when others then t.err('dates_text', '大正15年12月24日〜昭和元年12月25日', sqlcode, sqlerrm, 'dates.text.format_range(''1926-12-24'', ''1926-12-25'', 3)', null); end;
  begin t.chk('dates_text', '1873年1月1日〜1873年1月31日', nvl(hikarikit.dates_text_format_range(date '1873-01-01', date '1873-01-31', 0), '!NULL'), 'dates.text.format_range(''1873-01-01'', ''1873-01-31'', 0)', null);
  exception when others then t.err('dates_text', '1873年1月1日〜1873年1月31日', sqlcode, sqlerrm, 'dates.text.format_range(''1873-01-01'', ''1873-01-31'', 0)', null); end;
  begin t.chk('dates_text', '1873年1月1日〜31日', nvl(hikarikit.dates_text_format_range(date '1873-01-01', date '1873-01-31', 1), '!NULL'), 'dates.text.format_range(''1873-01-01'', ''1873-01-31'', 1)', null);
  exception when others then t.err('dates_text', '1873年1月1日〜31日', sqlcode, sqlerrm, 'dates.text.format_range(''1873-01-01'', ''1873-01-31'', 1)', null); end;
  begin t.chk('dates_text', '明治6年1月1日〜明治6年1月31日', nvl(hikarikit.dates_text_format_range(date '1873-01-01', date '1873-01-31', 2), '!NULL'), 'dates.text.format_range(''1873-01-01'', ''1873-01-31'', 2)', null);
  exception when others then t.err('dates_text', '明治6年1月1日〜明治6年1月31日', sqlcode, sqlerrm, 'dates.text.format_range(''1873-01-01'', ''1873-01-31'', 2)', null); end;
  begin t.chk('dates_text', '明治6年1月1日〜31日', nvl(hikarikit.dates_text_format_range(date '1873-01-01', date '1873-01-31', 3), '!NULL'), 'dates.text.format_range(''1873-01-01'', ''1873-01-31'', 3)', null);
  exception when others then t.err('dates_text', '明治6年1月1日〜31日', sqlcode, sqlerrm, 'dates.text.format_range(''1873-01-01'', ''1873-01-31'', 3)', null); end;
  begin t.chk('dates_text', '1872年12月31日〜1873年1月1日', nvl(hikarikit.dates_text_format_range(date '1872-12-31', date '1873-01-01', 0), '!NULL'), 'dates.text.format_range(''1872-12-31'', ''1873-01-01'', 0)', null);
  exception when others then t.err('dates_text', '1872年12月31日〜1873年1月1日', sqlcode, sqlerrm, 'dates.text.format_range(''1872-12-31'', ''1873-01-01'', 0)', null); end;
  begin t.chk('dates_text', '1872年12月31日〜1873年1月1日', nvl(hikarikit.dates_text_format_range(date '1872-12-31', date '1873-01-01', 1), '!NULL'), 'dates.text.format_range(''1872-12-31'', ''1873-01-01'', 1)', null);
  exception when others then t.err('dates_text', '1872年12月31日〜1873年1月1日', sqlcode, sqlerrm, 'dates.text.format_range(''1872-12-31'', ''1873-01-01'', 1)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_range(date '1872-12-31', date '1873-01-01', 2), '!NULL'), 'dates.text.format_range(''1872-12-31'', ''1873-01-01'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_range(''1872-12-31'', ''1873-01-01'', 2)', '番号まで',
    sys.odcivarchar2list('1872-12-31', '31-DEC-72')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_range(date '1872-12-31', date '1873-01-01', 3), '!NULL'), 'dates.text.format_range(''1872-12-31'', ''1873-01-01'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_range(''1872-12-31'', ''1873-01-01'', 3)', '番号まで',
    sys.odcivarchar2list('1872-12-31', '31-DEC-72')); end;
  begin t.chk('dates_text', '2099年12月31日〜2099年12月31日', nvl(hikarikit.dates_text_format_range(date '2099-12-31', date '2099-12-31', 0), '!NULL'), 'dates.text.format_range(''2099-12-31'', ''2099-12-31'', 0)', null);
  exception when others then t.err('dates_text', '2099年12月31日〜2099年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2099-12-31'', ''2099-12-31'', 0)', null); end;
  begin t.chk('dates_text', '2099年12月31日', nvl(hikarikit.dates_text_format_range(date '2099-12-31', date '2099-12-31', 1), '!NULL'), 'dates.text.format_range(''2099-12-31'', ''2099-12-31'', 1)', null);
  exception when others then t.err('dates_text', '2099年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2099-12-31'', ''2099-12-31'', 1)', null); end;
  begin t.chk('dates_text', '令和81年12月31日〜令和81年12月31日', nvl(hikarikit.dates_text_format_range(date '2099-12-31', date '2099-12-31', 2), '!NULL'), 'dates.text.format_range(''2099-12-31'', ''2099-12-31'', 2)', null);
  exception when others then t.err('dates_text', '令和81年12月31日〜令和81年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2099-12-31'', ''2099-12-31'', 2)', null); end;
  begin t.chk('dates_text', '令和81年12月31日', nvl(hikarikit.dates_text_format_range(date '2099-12-31', date '2099-12-31', 3), '!NULL'), 'dates.text.format_range(''2099-12-31'', ''2099-12-31'', 3)', null);
  exception when others then t.err('dates_text', '令和81年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2099-12-31'', ''2099-12-31'', 3)', null); end;
  begin t.chk('dates_text', '2099年12月30日〜2100年1月1日', nvl(hikarikit.dates_text_format_range(date '2099-12-30', date '2100-01-01', 0), '!NULL'), 'dates.text.format_range(''2099-12-30'', ''2100-01-01'', 0)', null);
  exception when others then t.err('dates_text', '2099年12月30日〜2100年1月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2099-12-30'', ''2100-01-01'', 0)', null); end;
  begin t.chk('dates_text', '2099年12月30日〜2100年1月1日', nvl(hikarikit.dates_text_format_range(date '2099-12-30', date '2100-01-01', 1), '!NULL'), 'dates.text.format_range(''2099-12-30'', ''2100-01-01'', 1)', null);
  exception when others then t.err('dates_text', '2099年12月30日〜2100年1月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2099-12-30'', ''2100-01-01'', 1)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_range(date '2099-12-30', date '2100-01-01', 2), '!NULL'), 'dates.text.format_range(''2099-12-30'', ''2100-01-01'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_range(''2099-12-30'', ''2100-01-01'', 2)', '番号まで',
    sys.odcivarchar2list('2099-12-30', '2100-01-01', '30-DEC-99', '01-JAN-00')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_range(date '2099-12-30', date '2100-01-01', 3), '!NULL'), 'dates.text.format_range(''2099-12-30'', ''2100-01-01'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_range(''2099-12-30'', ''2100-01-01'', 3)', '番号まで',
    sys.odcivarchar2list('2099-12-30', '2100-01-01', '30-DEC-99', '01-JAN-00')); end;
  begin t.chk('dates_text', '1年1月1日〜9999年12月31日', nvl(hikarikit.dates_text_format_range(date '0001-01-01', date '9999-12-31', 0), '!NULL'), 'dates.text.format_range(''0001-01-01'', ''9999-12-31'', 0)', null);
  exception when others then t.err('dates_text', '1年1月1日〜9999年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''0001-01-01'', ''9999-12-31'', 0)', null); end;
  begin t.chk('dates_text', '1年1月1日〜9999年12月31日', nvl(hikarikit.dates_text_format_range(date '0001-01-01', date '9999-12-31', 1), '!NULL'), 'dates.text.format_range(''0001-01-01'', ''9999-12-31'', 1)', null);
  exception when others then t.err('dates_text', '1年1月1日〜9999年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''0001-01-01'', ''9999-12-31'', 1)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_range(date '0001-01-01', date '9999-12-31', 2), '!NULL'), 'dates.text.format_range(''0001-01-01'', ''9999-12-31'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_range(''0001-01-01'', ''9999-12-31'', 2)', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_range(date '0001-01-01', date '9999-12-31', 3), '!NULL'), 'dates.text.format_range(''0001-01-01'', ''9999-12-31'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_range(''0001-01-01'', ''9999-12-31'', 3)', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0007]', nvl(hikarikit.dates_text_format_range(date '2026-05-01', date '2026-04-01', 0), '!NULL'), 'dates.text.format_range(''2026-05-01'', ''2026-04-01'', 0)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0007]', sqlcode, sqlerrm, 'dates.text.format_range(''2026-05-01'', ''2026-04-01'', 0)', '番号まで',
    sys.odcivarchar2list('2026-05-01', '2026-04-01', '01-MAY-26', '01-APR-26')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0007]', nvl(hikarikit.dates_text_format_range(date '2026-05-01', date '2026-04-01', 1), '!NULL'), 'dates.text.format_range(''2026-05-01'', ''2026-04-01'', 1)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0007]', sqlcode, sqlerrm, 'dates.text.format_range(''2026-05-01'', ''2026-04-01'', 1)', '番号まで',
    sys.odcivarchar2list('2026-05-01', '2026-04-01', '01-MAY-26', '01-APR-26')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0007]', nvl(hikarikit.dates_text_format_range(date '2026-05-01', date '2026-04-01', 2), '!NULL'), 'dates.text.format_range(''2026-05-01'', ''2026-04-01'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0007]', sqlcode, sqlerrm, 'dates.text.format_range(''2026-05-01'', ''2026-04-01'', 2)', '番号まで',
    sys.odcivarchar2list('2026-05-01', '2026-04-01', '01-MAY-26', '01-APR-26')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0007]', nvl(hikarikit.dates_text_format_range(date '2026-05-01', date '2026-04-01', 3), '!NULL'), 'dates.text.format_range(''2026-05-01'', ''2026-04-01'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0007]', sqlcode, sqlerrm, 'dates.text.format_range(''2026-05-01'', ''2026-04-01'', 3)', '番号まで',
    sys.odcivarchar2list('2026-05-01', '2026-04-01', '01-MAY-26', '01-APR-26')); end;
  begin t.chk('dates_text', '2024年2月29日〜2024年3月1日', nvl(hikarikit.dates_text_format_range(date '2024-02-29', date '2024-03-01', 0), '!NULL'), 'dates.text.format_range(''2024-02-29'', ''2024-03-01'', 0)', null);
  exception when others then t.err('dates_text', '2024年2月29日〜2024年3月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2024-02-29'', ''2024-03-01'', 0)', null); end;
  begin t.chk('dates_text', '2024年2月29日〜3月1日', nvl(hikarikit.dates_text_format_range(date '2024-02-29', date '2024-03-01', 1), '!NULL'), 'dates.text.format_range(''2024-02-29'', ''2024-03-01'', 1)', null);
  exception when others then t.err('dates_text', '2024年2月29日〜3月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2024-02-29'', ''2024-03-01'', 1)', null); end;
  begin t.chk('dates_text', '令和6年2月29日〜令和6年3月1日', nvl(hikarikit.dates_text_format_range(date '2024-02-29', date '2024-03-01', 2), '!NULL'), 'dates.text.format_range(''2024-02-29'', ''2024-03-01'', 2)', null);
  exception when others then t.err('dates_text', '令和6年2月29日〜令和6年3月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2024-02-29'', ''2024-03-01'', 2)', null); end;
  begin t.chk('dates_text', '令和6年2月29日〜3月1日', nvl(hikarikit.dates_text_format_range(date '2024-02-29', date '2024-03-01', 3), '!NULL'), 'dates.text.format_range(''2024-02-29'', ''2024-03-01'', 3)', null);
  exception when others then t.err('dates_text', '令和6年2月29日〜3月1日', sqlcode, sqlerrm, 'dates.text.format_range(''2024-02-29'', ''2024-03-01'', 3)', null); end;
  begin t.chk('dates_text', '2024年2月28日〜2024年2月29日', nvl(hikarikit.dates_text_format_range(date '2024-02-28', date '2024-02-29', 0), '!NULL'), 'dates.text.format_range(''2024-02-28'', ''2024-02-29'', 0)', null);
  exception when others then t.err('dates_text', '2024年2月28日〜2024年2月29日', sqlcode, sqlerrm, 'dates.text.format_range(''2024-02-28'', ''2024-02-29'', 0)', null); end;
  begin t.chk('dates_text', '2024年2月28日〜29日', nvl(hikarikit.dates_text_format_range(date '2024-02-28', date '2024-02-29', 1), '!NULL'), 'dates.text.format_range(''2024-02-28'', ''2024-02-29'', 1)', null);
  exception when others then t.err('dates_text', '2024年2月28日〜29日', sqlcode, sqlerrm, 'dates.text.format_range(''2024-02-28'', ''2024-02-29'', 1)', null); end;
  begin t.chk('dates_text', '令和6年2月28日〜令和6年2月29日', nvl(hikarikit.dates_text_format_range(date '2024-02-28', date '2024-02-29', 2), '!NULL'), 'dates.text.format_range(''2024-02-28'', ''2024-02-29'', 2)', null);
  exception when others then t.err('dates_text', '令和6年2月28日〜令和6年2月29日', sqlcode, sqlerrm, 'dates.text.format_range(''2024-02-28'', ''2024-02-29'', 2)', null); end;
  begin t.chk('dates_text', '令和6年2月28日〜29日', nvl(hikarikit.dates_text_format_range(date '2024-02-28', date '2024-02-29', 3), '!NULL'), 'dates.text.format_range(''2024-02-28'', ''2024-02-29'', 3)', null);
  exception when others then t.err('dates_text', '令和6年2月28日〜29日', sqlcode, sqlerrm, 'dates.text.format_range(''2024-02-28'', ''2024-02-29'', 3)', null); end;
  begin t.chk('dates_text', '2026年1月5日〜2026年1月5日', nvl(hikarikit.dates_text_format_range(date '2026-01-05', date '2026-01-05', 0), '!NULL'), 'dates.text.format_range(''2026-01-05'', ''2026-01-05'', 0)', null);
  exception when others then t.err('dates_text', '2026年1月5日〜2026年1月5日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-01-05'', ''2026-01-05'', 0)', null); end;
  begin t.chk('dates_text', '2026年1月5日', nvl(hikarikit.dates_text_format_range(date '2026-01-05', date '2026-01-05', 1), '!NULL'), 'dates.text.format_range(''2026-01-05'', ''2026-01-05'', 1)', null);
  exception when others then t.err('dates_text', '2026年1月5日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-01-05'', ''2026-01-05'', 1)', null); end;
  begin t.chk('dates_text', '令和8年1月5日〜令和8年1月5日', nvl(hikarikit.dates_text_format_range(date '2026-01-05', date '2026-01-05', 2), '!NULL'), 'dates.text.format_range(''2026-01-05'', ''2026-01-05'', 2)', null);
  exception when others then t.err('dates_text', '令和8年1月5日〜令和8年1月5日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-01-05'', ''2026-01-05'', 2)', null); end;
  begin t.chk('dates_text', '令和8年1月5日', nvl(hikarikit.dates_text_format_range(date '2026-01-05', date '2026-01-05', 3), '!NULL'), 'dates.text.format_range(''2026-01-05'', ''2026-01-05'', 3)', null);
  exception when others then t.err('dates_text', '令和8年1月5日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-01-05'', ''2026-01-05'', 3)', null); end;
  begin t.chk('dates_text', '2026年12月9日〜2028年1月31日', nvl(hikarikit.dates_text_format_range(date '2026-12-09', date '2028-01-31', 0), '!NULL'), 'dates.text.format_range(''2026-12-09'', ''2028-01-31'', 0)', null);
  exception when others then t.err('dates_text', '2026年12月9日〜2028年1月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-09'', ''2028-01-31'', 0)', null); end;
  begin t.chk('dates_text', '2026年12月9日〜2028年1月31日', nvl(hikarikit.dates_text_format_range(date '2026-12-09', date '2028-01-31', 1), '!NULL'), 'dates.text.format_range(''2026-12-09'', ''2028-01-31'', 1)', null);
  exception when others then t.err('dates_text', '2026年12月9日〜2028年1月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-09'', ''2028-01-31'', 1)', null); end;
  begin t.chk('dates_text', '令和8年12月9日〜令和10年1月31日', nvl(hikarikit.dates_text_format_range(date '2026-12-09', date '2028-01-31', 2), '!NULL'), 'dates.text.format_range(''2026-12-09'', ''2028-01-31'', 2)', null);
  exception when others then t.err('dates_text', '令和8年12月9日〜令和10年1月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-09'', ''2028-01-31'', 2)', null); end;
end;
/
begin
  begin t.chk('dates_text', '令和8年12月9日〜令和10年1月31日', nvl(hikarikit.dates_text_format_range(date '2026-12-09', date '2028-01-31', 3), '!NULL'), 'dates.text.format_range(''2026-12-09'', ''2028-01-31'', 3)', null);
  exception when others then t.err('dates_text', '令和8年12月9日〜令和10年1月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-09'', ''2028-01-31'', 3)', null); end;
  begin t.chk('dates_text', '2020年1月1日〜2020年12月31日', nvl(hikarikit.dates_text_format_range(date '2020-01-01', date '2020-12-31', 0), '!NULL'), 'dates.text.format_range(''2020-01-01'', ''2020-12-31'', 0)', null);
  exception when others then t.err('dates_text', '2020年1月1日〜2020年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2020-01-01'', ''2020-12-31'', 0)', null); end;
  begin t.chk('dates_text', '2020年1月1日〜12月31日', nvl(hikarikit.dates_text_format_range(date '2020-01-01', date '2020-12-31', 1), '!NULL'), 'dates.text.format_range(''2020-01-01'', ''2020-12-31'', 1)', null);
  exception when others then t.err('dates_text', '2020年1月1日〜12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2020-01-01'', ''2020-12-31'', 1)', null); end;
  begin t.chk('dates_text', '令和2年1月1日〜令和2年12月31日', nvl(hikarikit.dates_text_format_range(date '2020-01-01', date '2020-12-31', 2), '!NULL'), 'dates.text.format_range(''2020-01-01'', ''2020-12-31'', 2)', null);
  exception when others then t.err('dates_text', '令和2年1月1日〜令和2年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2020-01-01'', ''2020-12-31'', 2)', null); end;
  begin t.chk('dates_text', '令和2年1月1日〜12月31日', nvl(hikarikit.dates_text_format_range(date '2020-01-01', date '2020-12-31', 3), '!NULL'), 'dates.text.format_range(''2020-01-01'', ''2020-12-31'', 3)', null);
  exception when others then t.err('dates_text', '令和2年1月1日〜12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2020-01-01'', ''2020-12-31'', 3)', null); end;
  begin t.chk('dates_text', '2019年1月1日〜2019年12月31日', nvl(hikarikit.dates_text_format_range(date '2019-01-01', date '2019-12-31', 0), '!NULL'), 'dates.text.format_range(''2019-01-01'', ''2019-12-31'', 0)', null);
  exception when others then t.err('dates_text', '2019年1月1日〜2019年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-01-01'', ''2019-12-31'', 0)', null); end;
  begin t.chk('dates_text', '2019年1月1日〜12月31日', nvl(hikarikit.dates_text_format_range(date '2019-01-01', date '2019-12-31', 1), '!NULL'), 'dates.text.format_range(''2019-01-01'', ''2019-12-31'', 1)', null);
  exception when others then t.err('dates_text', '2019年1月1日〜12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-01-01'', ''2019-12-31'', 1)', null); end;
  begin t.chk('dates_text', '平成31年1月1日〜令和元年12月31日', nvl(hikarikit.dates_text_format_range(date '2019-01-01', date '2019-12-31', 2), '!NULL'), 'dates.text.format_range(''2019-01-01'', ''2019-12-31'', 2)', null);
  exception when others then t.err('dates_text', '平成31年1月1日〜令和元年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-01-01'', ''2019-12-31'', 2)', null); end;
  begin t.chk('dates_text', '平成31年1月1日〜令和元年12月31日', nvl(hikarikit.dates_text_format_range(date '2019-01-01', date '2019-12-31', 3), '!NULL'), 'dates.text.format_range(''2019-01-01'', ''2019-12-31'', 3)', null);
  exception when others then t.err('dates_text', '平成31年1月1日〜令和元年12月31日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-01-01'', ''2019-12-31'', 3)', null); end;
  begin t.chk('dates_text', '2019年4月1日〜2019年4月30日', nvl(hikarikit.dates_text_format_range(date '2019-04-01', date '2019-04-30', 0), '!NULL'), 'dates.text.format_range(''2019-04-01'', ''2019-04-30'', 0)', null);
  exception when others then t.err('dates_text', '2019年4月1日〜2019年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-01'', ''2019-04-30'', 0)', null); end;
  begin t.chk('dates_text', '2019年4月1日〜30日', nvl(hikarikit.dates_text_format_range(date '2019-04-01', date '2019-04-30', 1), '!NULL'), 'dates.text.format_range(''2019-04-01'', ''2019-04-30'', 1)', null);
  exception when others then t.err('dates_text', '2019年4月1日〜30日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-01'', ''2019-04-30'', 1)', null); end;
  begin t.chk('dates_text', '平成31年4月1日〜平成31年4月30日', nvl(hikarikit.dates_text_format_range(date '2019-04-01', date '2019-04-30', 2), '!NULL'), 'dates.text.format_range(''2019-04-01'', ''2019-04-30'', 2)', null);
  exception when others then t.err('dates_text', '平成31年4月1日〜平成31年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-01'', ''2019-04-30'', 2)', null); end;
  begin t.chk('dates_text', '平成31年4月1日〜30日', nvl(hikarikit.dates_text_format_range(date '2019-04-01', date '2019-04-30', 3), '!NULL'), 'dates.text.format_range(''2019-04-01'', ''2019-04-30'', 3)', null);
  exception when others then t.err('dates_text', '平成31年4月1日〜30日', sqlcode, sqlerrm, 'dates.text.format_range(''2019-04-01'', ''2019-04-30'', 3)', null); end;
  begin t.chk('dates_text', '2018年5月1日〜2019年4月30日', nvl(hikarikit.dates_text_format_range(date '2018-05-01', date '2019-04-30', 0), '!NULL'), 'dates.text.format_range(''2018-05-01'', ''2019-04-30'', 0)', null);
  exception when others then t.err('dates_text', '2018年5月1日〜2019年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2018-05-01'', ''2019-04-30'', 0)', null); end;
  begin t.chk('dates_text', '2018年5月1日〜2019年4月30日', nvl(hikarikit.dates_text_format_range(date '2018-05-01', date '2019-04-30', 1), '!NULL'), 'dates.text.format_range(''2018-05-01'', ''2019-04-30'', 1)', null);
  exception when others then t.err('dates_text', '2018年5月1日〜2019年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2018-05-01'', ''2019-04-30'', 1)', null); end;
  begin t.chk('dates_text', '平成30年5月1日〜平成31年4月30日', nvl(hikarikit.dates_text_format_range(date '2018-05-01', date '2019-04-30', 2), '!NULL'), 'dates.text.format_range(''2018-05-01'', ''2019-04-30'', 2)', null);
  exception when others then t.err('dates_text', '平成30年5月1日〜平成31年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2018-05-01'', ''2019-04-30'', 2)', null); end;
  begin t.chk('dates_text', '平成30年5月1日〜平成31年4月30日', nvl(hikarikit.dates_text_format_range(date '2018-05-01', date '2019-04-30', 3), '!NULL'), 'dates.text.format_range(''2018-05-01'', ''2019-04-30'', 3)', null);
  exception when others then t.err('dates_text', '平成30年5月1日〜平成31年4月30日', sqlcode, sqlerrm, 'dates.text.format_range(''2018-05-01'', ''2019-04-30'', 3)', null); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0001]', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-05-06', 4), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 4)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0001]', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 4)', '番号まで',
    sys.odcivarchar2list('2026-04-01', '2026-05-06', '01-APR-26', '06-MAY-26')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0001]', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-05-06', -1), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', -1)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0001]', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', -1)', '番号まで',
    sys.odcivarchar2list('2026-04-01', '2026-05-06', '01-APR-26', '06-MAY-26')); end;
  begin t.chk('dates_text', '!INVALID', nvl(hikarikit.dates_text_format_range(to_date('2026-02-30', 'YYYY-MM-DD'), date '2026-12-10', 0), '!NULL'), 'dates.text.format_range(''2026-02-30'', ''2026-12-10'', 0)', '種類だけ（日付型に入らない引数。データベースの入口で止まる）');
  exception when others then t.err('dates_text', '!INVALID', sqlcode, sqlerrm, 'dates.text.format_range(''2026-02-30'', ''2026-12-10'', 0)', '種類だけ（日付型に入らない引数。データベースの入口で止まる）',
    sys.odcivarchar2list('2026-02-30', '2026-12-10', '30-FEB-26', '10-DEC-26')); end;
  begin t.chk('dates_text', '!INVALID', nvl(hikarikit.dates_text_format_range(to_date('2026-04-31', 'YYYY-MM-DD'), date '2026-12-10', 0), '!NULL'), 'dates.text.format_range(''2026-04-31'', ''2026-12-10'', 0)', '種類だけ（日付型に入らない引数。データベースの入口で止まる）');
  exception when others then t.err('dates_text', '!INVALID', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-31'', ''2026-12-10'', 0)', '種類だけ（日付型に入らない引数。データベースの入口で止まる）',
    sys.odcivarchar2list('2026-04-31', '2026-12-10', '31-APR-26', '10-DEC-26')); end;
  begin t.chk('dates_text', '!INVALID', nvl(hikarikit.dates_text_format_range(date '2026-12-10', to_date('2026-02-30', 'YYYY-MM-DD'), 0), '!NULL'), 'dates.text.format_range(''2026-12-10'', ''2026-02-30'', 0)', '種類だけ（日付型に入らない引数。データベースの入口で止まる）');
  exception when others then t.err('dates_text', '!INVALID', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-10'', ''2026-02-30'', 0)', '種類だけ（日付型に入らない引数。データベースの入口で止まる）',
    sys.odcivarchar2list('2026-12-10', '2026-02-30', '10-DEC-26', '30-FEB-26')); end;
  begin t.chk('dates_text', '!INVALID', nvl(hikarikit.dates_text_format_range(date '2026-12-10', to_date('2026-04-31', 'YYYY-MM-DD'), 0), '!NULL'), 'dates.text.format_range(''2026-12-10'', ''2026-04-31'', 0)', '種類だけ（日付型に入らない引数。データベースの入口で止まる）');
  exception when others then t.err('dates_text', '!INVALID', sqlcode, sqlerrm, 'dates.text.format_range(''2026-12-10'', ''2026-04-31'', 0)', '種類だけ（日付型に入らない引数。データベースの入口で止まる）',
    sys.odcivarchar2list('2026-12-10', '2026-04-31', '10-DEC-26', '31-APR-26')); end;
  begin t.chk('dates_text', '2026年4月1日〜5月6日', nvl(hikarikit.dates_text_format_range(date '2026-04-01', date '2026-05-06', 1), '!NULL'), 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 1)', null);
  exception when others then t.err('dates_text', '2026年4月1日〜5月6日', sqlcode, sqlerrm, 'dates.text.format_range(''2026-04-01'', ''2026-05-06'', 1)', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和 8年 12月'), '!NULL'), 'dates.text.parse_year_month(''令和 8年 12月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和 8年 12月'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026年 12月 分'), '!NULL'), 'dates.text.parse_year_month(''2026年 12月 分'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年 12月 分'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026 12'), '!NULL'), 'dates.text.parse_year_month(''2026 12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026 12'')', '番号まで',
    sys.odcivarchar2list('2026 12')); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('R 8 . 12'), '!NULL'), 'dates.text.parse_year_month(''R 8 . 12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R 8 . 12'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('20 26年12月'), '!NULL'), 'dates.text.parse_year_month(''20 26年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''20 26年12月'')', '番号まで',
    sys.odcivarchar2list('20 26年12月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('平成一二三四五六七八年一月'), '!NULL'), 'dates.text.parse_year_month(''平成一二三四五六七八年一月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成一二三四五六七八年一月'')', '番号まで',
    sys.odcivarchar2list('平成一二三四五六七八年一月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('令和一二三四五六七八年一月'), '!NULL'), 'dates.text.parse_year_month(''令和一二三四五六七八年一月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和一二三四五六七八年一月'')', '番号まで',
    sys.odcivarchar2list('令和一二三四五六七八年一月')); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026年12月'), '!NULL'), 'dates.text.parse_year_month(''2026年12月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年12月'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026/12'), '!NULL'), 'dates.text.parse_year_month(''2026/12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026/12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026-12'), '!NULL'), 'dates.text.parse_year_month(''2026-12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('202612'), '!NULL'), 'dates.text.parse_year_month(''202612'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''202612'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('R8.12'), '!NULL'), 'dates.text.parse_year_month(''R8.12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R8.12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和8年12月'), '!NULL'), 'dates.text.parse_year_month(''令和8年12月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年12月'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和8年12月分'), '!NULL'), 'dates.text.parse_year_month(''令和8年12月分'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年12月分'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和8年12月度'), '!NULL'), 'dates.text.parse_year_month(''令和8年12月度'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年12月度'')', null); end;
  begin t.chk('dates_text', '2019-05', nvl(hikarikit.dates_text_parse_year_month('令和元年5月'), '!NULL'), 'dates.text.parse_year_month(''令和元年5月'')', null);
  exception when others then t.err('dates_text', '2019-05', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和元年5月'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '2019-05', nvl(hikarikit.dates_text_parse_year_month('令和元年5月分'), '!NULL'), 'dates.text.parse_year_month(''令和元年5月分'')', null);
  exception when others then t.err('dates_text', '2019-05', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和元年5月分'')', null); end;
  begin t.chk('dates_text', '2019-05', nvl(hikarikit.dates_text_parse_year_month('R1.5'), '!NULL'), 'dates.text.parse_year_month(''R1.5'')', null);
  exception when others then t.err('dates_text', '2019-05', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R1.5'')', null); end;
  begin t.chk('dates_text', '2019-05', nvl(hikarikit.dates_text_parse_year_month('R01.05'), '!NULL'), 'dates.text.parse_year_month(''R01.05'')', null);
  exception when others then t.err('dates_text', '2019-05', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R01.05'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令8.12'), '!NULL'), 'dates.text.parse_year_month(''令8.12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令8.12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('R8/12'), '!NULL'), 'dates.text.parse_year_month(''R8/12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R8/12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和8-12'), '!NULL'), 'dates.text.parse_year_month(''令和8-12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8-12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和8.12'), '!NULL'), 'dates.text.parse_year_month(''令和8.12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8.12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026.12'), '!NULL'), 'dates.text.parse_year_month(''2026.12'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026.12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026年12月分'), '!NULL'), 'dates.text.parse_year_month(''2026年12月分'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年12月分'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026年12月度'), '!NULL'), 'dates.text.parse_year_month(''2026年12月度'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年12月度'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026-12度'), '!NULL'), 'dates.text.parse_year_month(''2026-12度'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-12度'')', null); end;
  begin t.chk('dates_text', '2026-01', nvl(hikarikit.dates_text_parse_year_month('2026年1月'), '!NULL'), 'dates.text.parse_year_month(''2026年1月'')', null);
  exception when others then t.err('dates_text', '2026-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年1月'')', null); end;
  begin t.chk('dates_text', '2026-01', nvl(hikarikit.dates_text_parse_year_month('2026/01'), '!NULL'), 'dates.text.parse_year_month(''2026/01'')', null);
  exception when others then t.err('dates_text', '2026-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026/01'')', null); end;
  begin t.chk('dates_text', '2026-01', nvl(hikarikit.dates_text_parse_year_month('2026-1'), '!NULL'), 'dates.text.parse_year_month(''2026-1'')', null);
  exception when others then t.err('dates_text', '2026-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-1'')', null); end;
  begin t.chk('dates_text', '2026-01', nvl(hikarikit.dates_text_parse_year_month('2026年01月'), '!NULL'), 'dates.text.parse_year_month(''2026年01月'')', null);
  exception when others then t.err('dates_text', '2026-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年01月'')', null); end;
  begin t.chk('dates_text', '2026-01', nvl(hikarikit.dates_text_parse_year_month('202601'), '!NULL'), 'dates.text.parse_year_month(''202601'')', null);
  exception when others then t.err('dates_text', '2026-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''202601'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('０２６１２'), '!NULL'), 'dates.text.parse_year_month(''０２６１２'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''０２６１２'')', '番号まで',
    sys.odcivarchar2list('０２６１２')); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('２０２６年１２月'), '!NULL'), 'dates.text.parse_year_month(''２０２６年１２月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''２０２６年１２月'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和８年１２月分'), '!NULL'), 'dates.text.parse_year_month(''令和８年１２月分'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和８年１２月分'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('　令和8年12月'), '!NULL'), 'dates.text.parse_year_month(''\u3000令和8年12月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''\u3000令和8年12月'')', null); end;
  begin t.chk('dates_text', '2019-04', nvl(hikarikit.dates_text_parse_year_month('平成31年4月'), '!NULL'), 'dates.text.parse_year_month(''平成31年4月'')', null);
  exception when others then t.err('dates_text', '2019-04', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成31年4月'')', null); end;
  begin t.chk('dates_text', '2019-04', nvl(hikarikit.dates_text_parse_year_month('平成31年4月分'), '!NULL'), 'dates.text.parse_year_month(''平成31年4月分'')', null);
  exception when others then t.err('dates_text', '2019-04', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成31年4月分'')', null); end;
  begin t.chk('dates_text', '2019-04', nvl(hikarikit.dates_text_parse_year_month('H31.4'), '!NULL'), 'dates.text.parse_year_month(''H31.4'')', null);
  exception when others then t.err('dates_text', '2019-04', sqlcode, sqlerrm, 'dates.text.parse_year_month(''H31.4'')', null); end;
  begin t.chk('dates_text', '1989-01', nvl(hikarikit.dates_text_parse_year_month('平成元年1月'), '!NULL'), 'dates.text.parse_year_month(''平成元年1月'')', null);
  exception when others then t.err('dates_text', '1989-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成元年1月'')', null); end;
  begin t.chk('dates_text', '1989-01', nvl(hikarikit.dates_text_parse_year_month('昭和64年1月'), '!NULL'), 'dates.text.parse_year_month(''昭和64年1月'')', null);
  exception when others then t.err('dates_text', '1989-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''昭和64年1月'')', null); end;
  begin t.chk('dates_text', '1989-01', nvl(hikarikit.dates_text_parse_year_month('S64.1'), '!NULL'), 'dates.text.parse_year_month(''S64.1'')', null);
  exception when others then t.err('dates_text', '1989-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''S64.1'')', null); end;
  begin t.chk('dates_text', '1926-12', nvl(hikarikit.dates_text_parse_year_month('昭和元年12月'), '!NULL'), 'dates.text.parse_year_month(''昭和元年12月'')', null);
  exception when others then t.err('dates_text', '1926-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''昭和元年12月'')', null); end;
  begin t.chk('dates_text', '1912-07', nvl(hikarikit.dates_text_parse_year_month('大正元年7月'), '!NULL'), 'dates.text.parse_year_month(''大正元年7月'')', null);
  exception when others then t.err('dates_text', '1912-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''大正元年7月'')', null); end;
  begin t.chk('dates_text', '1926-12', nvl(hikarikit.dates_text_parse_year_month('大正15年12月'), '!NULL'), 'dates.text.parse_year_month(''大正15年12月'')', null);
  exception when others then t.err('dates_text', '1926-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''大正15年12月'')', null); end;
  begin t.chk('dates_text', '1926-12', nvl(hikarikit.dates_text_parse_year_month('大正15年12月分'), '!NULL'), 'dates.text.parse_year_month(''大正15年12月分'')', null);
  exception when others then t.err('dates_text', '1926-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''大正15年12月分'')', null); end;
  begin t.chk('dates_text', '1873-01', nvl(hikarikit.dates_text_parse_year_month('明治6年1月'), '!NULL'), 'dates.text.parse_year_month(''明治6年1月'')', null);
  exception when others then t.err('dates_text', '1873-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''明治6年1月'')', null); end;
  begin t.chk('dates_text', '1873-01', nvl(hikarikit.dates_text_parse_year_month('M6.1'), '!NULL'), 'dates.text.parse_year_month(''M6.1'')', null);
  exception when others then t.err('dates_text', '1873-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''M6.1'')', null); end;
  begin t.chk('dates_text', '1912-07', nvl(hikarikit.dates_text_parse_year_month('明治45年7月'), '!NULL'), 'dates.text.parse_year_month(''明治45年7月'')', null);
  exception when others then t.err('dates_text', '1912-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''明治45年7月'')', null); end;
  begin t.chk('dates_text', '1912-07', nvl(hikarikit.dates_text_parse_year_month('M45.7'), '!NULL'), 'dates.text.parse_year_month(''M45.7'')', null);
  exception when others then t.err('dates_text', '1912-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''M45.7'')', null); end;
  begin t.chk('dates_text', '1989-01', nvl(hikarikit.dates_text_parse_year_month('平成元年1月分'), '!NULL'), 'dates.text.parse_year_month(''平成元年1月分'')', null);
  exception when others then t.err('dates_text', '1989-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成元年1月分'')', null); end;
  begin t.chk('dates_text', '2099-12', nvl(hikarikit.dates_text_parse_year_month('令和81年12月'), '!NULL'), 'dates.text.parse_year_month(''令和81年12月'')', null);
  exception when others then t.err('dates_text', '2099-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和81年12月'')', null); end;
  begin t.chk('dates_text', '2099-12', nvl(hikarikit.dates_text_parse_year_month('R81.12'), '!NULL'), 'dates.text.parse_year_month(''R81.12'')', null);
  exception when others then t.err('dates_text', '2099-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R81.12'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('二〇二六年十二月'), '!NULL'), 'dates.text.parse_year_month(''二〇二六年十二月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二〇二六年十二月'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('二千二十六年十二月'), '!NULL'), 'dates.text.parse_year_month(''二千二十六年十二月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二千二十六年十二月'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和八年十二月'), '!NULL'), 'dates.text.parse_year_month(''令和八年十二月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和八年十二月'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和八年十二月分'), '!NULL'), 'dates.text.parse_year_month(''令和八年十二月分'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和八年十二月分'')', null); end;
  begin t.chk('dates_text', '2019-05', nvl(hikarikit.dates_text_parse_year_month('令和元年五月'), '!NULL'), 'dates.text.parse_year_month(''令和元年五月'')', null);
  exception when others then t.err('dates_text', '2019-05', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和元年五月'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('二〇二六年一二月'), '!NULL'), 'dates.text.parse_year_month(''二〇二六年一二月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二〇二六年一二月'')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和八年一二月'), '!NULL'), 'dates.text.parse_year_month(''令和八年一二月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和八年一二月'')', null); end;
  begin t.chk('dates_text', '0001-01', nvl(hikarikit.dates_text_parse_year_month('0001-01'), '!NULL'), 'dates.text.parse_year_month(''0001-01'')', null);
  exception when others then t.err('dates_text', '0001-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''0001-01'')', null); end;
  begin t.chk('dates_text', '0001-01', nvl(hikarikit.dates_text_parse_year_month('0001年1月'), '!NULL'), 'dates.text.parse_year_month(''0001年1月'')', null);
  exception when others then t.err('dates_text', '0001-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''0001年1月'')', null); end;
  begin t.chk('dates_text', '9999-12', nvl(hikarikit.dates_text_parse_year_month('9999-12'), '!NULL'), 'dates.text.parse_year_month(''9999-12'')', null);
  exception when others then t.err('dates_text', '9999-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''9999-12'')', null); end;
  begin t.chk('dates_text', '9999-12', nvl(hikarikit.dates_text_parse_year_month('9999年12月'), '!NULL'), 'dates.text.parse_year_month(''9999年12月'')', null);
  exception when others then t.err('dates_text', '9999-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''9999年12月'')', null); end;
  begin t.chk('dates_text', '1999-12', nvl(hikarikit.dates_text_parse_year_month('199912'), '!NULL'), 'dates.text.parse_year_month(''199912'')', null);
  exception when others then t.err('dates_text', '1999-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''199912'')', null); end;
  begin t.chk('dates_text', '2000-01', nvl(hikarikit.dates_text_parse_year_month('200001'), '!NULL'), 'dates.text.parse_year_month(''200001'')', null);
  exception when others then t.err('dates_text', '2000-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''200001'')', null); end;
  begin t.chk('dates_text', '1873-01', nvl(hikarikit.dates_text_parse_year_month('1873-01'), '!NULL'), 'dates.text.parse_year_month(''1873-01'')', null);
  exception when others then t.err('dates_text', '1873-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1873-01'')', null); end;
  begin t.chk('dates_text', '1873-01', nvl(hikarikit.dates_text_parse_year_month('1873年1月'), '!NULL'), 'dates.text.parse_year_month(''1873年1月'')', null);
  exception when others then t.err('dates_text', '1873-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1873年1月'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('12月'), '!NULL'), 'dates.text.parse_year_month(''12月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''12月'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026'), '!NULL'), 'dates.text.parse_year_month(''2026'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('26/12'), '!NULL'), 'dates.text.parse_year_month(''26/12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''26/12'')', '番号まで',
    sys.odcivarchar2list('26/12')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026年'), '!NULL'), 'dates.text.parse_year_month(''2026年'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年'')', '番号まで',
    sys.odcivarchar2list('2026年')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026年12'), '!NULL'), 'dates.text.parse_year_month(''2026年12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年12'')', '番号まで',
    sys.odcivarchar2list('2026年12')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026/'), '!NULL'), 'dates.text.parse_year_month(''2026/'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026/'')', '番号まで',
    sys.odcivarchar2list('2026/')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026-'), '!NULL'), 'dates.text.parse_year_month(''2026-'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-'')', '番号まで',
    sys.odcivarchar2list('2026-')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026-12-05'), '!NULL'), 'dates.text.parse_year_month(''2026-12-05'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-12-05'')', '番号まで',
    sys.odcivarchar2list('2026-12-05')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026年12月5日'), '!NULL'), 'dates.text.parse_year_month(''2026年12月5日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年12月5日'')', '番号まで',
    sys.odcivarchar2list('2026年12月5日')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026/12/05'), '!NULL'), 'dates.text.parse_year_month(''2026/12/05'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026/12/05'')', '番号まで',
    sys.odcivarchar2list('2026/12/05')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('20261205'), '!NULL'), 'dates.text.parse_year_month(''20261205'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''20261205'')', '番号まで',
    sys.odcivarchar2list('20261205')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026121'), '!NULL'), 'dates.text.parse_year_month(''2026121'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026121'')', '番号まで',
    sys.odcivarchar2list('2026121')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026年12月分分'), '!NULL'), 'dates.text.parse_year_month(''2026年12月分分'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年12月分分'')', '番号まで',
    sys.odcivarchar2list('2026年12月分分')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026年12月度度'), '!NULL'), 'dates.text.parse_year_month(''2026年12月度度'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年12月度度'')', '番号まで',
    sys.odcivarchar2list('2026年12月度度')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('分'), '!NULL'), 'dates.text.parse_year_month(''分'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''分'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('度'), '!NULL'), 'dates.text.parse_year_month(''度'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''度'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026分'), '!NULL'), 'dates.text.parse_year_month(''2026分'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026分'')', '番号まで',
    sys.odcivarchar2list('2026分')); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026/12 '), '!NULL'), 'dates.text.parse_year_month(''2026/12 '')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026/12 '')', null); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026 年 12 月'), '!NULL'), 'dates.text.parse_year_month(''2026 年 12 月'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026 年 12 月'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('令和8年'), '!NULL'), 'dates.text.parse_year_month(''令和8年'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('令和8年12'), '!NULL'), 'dates.text.parse_year_month(''令和8年12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年12'')', '番号まで',
    sys.odcivarchar2list('令和8年12')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('令和8'), '!NULL'), 'dates.text.parse_year_month(''令和8'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('令和年12月'), '!NULL'), 'dates.text.parse_year_month(''令和年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和年12月'')', '番号まで',
    sys.odcivarchar2list('令和年12月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('R8'), '!NULL'), 'dates.text.parse_year_month(''R8'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R8'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('R8.'), '!NULL'), 'dates.text.parse_year_month(''R8.'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R8.'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('R8.12.5'), '!NULL'), 'dates.text.parse_year_month(''R8.12.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R8.12.5'')', '番号まで',
    sys.odcivarchar2list('R8.12.5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('R8.12.'), '!NULL'), 'dates.text.parse_year_month(''R8.12.'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R8.12.'')', '番号まで',
    sys.odcivarchar2list('R8.12.')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('令和8年12月5日'), '!NULL'), 'dates.text.parse_year_month(''令和8年12月5日'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年12月5日'')', '番号まで',
    sys.odcivarchar2list('令和8年12月5日')); end;
end;
/
begin
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('Ｒ'), '!NULL'), 'dates.text.parse_year_month(''Ｒ'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''Ｒ'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('X8.12'), '!NULL'), 'dates.text.parse_year_month(''X8.12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''X8.12'')', '番号まで',
    sys.odcivarchar2list('X8.12')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('8.12'), '!NULL'), 'dates.text.parse_year_month(''8.12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''8.12'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026-12(月)'), '!NULL'), 'dates.text.parse_year_month(''2026-12(月)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-12(月)'')', '番号まで',
    sys.odcivarchar2list('2026-12(月)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('二〇二六年'), '!NULL'), 'dates.text.parse_year_month(''二〇二六年'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二〇二六年'')', '番号まで',
    sys.odcivarchar2list('二〇二六年')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('二〇二六年十二'), '!NULL'), 'dates.text.parse_year_month(''二〇二六年十二'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二〇二六年十二'')', '番号まで',
    sys.odcivarchar2list('二〇二六年十二')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('二〇二六/十二'), '!NULL'), 'dates.text.parse_year_month(''二〇二六/十二'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二〇二六/十二'')', '番号まで',
    sys.odcivarchar2list('二〇二六/十二')); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('2026年12月 分'), '!NULL'), 'dates.text.parse_year_month(''2026年12月 分'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年12月 分'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('令和元.5'), '!NULL'), 'dates.text.parse_year_month(''令和元.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和元.5'')', '番号まで',
    sys.odcivarchar2list('令和元.5')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('R元.5'), '!NULL'), 'dates.text.parse_year_month(''R元.5'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R元.5'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026..12'), '!NULL'), 'dates.text.parse_year_month(''2026..12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026..12'')', '番号まで',
    sys.odcivarchar2list('2026..12')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026/12/'), '!NULL'), 'dates.text.parse_year_month(''2026/12/'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026/12/'')', '番号まで',
    sys.odcivarchar2list('2026/12/')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('令和八.十二'), '!NULL'), 'dates.text.parse_year_month(''令和八.十二'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和八.十二'')', '番号まで',
    sys.odcivarchar2list('令和八.十二')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('十二月'), '!NULL'), 'dates.text.parse_year_month(''十二月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''十二月'')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('二〇二六一二月'), '!NULL'), 'dates.text.parse_year_month(''二〇二六一二月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二〇二六一二月'')', '番号まで',
    sys.odcivarchar2list('二〇二六一二月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('二千二十六年二〇月'), '!NULL'), 'dates.text.parse_year_month(''二千二十六年二〇月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二千二十六年二〇月'')', '番号まで',
    sys.odcivarchar2list('二千二十六年二〇月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('西暦2026年12月'), '!NULL'), 'dates.text.parse_year_month(''西暦2026年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''西暦2026年12月'')', '番号まで',
    sys.odcivarchar2list('西暦2026年12月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('2026年13月'), '!NULL'), 'dates.text.parse_year_month(''2026年13月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年13月'')', '番号まで',
    sys.odcivarchar2list('2026年13月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('2026-13'), '!NULL'), 'dates.text.parse_year_month(''2026-13'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-13'')', '番号まで',
    sys.odcivarchar2list('2026-13')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('202613'), '!NULL'), 'dates.text.parse_year_month(''202613'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''202613'')', '番号まで',
    sys.odcivarchar2list('202613')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('2026-00'), '!NULL'), 'dates.text.parse_year_month(''2026-00'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-00'')', '番号まで',
    sys.odcivarchar2list('2026-00')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('2026年0月'), '!NULL'), 'dates.text.parse_year_month(''2026年0月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年0月'')', '番号まで',
    sys.odcivarchar2list('2026年0月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('202600'), '!NULL'), 'dates.text.parse_year_month(''202600'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''202600'')', '番号まで',
    sys.odcivarchar2list('202600')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('令和8年13月'), '!NULL'), 'dates.text.parse_year_month(''令和8年13月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年13月'')', '番号まで',
    sys.odcivarchar2list('令和8年13月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('令和8年0月'), '!NULL'), 'dates.text.parse_year_month(''令和8年0月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年0月'')', '番号まで',
    sys.odcivarchar2list('令和8年0月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('R8.13'), '!NULL'), 'dates.text.parse_year_month(''R8.13'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R8.13'')', '番号まで',
    sys.odcivarchar2list('R8.13')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0005]', nvl(hikarikit.dates_text_parse_year_month('令和0年1月'), '!NULL'), 'dates.text.parse_year_month(''令和0年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0005]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和0年1月'')', '番号まで',
    sys.odcivarchar2list('令和0年1月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('令和元年4月'), '!NULL'), 'dates.text.parse_year_month(''令和元年4月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和元年4月'')', '番号まで',
    sys.odcivarchar2list('令和元年4月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('平成31年5月'), '!NULL'), 'dates.text.parse_year_month(''平成31年5月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成31年5月'')', '番号まで',
    sys.odcivarchar2list('平成31年5月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('平成31年5月分'), '!NULL'), 'dates.text.parse_year_month(''平成31年5月分'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成31年5月分'')', '番号まで',
    sys.odcivarchar2list('平成31年5月分')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('H31.5'), '!NULL'), 'dates.text.parse_year_month(''H31.5'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''H31.5'')', '番号まで',
    sys.odcivarchar2list('H31.5')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('H31.12'), '!NULL'), 'dates.text.parse_year_month(''H31.12'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''H31.12'')', '番号まで',
    sys.odcivarchar2list('H31.12')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('昭和64年2月'), '!NULL'), 'dates.text.parse_year_month(''昭和64年2月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''昭和64年2月'')', '番号まで',
    sys.odcivarchar2list('昭和64年2月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('S64.12'), '!NULL'), 'dates.text.parse_year_month(''S64.12'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''S64.12'')', '番号まで',
    sys.odcivarchar2list('S64.12')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('大正元年6月'), '!NULL'), 'dates.text.parse_year_month(''大正元年6月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''大正元年6月'')', '番号まで',
    sys.odcivarchar2list('大正元年6月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('T1.6'), '!NULL'), 'dates.text.parse_year_month(''T1.6'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''T1.6'')', '番号まで'); end;
  begin t.chk('dates_text', '1926-01', nvl(hikarikit.dates_text_parse_year_month('大正15年1月'), '!NULL'), 'dates.text.parse_year_month(''大正15年1月'')', null);
  exception when others then t.err('dates_text', '1926-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''大正15年1月'')', null); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('昭和元年1月'), '!NULL'), 'dates.text.parse_year_month(''昭和元年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''昭和元年1月'')', '番号まで',
    sys.odcivarchar2list('昭和元年1月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('昭和元年11月'), '!NULL'), 'dates.text.parse_year_month(''昭和元年11月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''昭和元年11月'')', '番号まで',
    sys.odcivarchar2list('昭和元年11月')); end;
  begin t.chk('dates_text', '1989-12', nvl(hikarikit.dates_text_parse_year_month('平成元年12月 '), '!NULL'), 'dates.text.parse_year_month(''平成元年12月 '')', null);
  exception when others then t.err('dates_text', '1989-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成元年12月 '')', null); end;
end;
/
begin
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('令和1年4月'), '!NULL'), 'dates.text.parse_year_month(''令和1年4月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和1年4月'')', '番号まで',
    sys.odcivarchar2list('令和1年4月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('R1.4'), '!NULL'), 'dates.text.parse_year_month(''R1.4'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R1.4'')', '番号まで'); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('明治45年8月'), '!NULL'), 'dates.text.parse_year_month(''明治45年8月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''明治45年8月'')', '番号まで',
    sys.odcivarchar2list('明治45年8月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('明治46年1月'), '!NULL'), 'dates.text.parse_year_month(''明治46年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''明治46年1月'')', '番号まで',
    sys.odcivarchar2list('明治46年1月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0005]', nvl(hikarikit.dates_text_parse_year_month('平成0年1月'), '!NULL'), 'dates.text.parse_year_month(''平成0年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0005]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成0年1月'')', '番号まで',
    sys.odcivarchar2list('平成0年1月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('昭和65年1月'), '!NULL'), 'dates.text.parse_year_month(''昭和65年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''昭和65年1月'')', '番号まで',
    sys.odcivarchar2list('昭和65年1月')); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('大正16年1月'), '!NULL'), 'dates.text.parse_year_month(''大正16年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''大正16年1月'')', '番号まで',
    sys.odcivarchar2list('大正16年1月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('二〇二六年十三月'), '!NULL'), 'dates.text.parse_year_month(''二〇二六年十三月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二〇二六年十三月'')', '番号まで',
    sys.odcivarchar2list('二〇二六年十三月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('二〇二六年〇月'), '!NULL'), 'dates.text.parse_year_month(''二〇二六年〇月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''二〇二六年〇月'')', '番号まで',
    sys.odcivarchar2list('二〇二六年〇月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('令和八年十三月'), '!NULL'), 'dates.text.parse_year_month(''令和八年十三月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和八年十三月'')', '番号まで',
    sys.odcivarchar2list('令和八年十三月')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('2026-13度'), '!NULL'), 'dates.text.parse_year_month(''2026-13度'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-13度'')', '番号まで',
    sys.odcivarchar2list('2026-13度')); end;
  begin t.chk('dates_text', '1989-02', nvl(hikarikit.dates_text_parse_year_month('平成元年2月'), '!NULL'), 'dates.text.parse_year_month(''平成元年2月'')', null);
  exception when others then t.err('dates_text', '1989-02', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成元年2月'')', null); end;
  begin t.chk('dates_text', '1989-01', nvl(hikarikit.dates_text_parse_year_month('平成元年1月分 '), '!NULL'), 'dates.text.parse_year_month(''平成元年1月分 '')', null);
  exception when others then t.err('dates_text', '1989-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''平成元年1月分 '')', null); end;
  begin t.chk('dates_text', '!INVALID[HK-DATE-0004]', nvl(hikarikit.dates_text_parse_year_month('R1.04'), '!NULL'), 'dates.text.parse_year_month(''R1.04'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-DATE-0004]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R1.04'')', '番号まで',
    sys.odcivarchar2list('R1.04')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('令和2年0月'), '!NULL'), 'dates.text.parse_year_month(''令和2年0月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和2年0月'')', '番号まで',
    sys.odcivarchar2list('令和2年0月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(hikarikit.dates_text_parse_year_month('0000-01'), '!NULL'), 'dates.text.parse_year_month(''0000-01'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''0000-01'')', '番号まで',
    sys.odcivarchar2list('0000-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(hikarikit.dates_text_parse_year_month('0000年1月'), '!NULL'), 'dates.text.parse_year_month(''0000年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''0000年1月'')', '番号まで',
    sys.odcivarchar2list('0000年1月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(hikarikit.dates_text_parse_year_month('000001'), '!NULL'), 'dates.text.parse_year_month(''000001'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''000001'')', '番号まで',
    sys.odcivarchar2list('000001')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('明治5年12月'), '!NULL'), 'dates.text.parse_year_month(''明治5年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''明治5年12月'')', '番号まで',
    sys.odcivarchar2list('明治5年12月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('M5.12'), '!NULL'), 'dates.text.parse_year_month(''M5.12'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''M5.12'')', '番号まで',
    sys.odcivarchar2list('M5.12')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('明治元年1月'), '!NULL'), 'dates.text.parse_year_month(''明治元年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''明治元年1月'')', '番号まで',
    sys.odcivarchar2list('明治元年1月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('M1.1'), '!NULL'), 'dates.text.parse_year_month(''M1.1'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''M1.1'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('明治元年12月'), '!NULL'), 'dates.text.parse_year_month(''明治元年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''明治元年12月'')', '番号まで',
    sys.odcivarchar2list('明治元年12月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('M5.1'), '!NULL'), 'dates.text.parse_year_month(''M5.1'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''M5.1'')', '番号まで'); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('令和82年1月'), '!NULL'), 'dates.text.parse_year_month(''令和82年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和82年1月'')', '番号まで',
    sys.odcivarchar2list('令和82年1月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('R82.1'), '!NULL'), 'dates.text.parse_year_month(''R82.1'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R82.1'')', '番号まで',
    sys.odcivarchar2list('R82.1')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('令和100年1月'), '!NULL'), 'dates.text.parse_year_month(''令和100年1月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和100年1月'')', '番号まで',
    sys.odcivarchar2list('令和100年1月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('令和82年12月'), '!NULL'), 'dates.text.parse_year_month(''令和82年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和82年12月'')', '番号まで',
    sys.odcivarchar2list('令和82年12月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_parse_year_month('令和八十二年一月'), '!NULL'), 'dates.text.parse_year_month(''令和八十二年一月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和八十二年一月'')', '番号まで',
    sys.odcivarchar2list('令和八十二年一月')); end;
  begin t.chk('dates_text', '!PARSE', nvl(hikarikit.dates_text_parse_year_month(''), '!NULL'), 'dates.text.parse_year_month('''')', '種類だけ（空文字を渡す件。Oracle は空文字を NULL とみなす。説明書のとおり）');
  exception when others then t.err('dates_text', '!PARSE', sqlcode, sqlerrm, 'dates.text.parse_year_month('''')', '種類だけ（空文字を渡す件。Oracle は空文字を NULL とみなす。説明書のとおり）'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('  '), '!NULL'), 'dates.text.parse_year_month(''  '')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''  '')', '番号まで'); end;
  begin t.chk('dates_text', '1908-08', nvl(hikarikit.dates_text_parse_year_month('190808'), '!NULL'), 'dates.text.parse_year_month(''190808'')', null);
  exception when others then t.err('dates_text', '1908-08', sqlcode, sqlerrm, 'dates.text.parse_year_month(''190808'')', null); end;
  begin t.chk('dates_text', '1900-08', nvl(hikarikit.dates_text_parse_year_month('1900/08'), '!NULL'), 'dates.text.parse_year_month(''1900/08'')', null);
  exception when others then t.err('dates_text', '1900-08', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1900/08'')', null); end;
  begin t.chk('dates_text', '2037-07', nvl(hikarikit.dates_text_parse_year_month('2037/07'), '!NULL'), 'dates.text.parse_year_month(''2037/07'')', null);
  exception when others then t.err('dates_text', '2037-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2037/07'')', null); end;
  begin t.chk('dates_text', '2039-03', nvl(hikarikit.dates_text_parse_year_month('203903'), '!NULL'), 'dates.text.parse_year_month(''203903'')', null);
  exception when others then t.err('dates_text', '2039-03', sqlcode, sqlerrm, 'dates.text.parse_year_month(''203903'')', null); end;
  begin t.chk('dates_text', '1917-09', nvl(hikarikit.dates_text_parse_year_month('191709'), '!NULL'), 'dates.text.parse_year_month(''191709'')', null);
  exception when others then t.err('dates_text', '1917-09', sqlcode, sqlerrm, 'dates.text.parse_year_month(''191709'')', null); end;
  begin t.chk('dates_text', '1951-10', nvl(hikarikit.dates_text_parse_year_month('1951年10月'), '!NULL'), 'dates.text.parse_year_month(''1951年10月'')', null);
  exception when others then t.err('dates_text', '1951-10', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1951年10月'')', null); end;
  begin t.chk('dates_text', '1984-07', nvl(hikarikit.dates_text_parse_year_month('1984/07'), '!NULL'), 'dates.text.parse_year_month(''1984/07'')', null);
  exception when others then t.err('dates_text', '1984-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1984/07'')', null); end;
  begin t.chk('dates_text', '2035-06', nvl(hikarikit.dates_text_parse_year_month('2035-6'), '!NULL'), 'dates.text.parse_year_month(''2035-6'')', null);
  exception when others then t.err('dates_text', '2035-06', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2035-6'')', null); end;
  begin t.chk('dates_text', '2083-03', nvl(hikarikit.dates_text_parse_year_month('2083/03'), '!NULL'), 'dates.text.parse_year_month(''2083/03'')', null);
  exception when others then t.err('dates_text', '2083-03', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2083/03'')', null); end;
end;
/
begin
  begin t.chk('dates_text', '1956-05', nvl(hikarikit.dates_text_parse_year_month('1956-5'), '!NULL'), 'dates.text.parse_year_month(''1956-5'')', null);
  exception when others then t.err('dates_text', '1956-05', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1956-5'')', null); end;
  begin t.chk('dates_text', '1974-12', nvl(hikarikit.dates_text_parse_year_month('1974年12月'), '!NULL'), 'dates.text.parse_year_month(''1974年12月'')', null);
  exception when others then t.err('dates_text', '1974-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1974年12月'')', null); end;
  begin t.chk('dates_text', '2083-12', nvl(hikarikit.dates_text_parse_year_month('2083/12'), '!NULL'), 'dates.text.parse_year_month(''2083/12'')', null);
  exception when others then t.err('dates_text', '2083-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2083/12'')', null); end;
  begin t.chk('dates_text', '1879-04', nvl(hikarikit.dates_text_parse_year_month('1879-4'), '!NULL'), 'dates.text.parse_year_month(''1879-4'')', null);
  exception when others then t.err('dates_text', '1879-04', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1879-4'')', null); end;
  begin t.chk('dates_text', '1908-10', nvl(hikarikit.dates_text_parse_year_month('1908-10'), '!NULL'), 'dates.text.parse_year_month(''1908-10'')', null);
  exception when others then t.err('dates_text', '1908-10', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1908-10'')', null); end;
  begin t.chk('dates_text', '1898-10', nvl(hikarikit.dates_text_parse_year_month('1898-10'), '!NULL'), 'dates.text.parse_year_month(''1898-10'')', null);
  exception when others then t.err('dates_text', '1898-10', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1898-10'')', null); end;
  begin t.chk('dates_text', '1923-07', nvl(hikarikit.dates_text_parse_year_month('192307'), '!NULL'), 'dates.text.parse_year_month(''192307'')', null);
  exception when others then t.err('dates_text', '1923-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''192307'')', null); end;
  begin t.chk('dates_text', '1885-06', nvl(hikarikit.dates_text_parse_year_month('1885/06'), '!NULL'), 'dates.text.parse_year_month(''1885/06'')', null);
  exception when others then t.err('dates_text', '1885-06', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1885/06'')', null); end;
  begin t.chk('dates_text', '1912-07', nvl(hikarikit.dates_text_parse_year_month('1912/07'), '!NULL'), 'dates.text.parse_year_month(''1912/07'')', null);
  exception when others then t.err('dates_text', '1912-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1912/07'')', null); end;
  begin t.chk('dates_text', '2035-07', nvl(hikarikit.dates_text_parse_year_month('2035年7月'), '!NULL'), 'dates.text.parse_year_month(''2035年7月'')', null);
  exception when others then t.err('dates_text', '2035-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2035年7月'')', null); end;
  begin t.chk('dates_text', '2049-05', nvl(hikarikit.dates_text_parse_year_month('2049-5'), '!NULL'), 'dates.text.parse_year_month(''2049-5'')', null);
  exception when others then t.err('dates_text', '2049-05', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2049-5'')', null); end;
  begin t.chk('dates_text', '2046-08', nvl(hikarikit.dates_text_parse_year_month('204608'), '!NULL'), 'dates.text.parse_year_month(''204608'')', null);
  exception when others then t.err('dates_text', '2046-08', sqlcode, sqlerrm, 'dates.text.parse_year_month(''204608'')', null); end;
  begin t.chk('dates_text', '1931-06', nvl(hikarikit.dates_text_parse_year_month('193106'), '!NULL'), 'dates.text.parse_year_month(''193106'')', null);
  exception when others then t.err('dates_text', '1931-06', sqlcode, sqlerrm, 'dates.text.parse_year_month(''193106'')', null); end;
  begin t.chk('dates_text', '1959-04', nvl(hikarikit.dates_text_parse_year_month('1959-4'), '!NULL'), 'dates.text.parse_year_month(''1959-4'')', null);
  exception when others then t.err('dates_text', '1959-04', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1959-4'')', null); end;
  begin t.chk('dates_text', '1948-03', nvl(hikarikit.dates_text_parse_year_month('1948年3月'), '!NULL'), 'dates.text.parse_year_month(''1948年3月'')', null);
  exception when others then t.err('dates_text', '1948-03', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1948年3月'')', null); end;
  begin t.chk('dates_text', '1970-12', nvl(hikarikit.dates_text_parse_year_month('197012'), '!NULL'), 'dates.text.parse_year_month(''197012'')', null);
  exception when others then t.err('dates_text', '1970-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''197012'')', null); end;
  begin t.chk('dates_text', '1891-07', nvl(hikarikit.dates_text_parse_year_month('1891年7月'), '!NULL'), 'dates.text.parse_year_month(''1891年7月'')', null);
  exception when others then t.err('dates_text', '1891-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1891年7月'')', null); end;
  begin t.chk('dates_text', '2047-01', nvl(hikarikit.dates_text_parse_year_month('204701'), '!NULL'), 'dates.text.parse_year_month(''204701'')', null);
  exception when others then t.err('dates_text', '2047-01', sqlcode, sqlerrm, 'dates.text.parse_year_month(''204701'')', null); end;
  begin t.chk('dates_text', '1922-04', nvl(hikarikit.dates_text_parse_year_month('1922年4月'), '!NULL'), 'dates.text.parse_year_month(''1922年4月'')', null);
  exception when others then t.err('dates_text', '1922-04', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1922年4月'')', null); end;
  begin t.chk('dates_text', '2076-05', nvl(hikarikit.dates_text_parse_year_month('2076-5'), '!NULL'), 'dates.text.parse_year_month(''2076-5'')', null);
  exception when others then t.err('dates_text', '2076-05', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2076-5'')', null); end;
  begin t.chk('dates_text', '1895-07', nvl(hikarikit.dates_text_parse_year_month('1895年7月'), '!NULL'), 'dates.text.parse_year_month(''1895年7月'')', null);
  exception when others then t.err('dates_text', '1895-07', sqlcode, sqlerrm, 'dates.text.parse_year_month(''1895年7月'')', null); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('令和2026年12月'), '!NULL'), 'dates.text.parse_year_month(''令和2026年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和2026年12月'')', '番号まで',
    sys.odcivarchar2list('令和2026年12月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026-12)'), '!NULL'), 'dates.text.parse_year_month(''2026-12)'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026-12)'')', '番号まで',
    sys.odcivarchar2list('2026-12)')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('R2026.12'), '!NULL'), 'dates.text.parse_year_month(''R2026.12'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''R2026.12'')', '番号まで',
    sys.odcivarchar2list('R2026.12')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month(' '), '!NULL'), 'dates.text.parse_year_month('' '')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month('' '')', '番号まで'); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('一万年一月'), '!NULL'), 'dates.text.parse_year_month(''一万年一月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''一万年一月'')', '番号まで',
    sys.odcivarchar2list('一万年一月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('九九九九九九九九九九九九九九年一月'), '!NULL'), 'dates.text.parse_year_month(''九九九九九九九九九九九九九九年一月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''九九九九九九九九九九九九九九年一月'')', '番号まで',
    sys.odcivarchar2list('九九九九九九九九九九九九九九年一月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026年123月'), '!NULL'), 'dates.text.parse_year_month(''2026年123月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026年123月'')', '番号まで',
    sys.odcivarchar2list('2026年123月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('2026.十二'), '!NULL'), 'dates.text.parse_year_month(''2026.十二'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''2026.十二'')', '番号まで',
    sys.odcivarchar2list('2026.十二')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_parse_year_month('令和2年13月'), '!NULL'), 'dates.text.parse_year_month(''令和2年13月'')', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和2年13月'')', '番号まで',
    sys.odcivarchar2list('令和2年13月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('10000年12月'), '!NULL'), 'dates.text.parse_year_month(''10000年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''10000年12月'')', '番号まで',
    sys.odcivarchar2list('10000年12月')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0011]', nvl(hikarikit.dates_text_parse_year_month('0000年12月'), '!NULL'), 'dates.text.parse_year_month(''0000年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0011]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''0000年12月'')', '番号まで',
    sys.odcivarchar2list('0000年12月')); end;
  begin t.chk('dates_text', '!PARSE[HK-DTEXT-0001]', nvl(hikarikit.dates_text_parse_year_month('99999年12月'), '!NULL'), 'dates.text.parse_year_month(''99999年12月'')', '番号まで');
  exception when others then t.err('dates_text', '!PARSE[HK-DTEXT-0001]', sqlcode, sqlerrm, 'dates.text.parse_year_month(''99999年12月'')', '番号まで',
    sys.odcivarchar2list('99999年12月')); end;
  begin t.chk('dates_text', '2026-12', nvl(hikarikit.dates_text_parse_year_month('令和8年12月分'), '!NULL'), 'dates.text.parse_year_month(''令和8年12月分'')', null);
  exception when others then t.err('dates_text', '2026-12', sqlcode, sqlerrm, 'dates.text.parse_year_month(''令和8年12月分'')', null); end;
  begin t.chk('dates_text', '2026年12月', nvl(hikarikit.dates_text_format_year_month('2026-12', 0), '!NULL'), 'dates.text.format_year_month(''2026-12'', 0)', null);
  exception when others then t.err('dates_text', '2026年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-12'', 0)', null); end;
  begin t.chk('dates_text', '令和8年12月', nvl(hikarikit.dates_text_format_year_month('2026-12', 1), '!NULL'), 'dates.text.format_year_month(''2026-12'', 1)', null);
  exception when others then t.err('dates_text', '令和8年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-12'', 1)', null); end;
  begin t.chk('dates_text', 'R8.12', nvl(hikarikit.dates_text_format_year_month('2026-12', 2), '!NULL'), 'dates.text.format_year_month(''2026-12'', 2)', null);
  exception when others then t.err('dates_text', 'R8.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-12'', 2)', null); end;
  begin t.chk('dates_text', 'R08.12', nvl(hikarikit.dates_text_format_year_month('2026-12', 3), '!NULL'), 'dates.text.format_year_month(''2026-12'', 3)', null);
  exception when others then t.err('dates_text', 'R08.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-12'', 3)', null); end;
  begin t.chk('dates_text', '2026年1月', nvl(hikarikit.dates_text_format_year_month('2026-01', 0), '!NULL'), 'dates.text.format_year_month(''2026-01'', 0)', null);
  exception when others then t.err('dates_text', '2026年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-01'', 0)', null); end;
  begin t.chk('dates_text', '令和8年1月', nvl(hikarikit.dates_text_format_year_month('2026-01', 1), '!NULL'), 'dates.text.format_year_month(''2026-01'', 1)', null);
  exception when others then t.err('dates_text', '令和8年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-01'', 1)', null); end;
end;
/
begin
  begin t.chk('dates_text', 'R8.1', nvl(hikarikit.dates_text_format_year_month('2026-01', 2), '!NULL'), 'dates.text.format_year_month(''2026-01'', 2)', null);
  exception when others then t.err('dates_text', 'R8.1', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-01'', 2)', null); end;
  begin t.chk('dates_text', 'R08.01', nvl(hikarikit.dates_text_format_year_month('2026-01', 3), '!NULL'), 'dates.text.format_year_month(''2026-01'', 3)', null);
  exception when others then t.err('dates_text', 'R08.01', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-01'', 3)', null); end;
  begin t.chk('dates_text', '2019年4月', nvl(hikarikit.dates_text_format_year_month('2019-04', 0), '!NULL'), 'dates.text.format_year_month(''2019-04'', 0)', null);
  exception when others then t.err('dates_text', '2019年4月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-04'', 0)', null); end;
  begin t.chk('dates_text', '平成31年4月', nvl(hikarikit.dates_text_format_year_month('2019-04', 1), '!NULL'), 'dates.text.format_year_month(''2019-04'', 1)', null);
  exception when others then t.err('dates_text', '平成31年4月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-04'', 1)', null); end;
  begin t.chk('dates_text', 'H31.4', nvl(hikarikit.dates_text_format_year_month('2019-04', 2), '!NULL'), 'dates.text.format_year_month(''2019-04'', 2)', null);
  exception when others then t.err('dates_text', 'H31.4', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-04'', 2)', null); end;
  begin t.chk('dates_text', 'H31.04', nvl(hikarikit.dates_text_format_year_month('2019-04', 3), '!NULL'), 'dates.text.format_year_month(''2019-04'', 3)', null);
  exception when others then t.err('dates_text', 'H31.04', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-04'', 3)', null); end;
  begin t.chk('dates_text', '2019年5月', nvl(hikarikit.dates_text_format_year_month('2019-05', 0), '!NULL'), 'dates.text.format_year_month(''2019-05'', 0)', null);
  exception when others then t.err('dates_text', '2019年5月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-05'', 0)', null); end;
  begin t.chk('dates_text', '令和元年5月', nvl(hikarikit.dates_text_format_year_month('2019-05', 1), '!NULL'), 'dates.text.format_year_month(''2019-05'', 1)', null);
  exception when others then t.err('dates_text', '令和元年5月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-05'', 1)', null); end;
  begin t.chk('dates_text', 'R1.5', nvl(hikarikit.dates_text_format_year_month('2019-05', 2), '!NULL'), 'dates.text.format_year_month(''2019-05'', 2)', null);
  exception when others then t.err('dates_text', 'R1.5', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-05'', 2)', null); end;
  begin t.chk('dates_text', 'R01.05', nvl(hikarikit.dates_text_format_year_month('2019-05', 3), '!NULL'), 'dates.text.format_year_month(''2019-05'', 3)', null);
  exception when others then t.err('dates_text', 'R01.05', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-05'', 3)', null); end;
  begin t.chk('dates_text', '1989年1月', nvl(hikarikit.dates_text_format_year_month('1989-01', 0), '!NULL'), 'dates.text.format_year_month(''1989-01'', 0)', null);
  exception when others then t.err('dates_text', '1989年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1989-01'', 0)', null); end;
  begin t.chk('dates_text', '平成元年1月', nvl(hikarikit.dates_text_format_year_month('1989-01', 1), '!NULL'), 'dates.text.format_year_month(''1989-01'', 1)', null);
  exception when others then t.err('dates_text', '平成元年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1989-01'', 1)', null); end;
  begin t.chk('dates_text', 'H1.1', nvl(hikarikit.dates_text_format_year_month('1989-01', 2), '!NULL'), 'dates.text.format_year_month(''1989-01'', 2)', null);
  exception when others then t.err('dates_text', 'H1.1', sqlcode, sqlerrm, 'dates.text.format_year_month(''1989-01'', 2)', null); end;
  begin t.chk('dates_text', 'H01.01', nvl(hikarikit.dates_text_format_year_month('1989-01', 3), '!NULL'), 'dates.text.format_year_month(''1989-01'', 3)', null);
  exception when others then t.err('dates_text', 'H01.01', sqlcode, sqlerrm, 'dates.text.format_year_month(''1989-01'', 3)', null); end;
  begin t.chk('dates_text', '1989年2月', nvl(hikarikit.dates_text_format_year_month('1989-02', 0), '!NULL'), 'dates.text.format_year_month(''1989-02'', 0)', null);
  exception when others then t.err('dates_text', '1989年2月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1989-02'', 0)', null); end;
  begin t.chk('dates_text', '平成元年2月', nvl(hikarikit.dates_text_format_year_month('1989-02', 1), '!NULL'), 'dates.text.format_year_month(''1989-02'', 1)', null);
  exception when others then t.err('dates_text', '平成元年2月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1989-02'', 1)', null); end;
  begin t.chk('dates_text', 'H1.2', nvl(hikarikit.dates_text_format_year_month('1989-02', 2), '!NULL'), 'dates.text.format_year_month(''1989-02'', 2)', null);
  exception when others then t.err('dates_text', 'H1.2', sqlcode, sqlerrm, 'dates.text.format_year_month(''1989-02'', 2)', null); end;
  begin t.chk('dates_text', 'H01.02', nvl(hikarikit.dates_text_format_year_month('1989-02', 3), '!NULL'), 'dates.text.format_year_month(''1989-02'', 3)', null);
  exception when others then t.err('dates_text', 'H01.02', sqlcode, sqlerrm, 'dates.text.format_year_month(''1989-02'', 3)', null); end;
  begin t.chk('dates_text', '1912年7月', nvl(hikarikit.dates_text_format_year_month('1912-07', 0), '!NULL'), 'dates.text.format_year_month(''1912-07'', 0)', null);
  exception when others then t.err('dates_text', '1912年7月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1912-07'', 0)', null); end;
  begin t.chk('dates_text', '大正元年7月', nvl(hikarikit.dates_text_format_year_month('1912-07', 1), '!NULL'), 'dates.text.format_year_month(''1912-07'', 1)', null);
  exception when others then t.err('dates_text', '大正元年7月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1912-07'', 1)', null); end;
  begin t.chk('dates_text', 'T1.7', nvl(hikarikit.dates_text_format_year_month('1912-07', 2), '!NULL'), 'dates.text.format_year_month(''1912-07'', 2)', null);
  exception when others then t.err('dates_text', 'T1.7', sqlcode, sqlerrm, 'dates.text.format_year_month(''1912-07'', 2)', null); end;
  begin t.chk('dates_text', 'T01.07', nvl(hikarikit.dates_text_format_year_month('1912-07', 3), '!NULL'), 'dates.text.format_year_month(''1912-07'', 3)', null);
  exception when others then t.err('dates_text', 'T01.07', sqlcode, sqlerrm, 'dates.text.format_year_month(''1912-07'', 3)', null); end;
  begin t.chk('dates_text', '1912年8月', nvl(hikarikit.dates_text_format_year_month('1912-08', 0), '!NULL'), 'dates.text.format_year_month(''1912-08'', 0)', null);
  exception when others then t.err('dates_text', '1912年8月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1912-08'', 0)', null); end;
  begin t.chk('dates_text', '大正元年8月', nvl(hikarikit.dates_text_format_year_month('1912-08', 1), '!NULL'), 'dates.text.format_year_month(''1912-08'', 1)', null);
  exception when others then t.err('dates_text', '大正元年8月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1912-08'', 1)', null); end;
  begin t.chk('dates_text', 'T1.8', nvl(hikarikit.dates_text_format_year_month('1912-08', 2), '!NULL'), 'dates.text.format_year_month(''1912-08'', 2)', null);
  exception when others then t.err('dates_text', 'T1.8', sqlcode, sqlerrm, 'dates.text.format_year_month(''1912-08'', 2)', null); end;
  begin t.chk('dates_text', 'T01.08', nvl(hikarikit.dates_text_format_year_month('1912-08', 3), '!NULL'), 'dates.text.format_year_month(''1912-08'', 3)', null);
  exception when others then t.err('dates_text', 'T01.08', sqlcode, sqlerrm, 'dates.text.format_year_month(''1912-08'', 3)', null); end;
  begin t.chk('dates_text', '1926年12月', nvl(hikarikit.dates_text_format_year_month('1926-12', 0), '!NULL'), 'dates.text.format_year_month(''1926-12'', 0)', null);
  exception when others then t.err('dates_text', '1926年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1926-12'', 0)', null); end;
  begin t.chk('dates_text', '昭和元年12月', nvl(hikarikit.dates_text_format_year_month('1926-12', 1), '!NULL'), 'dates.text.format_year_month(''1926-12'', 1)', null);
  exception when others then t.err('dates_text', '昭和元年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1926-12'', 1)', null); end;
  begin t.chk('dates_text', 'S1.12', nvl(hikarikit.dates_text_format_year_month('1926-12', 2), '!NULL'), 'dates.text.format_year_month(''1926-12'', 2)', null);
  exception when others then t.err('dates_text', 'S1.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''1926-12'', 2)', null); end;
  begin t.chk('dates_text', 'S01.12', nvl(hikarikit.dates_text_format_year_month('1926-12', 3), '!NULL'), 'dates.text.format_year_month(''1926-12'', 3)', null);
  exception when others then t.err('dates_text', 'S01.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''1926-12'', 3)', null); end;
  begin t.chk('dates_text', '1927年1月', nvl(hikarikit.dates_text_format_year_month('1927-01', 0), '!NULL'), 'dates.text.format_year_month(''1927-01'', 0)', null);
  exception when others then t.err('dates_text', '1927年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1927-01'', 0)', null); end;
  begin t.chk('dates_text', '昭和2年1月', nvl(hikarikit.dates_text_format_year_month('1927-01', 1), '!NULL'), 'dates.text.format_year_month(''1927-01'', 1)', null);
  exception when others then t.err('dates_text', '昭和2年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1927-01'', 1)', null); end;
  begin t.chk('dates_text', 'S2.1', nvl(hikarikit.dates_text_format_year_month('1927-01', 2), '!NULL'), 'dates.text.format_year_month(''1927-01'', 2)', null);
  exception when others then t.err('dates_text', 'S2.1', sqlcode, sqlerrm, 'dates.text.format_year_month(''1927-01'', 2)', null); end;
  begin t.chk('dates_text', 'S02.01', nvl(hikarikit.dates_text_format_year_month('1927-01', 3), '!NULL'), 'dates.text.format_year_month(''1927-01'', 3)', null);
  exception when others then t.err('dates_text', 'S02.01', sqlcode, sqlerrm, 'dates.text.format_year_month(''1927-01'', 3)', null); end;
  begin t.chk('dates_text', '1873年1月', nvl(hikarikit.dates_text_format_year_month('1873-01', 0), '!NULL'), 'dates.text.format_year_month(''1873-01'', 0)', null);
  exception when others then t.err('dates_text', '1873年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1873-01'', 0)', null); end;
  begin t.chk('dates_text', '明治6年1月', nvl(hikarikit.dates_text_format_year_month('1873-01', 1), '!NULL'), 'dates.text.format_year_month(''1873-01'', 1)', null);
  exception when others then t.err('dates_text', '明治6年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1873-01'', 1)', null); end;
  begin t.chk('dates_text', 'M6.1', nvl(hikarikit.dates_text_format_year_month('1873-01', 2), '!NULL'), 'dates.text.format_year_month(''1873-01'', 2)', null);
  exception when others then t.err('dates_text', 'M6.1', sqlcode, sqlerrm, 'dates.text.format_year_month(''1873-01'', 2)', null); end;
  begin t.chk('dates_text', 'M06.01', nvl(hikarikit.dates_text_format_year_month('1873-01', 3), '!NULL'), 'dates.text.format_year_month(''1873-01'', 3)', null);
  exception when others then t.err('dates_text', 'M06.01', sqlcode, sqlerrm, 'dates.text.format_year_month(''1873-01'', 3)', null); end;
  begin t.chk('dates_text', '1872年12月', nvl(hikarikit.dates_text_format_year_month('1872-12', 0), '!NULL'), 'dates.text.format_year_month(''1872-12'', 0)', null);
  exception when others then t.err('dates_text', '1872年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1872-12'', 0)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1872-12', 1), '!NULL'), 'dates.text.format_year_month(''1872-12'', 1)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1872-12'', 1)', '番号まで',
    sys.odcivarchar2list('1872-12')); end;
end;
/
begin
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1872-12', 2), '!NULL'), 'dates.text.format_year_month(''1872-12'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1872-12'', 2)', '番号まで',
    sys.odcivarchar2list('1872-12')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1872-12', 3), '!NULL'), 'dates.text.format_year_month(''1872-12'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1872-12'', 3)', '番号まで',
    sys.odcivarchar2list('1872-12')); end;
  begin t.chk('dates_text', '2099年12月', nvl(hikarikit.dates_text_format_year_month('2099-12', 0), '!NULL'), 'dates.text.format_year_month(''2099-12'', 0)', null);
  exception when others then t.err('dates_text', '2099年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2099-12'', 0)', null); end;
  begin t.chk('dates_text', '令和81年12月', nvl(hikarikit.dates_text_format_year_month('2099-12', 1), '!NULL'), 'dates.text.format_year_month(''2099-12'', 1)', null);
  exception when others then t.err('dates_text', '令和81年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2099-12'', 1)', null); end;
  begin t.chk('dates_text', 'R81.12', nvl(hikarikit.dates_text_format_year_month('2099-12', 2), '!NULL'), 'dates.text.format_year_month(''2099-12'', 2)', null);
  exception when others then t.err('dates_text', 'R81.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''2099-12'', 2)', null); end;
  begin t.chk('dates_text', 'R81.12', nvl(hikarikit.dates_text_format_year_month('2099-12', 3), '!NULL'), 'dates.text.format_year_month(''2099-12'', 3)', null);
  exception when others then t.err('dates_text', 'R81.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''2099-12'', 3)', null); end;
  begin t.chk('dates_text', '2100年1月', nvl(hikarikit.dates_text_format_year_month('2100-01', 0), '!NULL'), 'dates.text.format_year_month(''2100-01'', 0)', null);
  exception when others then t.err('dates_text', '2100年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2100-01'', 0)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('2100-01', 1), '!NULL'), 'dates.text.format_year_month(''2100-01'', 1)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2100-01'', 1)', '番号まで',
    sys.odcivarchar2list('2100-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('2100-01', 2), '!NULL'), 'dates.text.format_year_month(''2100-01'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2100-01'', 2)', '番号まで',
    sys.odcivarchar2list('2100-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('2100-01', 3), '!NULL'), 'dates.text.format_year_month(''2100-01'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2100-01'', 3)', '番号まで',
    sys.odcivarchar2list('2100-01')); end;
  begin t.chk('dates_text', '1年1月', nvl(hikarikit.dates_text_format_year_month('0001-01', 0), '!NULL'), 'dates.text.format_year_month(''0001-01'', 0)', null);
  exception when others then t.err('dates_text', '1年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''0001-01'', 0)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('0001-01', 1), '!NULL'), 'dates.text.format_year_month(''0001-01'', 1)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''0001-01'', 1)', '番号まで',
    sys.odcivarchar2list('0001-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('0001-01', 2), '!NULL'), 'dates.text.format_year_month(''0001-01'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''0001-01'', 2)', '番号まで',
    sys.odcivarchar2list('0001-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('0001-01', 3), '!NULL'), 'dates.text.format_year_month(''0001-01'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''0001-01'', 3)', '番号まで',
    sys.odcivarchar2list('0001-01')); end;
  begin t.chk('dates_text', '9999年12月', nvl(hikarikit.dates_text_format_year_month('9999-12', 0), '!NULL'), 'dates.text.format_year_month(''9999-12'', 0)', null);
  exception when others then t.err('dates_text', '9999年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''9999-12'', 0)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('9999-12', 1), '!NULL'), 'dates.text.format_year_month(''9999-12'', 1)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''9999-12'', 1)', '番号まで',
    sys.odcivarchar2list('9999-12')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('9999-12', 2), '!NULL'), 'dates.text.format_year_month(''9999-12'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''9999-12'', 2)', '番号まで',
    sys.odcivarchar2list('9999-12')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('9999-12', 3), '!NULL'), 'dates.text.format_year_month(''9999-12'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''9999-12'', 3)', '番号まで',
    sys.odcivarchar2list('9999-12')); end;
  begin t.chk('dates_text', '2026年5月', nvl(hikarikit.dates_text_format_year_month('2026-05', 0), '!NULL'), 'dates.text.format_year_month(''2026-05'', 0)', null);
  exception when others then t.err('dates_text', '2026年5月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-05'', 0)', null); end;
  begin t.chk('dates_text', '令和8年5月', nvl(hikarikit.dates_text_format_year_month('2026-05', 1), '!NULL'), 'dates.text.format_year_month(''2026-05'', 1)', null);
  exception when others then t.err('dates_text', '令和8年5月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-05'', 1)', null); end;
  begin t.chk('dates_text', 'R8.5', nvl(hikarikit.dates_text_format_year_month('2026-05', 2), '!NULL'), 'dates.text.format_year_month(''2026-05'', 2)', null);
  exception when others then t.err('dates_text', 'R8.5', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-05'', 2)', null); end;
  begin t.chk('dates_text', 'R08.05', nvl(hikarikit.dates_text_format_year_month('2026-05', 3), '!NULL'), 'dates.text.format_year_month(''2026-05'', 3)', null);
  exception when others then t.err('dates_text', 'R08.05', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-05'', 3)', null); end;
  begin t.chk('dates_text', '2000年10月', nvl(hikarikit.dates_text_format_year_month('2000-10', 0), '!NULL'), 'dates.text.format_year_month(''2000-10'', 0)', null);
  exception when others then t.err('dates_text', '2000年10月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2000-10'', 0)', null); end;
  begin t.chk('dates_text', '平成12年10月', nvl(hikarikit.dates_text_format_year_month('2000-10', 1), '!NULL'), 'dates.text.format_year_month(''2000-10'', 1)', null);
  exception when others then t.err('dates_text', '平成12年10月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2000-10'', 1)', null); end;
  begin t.chk('dates_text', 'H12.10', nvl(hikarikit.dates_text_format_year_month('2000-10', 2), '!NULL'), 'dates.text.format_year_month(''2000-10'', 2)', null);
  exception when others then t.err('dates_text', 'H12.10', sqlcode, sqlerrm, 'dates.text.format_year_month(''2000-10'', 2)', null); end;
  begin t.chk('dates_text', 'H12.10', nvl(hikarikit.dates_text_format_year_month('2000-10', 3), '!NULL'), 'dates.text.format_year_month(''2000-10'', 3)', null);
  exception when others then t.err('dates_text', 'H12.10', sqlcode, sqlerrm, 'dates.text.format_year_month(''2000-10'', 3)', null); end;
  begin t.chk('dates_text', '1988年12月', nvl(hikarikit.dates_text_format_year_month('1988-12', 0), '!NULL'), 'dates.text.format_year_month(''1988-12'', 0)', null);
  exception when others then t.err('dates_text', '1988年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1988-12'', 0)', null); end;
  begin t.chk('dates_text', '昭和63年12月', nvl(hikarikit.dates_text_format_year_month('1988-12', 1), '!NULL'), 'dates.text.format_year_month(''1988-12'', 1)', null);
  exception when others then t.err('dates_text', '昭和63年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1988-12'', 1)', null); end;
  begin t.chk('dates_text', 'S63.12', nvl(hikarikit.dates_text_format_year_month('1988-12', 2), '!NULL'), 'dates.text.format_year_month(''1988-12'', 2)', null);
  exception when others then t.err('dates_text', 'S63.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''1988-12'', 2)', null); end;
  begin t.chk('dates_text', 'S63.12', nvl(hikarikit.dates_text_format_year_month('1988-12', 3), '!NULL'), 'dates.text.format_year_month(''1988-12'', 3)', null);
  exception when others then t.err('dates_text', 'S63.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''1988-12'', 3)', null); end;
  begin t.chk('dates_text', '2019年12月', nvl(hikarikit.dates_text_format_year_month('2019-12', 0), '!NULL'), 'dates.text.format_year_month(''2019-12'', 0)', null);
  exception when others then t.err('dates_text', '2019年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-12'', 0)', null); end;
  begin t.chk('dates_text', '令和元年12月', nvl(hikarikit.dates_text_format_year_month('2019-12', 1), '!NULL'), 'dates.text.format_year_month(''2019-12'', 1)', null);
  exception when others then t.err('dates_text', '令和元年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-12'', 1)', null); end;
  begin t.chk('dates_text', 'R1.12', nvl(hikarikit.dates_text_format_year_month('2019-12', 2), '!NULL'), 'dates.text.format_year_month(''2019-12'', 2)', null);
  exception when others then t.err('dates_text', 'R1.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-12'', 2)', null); end;
  begin t.chk('dates_text', 'R01.12', nvl(hikarikit.dates_text_format_year_month('2019-12', 3), '!NULL'), 'dates.text.format_year_month(''2019-12'', 3)', null);
  exception when others then t.err('dates_text', 'R01.12', sqlcode, sqlerrm, 'dates.text.format_year_month(''2019-12'', 3)', null); end;
  begin t.chk('dates_text', '1868年1月', nvl(hikarikit.dates_text_format_year_month('1868-01', 0), '!NULL'), 'dates.text.format_year_month(''1868-01'', 0)', null);
  exception when others then t.err('dates_text', '1868年1月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1868-01'', 0)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1868-01', 1), '!NULL'), 'dates.text.format_year_month(''1868-01'', 1)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1868-01'', 1)', '番号まで',
    sys.odcivarchar2list('1868-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1868-01', 2), '!NULL'), 'dates.text.format_year_month(''1868-01'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1868-01'', 2)', '番号まで',
    sys.odcivarchar2list('1868-01')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1868-01', 3), '!NULL'), 'dates.text.format_year_month(''1868-01'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1868-01'', 3)', '番号まで',
    sys.odcivarchar2list('1868-01')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0001]', nvl(hikarikit.dates_text_format_year_month('2026-12', 4), '!NULL'), 'dates.text.format_year_month(''2026-12'', 4)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0001]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-12'', 4)', '番号まで',
    sys.odcivarchar2list('2026-12')); end;
  begin t.chk('dates_text', '!INVALID[HK-COM-0001]', nvl(hikarikit.dates_text_format_year_month('2026-12', -1), '!NULL'), 'dates.text.format_year_month(''2026-12'', -1)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-COM-0001]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-12'', -1)', '番号まで',
    sys.odcivarchar2list('2026-12')); end;
end;
/
begin
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_format_year_month('2026-13', 0), '!NULL'), 'dates.text.format_year_month(''2026-13'', 0)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-13'', 0)', '番号まで',
    sys.odcivarchar2list('2026-13')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0003]', nvl(hikarikit.dates_text_format_year_month('2026-00', 1), '!NULL'), 'dates.text.format_year_month(''2026-00'', 1)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-00'', 1)', '番号まで',
    sys.odcivarchar2list('2026-00')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0002]', nvl(hikarikit.dates_text_format_year_month('2026-1', 0), '!NULL'), 'dates.text.format_year_month(''2026-1'', 0)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0002]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-1'', 0)', '番号まで',
    sys.odcivarchar2list('2026-1')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0002]', nvl(hikarikit.dates_text_format_year_month('26-12', 0), '!NULL'), 'dates.text.format_year_month(''26-12'', 0)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0002]', sqlcode, sqlerrm, 'dates.text.format_year_month(''26-12'', 0)', '番号まで',
    sys.odcivarchar2list('26-12')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0002]', nvl(hikarikit.dates_text_format_year_month('0000-12', 0), '!NULL'), 'dates.text.format_year_month(''0000-12'', 0)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0002]', sqlcode, sqlerrm, 'dates.text.format_year_month(''0000-12'', 0)', '番号まで',
    sys.odcivarchar2list('0000-12')); end;
  begin t.chk('dates_text', '!INVALID', nvl(hikarikit.dates_text_format_year_month('', 0), '!NULL'), 'dates.text.format_year_month('''', 0)', '種類だけ（空文字を渡す件。Oracle は空文字を NULL とみなす。説明書のとおり）');
  exception when others then t.err('dates_text', '!INVALID', sqlcode, sqlerrm, 'dates.text.format_year_month('''', 0)', '種類だけ（空文字を渡す件。Oracle は空文字を NULL とみなす。説明書のとおり）'); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0002]', nvl(hikarikit.dates_text_format_year_month('2026/12', 0), '!NULL'), 'dates.text.format_year_month(''2026/12'', 0)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0002]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026/12'', 0)', '番号まで',
    sys.odcivarchar2list('2026/12')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0002]', nvl(hikarikit.dates_text_format_year_month('2026-12-01', 0), '!NULL'), 'dates.text.format_year_month(''2026-12-01'', 0)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0002]', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-12-01'', 0)', '番号まで',
    sys.odcivarchar2list('2026-12-01')); end;
  begin t.chk('dates_text', '!INVALID[HK-CALC-0002]', nvl(hikarikit.dates_text_format_year_month('２０２６-12', 0), '!NULL'), 'dates.text.format_year_month(''２０２６-12'', 0)', '番号まで');
  exception when others then t.err('dates_text', '!INVALID[HK-CALC-0002]', sqlcode, sqlerrm, 'dates.text.format_year_month(''２０２６-12'', 0)', '番号まで',
    sys.odcivarchar2list('２０２６-12')); end;
  begin t.chk('dates_text', '1868年9月', nvl(hikarikit.dates_text_format_year_month('1868-09', 0), '!NULL'), 'dates.text.format_year_month(''1868-09'', 0)', null);
  exception when others then t.err('dates_text', '1868年9月', sqlcode, sqlerrm, 'dates.text.format_year_month(''1868-09'', 0)', null); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1868-09', 1), '!NULL'), 'dates.text.format_year_month(''1868-09'', 1)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1868-09'', 1)', '番号まで',
    sys.odcivarchar2list('1868-09')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1868-09', 2), '!NULL'), 'dates.text.format_year_month(''1868-09'', 2)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1868-09'', 2)', '番号まで',
    sys.odcivarchar2list('1868-09')); end;
  begin t.chk('dates_text', '!RANGE[HK-DATE-0003]', nvl(hikarikit.dates_text_format_year_month('1868-09', 3), '!NULL'), 'dates.text.format_year_month(''1868-09'', 3)', '番号まで');
  exception when others then t.err('dates_text', '!RANGE[HK-DATE-0003]', sqlcode, sqlerrm, 'dates.text.format_year_month(''1868-09'', 3)', '番号まで',
    sys.odcivarchar2list('1868-09')); end;
  begin t.chk('dates_text', '令和8年12月', nvl(hikarikit.dates_text_format_year_month('2026-12', 1), '!NULL'), 'dates.text.format_year_month(''2026-12'', 1)', null);
  exception when others then t.err('dates_text', '令和8年12月', sqlcode, sqlerrm, 'dates.text.format_year_month(''2026-12'', 1)', null); end;
  begin t.chk('errcode', '!INVALID[HK-DTEXT-0002]', nvl(to_char(hikarikit.dates_text_parse_date('R8.1.5(日)'), 'YYYY-MM-DD'), '!NULL'), 'dates.text.parse_date(''R8.1.5(日)'')', '番号まで');
  exception when others then t.err('errcode', '!INVALID[HK-DTEXT-0002]', sqlcode, sqlerrm, 'dates.text.parse_date(''R8.1.5(日)'')', '番号まで',
    sys.odcivarchar2list('R8.1.5(日)')); end;
  begin t.chk('errcode', '!INVALID[HK-DTEXT-0003]', nvl(hikarikit.dates_text_format_date(date '2000-11-08', '"'), '!NULL'), 'dates.text.format_date(''2000-11-08'', ''"'')', '番号まで');
  exception when others then t.err('errcode', '!INVALID[HK-DTEXT-0003]', sqlcode, sqlerrm, 'dates.text.format_date(''2000-11-08'', ''"'')', '番号まで',
    sys.odcivarchar2list('2000-11-08', '08-NOV-00')); end;
end;
/
