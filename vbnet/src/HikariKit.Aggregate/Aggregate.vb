Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Linq
Imports System.Numerics
Imports System.Text
Imports MileageTechno.HikariKit.Bizcore
Imports MileageTechno.HikariKit.DatesCalc
Imports MileageTechno.HikariKit.DatesTerms

Namespace MileageTechno.HikariKit.Aggregate

    ''' <summary>集計の共通の部品</summary>
    Friend NotInheritable Class Common

        Private Sub New()
        End Sub

        Public Const SpanMax As Integer = 36600 ' 期間の一覧・欠けた期間の補いで数える日数の上限

        Public Const AgeMax As Integer = 200

        Public Const HistMax As Integer = 10000

        ''' <summary>YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID</summary>
        Public Shared Function PDate(s As String) As Long
            If (s Is Nothing) OrElse (s.Length <> 10) OrElse (s(4) <> "-"c) OrElse (s(7) <> "-"c) OrElse (Not Num.IsAsciiDigits(s.Substring(0, 4))) OrElse (Not Num.IsAsciiDigits(s.Substring(5, 2))) OrElse (Not Num.IsAsciiDigits(s.Substring(8))) Then
                Throw Fail.Invalid(Nothing, "日付の形が不正です", DatesCalcErrorCodes.DateFormat)
            End If
            Dim y As Integer = Integer.Parse(s.Substring(0, 4), System.Globalization.CultureInfo.InvariantCulture)
            Dim m As Integer = Integer.Parse(s.Substring(5, 2), System.Globalization.CultureInfo.InvariantCulture)
            Dim d As Integer = Integer.Parse(s.Substring(8), System.Globalization.CultureInfo.InvariantCulture)
            If (y < 1) OrElse (m < 1) OrElse (m > 12) OrElse (d < 1) OrElse (d > DateCore.[Dim](y, m)) Then
                Throw Fail.Invalid(Nothing, "存在しない日付です", ComErrorCodes.NoSuchDate)
            End If
            Return DateCore.ToOrd(y, m, d)
        End Function

        Public Shared Function ColDec(rows As IList(Of String()), c As Integer, ByRef S As Integer) As List(Of BigInteger)
            Dim ps As List(Of Dec) = New List(Of Dec)()
            For Each r As String() In rows
                If r.Length <= c Then
                    Throw Fail.Invalid(Nothing, "行の列が足りません", AggregateErrorCodes.RowTooShort)
                End If
                ps.Add(Scaled.ParseDec(r(c)))
            Next
            S = 0
            Dim res As List(Of BigInteger) = New List(Of BigInteger)()
            If ps.Count = 0 Then
                Return res
            End If
            For Each d As Dec In ps
                If d.Sc > S Then
                    S = d.Sc
                End If
            Next
            For Each d As Dec In ps
                res.Add(Scaled.Rescale(d.M, d.Sc, S))
            Next
            Return res
        End Function

        Public Shared Function Str(v As BigInteger) As String
            Return v.ToString(System.Globalization.CultureInfo.InvariantCulture)
        End Function

        Public Shared Function Str(v As Long) As String
            Return v.ToString(System.Globalization.CultureInfo.InvariantCulture)
        End Function

        Public Shared Function OrderKeys(keysInOrder As List(Of String), order As String) As List(Of String)
            Dim l As List(Of String) = New List(Of String)(keysInOrder)
            If order <> "first" Then
                l.Sort(AddressOf CodePointOrder.Compare)
            End If
            Return l
        End Function
    End Class

    ''' <summary>期間の名前（aggregate.period.*）</summary>
    Public NotInheritable Class Period

        Private Sub New()
        End Sub

        Private Shared ReadOnly Known As String() = New String() {"start", "closing", "naming", "fill"}

        ''' <summary>
        ''' 指定を読む。年度の始まりの月 start は単位 3〜5、締め日 closing は単位 7 で必須（会社ごとに違うので既定値を持たない）。
        ''' closing は 0〜31（0 と 31 は月末。dates_terms と同じ）、naming は 0（期間の終わりの月）か 1（期間の始まりの月。締め日 0〜28 だけ）
        ''' </summary>
        Private Shared Function PeriodArgs(spec As String, unit As Long) As Integer()
            Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, Known)
            If ((unit = 3) OrElse (unit = 4) OrElse (unit = 5)) AndAlso (Not sp.Has("start")) Then
                Throw Fail.Invalid("start", "start が必要です", BizcoreErrorCodes.SpecMissingName)
            End If
            If (unit = 7) AndAlso (Not sp.Has("closing")) Then
                Throw Fail.Invalid("closing", "closing が必要です", BizcoreErrorCodes.SpecMissingName)
            End If
            Dim start As Integer = CInt(sp.IntOr("start", 4, 1, 12))
            Dim closing As Integer = CInt(sp.IntOr("closing", 31, 0, 31))
            Dim naming As Integer = CInt(sp.IntOr("naming", 0, 0, 1))
            If (unit = 7) AndAlso (naming = 1) AndAlso (closing > 28) Then
                Throw Fail.Invalid("naming", "naming=1 の締め日は 0〜28 です", AggregateErrorCodes.BadNamingClosing)
            End If
            Dim fill As Integer = CInt(sp.IntOr("fill", 0, 0, 1))
            Return New Integer() {start, closing, naming, fill}
        End Function

        Private Shared Function NeedUnit(unit As Long) As Long
            If (unit < 0) OrElse (unit > 7) Then
                Throw Fail.Invalid(Nothing, "単位は 0〜7 です", ComErrorCodes.BadEnum)
            End If
            Return unit
        End Function

        Friend Shared Function Label(ord As Long, unit As Long, start As Integer, closing As Integer, naming As Integer) As String
            Dim d As DateTime = DateCore.DateOf(ord)
            Dim p As Ymd = DateCore.FromOrd(ord)
            Dim ci As System.Globalization.CultureInfo = System.Globalization.CultureInfo.InvariantCulture
            Select Case unit
                Case 0
                    Return DateCore.FmtDate(ord)
                Case 1
                    Return (DateCalc.IsoWeekYear(d).ToString("D4", ci) & "-W") & DateCalc.IsoWeek(d).ToString("D2", ci)
                Case 2
                    Return (p.Year.ToString("D4", ci) & "-") & p.Month.ToString("D2", ci)
                Case 3
                    Return (DateCalc.FiscalYear(d, start).ToString("D4", ci) & "-Q") & DateCalc.FiscalQuarter(d, start).ToString(ci)
                Case 4
                    Return (DateCalc.FiscalYear(d, start).ToString("D4", ci) & "-H") & DateCalc.FiscalHalf(d, start).ToString(ci)
                Case 5
                    Return DateCalc.FiscalYear(d, start).ToString("D4", ci)
                Case 6
                    Return p.Year.ToString("D4", ci)
                Case Else
                    Return Terms.FiscalMonth(d, closing, naming)
            End Select
        End Function

        Friend Shared Function AllLabels(n1 As Long, n2 As Long, unit As Long, start As Integer, closing As Integer, naming As Integer) As List(Of String)
            If (n2 - n1) > Common.SpanMax Then
                Throw Fail.Range("期間が長すぎます", AggregateErrorCodes.PeriodTooLong)
            End If
            Dim seen As HashSet(Of String) = New HashSet(Of String)()
            For n As Long = n1 To n2
                seen.Add(Label(n, unit, start, closing, naming))
            Next
            Dim l As List(Of String) = New List(Of String)(seen)
            l.Sort(AddressOf CodePointOrder.Compare)
            Return l
        End Function

        ''' <summary>日付の期間の名前。unit 0 日・1 ISO 週・2 月・3 年度四半期・4 年度半期・5 年度・6 暦年・7 月度</summary>
        Public Shared Function PeriodOf([date] As String, unit As Long, spec As String) As String
            Try
                Dim d As Long = Common.PDate([date])
                Dim u As Long = NeedUnit(unit)
                Dim a As Integer() = PeriodArgs(spec, u)
                Return Label(d, u, a(0), a(1), a(2))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookPeriodPeriodOf, New Object() {[date], unit, spec})
                Throw
            End Try
        End Function

        ''' <summary>期間の名前の一覧</summary>
        Public Shared Function ListPeriods(fromDate As String, toDate As String, unit As Long, spec As String) As IList(Of String)
            Try
                Dim a As Long = Common.PDate(fromDate)
                Dim b As Long = Common.PDate(toDate)
                Dim u As Long = NeedUnit(unit)
                Dim args As Integer() = PeriodArgs(spec, u)
                If a > b Then
                    Throw Fail.Invalid(Nothing, "開始が終了より後です", DatesCalcErrorCodes.PeriodReversed)
                End If
                Return AllLabels(a, b, u, args(0), args(1), args(2))
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookPeriodListPeriods, New Object() {fromDate, toDate, unit, spec})
                Throw
            End Try
        End Function

        ''' <summary>期間ごとの件数と合計。表は 日付・値。fill=1 で欠けた期間も 0 で出す</summary>
        Public Shared Function ByPeriod(table As IList(Of String()), unit As Long, spec As String) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                Dim u As Long = NeedUnit(unit)
                Dim a As Integer() = PeriodArgs(spec, u)
                Dim dates As List(Of Long) = New List(Of Long)()
                For Each r As String() In table
                    If r.Length < 2 Then
                        Throw Fail.Invalid(Nothing, "行の列が足りません", AggregateErrorCodes.RowTooShort)
                    End If
                    dates.Add(Common.PDate(r(0)))
                Next
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Common.ColDec(table, 1, S)
                Dim res As List(Of String()) = New List(Of String())()
                If table.Count = 0 Then
                    Return res
                End If
                Dim cnt As Dictionary(Of String, Long) = New Dictionary(Of String, Long)()
                Dim tot As Dictionary(Of String, BigInteger) = New Dictionary(Of String, BigInteger)()
                For i As Integer = 0 To (dates.Count) - 1
                    Dim lab As String = Label(dates(i), u, a(0), a(1), a(2))
                    Dim c As Long
                    cnt.TryGetValue(lab, c)
                    Dim t As BigInteger = Nothing
                    tot.TryGetValue(lab, t)
                    cnt(lab) = c + 1
                    tot(lab) = t + xs(i)
                Next
                Dim labs As List(Of String) = Nothing
                If a(3) <> 0 Then
                    labs = AllLabels(dates.Min(), dates.Max(), u, a(0), a(1), a(2))
                Else
                    labs = New List(Of String)(cnt.Keys)
                    labs.Sort(AddressOf CodePointOrder.Compare)
                End If
                For Each lab As String In labs
                    Dim c As Long = 0
                    Dim t As BigInteger = BigInteger.Zero
                    If cnt.ContainsKey(lab) Then
                        c = cnt(lab)
                        t = tot(lab)
                    End If
                    res.Add(New String() {lab, Common.Str(c), Scaled.FmtAns(t, S)})
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookPeriodByPeriod, New Object() {table, unit, spec})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>年齢階級（aggregate.age.*）</summary>
    Public NotInheritable Class Age

        Private Sub New()
        End Sub

        Private Shared Function AgeOf(birth As Long, [on] As Long) As Long
            Dim b As Ymd = DateCore.FromOrd(birth)
            Dim o As Ymd = DateCore.FromOrd([on])
            Dim a As Long = o.Year - b.Year
            If ((o.Month * 100) + o.Day) < ((b.Month * 100) + b.Day) Then
                a -= 1
            End If
            Return a
        End Function

        Private Shared Sub NeedBand(width As Long, openFrom As Long)
            If (width < 1) OrElse (width > 100) Then
                Throw Fail.Invalid(Nothing, "幅は 1〜100 です", AggregateErrorCodes.BadBandWidth)
            End If
            If (openFrom < 0) OrElse (openFrom > Common.AgeMax) Then
                Throw Fail.Invalid(Nothing, "まとめる年齢は 0〜200 です", AggregateErrorCodes.BadOpenFrom)
            End If
            If (openFrom > 0) AndAlso ((openFrom Mod width) <> 0) Then
                Throw Fail.Invalid(Nothing, "まとめる年齢は幅の倍数です", AggregateErrorCodes.BadOpenFrom)
            End If
        End Sub

        ''' <summary>年齢の階級の名前（<c>0-9</c>・まとめる年齢以上は <c>60+</c>）</summary>
        Public Shared Function AgeBand(age As Long, width As Long, openFrom As Long) As String
            Try
                If age < 0 Then
                    Throw Fail.Invalid(Nothing, "年齢が負です", AggregateErrorCodes.AgeNegative)
                End If
                If age > Common.AgeMax Then
                    Throw Fail.Range("年齢は 200 までです", AggregateErrorCodes.AgeTooLarge)
                End If
                NeedBand(width, openFrom)
                If (openFrom > 0) AndAlso (age >= openFrom) Then
                    Return Common.Str(openFrom) & "+"
                End If
                Dim lo As Long = (age \ width) * width
                Return (Common.Str(lo) & "-") & Common.Str((lo + width) - 1)
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookAgeAgeBand, New Object() {age, width, openFrom})
                Throw
            End Try
        End Function

        ''' <summary>生年月日の一覧から、基準日の年齢の階級ごとの人数（空の階級も出す）</summary>
        Public Shared Function ByAgeBand(births As IList(Of String), asof As String, width As Long, openFrom As Long) As IList(Of String())
            Try
                Scaled.NeedList(births.Count)
                Dim [on] As Long = Common.PDate(asof)
                NeedBand(width, openFrom)
                Dim ds As List(Of Long) = New List(Of Long)()
                For Each b As String In births
                    ds.Add(Common.PDate(b))
                Next
                If ds.Any(Function(d As Long) d > [on]) Then
                    Throw Fail.Invalid(Nothing, "基準日より後の生年月日があります", AggregateErrorCodes.BirthAfterBaseDate)
                End If
                Dim res As List(Of String()) = New List(Of String())()
                If ds.Count = 0 Then
                    Return res
                End If
                Dim ages As List(Of Long) = ds.[Select](Function(d As Long) AgeOf(d, [on])).ToList()
                If ages.Max() > Common.AgeMax Then
                    Throw Fail.Range("年齢は 200 までです", AggregateErrorCodes.AgeTooLarge)
                End If
                Dim key As List(Of Long) = ages.[Select](Function(a As Long) If(((openFrom > 0) AndAlso (a >= openFrom)), openFrom, (a \ width) * width)).ToList()
                Dim lo As Long = key.Min()
                Dim hi As Long = key.Max()
                Dim cnt As Dictionary(Of Long, Long) = New Dictionary(Of Long, Long)()
                For Each k As Long In key
                    Dim c As Long
                    cnt.TryGetValue(k, c)
                    cnt(k) = c + 1
                Next
                Dim kk As Long = lo
                While kk <= hi
                    Dim lab As String = If(((openFrom > 0) AndAlso (kk >= openFrom)), Common.Str(openFrom) & "+", (Common.Str(kk) & "-") & Common.Str((kk + width) - 1))
                    Dim c As Long
                    cnt.TryGetValue(kk, c)
                    res.Add(New String() {lab, Common.Str(c)})
                    kk += width
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookAgeByAgeBand, New Object() {births, asof, width, openFrom})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>度数分布（aggregate.histogram.*）</summary>
    Public NotInheritable Class Histogram

        Private Sub New()
        End Sub

        Private Shared ReadOnly Known As String() = New String() {"width", "start", "right"}

        Private Shared Function ClassIndex(x As BigInteger, w As BigInteger, st As BigInteger, right As Long) As BigInteger
            Dim q As BigInteger = x - st
            If right = 0 Then
                Return Num.FloorDiv(q, w)
            End If
            Return (-Num.FloorDiv(-q, w)) - 1
        End Function

        ''' <summary>度数分布。spec は <c>width=階級の幅[;start=起点][;right=0|1]</c>。行は [下限, 上限, 件数]</summary>
        Public Shared Function Bins(values As IList(Of String), spec As String) As IList(Of String())
            Try
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Scaled.ParseDlist(values, S)
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, Known, New String() {"width"})
                Dim wd As Dec = Scaled.SDec(sp, "width")
                Dim sd As Dec = If(sp.Has("start"), Scaled.SDec(sp, "start"), New Dec(BigInteger.Zero, 0))
                Dim right As Long = sp.IntOr("right", 0, 0, 1)
                If wd.M.Sign <= 0 Then
                    Throw Fail.Invalid("width", "階級の幅は正です", AggregateErrorCodes.BadClassWidth)
                End If
                Dim res As List(Of String()) = New List(Of String())()
                If xs.Count = 0 Then
                    Return res
                End If
                Dim sh As Integer = Math.Max(S, Math.Max(wd.Sc, sd.Sc))
                Dim xs2 As List(Of BigInteger) = Scaled.Realign(xs, S, sh)
                Dim w As BigInteger = Scaled.Rescale(wd.M, wd.Sc, sh)
                Dim st As BigInteger = Scaled.Rescale(sd.M, sd.Sc, sh)
                Dim ks As List(Of BigInteger) = xs2.[Select](Function(x As BigInteger) ClassIndex(x, w, st, right)).ToList()
                Dim k0 As BigInteger = ks.Min()
                Dim k1 As BigInteger = ks.Max()
                If ((k1 - k0) + 1) > Common.HistMax Then
                    Throw Fail.Range("階級が多すぎます", AggregateErrorCodes.TooManyClasses)
                End If
                Dim cnt As Dictionary(Of BigInteger, Long) = New Dictionary(Of BigInteger, Long)()
                For Each k As BigInteger In ks
                    Dim c As Long
                    cnt.TryGetValue(k, c)
                    cnt(k) = c + 1
                Next
                Dim k_ As BigInteger = k0
                While k_ <= k1
                    Dim lo As BigInteger = st + (k_ * w)
                    Dim c As Long
                    cnt.TryGetValue(k_, c)
                    res.Add(New String() {Scaled.FmtAns(lo, sh), Scaled.FmtAns(lo + w, sh), Common.Str(c)})
                    k_ += 1
                End While
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookHistogramBins, New Object() {values, spec})
                Throw
            End Try
        End Function

        ''' <summary>1 つの値の階級 <c>[下限, 上限]</c></summary>
        Public Shared Function ClassOf(value As String, width As String, start As String, right As Long) As IList(Of String)
            Try
                Dim v As Dec = Scaled.ParseDec(value)
                Dim wd As Dec = Scaled.ParseDec(width)
                Dim sd As Dec = Scaled.ParseDec(start)
                If (right < 0) OrElse (right > 1) Then
                    Throw Fail.Invalid(Nothing, "right は 0 か 1 です", ComErrorCodes.BadEnum)
                End If
                If wd.M.Sign <= 0 Then
                    Throw Fail.Invalid(Nothing, "階級の幅は正です", AggregateErrorCodes.BadClassWidth)
                End If
                Dim sh As Integer = Math.Max(v.Sc, Math.Max(wd.Sc, sd.Sc))
                Dim x As BigInteger = Scaled.Rescale(v.M, v.Sc, sh)
                Dim w As BigInteger = Scaled.Rescale(wd.M, wd.Sc, sh)
                Dim st As BigInteger = Scaled.Rescale(sd.M, sd.Sc, sh)
                Dim k As BigInteger = ClassIndex(x, w, st, right)
                Dim lo As BigInteger = st + (k * w)
                Return New List(Of String)() From {Scaled.FmtAns(lo, sh), Scaled.FmtAns(lo + w, sh)}
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookHistogramClassOf, New Object() {value, width, start, right})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>クロス集計（aggregate.cross.*）</summary>
    Public NotInheritable Class Cross

        Private Sub New()
        End Sub

        Private Shared ReadOnly Known As String() = New String() {"agg", "order", "total", "label"}

        ''' <summary>クロス集計。表は 行のキー・列のキー・値。spec は <c>agg=sum|count;order=first|asc;total=0|1;label=合計</c></summary>
        Public Shared Function Crosstab(table As IList(Of String()), spec As String) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, Known)
                Dim agg As String = If(sp.Has("agg"), sp.[Get]("agg"), "sum")
                Dim order As String = If(sp.Has("order"), sp.[Get]("order"), "first")
                Dim total As Long = sp.IntOr("total", 0, 0, 1)
                Dim label As String = If(sp.Has("label"), sp.[Get]("label"), "合計")
                If (agg <> "sum") AndAlso (agg <> "count") Then
                    Throw Fail.Invalid("agg", "agg は sum か count です", AggregateErrorCodes.BadAgg)
                End If
                If (order <> "first") AndAlso (order <> "asc") Then
                    Throw Fail.Invalid("order", "order は first か asc です", AggregateErrorCodes.BadOrder)
                End If
                For Each r As String() In table
                    If r.Length < (If(agg = "sum", 3, 2)) Then
                        Throw Fail.Invalid(Nothing, "行の列が足りません", AggregateErrorCodes.RowTooShort)
                    End If
                Next
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Nothing
                If agg = "sum" Then
                    xs = Common.ColDec(table, 2, S)
                Else
                    xs = New List(Of BigInteger)()
                    Dim i_ As Integer = 0
                    While i_ < table.Count
                        xs.Add(BigInteger.Zero)
                        i_ += 1
                    End While
                    S = 0
                End If
                Dim res As List(Of String()) = New List(Of String())()
                If table.Count = 0 Then
                    Return res
                End If
                Dim rk As List(Of String) = New List(Of String)()
                Dim ckl As List(Of String) = New List(Of String)()
                Dim rseen As HashSet(Of String) = New HashSet(Of String)()
                Dim cseen As HashSet(Of String) = New HashSet(Of String)()
                For Each r As String() In table
                    If rseen.Add(r(0)) Then
                        rk.Add(r(0))
                    End If
                    If cseen.Add(r(1)) Then
                        ckl.Add(r(1))
                    End If
                Next
                Dim rkeys As List(Of String) = Common.OrderKeys(rk, order)
                Dim ckeys As List(Of String) = Common.OrderKeys(ckl, order)
                Dim cell As Dictionary(Of String, BigInteger) = New Dictionary(Of String, BigInteger)()
                For i As Integer = 0 To (table.Count) - 1
                    Dim key As String = (table(i)(0) & ChrW(0)) & table(i)(1)
                    Dim c As BigInteger = Nothing
                    cell.TryGetValue(key, c)
                    cell(key) = c + (If(agg = "sum", xs(i), BigInteger.One))
                Next
                Dim f As Func(Of BigInteger, String) = Function(v As BigInteger) If(agg = "sum", Scaled.FmtAns(v, S), Common.Str(Scaled.Ck(v)))
                Dim header As List(Of String) = New List(Of String)() From {""}
                header.AddRange(ckeys)
                If total <> 0 Then
                    header.Add(label)
                End If
                res.Add(header.ToArray())
                Dim coltot As BigInteger() = New BigInteger((ckeys.Count) - 1) {}
                Dim grand As BigInteger = BigInteger.Zero
                For Each rkey As String In rkeys
                    Dim line As List(Of String) = New List(Of String)() From {rkey}
                    Dim rt As BigInteger = BigInteger.Zero
                    Dim j As Integer = 0
                    While j < ckeys.Count
                        Dim v_ As BigInteger = Nothing
                        cell.TryGetValue((rkey & ChrW(0)) & ckeys(j), v_)
                        line.Add(f(v_))
                        rt += v_
                        coltot(j) += v_
                        j += 1
                    End While
                    grand += rt
                    If total <> 0 Then
                        line.Add(f(rt))
                    End If
                    res.Add(line.ToArray())
                Next
                If total <> 0 Then
                    Dim last As List(Of String) = New List(Of String)() From {label}
                    For Each v__ As BigInteger In coltot
                        last.Add(f(v__))
                    Next
                    last.Add(f(grand))
                    res.Add(last.ToArray())
                End If
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookCrossCrosstab, New Object() {table, spec})
                Throw
            End Try
        End Function
    End Class

    ''' <summary>キーごとの集計（aggregate.group.*）</summary>
    Public NotInheritable Class Group

        Private Sub New()
        End Sub

        Private Shared ReadOnly Known As String() = New String() {"order", "digits", "mode"}

        ''' <summary>キーごとの 件数・合計・最小・最大・平均。表は キー・値。spec は <c>order=first|asc;digits=0〜9;mode=0〜3</c></summary>
        Public Shared Function GroupBy(table As IList(Of String()), spec As String) As IList(Of String())
            Try
                Scaled.NeedRows(table.Count)
                Dim sp As Spec = Global.MileageTechno.HikariKit.Bizcore.Spec.Parse(spec, Known)
                Dim order As String = If(sp.Has("order"), sp.[Get]("order"), "first")
                Dim d As Integer = CInt(sp.IntOr("digits", 2, 0, Scaled.DigFrac))
                Dim m As Integer = CInt(sp.IntOr("mode", 1, 0, 3))
                If (order <> "first") AndAlso (order <> "asc") Then
                    Throw Fail.Invalid("order", "order は first か asc です", AggregateErrorCodes.BadOrder)
                End If
                Dim S As Integer
                Dim xs As List(Of BigInteger) = Common.ColDec(table, 1, S)
                Dim res As List(Of String()) = New List(Of String())()
                If table.Count = 0 Then
                    Return res
                End If
                Dim keys As List(Of String) = New List(Of String)()
                Dim g As Dictionary(Of String, List(Of BigInteger)) = New Dictionary(Of String, List(Of BigInteger))()
                Dim i As Integer = 0
                While i < table.Count
                    Dim l As List(Of BigInteger) = Nothing
                    If Not g.TryGetValue(table(i)(0), l) Then
                        l = New List(Of BigInteger)()
                        g(table(i)(0)) = l
                        keys.Add(table(i)(0))
                    End If
                    l.Add(xs(i))
                    i += 1
                End While
                For Each key As String In Common.OrderKeys(keys, order)
                    Dim v As List(Of BigInteger) = g(key)
                    Dim t As BigInteger = BigInteger.Zero
                    For Each x As BigInteger In v
                        t += x
                    Next
                    res.Add(New String() {key, Common.Str(CLng(v.Count)), Scaled.FmtAns(t, S), Scaled.FmtDec(v.Min(), S), Scaled.FmtDec(v.Max(), S), Scaled.FmtDec(Scaled.ScaledDiv(t, v.Count, S, d, m), d)})
                Next
                Return res
            Catch lookEx As Exception When ErrorLook.Add(lookEx, AggregateErrorCodes.LookGroupGroupBy, New Object() {table, spec})
                Throw
            End Try
        End Function
    End Class

End Namespace
