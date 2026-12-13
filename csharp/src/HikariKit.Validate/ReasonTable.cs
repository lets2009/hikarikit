using System.Collections.Generic;
using System.Globalization;

namespace MileageTechno.HikariKit.Validate
{
    /// <summary>検査の理由の番号と日本語（Python の <c>REASONS</c>）</summary>
    internal static class ReasonTable
    {
        private static readonly Dictionary<int, string> Table = new Dictionary<int, string>
        {
            { 101, "必須項目が空です" },
            { 111, "整数ではありません" },
            { 112, "小数の形（桁数・小数点以下の桁数）が違います" },
            { 113, "日付として読めません" },
            { 114, "時刻として読めません" },
            { 115, "年月として読めません" },
            { 116, "真偽の値として読めません" },
            { 117, "郵便番号の形ではありません" },
            { 118, "電話番号として読めません" },
            { 119, "メールアドレスの形ではありません" },
            { 120, "使えない文字が含まれています" },
            { 121, "CP932 で表せない文字が含まれています" },
            { 131, "個人番号として正しくありません" },
            { 132, "法人番号として正しくありません" },
            { 133, "適格請求書発行事業者の登録番号として正しくありません" },
            { 134, "GTIN（JAN）として正しくありません" },
            { 135, "検査数字（Luhn）が合いません" },
            { 141, "長すぎます" },
            { 142, "短すぎます" },
            { 143, "長さが決まりと違います" },
            { 151, "最小値より小さいです" },
            { 152, "最大値より大きいです" },
            { 153, "日付が早すぎます" },
            { 154, "日付が遅すぎます" },
            { 161, "形式（マスク）に合いません" },
            { 162, "先頭が決まりと違います" },
            { 163, "末尾が決まりと違います" },
            { 171, "選べる値にありません" },
            { 172, "使えない値です" },
            { 181, "前の列が後の列より大きいです" },
            { 182, "前の列が後の列以上です" },
            { 183, "2 つの列が同じではありません" },
            { 184, "2 つの列が同じです" },
            { 185, "値を比べられません" },
            { 186, "合計が各列の和と合いません" },
            { 187, "合計が積と合いません" },
            { 188, "条件の列が決まった値のとき、必須の列が空です" },
            { 189, "どの列も空です（どれか 1 つは必要）" },
            { 191, "参照先にありません" },
            { 201, "合計が明細の和と合いません" },
            { 202, "明細に対応する合計がありません" },
            { 203, "金額として読めません" },
        };

        /// <summary>理由の日本語（番号が無ければ null）</summary>
        public static string Find(int code)
        {
            string s;
            return Table.TryGetValue(code, out s) ? s : null;
        }

        /// <summary>理由の日本語（番号が無ければ内部の誤り）</summary>
        public static string Get(int code)
        {
            return Table[code];
        }

        /// <summary>番号の昇順</summary>
        public static List<int> Codes()
        {
            var l = new List<int>(Table.Keys);
            l.Sort();
            return l;
        }

        /// <summary>番号を文字にする</summary>
        public static string Str(int n)
        {
            return n.ToString(CultureInfo.InvariantCulture);
        }
    }
}
