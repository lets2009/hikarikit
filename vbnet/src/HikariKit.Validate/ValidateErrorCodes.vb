Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Validate

    ''' <summary>入力の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module ValidateErrorCodes

        ''' <summary>マスクの指定が不正です</summary>
        Public Const BadMask As String = "HK-VALID-0001"

        ''' <summary>DECIMAL の桁数の指定が不正です</summary>
        Public Const BadDecimalSpec As String = "HK-VALID-0002"

        ''' <summary>文字の種類の指定が不正です</summary>
        Public Const BadCharsetClasses As String = "HK-VALID-0003"

        ''' <summary>検査の種類がありません</summary>
        Public Const UnknownRule As String = "HK-VALID-0004"

        ''' <summary>検査の引数が不正です</summary>
        Public Const BadRuleParam As String = "HK-VALID-0005"

        ''' <summary>規則の行が多すぎます</summary>
        Public Const TooManyRules As String = "HK-VALID-0006"

        ''' <summary>規則の行の形が不正です</summary>
        Public Const BadRuleRow As String = "HK-VALID-0007"

        ''' <summary>キーの列の指定が不正です</summary>
        Public Const BadKeyColumns As String = "HK-VALID-0008"

        ''' <summary>キーの列の数が合いません</summary>
        Public Const KeyColumnCountMismatch As String = "HK-VALID-0009"

        ''' <summary>誤りの一覧の番号が数字ではありません</summary>
        Public Const BadErrorList As String = "HK-VALID-0010"

        ''' <summary>合計の突き合わせの列の指定が不正です</summary>
        Public Const BadSumColumn As String = "HK-VALID-0011"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookValueIsDecimal As String = "text,precision=,scale=|HK-VALID-0002=1.2"
        Friend Const LookValueIsDate As String = "text,mode=|HK-COM-0001=1"
        Friend Const LookValueIsTime As String = "text,mode=|HK-COM-0001=1"
        Friend Const LookValueIsPostal As String = "text,mode=|HK-COM-0001=1"
        Friend Const LookValueIsEmail As String = "text,mode=|HK-COM-0001=1"
        Friend Const LookValueIsCharset As String = "text,classes=|HK-VALID-0003=1"
        Friend Const LookValueMatchesMask As String = "text,mask|HK-VALID-0001=1"
        Friend Const LookValueCompareDecimal As String = "a,b|HK-MIG-0005=0.1 HK-MIG-0007=0.1"
        Friend Const LookRuleCheckValue As String = "text,kind,params|HK-MIG-0005=2 HK-MIG-0007=2 HK-VALID-0004=1 HK-VALID-0005=2"
        Friend Const LookRuleCheckRules As String = "rules|HK-VALID-0004=0 HK-VALID-0005=0 HK-VALID-0007=0"
        Friend Const LookTableCheck As String = "table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0004=1 HK-VALID-0005=1 HK-VALID-0007=1"
        Friend Const LookTableSummary As String = "errors|HK-VALID-0010=0"
        Friend Const LookTableFindDuplicates As String = "table,keys,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0008=1"
        Friend Const LookTableCheckRef As String = "table,cols,ref,refcols,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-VALID-0008=1.3"
        Friend Const LookTableCheckRows As String = "table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0007=1"
        Friend Const LookTableCheckSum As String = "detail,totals,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-VALID-0011=2"

    End Module

End Namespace
