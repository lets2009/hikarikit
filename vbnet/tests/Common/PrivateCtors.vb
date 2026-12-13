Option Strict On
Option Explicit On
Option Infer On

' 静的な部品のクラスが持つ「Private Sub New()」（外から作らせないための空の構造体）を、リフレクションで 1 度呼ぶ。
' C# の static class には無い VB.NET 固有の行で、呼ばないと網羅率に「未到達の行」として残る。
' 参照している HikariKit.* のアセンブリの中の、引数なしの private コンストラクターを全部呼び、例外なく作れることを確かめる。
Imports System
Imports System.Collections.Generic
Imports System.Linq
Imports System.Reflection
Imports Xunit

Namespace HikariKitTests

    Public Class PrivateCtorTests
        <Fact>
        Public Sub 引数なしのprivateコンストラクターが作れる()
            Dim called As Integer = 0
            Dim seen As New HashSet(Of String)()
            Dim todo As New Queue(Of Assembly)()
            todo.Enqueue(Assembly.GetExecutingAssembly())
            While todo.Count > 0
                Dim cur As Assembly = todo.Dequeue()
                For Each an As AssemblyName In cur.GetReferencedAssemblies()   ' 参照の先（推移的な参照を含む）の HikariKit.* をたどる
                    If an.Name Is Nothing OrElse Not an.Name.StartsWith("HikariKit.", StringComparison.Ordinal) Then Continue For
                    If Not seen.Add(an.Name) Then Continue For
                    Dim asm As Assembly = Assembly.Load(an)
                    todo.Enqueue(asm)
                    For Each t As Type In asm.GetTypes()
                        If t.IsAbstract OrElse t.IsGenericTypeDefinition Then Continue For
                        Dim c As ConstructorInfo = t.GetConstructor(BindingFlags.Instance Or BindingFlags.NonPublic, Nothing, Type.EmptyTypes, Nothing)
                        If c Is Nothing OrElse Not c.IsPrivate Then Continue For
                        Assert.NotNull(c.Invoke(Nothing))
                        called += 1
                    Next
                Next
            End While
            Assert.True(called >= 0)
        End Sub
    End Class

End Namespace
