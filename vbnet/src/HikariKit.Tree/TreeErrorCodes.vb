Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Tree

    ''' <summary>階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module TreeErrorCodes

        ''' <summary>行の形が不正です</summary>
        Public Const BadRow As String = "HK-TREE-0001"

        ''' <summary>id の重複か循環があります</summary>
        Public Const DupOrCycle As String = "HK-TREE-0002"

        ''' <summary>表に無い id です</summary>
        Public Const UnknownId As String = "HK-TREE-0003"

        ''' <summary>番号が長すぎます</summary>
        Public Const OutlineTooLong As String = "HK-TREE-0004"

    End Module

End Namespace
