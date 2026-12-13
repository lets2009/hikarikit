using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;

namespace MileageTechno.HikariKit.Doitsu
{
    /// <summary>
    /// 2 件の点数。<see cref="Total"/> は 0〜100。項目ごとの点は <see cref="Points"/>（比べなかった項目は null）。
    /// （VB.NET は大文字小文字を区別せず、静的クラス <c>Score</c> と重ならないよう点数の名前は Total。）
    /// </summary>
    public sealed class PairScore : IEquatable<PairScore>
    {
        private readonly int[] _columns;
        private readonly int?[] _points;

        internal PairScore(int total, IList<int> columns, IList<int?> points)
        {
            Total = total;
            _columns = columns.ToArray();
            _points = points.ToArray();
        }

        /// <summary>点数（0〜100 の整数）</summary>
        public int Total { get; }

        /// <summary>spec の fields の順の列の番号</summary>
        public IReadOnlyList<int> Columns
        {
            get { return _columns; }
        }

        /// <summary>spec の fields の順の項目ごとの点（比べなかった項目は null）</summary>
        public IReadOnlyList<int?> Points
        {
            get { return _points; }
        }

        /// <summary>項目ごとの点を <c>列:点</c> を <c>,</c> でつないだ文字列にする（比べなかった項目は <c>列:-</c>）</summary>
        public string Detail()
        {
            return Score.Detail(_columns, _points);
        }

        /// <inheritdoc />
        public bool Equals(PairScore other)
        {
            return other != null && Total == other.Total && _columns.SequenceEqual(other._columns) && _points.SequenceEqual(other._points);
        }

        /// <inheritdoc />
        public override bool Equals(object obj)
        {
            return Equals(obj as PairScore);
        }

        /// <inheritdoc />
        public override int GetHashCode()
        {
            unchecked
            {
                int h = Total;
                foreach (int c in _columns) h = h * 31 + c;
                foreach (int? p in _points) h = h * 31 + (p ?? -1);
                return h;
            }
        }

        /// <summary><c>点数|項目ごとの点</c></summary>
        public override string ToString()
        {
            return Total.ToString(CultureInfo.InvariantCulture) + "|" + Detail();
        }
    }
}
