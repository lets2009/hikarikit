Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.Text

Namespace HikariKitRunner

    ''' <summary>受け渡しの形の誤り（!PROTOCOL）</summary>
    Friend Class ProtocolError
        Inherits Exception

        Public Sub New(message As String)
            MyBase.New(message)
        End Sub
    End Class

    ''' <summary>実行役が自分で返すエラー（code は !INVALID など）</summary>
    Friend Class RunErr
        Inherits Exception

        Public ReadOnly Property Code As String

        Public Sub New(code As String, message As String)
            MyBase.New(message)
            Me.Code = code
        End Sub
    End Class

    Friend Delegate Function Fn(a As Object()) As Object

    ''' <summary>関数の表の 1 行（引数の型の並び・戻り値の型・呼び出し）</summary>
    Friend NotInheritable Class Entry
        Public ReadOnly Types As String()
        Public ReadOnly Ret As String
        Public ReadOnly Call_ As Fn

        Public Sub New(types As String, ret As String, f As Fn)
            Me.Types = types.Split(New Char() {" "c}, StringSplitOptions.RemoveEmptyEntries)
            Me.Ret = ret
            Me.Call_ = f
        End Sub
    End Class

    ''' <summary>値の読み書き（docs/runner-protocol.md「値の書き方」）</summary>
    Friend Module Values

        Friend Const NullText As String = "!NULL"

        Friend Sub Add(table As Dictionary(Of String, Entry), id As String, types As String, ret As String, f As Fn)
            table(id) = New Entry(types, ret, f)
        End Sub

        ''' <summary>表・一覧の 1 行を作る（各欄を地域設定に左右されない文字にする）</summary>
        Friend Function Row(ParamArray cells As Object()) As String()
            Dim r(cells.Length - 1) As String
            For i As Integer = 0 To cells.Length - 1
                r(i) = Convert.ToString(cells(i), CultureInfo.InvariantCulture)
            Next
            Return r
        End Function

        ''' <summary>列挙の番号が表にあるか。無ければ !INVALID</summary>
        Friend Function Chk(code As Object, ParamArray valid As Integer()) As Integer
            Dim c As Integer = CInt(code)
            For Each v As Integer In valid
                If v = c Then Return c
            Next
            Throw New RunErr("!INVALID", "[HK-COM-0001] 列挙の番号が不正です: " & c.ToString(CultureInfo.InvariantCulture))
        End Function

        Friend Function Unescape(s As String) As String
            If s.IndexOf("\"c) < 0 Then Return s
            Dim sb As New StringBuilder()
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Char = s(i)
                If c = "\"c AndAlso i + 1 < s.Length AndAlso (s(i + 1) = "t"c OrElse s(i + 1) = "n"c OrElse s(i + 1) = "r"c OrElse s(i + 1) = "\"c) Then
                    Select Case s(i + 1)
                        Case "t"c : sb.Append(ChrW(9))
                        Case "n"c : sb.Append(ChrW(10))
                        Case "r"c : sb.Append(ChrW(13))
                        Case Else : sb.Append("\"c)
                    End Select
                    i += 2
                Else
                    sb.Append(c)
                    i += 1
                End If
            End While
            Return sb.ToString()
        End Function

        Friend Function Escape(s As String) As String
            Return s.Replace("\", "\\").Replace(ChrW(9), "\t").Replace(ChrW(10), "\n").Replace(ChrW(13), "\r")
        End Function

        ''' <summary>「\」で始まる 2 文字を 1 つとして区切る（要素の「\」はまだ外さない）</summary>
        Private Function SplitUnescaped(s As String, sep As Char) As List(Of String)
            Dim parts As New List(Of String)()
            Dim cur As New StringBuilder()
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Char = s(i)
                If c = "\"c AndAlso i + 1 < s.Length Then
                    cur.Append(s, i, 2)
                    i += 2
                ElseIf c = sep Then
                    parts.Add(cur.ToString())
                    cur.Length = 0
                    i += 1
                Else
                    cur.Append(c)
                    i += 1
                End If
            End While
            parts.Add(cur.ToString())
            Return parts
        End Function

        Private Function CellUnescape(s As String) As String
            Dim sb As New StringBuilder()
            Dim i As Integer = 0
            While i < s.Length
                Dim c As Char = s(i)
                If c = "\"c AndAlso i + 1 < s.Length AndAlso ";|\tnr".IndexOf(s(i + 1)) >= 0 Then
                    Select Case s(i + 1)
                        Case ";"c : sb.Append(";"c)
                        Case "|"c : sb.Append("|"c)
                        Case "\"c : sb.Append("\"c)
                        Case "t"c : sb.Append(ChrW(9))
                        Case "r"c : sb.Append(ChrW(13))
                        Case Else : sb.Append(ChrW(10))
                    End Select
                    i += 2
                Else
                    sb.Append(c)
                    i += 1
                End If
            End While
            Return sb.ToString()
        End Function

        Private Function CellEscape(s As String) As String
            Return s.Replace("\", "\\").Replace(";", "\;").Replace("|", "\|").Replace(ChrW(9), "\t").Replace(ChrW(10), "\n").Replace(ChrW(13), "\r")
        End Function

        Friend Function ParseTable(s As String) As List(Of String())
            Dim rows As New List(Of String())()
            If s.Length = 0 Then Return rows
            For Each r As String In SplitUnescaped(s, ";"c)
                Dim cells As New List(Of String)()
                For Each c As String In SplitUnescaped(r, "|"c)
                    cells.Add(CellUnescape(c))
                Next
                rows.Add(cells.ToArray())
            Next
            Return rows
        End Function

        Friend Function FormatTable(rows As IEnumerable(Of String())) As String
            Dim rs As New List(Of String)()
            For Each r As String() In rows
                Dim cs As New List(Of String)()
                For Each c As String In r
                    cs.Add(CellEscape(c))
                Next
                rs.Add(String.Join("|", cs))
            Next
            Return String.Join(";", rs)
        End Function

        Private Function IsInt(s As String) As Boolean
            Dim start As Integer = If(s.Length > 0 AndAlso s(0) = "-"c, 1, 0)
            If s.Length = start Then Return False
            For i As Integer = start To s.Length - 1
                If s(i) < "0"c OrElse s(i) > "9"c Then Return False
            Next
            Return True
        End Function

        ''' <summary>表の欄の整数: 引数の int・long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ製品の引数の誤り !INVALID</summary>
        Friend Function CellLong(s As String, what As String) As Long
            Dim v As Long
            If Not IsInt(s) OrElse Not Long.TryParse(s, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, v) Then
                Throw New RunErr("!INVALID", "[HK-MONEY-0006] " & what & "が整数ではありません: " & If(s.Length > 40, s.Substring(0, 40), s))
            End If
            Return v
        End Function

        ''' <summary>16 進の 1 桁（小文字だけ。大文字・空白は !PROTOCOL）</summary>
        Private Function HexVal(c As Char) As Integer
            If c >= "0"c AndAlso c <= "9"c Then Return AscW(c) - AscW("0"c)
            If c >= "a"c AndAlso c <= "f"c Then Return AscW(c) - AscW("a"c) + 10
            Return -1
        End Function

        Friend Function ParseValue(t As String, s As String) As Object
            If t.StartsWith("list:", StringComparison.Ordinal) Then
                Dim items As New List(Of Object)()
                If s.Length = 0 Then Return items
                For Each x As String In SplitUnescaped(s, "|"c)
                    items.Add(ParseValue(t.Substring(5), CellUnescape(x)))
                Next
                Return items
            End If
            Select Case t
                Case "int", "enum"
                    If Not IsInt(s) Then Throw New ProtocolError("整数ではありません: " & s)
                    Dim iv As Integer
                    If Not Integer.TryParse(s, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, iv) Then
                        Throw New ProtocolError("整数の範囲を超えています: " & s)      ' int・enum は 32 ビットの外を !PROTOCOL
                    End If
                    Return iv
                Case "long"
                    If Not IsInt(s) Then Throw New ProtocolError("整数ではありません: " & s)
                    Dim lv As Long
                    If Not Long.TryParse(s, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, lv) Then
                        Throw New ProtocolError("整数の範囲を超えています: " & s)      ' long は 64 ビットの外を !PROTOCOL
                    End If
                    Return lv
                Case "string"
                    Return Unescape(s)
                Case "bool"
                    If s = "true" Then Return True
                    If s = "false" Then Return False
                    Throw New ProtocolError("true / false ではありません: " & s)
                Case "date"
                    If s.Length <> 10 OrElse s(4) <> "-"c OrElse s(7) <> "-"c Then
                        Throw New ProtocolError("日付（YYYY-MM-DD）ではありません: " & s)
                    End If
                    For i As Integer = 0 To 9
                        If i <> 4 AndAlso i <> 7 AndAlso (s(i) < "0"c OrElse s(i) > "9"c) Then
                            Throw New ProtocolError("日付（YYYY-MM-DD）ではありません: " & s)
                        End If
                    Next
                    Dim dv As DateTime
                    If Not DateTime.TryParseExact(s, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, dv) Then
                        Throw New RunErr("!INVALID", "[HK-COM-0002] 存在しない日付です: " & s)      ' 形は合うが存在しない日（2100-02-29・0000-01-01）
                    End If
                    Return dv
                Case "bytes"
                    If s.Length Mod 2 <> 0 Then Throw New ProtocolError("16 進ではありません")
                    Dim b(s.Length \ 2 - 1) As Byte
                    For i As Integer = 0 To b.Length - 1
                        Dim hi As Integer = HexVal(s(i * 2))
                        Dim lo As Integer = HexVal(s(i * 2 + 1))
                        If hi < 0 OrElse lo < 0 Then Throw New ProtocolError("16 進ではありません")
                        b(i) = CByte(hi * 16 + lo)
                    Next
                    Return b
                Case "table"
                    Return ParseTable(s)
                Case Else
                    Throw New ProtocolError("知らない型: " & t)
            End Select
        End Function

        Friend Function FormatValue(t As String, v As Object) As String
            If v Is Nothing Then Return NullText
            If t.StartsWith("list:", StringComparison.Ordinal) Then
                Dim parts As New List(Of String)()
                For Each x As Object In DirectCast(v, System.Collections.IEnumerable)
                    parts.Add(FormatValue(t.Substring(5), x))
                Next
                Return String.Join("|", parts)
            End If
            Select Case t
                Case "int", "long", "enum"
                    Return Convert.ToString(v, CultureInfo.InvariantCulture)
                Case "string"
                    Return Escape(CStr(v))
                Case "bool"
                    Return If(CBool(v), "true", "false")
                Case "date"
                    Return CDate(v).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture)
                Case "bytes"
                    Dim sb As New StringBuilder()
                    For Each b As Byte In DirectCast(v, Byte())
                        sb.Append(b.ToString("x2", CultureInfo.InvariantCulture))
                    Next
                    Return sb.ToString()
                Case "table"
                    Return FormatTable(DirectCast(v, IEnumerable(Of String())))
                Case Else
                    Throw New ProtocolError("知らない型: " & t)
            End Select
        End Function

    End Module

End Namespace
