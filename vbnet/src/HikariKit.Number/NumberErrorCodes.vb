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

    End Module

End Namespace
