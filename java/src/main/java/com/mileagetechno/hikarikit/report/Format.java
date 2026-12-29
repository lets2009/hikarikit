package com.mileagetechno.hikarikit.report;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import com.mileagetechno.hikarikit.bizcore.Spec;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** 表示の整え（report.format.*）。表示幅は半角（ASCII と半角カナ）が 1・それ以外は 2。制御文字は幅を決められない。 */
public final class Format {
    private Format() {
    }

    private static final List<String> BLANK_KNOWN = Arrays.asList("cols", "mode", "starts");
    private static final String FW_DIGIT = "０１２３４５６７８９";

    private static int cpWidth(int o) {
        if (o < 0x20 || o == 0x7F) {
            throw HikariKitError.invalidMsg("制御文字は幅を決められません", ReportErrorCodes.CONTROL_CHAR);
        }
        // 0x20 未満は上で INVALID にしてあるので、半角 ASCII は 0x7E 以下だけでよい
        if (o <= 0x7E || (o >= 0xFF61 && o <= 0xFF9F)) {
            return 1;
        }
        return 2;
    }

    private static int width(String s) {
        int w = 0;
        int i = 0;
        while (i < s.length()) {
            int cp = s.codePointAt(i);
            w += cpWidth(cp);
            i += Character.charCount(cp);
        }
        return w;
    }

    private static int needRange(int v, int lo, int hi) {
        return needRange(v, lo, hi, ComErrorCodes.BAD_ENUM);
    }

    private static int needRange(int v, int lo, int hi, String code) {
        if (v < lo || v > hi) {
            throw HikariKitError.invalidMsg("範囲の外です", code);
        }
        return v;
    }

    private static String rep(String s, int n) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < n; i++) {
            sb.append(s);
        }
        return sb.toString();
    }

    /** 同じ値が続く所を空欄にする。spec: cols（対象の列）・mode（0 は上の列まで全部同じなら、1 は列ごと）・starts（空欄にしない行番号）。 */
    public static List<List<String>> blankRepeats(List<List<String>> table, String spec) {
        try {
            return implBlankRepeats(table, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_FORMAT_BLANK_REPEATS, new Object[] {table, spec});
        }
    }

    private static List<List<String>> implBlankRepeats(List<List<String>> table, String spec) {
        List<List<String>> rows = needRows(table);
        Map<String, String> sp = Spec.parse(spec, BLANK_KNOWN, Util.NONE);
        List<Integer> cols = Util.cols(sp.containsKey("cols") ? sp.get("cols") : "", "cols");
        long mode = Spec.specInt(sp, "mode", 0L, 1L, 0L);
        List<Integer> st = Util.cols(sp.containsKey("starts") ? sp.get("starts") : "", "starts");
        int w = Util.rect(rows);
        for (Integer c : cols) {
            if (c > w) {
                throw HikariKitError.invalidMsg("列番号が列数を超えています", ReportErrorCodes.COLUMN_OUT_OF_TABLE);
            }
        }
        Set<Integer> starts = new HashSet<Integer>(st);
        List<List<String>> out = new ArrayList<List<String>>();
        for (int i = 0; i < rows.size(); i++) {
            List<String> r = rows.get(i);
            List<String> row = new ArrayList<String>(r);
            if (i > 0 && !starts.contains(i + 1)) {
                List<String> prev = rows.get(i - 1);
                boolean same = true;
                for (Integer c : cols) {
                    boolean eq = r.get(c - 1).equals(prev.get(c - 1));
                    if (mode == 0) {
                        same = same && eq;
                        if (same) {
                            row.set(c - 1, "");
                        }
                    } else if (eq) {
                        row.set(c - 1, "");
                    }
                }
            }
            out.add(row);
        }
        return out;
    }

    /** 表示幅（半角 ASCII・半角カナは 1、それ以外は 2。制御文字は INVALID）。 */
    public static int displayWidth(String text) {
        try {
            return implDisplayWidth(text);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_FORMAT_DISPLAY_WIDTH, new Object[] {text});
        }
    }

    private static int implDisplayWidth(String text) {
        return width(text);
    }

    /** 幅 width に整える。align は 0 左・1 右・2 中央、overflow は 0 なら RANGE・1 なら切り詰める。 */
    public static String fit(String text, int width, int align, int overflow) {
        try {
            return implFit(text, width, align, overflow);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_FORMAT_FIT, new Object[] {text, width, align, overflow});
        }
    }

    private static String implFit(String text, int width, int align, int overflow) {
        int w = needRange(width, 0, 1000, ReportErrorCodes.BAD_WIDTH);
        int al = needRange(align, 0, 2);
        int ov = needRange(overflow, 0, 1);
        int tw = width(text);
        if (tw > w) {
            if (ov == 0) {
                throw HikariKitError.range("幅に入りません", ReportErrorCodes.TEXT_TOO_WIDE);
            }
            StringBuilder cut = new StringBuilder();
            int acc = 0;
            int i = 0;
            while (true) { // tw > w なので、文字列の終わりの前に必ず break する
                int cp = text.codePointAt(i);
                int cw = cpWidth(cp);
                if (acc + cw > w) {
                    break;
                }
                cut.appendCodePoint(cp);
                acc += cw;
                i += Character.charCount(cp);
            }
            text = cut.toString();
            tw = acc;
        }
        int extra = w - tw;
        if (al == 0) {
            return text + rep(" ", extra);
        }
        if (al == 1) {
            return rep(" ", extra) + text;
        }
        int left = extra / 2;
        return rep(" ", left) + text + rep(" ", extra - left);
    }

    /**
     * 金額の書き方。negStyle は 0 マイナス・1 ▲・2 △・3 括弧・4 後ろのマイナス。comma は 3 桁区切り、fullwidth は全角。
     * width が 0 でなければ右寄せ（幅に入らなければ RANGE）。
     */
    public static String amount(String value, int width, int negStyle, boolean comma, boolean fullwidth) {
        try {
            return implAmount(value, width, negStyle, comma, fullwidth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_FORMAT_AMOUNT, new Object[] {value, width, negStyle, comma, fullwidth});
        }
    }

    private static String implAmount(String value, int width, int negStyle, boolean comma, boolean fullwidth) {
        Dec d = parseDec(value);
        int w = needRange(width, 0, 1000, ReportErrorCodes.BAD_WIDTH);
        int ns = needRange(negStyle, 0, 4);
        boolean neg = d.m.signum() < 0;
        String body = fmtDec(d.m.abs(), d.sc);
        int dot = body.indexOf('.');
        String ip = dot < 0 ? body : body.substring(0, dot);
        String fp = dot < 0 ? "" : body.substring(dot + 1);
        if (comma) {
            List<String> g = new ArrayList<String>();
            while (ip.length() > 3) {
                g.add(ip.substring(ip.length() - 3));
                ip = ip.substring(0, ip.length() - 3);
            }
            g.add(ip);
            StringBuilder sb = new StringBuilder();
            for (int i = g.size() - 1; i >= 0; i--) {
                sb.append(g.get(i));
                if (i > 0) {
                    sb.append(',');
                }
            }
            ip = sb.toString();
        }
        String s = ip + (fp.isEmpty() ? "" : "." + fp);
        if (fullwidth) {
            StringBuilder res = new StringBuilder();
            for (int i = 0; i < s.length(); i++) {
                char ch = s.charAt(i);
                if (ch == ',') {
                    res.append('，');
                } else if (ch == '.') {
                    res.append('．');
                } else {
                    res.append(FW_DIGIT.charAt(ch - '0'));
                }
            }
            s = res.toString();
        }
        if (neg) {
            if (ns == 0) {
                s = (fullwidth ? "－" : "-") + s;
            } else if (ns == 1) {
                s = "▲" + s;
            } else if (ns == 2) {
                s = "△" + s;
            } else if (ns == 3) {
                s = fullwidth ? "（" + s + "）" : "(" + s + ")";
            } else {
                s = s + (fullwidth ? "－" : "-");
            }
        }
        int tw = width(s);
        if (tw > w && w > 0) {
            throw HikariKitError.range("幅に入りません", ReportErrorCodes.TEXT_TOO_WIDE);
        }
        String pad = fullwidth ? "　" : " ";
        if (w > 0) {
            int unit = fullwidth ? 2 : 1;
            int k = (w - tw) / unit;
            s = rep(pad, k) + s;
            if ((w - tw) % unit != 0) {
                s = " " + s;
            }
        }
        return s;
    }
}
