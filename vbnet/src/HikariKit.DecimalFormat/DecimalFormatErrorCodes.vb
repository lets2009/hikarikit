Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.DecimalFormat

    ''' <summary>10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module DecimalFormatErrorCodes

        ''' <summary>桁数が 1〜18 の外です</summary>
        Public Const BadDigitCount As String = "HK-DEC-0001"

        ''' <summary>値が桁数に入りません</summary>
        Public Const DigitsOverflow As String = "HK-DEC-0002"

        ''' <summary>データが空です</summary>
        Public Const EmptyData As String = "HK-DEC-0003"

        ''' <summary>桁の部分が読めません</summary>
        Public Const BadDigitByte As String = "HK-DEC-0004"

        ''' <summary>符号が読めません</summary>
        Public Const BadSign As String = "HK-DEC-0005"

        ''' <summary>バイト数が多すぎます</summary>
        Public Const TooManyBytes As String = "HK-DEC-0006"

        ''' <summary>18 桁を超えます</summary>
        Public Const ValueTooManyDigits As String = "HK-DEC-0007"

        ''' <summary>バイト数が桁数と合いません</summary>
        Public Const ByteLengthMismatch As String = "HK-DEC-0008"

        ''' <summary>値が PICTURE の桁数に収まりません</summary>
        Public Const PictureOverflow As String = "HK-DEC-0009"

    End Module

End Namespace
