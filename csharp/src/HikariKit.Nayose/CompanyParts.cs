namespace MileageTechno.HikariKit.Nayose
{
    /// <summary><see cref="Nayose.CompanyParts(string)"/> の結果：法人格の種類（番号）・位置・本体。</summary>
    public sealed class CompanyParts
    {
        /// <summary>位置：法人格が無い</summary>
        public const int PositionNone = 0;
        /// <summary>位置：名前の前（株式会社サンプル）</summary>
        public const int PositionFront = 1;
        /// <summary>位置：名前の後ろ（サンプル株式会社）</summary>
        public const int PositionBack = 2;

        internal CompanyParts(int type, int position, string body)
        {
            Type = type;
            Position = position;
            Body = body;
        }

        /// <summary>法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし</summary>
        public int Type { get; }

        /// <summary>0 なし、1 前、2 後</summary>
        public int Position { get; }

        /// <summary>法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形）</summary>
        public string Body { get; }
    }
}
