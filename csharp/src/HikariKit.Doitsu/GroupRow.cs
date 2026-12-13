using System;
using System.Collections.Generic;
using System.Globalization;

namespace MileageTechno.HikariKit.Doitsu
{
    /// <summary>束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。相手が無いときは相手の件番号・点数とも 0。</summary>
    public sealed class GroupRow : IEquatable<GroupRow>
    {
        /// <summary>結果の行を作る</summary>
        public GroupRow(int index, int cluster, int representative, int representativeScore, int partner, int partnerScore)
        {
            Index = index;
            Cluster = cluster;
            Representative = representative;
            RepresentativeScore = representativeScore;
            Partner = partner;
            PartnerScore = partnerScore;
        }

        /// <summary>件番号（1 始まり）</summary>
        public int Index { get; }

        /// <summary>まとまりの番号（まとまりの中で最も小さい件番号）</summary>
        public int Cluster { get; }

        /// <summary>代表の件番号（まとまりの中で最も小さい件番号）</summary>
        public int Representative { get; }

        /// <summary>代表との点数（代表自身は 100）</summary>
        public int RepresentativeScore { get; }

        /// <summary>同じとみなした相手のうち点数が最も高いもの（同点は件番号の小さい方）。無ければ 0</summary>
        public int Partner { get; }

        /// <summary>相手との点数。相手が無ければ 0</summary>
        public int PartnerScore { get; }

        /// <summary>結果の表の 1 行（件番号・まとまりの番号・代表の件番号・代表との点数・相手の件番号・その点数）</summary>
        public IReadOnlyList<string> ToList()
        {
            return new[]
            {
                Index.ToString(CultureInfo.InvariantCulture),
                Cluster.ToString(CultureInfo.InvariantCulture),
                Representative.ToString(CultureInfo.InvariantCulture),
                RepresentativeScore.ToString(CultureInfo.InvariantCulture),
                Partner.ToString(CultureInfo.InvariantCulture),
                PartnerScore.ToString(CultureInfo.InvariantCulture),
            };
        }

        /// <inheritdoc />
        public bool Equals(GroupRow other)
        {
            return other != null && Index == other.Index && Cluster == other.Cluster && Representative == other.Representative
                && RepresentativeScore == other.RepresentativeScore && Partner == other.Partner && PartnerScore == other.PartnerScore;
        }

        /// <inheritdoc />
        public override bool Equals(object obj)
        {
            return Equals(obj as GroupRow);
        }

        /// <inheritdoc />
        public override int GetHashCode()
        {
            unchecked
            {
                int h = Index;
                h = h * 31 + Cluster;
                h = h * 31 + Representative;
                h = h * 31 + RepresentativeScore;
                h = h * 31 + Partner;
                return h * 31 + PartnerScore;
            }
        }

        /// <inheritdoc />
        public override string ToString()
        {
            return "GroupRow(" + string.Join(", ", ToList()) + ")";
        }
    }
}
