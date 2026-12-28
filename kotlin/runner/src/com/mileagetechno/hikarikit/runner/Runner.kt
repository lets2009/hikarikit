package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.ComErrorCodes
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.util.TreeMap

/**
 * JP Hikari Kit Kotlin 版の実行役。取り決めは docs/runner-protocol.md。
 * モジュールごとのクラス（DatesFns など）は、ビルドに入ったものだけを名前で探して使う。
 */
class Runner {
    private val funcs = TreeMap<String, Entry>()
    private val mappers = ArrayList<ErrMap>()

    private val longMinInvalid = HashSet<String>()

    init {
        val reg = Reg(funcs, mappers)
        for (m in MODULES) register(reg, m, false)
        for (m in EXPANSION) register(reg, m, true)
    }

    private fun register(reg: Reg, m: String, expansion: Boolean) {
        val before = HashSet(funcs.keys)
        try {
            val c = Class.forName("com.mileagetechno.hikarikit.runner.${m}Fns")
            c.getDeclaredMethod("register", Reg::class.java).invoke(null, reg)
        } catch (e: ClassNotFoundException) {
            return // 組み立てで外されたモジュール
        } catch (e: ReflectiveOperationException) {
            throw IllegalStateException("${m}Fns を読み込めません: $e", e)
        } catch (e: LinkageError) {
            return // 依存するクラスが無い
        }
        if (expansion) {
            for (id in funcs.keys) if (!before.contains(id)) longMinInvalid.add(id)
        }
    }

    /** 関数の表（テスト用）。 */
    fun table(): Map<String, Entry> = funcs

    private fun errorCode(e: Throwable): String {
        if (e is Err) return e.code
        for (m in mappers) {
            val c = m(e)
            if (c != null) return c
        }
        return "!INVALID"
    }

    /** 1 行を処理して返す 1 行（改行なし）。null は終了。 */
    fun handle(line: String): String? {
        if (line == "!quit") return null
        if (line == "!hello") return "OK\thikarikit-runner\tkotlin\t$VERSION\t${funcs.size}"
        if (line == "!list") return "OK\t" + funcs.keys.joinToString("|")
        val fields = line.split("\t")
        val en = funcs[fields[0]] ?: return "ERR\t!PROTOCOL\t" + oneLine("この実行役にない関数です: " + fields[0])
        val nraw = fields.size - 1
        var required = 0
        for (i in en.types.indices) if (!en.types[i].endsWith("?")) required = i + 1
        if (nraw < required || nraw > en.types.size) {
            return "ERR\t!PROTOCOL\t" + oneLine("引数の数が違います（$required〜${en.types.size} 個。受け取ったのは $nraw 個）")
        }
        val args = arrayOfNulls<Any?>(en.types.size)
        try {
            for (i in en.types.indices) {
                var t = en.types[i]
                val optional = t.endsWith("?")
                if (optional) t = t.substring(0, t.length - 1)
                if (i >= nraw || fields[i + 1] == Codec.NULL) {
                    if (!optional) throw ProtocolException("${i + 1} 番目の引数は省略できません")
                    args[i] = null
                } else {
                    args[i] = Codec.parse(t, fields[i + 1])
                }
            }
        } catch (e: ProtocolException) {
            return "ERR\t!PROTOCOL\t" + oneLine(e.message ?: "")
        } catch (e: Err) {
            // 形は合うが存在しない日付（2100-02-29・0000-01-01）は !INVALID
            return "ERR\t" + oneLine(e.code) + "\t" + oneLine(e.message.toString())
        }
        if (longMinInvalid.contains(fields[0])) {
            for (i in en.types.indices) {
                if (en.types[i].startsWith("long") && args[i] is Long && (args[i] as Long) == Long.MIN_VALUE) {
                    return "ERR\t!INVALID\t[" + ComErrorCodes.INT64_MIN + "] 64 ビットの最小値は受けません"
                }
            }
        }
        return try {
            "OK\t" + Codec.format(en.ret, en.fn(args))
        } catch (e: ProtocolException) {
            "ERR\t!PROTOCOL\t" + oneLine(e.message ?: "")
        } catch (e: IllegalArgumentException) {
            "ERR\t" + oneLine(errorCode(e)) + "\t" + oneLine(e.message.toString())
        } catch (e: Err) {
            "ERR\t" + oneLine(e.code) + "\t" + oneLine(e.message.toString())
        } catch (e: Exception) {
            "ERR\t!INTERNAL\t" + oneLine(e.javaClass.simpleName + ": " + e.message)
        } catch (e: StackOverflowError) {
            "ERR\t!INTERNAL\tStackOverflowError"
        }
    }

    companion object {
        const val VERSION = "1.0.0"

        /** クラス名の前半（hikarikit のパッケージ名ではなくモジュール名）。 */
        private val MODULES = listOf("Dates", "Text", "Number", "Money", "File", "Tax", "Law", "Medical", "Finance", "Nayose", "Tsugo", "Shokomi", "Doitsu", "DatesCalc", "DatesText", "DatesCalendar", "Koyomi")

        /**
         * 拡充の新しいモジュール（docs/porting-guide-4.md）。Bizcore は共通の部品（エラーの表記の対応だけを登録する）。
         * 拡充のモジュールの関数は、long の引数の −2^63 を !INVALID にする。
         */
        private val EXPANSION = listOf("Bizcore", "Time", "DatesTerms", "Kintai", "Encoding", "TextCheck", "Fixed", "Csv",
            "Numtext", "Allocate", "Kinshu", "DecimalFormat", "Units", "Migrate", "Codemap", "ReconcileTotals", "Delta", "Validate",
            "Stats", "Ranking", "Aggregate", "Ratio", "Tree", "Bom", "Hiercode", "Report", "Chihouzei", "Kokuho", "Fukushi", "Gyousei",
            "Shuunou", "KoumuinKyuyo", "KoumuinTeate", "KimatsuKinben", "Kyousai", "TaishokuTeate", "Tokubetsushoku", "Shaho", "Zaiko",
            "Kessai", "Tsuhan", "Yoyaku", "Compound")

        private fun oneLine(s: String): String = s.replace('\t', ' ').replace('\r', ' ').replace('\n', ' ')

        /** 標準入力から LF 区切りで 1 行読む（CR は行の一部）。終わりは null。 */
        private fun readLine(input: InputStream, buf: ByteArrayOutputStream): String? {
            buf.reset()
            var any = false
            while (true) {
                val c = input.read()
                if (c < 0) break
                any = true
                if (c == '\n'.code) return String(buf.toByteArray(), Charsets.UTF_8)
                buf.write(c)
            }
            return if (any) String(buf.toByteArray(), Charsets.UTF_8) else null
        }

        @JvmStatic
        fun main(args: Array<String>) {
            val r = Runner()
            val input = BufferedInputStream(System.`in`, 1 shl 16)
            val out = BufferedOutputStream(System.out, 1 shl 16)
            val buf = ByteArrayOutputStream()
            while (true) {
                val line = readLine(input, buf) ?: break
                val res = r.handle(line) ?: break
                out.write(res.toByteArray(Charsets.UTF_8))
                out.write('\n'.code)
                out.flush()
            }
            out.flush()
        }
    }
}
