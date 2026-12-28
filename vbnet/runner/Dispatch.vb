Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Text

Namespace HikariKitRunner

    ''' <summary>
    ''' 1 行の処理（関数の呼び出し・引数の読み取り・エラーの表記）。Program.vb の LoadFunctions（関数の登録）と Main から分けた。
    ''' テストも、この Dispatch.vb と Values.vb と各モジュールの Runner*.vb を取り込んで正解表を照合する。
    ''' </summary>
    Friend Module Dispatch

        Private Const Version As String = "1.0.0"

        ''' <summary>拡充の新しいモジュール（docs/porting-guide-4.md）の関数 id の頭。long の引数の −2^63 を !INVALID にする（docs/boundary-rules.md §3.1）</summary>
        Private ReadOnly ExpansionPrefixes As String() = New String() {
            "time.", "dates.terms.", "kintai.", "encoding.", "text_check.", "fixed.", "csv.", "numtext.", "allocate.", "kinshu.",
            "decimal_format.", "units.", "migrate.", "codemap.", "reconcile_totals.", "delta.", "validate.", "stats.", "ranking.",
            "aggregate.", "ratio.", "tree.", "bom.", "hiercode.", "report.", "chihouzei.", "kokuho.", "fukushi.", "gyousei.",
            "shuunou.", "koumuin_kyuyo.", "koumuin_teate.", "kimatsu_kinben.", "kyousai.", "taishoku_teate.", "tokubetsushoku.",
            "shaho.", "zaiko.", "kessai.", "tsuhan.", "yoyaku.", "compound."}

        Private Function IsExpansion(id As String) As Boolean
            For Each p As String In ExpansionPrefixes
                If id.StartsWith(p, StringComparison.Ordinal) Then Return True
            Next
            Return False
        End Function

        Private Function OneLine(s As String) As String
            Return s.Replace(ChrW(9), " ").Replace(ChrW(13), " ").Replace(ChrW(10), " ")
        End Function

        ''' <summary>例外 → エラーの表記（HikariKit*Exception の Kind・Record/Field・Index から作る）</summary>
        Private Function ErrorCode(e As Exception) As String
            Dim re As RunErr = TryCast(e, RunErr)
            If re IsNot Nothing Then Return re.Code
            Dim ty As Type = e.GetType()
            Dim kind As Object = ty.GetProperty("Kind")?.GetValue(e)
            If kind IsNot Nothing AndAlso kind.GetType().IsEnum Then
                ' 会社のカレンダーの定義の誤り・拡充のモジュールの誤り: !INVALID@場所（場所が無ければ !INVALID）
                Dim code As String = "!" & kind.ToString().ToUpperInvariant()
                Dim whereValue As Object = ty.GetProperty("Where")?.GetValue(e)
                If whereValue IsNot Nothing Then code &= "@" & Convert.ToString(whereValue, CultureInfo.InvariantCulture)
                Return code
            End If
            Dim rec As Object = ty.GetProperty("Record")?.GetValue(e)
            Dim fld As Object = ty.GetProperty("Field")?.GetValue(e)
            If rec IsNot Nothing AndAlso fld IsNot Nothing Then
                Return "!INVALID@" & Convert.ToString(rec, CultureInfo.InvariantCulture) & ":" & Convert.ToString(fld, CultureInfo.InvariantCulture)
            End If
            Dim idx As Object = ty.GetProperty("Index")?.GetValue(e)
            If idx IsNot Nothing Then Return "!INVALID@" & Convert.ToString(idx, CultureInfo.InvariantCulture)
            Return "!INVALID"
        End Function

        Private Function IsHikariKitError(e As Exception) As Boolean
            Return TypeOf e Is RunErr OrElse TypeOf e Is ArgumentException OrElse TypeOf e Is FormatException _
                OrElse e.GetType().Name.StartsWith("HikariKit", StringComparison.Ordinal)
        End Function

        ''' <summary>list:string の引数 → List(Of String)</summary>
        Friend Function Strs(o As Object) As List(Of String)
            Return ListArgs.Strings(o)
        End Function


        ''' <summary>table の引数 → List(Of String())</summary>
        Friend Function Tbl(o As Object) As List(Of String())
            Return DirectCast(o, List(Of String()))
        End Function

        ''' <summary>table の戻り値を作る（行を String() にする）</summary>
        Friend Function Rows(rs As IEnumerable(Of IEnumerable(Of String))) As List(Of String())
            Dim r As New List(Of String())()
            For Each x As IEnumerable(Of String) In rs
                r.Add(New List(Of String)(x).ToArray())
            Next
            Return r
        End Function

        ''' <summary>1 行を処理して返す 1 行（改行なし）。Nothing は終了。</summary>
        Friend Function Handle(line As String, funcs As Dictionary(Of String, Entry)) As String
            If line = "!quit" Then Return Nothing
            If line = "!hello" Then
                Return "OK" & vbTab & "hikarikit-runner" & vbTab & "vbnet" & vbTab & Version & vbTab & funcs.Count.ToString(CultureInfo.InvariantCulture)
            End If
            If line = "!list" Then
                Dim ids As New List(Of String)(funcs.Keys)
                ids.Sort(StringComparer.Ordinal)
                Return "OK" & vbTab & String.Join("|", ids)
            End If
            Dim fields As String() = line.Split(ChrW(9))
            Dim fid As String = fields(0)
            Dim ent As Entry = Nothing
            If Not funcs.TryGetValue(fid, ent) Then
                Return "ERR" & vbTab & "!PROTOCOL" & vbTab & OneLine("この実行役にない関数です: " & fid)
            End If
            Dim types As String() = ent.Types
            Dim required As Integer = 0
            For i As Integer = 0 To types.Length - 1
                If Not types(i).EndsWith("?", StringComparison.Ordinal) Then required = i + 1
            Next
            Dim given As Integer = fields.Length - 1
            If given < required OrElse given > types.Length Then
                Return "ERR" & vbTab & "!PROTOCOL" & vbTab & OneLine(String.Format(CultureInfo.InvariantCulture,
                    "引数の数が違います（{0}〜{1} 個。受け取ったのは {2} 個）", required, types.Length, given))
            End If
            Dim args(types.Length - 1) As Object
            Try
                For i As Integer = 0 To types.Length - 1
                    Dim t As String = types(i)
                    Dim optional_ As Boolean = t.EndsWith("?", StringComparison.Ordinal)
                    If optional_ Then t = t.Substring(0, t.Length - 1)
                    If i >= given OrElse fields(i + 1) = NullText Then
                        If Not optional_ Then
                            Throw New ProtocolError((i + 1).ToString(CultureInfo.InvariantCulture) & " 番目の引数は省略できません")
                        End If
                        args(i) = Nothing
                    Else
                        args(i) = ParseValue(t, fields(i + 1))
                    End If
                Next
            Catch e As ProtocolError
                Return "ERR" & vbTab & "!PROTOCOL" & vbTab & OneLine(e.Message)
            Catch e As RunErr
                Return "ERR" & vbTab & OneLine(e.Code) & vbTab & OneLine(e.Message)
            End Try
            If IsExpansion(fid) Then
                For i As Integer = 0 To types.Length - 1
                    If types(i).TrimEnd("?"c) = "long" AndAlso TypeOf args(i) Is Long AndAlso CLng(args(i)) = Long.MinValue Then
                        Return "ERR" & vbTab & "!INVALID" & vbTab & "[HK-COM-0005] 64 ビットの最小値は受けません"
                    End If
                Next
            End If
            Try
                Dim value As Object = ent.Call_(args)
                Return "OK" & vbTab & FormatValue(ent.Ret, value)
            Catch e As ProtocolError
                Return "ERR" & vbTab & "!PROTOCOL" & vbTab & OneLine(e.Message)
            Catch e As OverflowException
                Return "ERR" & vbTab & "!RANGE" & vbTab & OneLine(e.Message)
            Catch e As Exception
                If IsHikariKitError(e) Then
                    Return "ERR" & vbTab & OneLine(ErrorCode(e)) & vbTab & OneLine(e.Message)
                End If
                Return "ERR" & vbTab & "!INTERNAL" & vbTab & OneLine(e.GetType().Name & ": " & e.Message)
            End Try
        End Function

    End Module

End Namespace
