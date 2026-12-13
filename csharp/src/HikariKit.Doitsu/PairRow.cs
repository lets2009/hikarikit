using System;
using System.Collections.Generic;
using System.Globalization;

namespace MileageTechno.HikariKit.Doitsu
{
    /// <summary>しきい値以上だった組。<see cref="A"/> &lt; <see cref="B"/>（件番号。1 始まり）。</summary>
    public sealed class PairRow : IEquatable<PairRow>
    {
        /// <summary>結果の行を作る</summary>
        public PairRow(int a, int b, int score, string detail)
        {
            A = a;
            B = b;
            Score = score;
            Detail = detail;
        }

        /// <summary>1 件目の件番号</summary>
        public int A { get; }

        /// <summary>2 件目の件番号</summary>
        public int B { get; }

        /// <summary>点数（0〜100）</summary>
        public int Score { get; }

        /// <summary>項目ごとの点（<c>列:点</c> を <c>,</c> でつないだもの。比べなかった項目は <c>列:-</c>）</summary>
        public string Detail { get; }

        /// <summary>結果の表の 1 行（件番号 A・件番号 B・点数・項目ごとの点）</summary>
        public IReadOnlyList<string> ToList()
        {
            return new[]
            {
                A.ToString(CultureInfo.InvariantCulture),
                B.ToString(CultureInfo.InvariantCulture),
                Score.ToString(CultureInfo.InvariantCulture),
                Detail,
            };
        }

        /// <inheritdoc />
        public bool Equals(PairRow other)
        {
            return other != null && A == other.A && B == other.B && Score == other.Score && Detail == other.Detail;
        }

        /// <inheritdoc />
        public override bool Equals(object obj)
        {
            return Equals(obj as PairRow);
        }

        /// <inheritdoc />
        public override int GetHashCode()
        {
            unchecked
            {
                int h = A;
                h = h * 31 + B;
                h = h * 31 + Score;
                return h * 31 + (Detail ?? "").GetHashCode();
            }
        }

        /// <inheritdoc />
        public override string ToString()
        {
            return "PairRow(" + A + ", " + B + ", " + Score + ", " + Detail + ")";
        }
    }
}
