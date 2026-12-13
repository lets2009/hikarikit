package com.mileagetechno.hikarikit.runner;

import java.util.ArrayList;
import java.util.List;

/** 一覧の引数（list:string・list:int・list:long）の取り出し。 */
final class Args {
    private Args() {
    }

    static List<String> strs(Object[] a, int k) {
        List<String> out = new ArrayList<String>();
        for (Object x : (List<?>) a[k]) {
            out.add((String) x);
        }
        return out;
    }

    static List<Integer> ints(Object[] a, int k) {
        List<Integer> out = new ArrayList<Integer>();
        for (Object x : (List<?>) a[k]) {
            out.add((Integer) x);
        }
        return out;
    }

    static List<Long> longs(Object[] a, int k) {
        List<Long> out = new ArrayList<Long>();
        for (Object x : (List<?>) a[k]) {
            out.add((Long) x);
        }
        return out;
    }
}
