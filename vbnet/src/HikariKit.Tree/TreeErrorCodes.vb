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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookTreeCheck As String = "table|HK-TREE-0001=0"
        Friend Const LookTreeHasCycle As String = "table|HK-TREE-0001=0"
        Friend Const LookTreeCycleMembers As String = "table|HK-TREE-0001=0"
        Friend Const LookTreeRoots As String = "table|HK-TREE-0001=0 HK-TREE-0002=0"
        Friend Const LookTreeOrphans As String = "table|HK-TREE-0001=0 HK-TREE-0002=0"
        Friend Const LookTreeChildren As String = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
        Friend Const LookTreeDescendants As String = "table,id,include_self=|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
        Friend Const LookTreeAncestors As String = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
        Friend Const LookTreePath As String = "table,id,sep|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
        Friend Const LookTreeDepth As String = "table,id,base=|HK-COM-0001=2 HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
        Friend Const LookTreeIsLeaf As String = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
        Friend Const LookTreeLeaves As String = "table|HK-TREE-0001=0 HK-TREE-0002=0"
        Friend Const LookTreeSubtreeSize As String = "table,id|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1"
        Friend Const LookTreeIsDescendant As String = "table,id,ancestor|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2"
        Friend Const LookTreeLowestCommonAncestor As String = "table,id,other|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2"
        Friend Const LookTreeWouldCycle As String = "table,id,new_parent|HK-TREE-0001=0 HK-TREE-0002=0 HK-TREE-0003=0.1.2"
        Friend Const LookTreeDfsOrder As String = "table,sort=|HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0"
        Friend Const LookTreeRollup As String = "table,agg=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1 HK-TREE-0001=0 HK-TREE-0002=0"

    End Module

End Namespace
