package com.mileagetechno.hikarikit.runner;

import com.mileagetechno.hikarikit.ComErrorCodes;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.Charset;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * JP Hikari Kit Java 版の実行役。取り決めは docs/runner-protocol.md。
 * モジュールごとのクラス（DatesFns など）は、ビルドに入ったものだけを名前で探して使う。
 */
public final class Runner {
    static final String VERSION = "1.0.0";
    private static final Charset UTF8 = Charset.forName("UTF-8");
    /** {クラス名の前半, ...}。hikarikit のパッケージ名ではなくモジュール名。 */
    private static final String[] MODULES = {"Dates", "Text", "Number", "Money", "File", "Tax", "Law", "Medical",
        "Finance", "Nayose", "Tsugo", "Shokomi", "Doitsu", "DatesCalc", "DatesText", "DatesCalendar", "Koyomi"};
    /**
     * 拡充の新しいモジュール（docs/porting-guide-4.md）。Bizcore は共通の部品（エラーの表記の対応だけを登録する）。
     * 拡充のモジュールの関数は、long の引数の −2^63 を !INVALID にする（docs/boundary-rules.md §3.1）。
     */
    private static final String[] EXPANSION = {"Bizcore", "Time", "DatesTerms", "Kintai", "Encoding", "TextCheck", "Fixed", "Csv",
        "Numtext", "Allocate", "Kinshu", "DecimalFormat", "Units", "Migrate", "Codemap", "ReconcileTotals", "Delta", "Validate",
        "Stats", "Ranking", "Aggregate", "Ratio", "Tree", "Bom", "Hiercode", "Report", "Chihouzei", "Kokuho", "Fukushi", "Gyousei",
        "Shuunou", "KoumuinKyuyo", "KoumuinTeate", "KimatsuKinben", "Kyousai", "TaishokuTeate", "Tokubetsushoku", "Shaho", "Zaiko",
        "Kessai", "Tsuhan", "Yoyaku", "Compound"};

    private final Map<String, Reg.Entry> funcs = new TreeMap<String, Reg.Entry>();
    private final java.util.Set<String> longMinInvalid = new java.util.HashSet<String>();

    Runner() {
        Reg reg = new Reg(funcs, mappers);
        for (String m : MODULES) {
            register(reg, m, false);
        }
        for (String m : EXPANSION) {
            register(reg, m, true);
        }
    }

    private void register(Reg reg, String m, boolean expansion) {
        java.util.Set<String> before = new java.util.HashSet<String>(funcs.keySet());
        {
            try {
                Class<?> c = Class.forName("com.mileagetechno.hikarikit.runner." + m + "Fns");
                c.getDeclaredMethod("register", Reg.class).invoke(null, reg);
            } catch (ClassNotFoundException e) {
                return; // 組み立てで外されたモジュール
            } catch (ReflectiveOperationException e) {
                throw new IllegalStateException(m + "Fns を読み込めません: " + e, e);
            } catch (LinkageError e) {
                return; // 依存するクラスが無い
            }
        }
        if (expansion) {
            for (String id : funcs.keySet()) {
                if (!before.contains(id)) {
                    longMinInvalid.add(id);
                }
            }
        }
    }

    /** 関数の表（テスト用）。 */
    Map<String, Reg.Entry> table() {
        return funcs;
    }

    static String oneLine(String s) {
        return s.replace('\t', ' ').replace('\r', ' ').replace('\n', ' ');
    }

    private final List<Reg.ErrMap> mappers = new ArrayList<Reg.ErrMap>();

    String errorCode(Throwable e) {
        if (e instanceof Err) {
            return ((Err) e).code;
        }
        for (Reg.ErrMap m : mappers) {
            String c = m.code(e);
            if (c != null) {
                return c;
            }
        }
        return "!INVALID";
    }

    /** 1 行を処理して返す 1 行（改行なし）。null は終了。 */
    String handle(String line) {
        if (line.equals("!quit")) {
            return null;
        }
        if (line.equals("!hello")) {
            return "OK\thikarikit-runner\tjava\t" + VERSION + "\t" + funcs.size();
        }
        if (line.equals("!list")) {
            StringBuilder sb = new StringBuilder("OK\t");
            boolean first = true;
            for (String id : funcs.keySet()) {
                if (!first) {
                    sb.append('|');
                }
                first = false;
                sb.append(id);
            }
            return sb.toString();
        }
        String[] fields = line.split("\t", -1);
        Reg.Entry en = funcs.get(fields[0]);
        if (en == null) {
            return "ERR\t!PROTOCOL\t" + oneLine("この実行役にない関数です: " + fields[0]);
        }
        int nraw = fields.length - 1;
        int required = 0;
        for (int i = 0; i < en.types.length; i++) {
            if (!en.types[i].endsWith("?")) {
                required = i + 1;
            }
        }
        if (nraw < required || nraw > en.types.length) {
            return "ERR\t!PROTOCOL\t" + oneLine("引数の数が違います（" + required + "〜" + en.types.length
                    + " 個。受け取ったのは " + nraw + " 個）");
        }
        Object[] args = new Object[en.types.length];
        try {
            for (int i = 0; i < en.types.length; i++) {
                String t = en.types[i];
                boolean optional = t.endsWith("?");
                if (optional) {
                    t = t.substring(0, t.length() - 1);
                }
                if (i >= nraw || fields[i + 1].equals(Codec.NULL)) {
                    if (!optional) {
                        throw new ProtocolException((i + 1) + " 番目の引数は省略できません");
                    }
                    args[i] = null;
                } else {
                    args[i] = Codec.parse(t, fields[i + 1]);
                }
            }
        } catch (ProtocolException e) {
            return "ERR\t!PROTOCOL\t" + oneLine(e.getMessage());
        } catch (Err e) {
            // 形は合うが存在しない日付（2100-02-29・0000-01-01）は !INVALID
            return "ERR\t" + oneLine(e.code) + "\t" + oneLine(String.valueOf(e.getMessage()));
        }
        if (longMinInvalid.contains(fields[0])) {
            for (int i = 0; i < en.types.length; i++) {
                if (en.types[i].startsWith("long") && args[i] instanceof Long && ((Long) args[i]).longValue() == Long.MIN_VALUE) {
                    return "ERR\t!INVALID\t[" + ComErrorCodes.INT64_MIN + "] 64 ビットの最小値は受けません";
                }
            }
        }
        try {
            Object value = en.fn.call(args);
            return "OK\t" + Codec.format(en.ret, value);
        } catch (ProtocolException e) {
            return "ERR\t!PROTOCOL\t" + oneLine(e.getMessage());
        } catch (IllegalArgumentException e) {
            return "ERR\t" + oneLine(errorCode(e)) + "\t" + oneLine(String.valueOf(e.getMessage()));
        } catch (Err e) {
            return "ERR\t" + oneLine(e.code) + "\t" + oneLine(String.valueOf(e.getMessage()));
        } catch (Exception e) {
            return "ERR\t!INTERNAL\t" + oneLine(e.getClass().getSimpleName() + ": " + e.getMessage());
        } catch (StackOverflowError e) {
            return "ERR\t!INTERNAL\tStackOverflowError";
        }
    }

    /** 標準入力から LF 区切りで 1 行読む（CR は行の一部）。終わりは null。 */
    private static String readLine(InputStream in, ByteArrayOutputStream buf) throws IOException {
        buf.reset();
        int c;
        boolean any = false;
        while ((c = in.read()) >= 0) {
            any = true;
            if (c == '\n') {
                return new String(buf.toByteArray(), UTF8);
            }
            buf.write(c);
        }
        return any ? new String(buf.toByteArray(), UTF8) : null;
    }

    public static void main(String[] args) throws IOException {
        Runner r = new Runner();
        InputStream in = new java.io.BufferedInputStream(System.in, 1 << 16);
        OutputStream out = new java.io.BufferedOutputStream(System.out, 1 << 16);
        ByteArrayOutputStream buf = new ByteArrayOutputStream();
        String line;
        while ((line = readLine(in, buf)) != null) {
            String res = r.handle(line);
            if (res == null) {
                break;
            }
            out.write(res.getBytes(UTF8));
            out.write('\n');
            out.flush();
        }
        out.flush();
    }
}
