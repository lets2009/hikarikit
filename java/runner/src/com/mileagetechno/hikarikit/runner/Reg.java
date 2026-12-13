package com.mileagetechno.hikarikit.runner;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/** 関数の表への登録口と、引数の取り出し。 */
final class Reg {
    static final class Entry {
        final String[] types;
        final String ret;
        final Fn fn;

        Entry(String[] types, String ret, Fn fn) {
            this.types = types;
            this.ret = ret;
            this.fn = fn;
        }
    }

    /** 例外 → エラーの表記（!RANGE など）。自分のものでなければ null。 */
    interface ErrMap {
        String code(Throwable e);
    }

    private final Map<String, Entry> map;
    private final List<ErrMap> mappers;

    Reg(Map<String, Entry> map, List<ErrMap> mappers) {
        this.map = map;
        this.mappers = mappers;
    }

    void addErrMap(ErrMap m) {
        mappers.add(m);
    }

    /** 場所つきの誤りなど、ほかより先に見る対応を足す。 */
    void addErrMapFirst(ErrMap m) {
        mappers.add(0, m);
    }

    /** types は空白区切りの型の並び。末尾 ? は省略可。 */
    void add(String id, String types, String ret, Fn fn) {
        String[] t = types.isEmpty() ? new String[0] : types.split(" ");
        map.put(id, new Entry(t, ret, fn));
    }

    // ---- 引数の取り出し ----
    static int i(Object[] a, int k) {
        return ((Number) a[k]).intValue();
    }

    static long l(Object[] a, int k) {
        return ((Number) a[k]).longValue();
    }

    static String s(Object[] a, int k) {
        return (String) a[k];
    }

    static boolean b(Object[] a, int k) {
        return ((Boolean) a[k]).booleanValue();
    }

    static LocalDate d(Object[] a, int k) {
        return (LocalDate) a[k];
    }

    @SuppressWarnings("unchecked")
    static List<LocalDate> dates(Object[] a, int k) {
        return (List<LocalDate>) a[k];
    }

    @SuppressWarnings("unchecked")
    static List<List<String>> table(Object[] a, int k) {
        return (List<List<String>>) a[k];
    }

    static byte[] bytes(Object[] a, int k) {
        return (byte[]) a[k];
    }
}
