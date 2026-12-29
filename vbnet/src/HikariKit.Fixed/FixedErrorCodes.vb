Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Fixed

    ''' <summary>固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module FixedErrorCodes

        ''' <summary>CP932 に無い文字があります</summary>
        Public Const CharNotInCp932 As String = "HK-FIXED-0001"

        ''' <summary>幅が小さすぎます</summary>
        Public Const BadWidth As String = "HK-FIXED-0002"

        ''' <summary>幅が大きすぎます</summary>
        Public Const WidthTooLarge As String = "HK-FIXED-0003"

        ''' <summary>埋め文字が 1 文字ではありません</summary>
        Public Const BadFillLength As String = "HK-FIXED-0004"

        ''' <summary>埋め文字が CP932 に無い文字です</summary>
        Public Const FillNotInCp932 As String = "HK-FIXED-0005"

        ''' <summary>値が幅・項目の長さを超えています</summary>
        Public Const ValueTooLong As String = "HK-FIXED-0006"

        ''' <summary>数の桁があふれます</summary>
        Public Const DigitsOverflow As String = "HK-FIXED-0007"

        ''' <summary>負の数は書けません</summary>
        Public Const NegativeNotAllowed As String = "HK-FIXED-0008"

        ''' <summary>項目の定義が空です</summary>
        Public Const SpecEmpty As String = "HK-FIXED-0009"

        ''' <summary>項目が多すぎます</summary>
        Public Const TooManyFields As String = "HK-FIXED-0010"

        ''' <summary>項目の定義が不正です</summary>
        Public Const BadFieldDefinition As String = "HK-FIXED-0011"

        ''' <summary>レコードが長すぎます</summary>
        Public Const RecordTooLong As String = "HK-FIXED-0012"

        ''' <summary>CP932 として読めません</summary>
        Public Const BadCp932Bytes As String = "HK-FIXED-0013"

        ''' <summary>項目の中身が種類と合いません</summary>
        Public Const FieldKindMismatch As String = "HK-FIXED-0014"

        ''' <summary>数字の項目が数字ではありません</summary>
        Public Const NotANumber As String = "HK-FIXED-0015"

        ''' <summary>レコードの長さが定義と違います</summary>
        Public Const RecordLengthMismatch As String = "HK-FIXED-0016"

        ''' <summary>値が項目の種類に合いません</summary>
        Public Const ValueKindMismatch As String = "HK-FIXED-0017"

        ''' <summary>数字の項目の値が数字ではありません</summary>
        Public Const ValueNotANumber As String = "HK-FIXED-0018"

        ''' <summary>項目の名前が定義と合いません</summary>
        Public Const FieldNameMismatch As String = "HK-FIXED-0019"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookWidthByteLength As String = "input,other=|HK-COM-0001=1 HK-FIXED-0001=0"
        Friend Const LookWidthFits As String = "input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1"
        Friend Const LookWidthTruncate As String = "input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1"
        Friend Const LookPadLjust As String = "input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2"
        Friend Const LookPadRjust As String = "input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2"
        Friend Const LookPadZeroPad As String = "n,width,sign=|HK-COM-0001=2 HK-COM-0005=0.1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0007=0 HK-FIXED-0008=0"
        Friend Const LookRecordRecordLength As String = "spec|HK-FIXED-0009=0 HK-FIXED-0011=0"
        Friend Const LookRecordSplit As String = "line,spec|HK-FIXED-0001=0 HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0015=0 HK-FIXED-0016=0"
        Friend Const LookRecordSplitHex As String = "data,spec|HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0013=0 HK-FIXED-0015=0 HK-FIXED-0016=0"
        Friend Const LookRecordJoinHex As String = "spec,fields|HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1"
        Friend Const LookRecordJoin As String = "spec,fields|HK-FIXED-0006=1 HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1"

    End Module

End Namespace
