using System;
using System.Collections.Generic;
using System.Globalization;

namespace MileageTechno.HikariKit.Tsugo
{
    /// <summary>
    /// 突合の結果の 1 行（VB.NET は大文字小文字を区別しないので、定数の LEFT・RIGHT と重ならないよう件番号の名前は LeftIndex・RightIndex）。状態（<see cref="MATCH"/> など）、左・右の件番号（1 始まり。無い側は 0）、
    /// 違った比べる項目の番号（<c>,</c> でつないだもの。無ければ空）。
    /// </summary>
    public sealed class MatchRow : IEquatable<MatchRow>
    {
        /// <summary>キーが合い、比べる項目もすべて一致</summary>
        public const string MATCH = "MATCH";

        /// <summary>キーは合うが比べる項目のどれかが違う</summary>
        public const string DIFF = "DIFF";

        /// <summary>左にだけある</summary>
        public const string LEFT = "LEFT";

        /// <summary>右にだけある</summary>
        public const string RIGHT = "RIGHT";

        /// <summary>比べる項目が読めない、またはキーが空</summary>
        public const string BAD = "BAD";

        /// <summary>結果の行を作る</summary>
        public MatchRow(string status, int left, int right, string columns)
        {
            Status = status;
            LeftIndex = left;
            RightIndex = right;
            Columns = columns;
        }

        /// <summary>状態（MATCH・DIFF・LEFT・RIGHT・BAD）</summary>
        public string Status { get; }

        /// <summary>左の件番号（1 始まり。無ければ 0）</summary>
        public int LeftIndex { get; }

        /// <summary>右の件番号（1 始まり。無ければ 0）</summary>
        public int RightIndex { get; }

        /// <summary>違った項目の番号（, でつないだもの。無ければ空）</summary>
        public string Columns { get; }

        /// <summary>結果の表の 1 行（状態・左の件番号・右の件番号・違った列）</summary>
        public IReadOnlyList<string> ToList()
        {
            return new[]
            {
                Status,
                LeftIndex.ToString(CultureInfo.InvariantCulture),
                RightIndex.ToString(CultureInfo.InvariantCulture),
                Columns,
            };
        }

        /// <inheritdoc />
        public bool Equals(MatchRow other)
        {
            return other != null && Status == other.Status && LeftIndex == other.LeftIndex && RightIndex == other.RightIndex && Columns == other.Columns;
        }

        /// <inheritdoc />
        public override bool Equals(object obj)
        {
            return Equals(obj as MatchRow);
        }

        /// <inheritdoc />
        public override int GetHashCode()
        {
            unchecked
            {
                int h = (Status ?? "").GetHashCode();
                h = h * 31 + LeftIndex;
                h = h * 31 + RightIndex;
                return h * 31 + (Columns ?? "").GetHashCode();
            }
        }

        /// <inheritdoc />
        public override string ToString()
        {
            return "MatchRow(" + Status + ", " + LeftIndex + ", " + RightIndex + ", " + Columns + ")";
        }
    }
}
