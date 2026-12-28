Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Doitsu

    ''' <summary>同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module DoitsuErrorCodes

        ''' <summary>spec の書き方が不正です</summary>
        Public Const SpecSyntax As String = "HK-DOITSU-0001"

        ''' <summary>spec の名前が不正です</summary>
        Public Const BadSpecName As String = "HK-DOITSU-0002"

        ''' <summary>spec に fields がありません</summary>
        Public Const MissingFields As String = "HK-DOITSU-0003"

        ''' <summary>fields の書き方が不正です</summary>
        Public Const BadFields As String = "HK-DOITSU-0004"

        ''' <summary>fields が多すぎます</summary>
        Public Const TooManyFields As String = "HK-DOITSU-0005"

        ''' <summary>threshold が 1〜100 の外です</summary>
        Public Const BadThreshold As String = "HK-DOITSU-0006"

        ''' <summary>block の書き方が不正です</summary>
        Public Const BadBlock As String = "HK-DOITSU-0007"

        ''' <summary>block が多すぎます</summary>
        Public Const TooManyBlocks As String = "HK-DOITSU-0008"

        ''' <summary>max_pairs が 1〜10000000 の外です</summary>
        Public Const BadMaxPairs As String = "HK-DOITSU-0009"

        ''' <summary>比べる組の数が上限を超えています</summary>
        Public Const TooManyPairs As String = "HK-DOITSU-0010"

        ''' <summary>列の番号が表の幅を超えています</summary>
        Public Const ColumnBeyondWidth As String = "HK-DOITSU-0011"

    End Module

End Namespace
