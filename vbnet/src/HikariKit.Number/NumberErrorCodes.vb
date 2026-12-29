Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Number

    ''' <summary>番号のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module NumberErrorCodes

        ''' <summary>検査用数字の元の桁が不正です</summary>
        Public Const BadDigits As String = "HK-NUM-0001"

        ''' <summary>GTIN の桁数が不正です</summary>
        Public Const BadGtinLength As String = "HK-NUM-0002"

        ''' <summary>公的コードの元の桁が不正です</summary>
        Public Const BadPublicCodeBody As String = "HK-NUM-0003"

        ''' <summary>電話番号として整形できません</summary>
        Public Const CannotFormatPhone As String = "HK-NUM-0004"

        ''' <summary>郵便番号として整形できません</summary>
        Public Const CannotFormatPostal As String = "HK-NUM-0005"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookCheckDigitsMyNumberCheckDigit As String = "body|HK-NUM-0001=0"
        Friend Const LookCheckDigitsCorporateNumberCheckDigit As String = "body|HK-NUM-0001=0"
        Friend Const LookCheckDigitsGtinCheckDigit As String = "body|HK-NUM-0001=0 HK-NUM-0002=0"
        Friend Const LookCheckDigitsLuhnCheckDigit As String = "body|HK-NUM-0001=0"
        Friend Const LookPhoneNumbersFormatPhone As String = "input|HK-NUM-0004=0"
        Friend Const LookPhoneNumbersFormatPostalCode As String = "input|HK-NUM-0005=0"
        Friend Const LookPublicCodesLocalGovernmentCodeCheckDigit As String = "body|HK-NUM-0003=0"
        Friend Const LookPublicCodesSchoolCodeCheckDigit As String = "body|HK-NUM-0003=0"
        Friend Const LookPublicCodesInsurerNumberCheckDigit As String = "body|HK-NUM-0003=0"

    End Module

End Namespace
