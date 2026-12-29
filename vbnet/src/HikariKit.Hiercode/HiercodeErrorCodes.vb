Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Hiercode

    ''' <summary>階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module HiercodeErrorCodes

        ''' <summary>段の桁数の指定が不正です</summary>
        Public Const BadWidths As String = "HK-HCODE-0001"

        ''' <summary>区切り文字の指定が不正です</summary>
        Public Const BadSep As String = "HK-HCODE-0002"

        ''' <summary>使う文字の指定が不正です</summary>
        Public Const BadChars As String = "HK-HCODE-0003"

        ''' <summary>コードが空です</summary>
        Public Const CodeEmpty As String = "HK-HCODE-0004"

        ''' <summary>コードの長さが不正です</summary>
        Public Const BadCodeLength As String = "HK-HCODE-0005"

        ''' <summary>段の数が不正です</summary>
        Public Const BadLevelCount As String = "HK-HCODE-0006"

        ''' <summary>段の書き方が不正です</summary>
        Public Const BadSegment As String = "HK-HCODE-0007"

        ''' <summary>段が 0 です</summary>
        Public Const ZeroSegment As String = "HK-HCODE-0008"

        ''' <summary>段の数が多すぎます</summary>
        Public Const TooManyLevels As String = "HK-HCODE-0009"

        ''' <summary>段の桁数に入りません</summary>
        Public Const SegmentOverflow As String = "HK-HCODE-0010"

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookCodeValidate As String = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0003=1"
        Friend Const LookCodeLevel As String = "code,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0 HK-HCODE-0007=0"
        Friend Const LookCodeSegments As String = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0"
        Friend Const LookCodeJoin As String = "segments,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0006=0 HK-HCODE-0007=0"
        Friend Const LookCodeParent As String = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0"
        Friend Const LookCodeAncestors As String = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0"
        Friend Const LookCodeIsAncestor As String = "a,b,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-HCODE-0001=2 HK-HCODE-0004=0.1 HK-HCODE-0005=0.1.2 HK-HCODE-0006=1 HK-HCODE-0007=0.1"
        Friend Const LookCodeSort As String = "codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=1 HK-HCODE-0006=0 HK-HCODE-0007=0"
        Friend Const LookCodeToTable As String = "codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0"
        Friend Const LookCodeFromTable As String = "table,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-TREE-0001=0 HK-TREE-0002=0"
        Friend Const LookCodeNextSibling As String = "codes,parent,spec,fill=|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-COM-0001=3 HK-HCODE-0001=2 HK-HCODE-0004=0 HK-HCODE-0005=2 HK-HCODE-0006=0.1 HK-HCODE-0007=0.1"

    End Module

End Namespace
