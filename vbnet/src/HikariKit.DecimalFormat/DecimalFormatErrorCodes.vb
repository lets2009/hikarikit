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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookPackedEncode As String = "value,digits=,signed=,positive_sign=,overflow=|HK-COM-0001=3.4 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
        Friend Const LookPackedDecode As String = "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0"
        Friend Const LookPackedIsValid As String = "data,style=,signed=|HK-COM-0001=1"
        Friend Const LookZonedEncode As String = "value,digits=,signed=,style=,positive_sign=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
        Friend Const LookZonedDecode As String = "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0"
        Friend Const LookZonedIsValid As String = "data,style=,signed=|HK-COM-0001=1"
        Friend Const LookBinarySize As String = "digits=,table=|HK-COM-0001=1 HK-DEC-0001=0"
        Friend Const LookBinaryEncode As String = "value,digits=,signed=,endian=,table=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
        Friend Const LookBinaryDecode As String = "data,digits=,signed=,endian=,table=,check=|HK-COM-0001=3.4 HK-DEC-0001=1 HK-DEC-0008=0"

    End Module

End Namespace
