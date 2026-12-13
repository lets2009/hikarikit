Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports System.Globalization
Imports System.IO
Imports System.Text

Namespace HikariKitRunner

    ''' <summary>
    ''' JP Hikari Kit VB.NET 版の実行役。標準入力から 1 行ずつ「関数の id TAB 引数…」を受け取り、
    ''' 1 行ずつ「OK TAB 値」か「ERR TAB !エラー TAB メッセージ」を返す。取り決めは docs/runner-protocol.md。
    ''' ../src/ にあるモジュール（HAS_* が定義されたもの）の関数だけを表に入れる。
    ''' </summary>
    Friend Module Program

        Friend Function LoadFunctions() As Dictionary(Of String, Entry)
            Dim t As New Dictionary(Of String, Entry)(StringComparer.Ordinal)
#If HAS_DATES Then
            RunnerDates.Register(t)
#End If
#If HAS_TEXT Then
            RunnerText.Register(t)
#End If
#If HAS_NUMBER Then
            RunnerNumber.Register(t)
#End If
#If HAS_MONEY Then
            RunnerMoney.Register(t)
#End If
#If HAS_FILE Then
            RunnerFile.Register(t)
#End If
#If HAS_TAX Then
            RunnerTax.Register(t)
#End If
#If HAS_LAW Then
            RunnerLaw.Register(t)
#End If
#If HAS_MEDICAL Then
            RunnerMedical.Register(t)
#End If
#If HAS_FINANCE Then
            RunnerFinance.Register(t)
#End If
#If HAS_NAYOSE Then
            RunnerNayose.Register(t)
#End If
#If HAS_TSUGO Then
            RunnerTsugo.Register(t)
#End If
#If HAS_DOITSU Then
            RunnerDoitsu.Register(t)
#End If
#If HAS_SHOKOMI Then
            RunnerShokomi.Register(t)
#End If
#If HAS_DATESCALC Then
            RunnerDatesCalc.Register(t)
#End If
#If HAS_DATESTEXT Then
            RunnerDatesText.Register(t)
#End If
#If HAS_DATESCALENDAR Then
            RunnerDatesCalendar.Register(t)
#End If
#If HAS_KOYOMI Then
            RunnerKoyomi.Register(t)
#End If
#If HAS_TIME Then
            RunnerTime.Register(t)
#End If
#If HAS_KINTAI Then
            RunnerKintai.Register(t)
#End If
#If HAS_DATESTERMS Then
            RunnerDatesTerms.Register(t)
#End If
#If HAS_ENCODING Then
            RunnerEncoding.Register(t)
#End If
#If HAS_TEXTCHECK Then
            RunnerTextCheck.Register(t)
#End If
#If HAS_FIXED Then
            RunnerFixed.Register(t)
#End If
#If HAS_CSV Then
            RunnerCsv.Register(t)
#End If
#If HAS_NUMTEXT Then
            RunnerNumtext.Register(t)
#End If
#If HAS_ALLOCATE Then
            RunnerAllocate.Register(t)
#End If
#If HAS_KINSHU Then
            RunnerKinshu.Register(t)
#End If
#If HAS_DECIMALFORMAT Then
            RunnerDecimalFormat.Register(t)
#End If
#If HAS_UNITS Then
            RunnerUnits.Register(t)
#End If
#If HAS_MIGRATE Then
            RunnerMigrate.Register(t)
#End If
#If HAS_CODEMAP Then
            RunnerCodemap.Register(t)
#End If
#If HAS_RECONCILETOTALS Then
            RunnerReconcileTotals.Register(t)
#End If
#If HAS_DELTA Then
            RunnerDelta.Register(t)
#End If
#If HAS_VALIDATE Then
            RunnerValidate.Register(t)
#End If
#If HAS_CHIHOUZEI Then
            RunnerChihouzei.Register(t)
#End If
#If HAS_KOKUHO Then
            RunnerKokuho.Register(t)
#End If
#If HAS_FUKUSHI Then
            RunnerFukushi.Register(t)
#End If
#If HAS_GYOUSEI Then
            RunnerGyousei.Register(t)
#End If
#If HAS_SHUUNOU Then
            RunnerShuunou.Register(t)
#End If
#If HAS_STATS Then
            RunnerStats.Register(t)
#End If
#If HAS_RANKING Then
            RunnerRanking.Register(t)
#End If
#If HAS_AGGREGATE Then
            RunnerAggregate.Register(t)
#End If
#If HAS_RATIO Then
            RunnerRatio.Register(t)
#End If
#If HAS_TREE Then
            RunnerTree.Register(t)
#End If
#If HAS_BOM Then
            RunnerBom.Register(t)
#End If
#If HAS_HIERCODE Then
            RunnerHiercode.Register(t)
#End If
#If HAS_REPORT Then
            RunnerReport.Register(t)
#End If
#If HAS_KOUMUINKYUYO Then
            RunnerKoumuinKyuyo.Register(t)
#End If
#If HAS_KOUMUINTEATE Then
            RunnerKoumuinTeate.Register(t)
#End If
#If HAS_KIMATSUKINBEN Then
            RunnerKimatsuKinben.Register(t)
#End If
#If HAS_KYOUSAI Then
            RunnerKyousai.Register(t)
#End If
#If HAS_TAISHOKUTEATE Then
            RunnerTaishokuTeate.Register(t)
#End If
#If HAS_TOKUBETSUSHOKU Then
            RunnerTokubetsushoku.Register(t)
#End If
#If HAS_SHAHO Then
            RunnerShaho.Register(t)
#End If
#If HAS_ZAIKO Then
            RunnerZaiko.Register(t)
#End If
#If HAS_KESSAI Then
            RunnerKessai.Register(t)
#End If
#If HAS_TSUHAN Then
            RunnerTsuhan.Register(t)
#End If
#If HAS_YOYAKU Then
            RunnerYoyaku.Register(t)
#End If
#If HAS_COMPOUND Then
            RunnerCompound.Register(t)
#End If
            Return t
        End Function

        ''' <summary>標準入力を LF で区切って 1 行ずつ読む（CR はそのまま残す）。終わりは Nothing。</summary>
        Private Function ReadLine(input As Stream, buf As MemoryStream) As String
            buf.SetLength(0)
            Dim got As Boolean = False
            While True
                Dim b As Integer = input.ReadByte()
                If b < 0 Then
                    If Not got Then Return Nothing
                    Exit While
                End If
                got = True
                If b = 10 Then Exit While
                buf.WriteByte(CByte(b))
            End While
            Return Encoding.UTF8.GetString(buf.ToArray())
        End Function

        Public Function Main() As Integer
            Dim funcs As Dictionary(Of String, Entry) = LoadFunctions()
            Dim input As Stream = New BufferedStream(Console.OpenStandardInput())
            Dim output As Stream = Console.OpenStandardOutput()
            Dim utf8 As New UTF8Encoding(False)
            Dim buf As New MemoryStream()
            While True
                Dim line As String = ReadLine(input, buf)
                If line Is Nothing Then Exit While
                Dim reply As String = Dispatch.Handle(line, funcs)
                If reply Is Nothing Then Exit While
                Dim bytes As Byte() = utf8.GetBytes(reply & vbLf)
                output.Write(bytes, 0, bytes.Length)
                output.Flush()
            End While
            Return 0
        End Function

    End Module

End Namespace
