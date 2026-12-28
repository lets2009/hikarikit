package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.io.ByteArrayOutputStream;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** 1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通）。Java の Charset は使わない。 */
final class TableCodec {
    /** 変換表の 1 項目。{@code flag}: 0 往復・1 Unicode→バイトだけ・3 バイト→Unicodeだけ。 */
    static final class Entry {
        final int code;
        final int[] cps;
        final int flag;

        Entry(int code, int[] cps, int flag) {
            this.code = code;
            this.cps = cps;
            this.flag = flag;
        }
    }

    /** {@link #find} の結果。 */
    static final class Found {
        final int length;
        final boolean single;
        final int code;

        Found(int length, boolean single, int code) {
            this.length = length;
            this.single = single;
            this.code = code;
        }
    }

    /** 「代わりの文字」（?）。 */
    private static final int SUBCHAR = 0x3F;

    private final int so;
    private final int si;
    private final boolean stateful;
    private final Map<Integer, int[]> sdec = new HashMap<Integer, int[]>();
    private final Map<Long, Long> senc = new HashMap<Long, Long>();
    private final Map<Integer, int[]> ddec = new HashMap<Integer, int[]>();
    private final Map<Long, Long> denc = new HashMap<Long, Long>();
    private final Set<Integer> leads = new HashSet<Integer>();
    private int maxseq = 1;

    /** so・si は -1 ならシフトなし。 */
    TableCodec(List<Entry> sentries, List<Entry> dentries, int so, int si) {
        this.so = so;
        this.si = si;
        this.stateful = so >= 0;
        for (Entry e : sentries) {
            if (e.flag == 0 || e.flag == 3) {
                if (!sdec.containsKey(Integer.valueOf(e.code))) {
                    sdec.put(Integer.valueOf(e.code), e.cps);
                }
            }
            if (e.flag == 0 || e.flag == 1) {
                put(senc, e);
            }
        }
        for (Entry e : dentries) {
            if (e.flag == 0 || e.flag == 3) {
                if (!ddec.containsKey(Integer.valueOf(e.code))) {
                    ddec.put(Integer.valueOf(e.code), e.cps);
                }
            }
            if (e.flag == 0 || e.flag == 1) {
                put(denc, e);
            }
        }
        for (Integer c : ddec.keySet()) {
            leads.add(Integer.valueOf(c.intValue() >> 8));
        }
    }

    private static long key(int[] cps, int off, int len) {
        if (len == 1) {
            return cps[off];
        }
        return (1L << 42) | ((long) cps[off] << 21) | cps[off + 1];
    }

    private void put(Map<Long, Long> enc, Entry e) {
        if (e.cps.length > maxseq) {
            maxseq = e.cps.length;
        }
        long k = e.cps.length == 1 || e.cps.length == 2 ? key(e.cps, 0, e.cps.length) : -1L - e.cps.length;
        Long old = enc.get(Long.valueOf(k));
        long oldCode = old == null ? 0 : old.longValue() >> 1;
        long oldFlag = old == null ? 0 : old.longValue() & 1;
        if (old == null || (e.flag == 0 && oldFlag != 0) || (e.flag == oldFlag && e.code < oldCode)) {
            enc.put(Long.valueOf(k), Long.valueOf(((long) e.code << 1) | e.flag));
        }
    }

    /** s[i..] の先頭から変換できる最長の並び。無ければ null。 */
    Found find(int[] s, int i) {
        int[] lens = maxseq >= 2 ? new int[] {2, 1} : new int[] {1};
        for (int length : lens) {
            if (i + length <= s.length) {
                long k = key(s, i, length);
                Long v = senc.get(Long.valueOf(k));
                if (v != null) {
                    return new Found(length, true, (int) (v.longValue() >> 1));
                }
                v = denc.get(Long.valueOf(k));
                if (v != null) {
                    return new Found(length, false, (int) (v.longValue() >> 1));
                }
            }
        }
        return null;
    }

    /** onError 0 エラー（!INVALID@位置）・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす。 */
    byte[] encode(int[] s, int onError) {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        boolean shifted = false;
        int i = 0;
        while (i < s.length) {
            Found r = find(s, i);
            if (r == null) {
                if (onError == 0) {
                    throw HikariKitError.invalid(Integer.toString(i), "不正な値です", EncodingErrorCodes.CHAR_NOT_CONVERTIBLE);
                }
                if (onError == 1) {
                    if (shifted) {
                        out.write(si);
                        shifted = false;
                    }
                    out.write(SUBCHAR);
                }
                i++;
                continue;
            }
            if (r.single) {
                if (shifted) {
                    out.write(si);
                    shifted = false;
                }
                out.write(r.code);
            } else {
                if (stateful && !shifted) {
                    out.write(so);
                    shifted = true;
                }
                out.write(r.code >> 8);
                out.write(r.code & 0xFF);
            }
            i += r.length;
        }
        if (shifted) {
            out.write(si);
        }
        return out.toByteArray();
    }

    private static void append(StringBuilder out, int[] cps) {
        for (int c : cps) {
            out.appendCodePoint(c);
        }
    }

    /** onError 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。 */
    String decode(byte[] d, int onError) {
        StringBuilder out = new StringBuilder();
        boolean shifted = false;
        int i = 0;
        int n = d.length;
        while (i < n) {
            int b = d[i] & 0xFF;
            if (stateful) {
                if (!shifted && b == so) {
                    shifted = true;
                    i++;
                    continue;
                }
                if (b == si) {
                    shifted = false;
                    i++;
                    continue;
                }
            }
            if (shifted || (!stateful && leads.contains(Integer.valueOf(b)) && !sdec.containsKey(Integer.valueOf(b)))) {
                if (i + 1 >= n) {
                    i += bad(out, onError, i, 1);
                    continue;
                }
                int[] cps = ddec.get(Integer.valueOf((b << 8) | (d[i + 1] & 0xFF)));
                if (cps == null) {
                    i += bad(out, onError, i, 2);
                } else {
                    append(out, cps);
                    i += 2;
                }
                continue;
            }
            int[] cps = sdec.get(Integer.valueOf(b));
            if (cps == null) {
                i += bad(out, onError, i, 1);
            } else {
                append(out, cps);
                i++;
            }
        }
        if (shifted && onError == 0) {
            throw HikariKitError.invalid(Integer.toString(n), "不正な値です", EncodingErrorCodes.BAD_BYTES);
        }
        return out.toString();
    }

    private static int bad(StringBuilder out, int onError, int pos, int length) {
        if (onError == 0) {
            throw HikariKitError.invalid(Integer.toString(pos), "不正な値です", EncodingErrorCodes.BAD_BYTES);
        }
        if (onError == 1) {
            out.append('�');
        }
        return length;
    }
}
