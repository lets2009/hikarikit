// 実行役の list 型の引数（List<object>）を、モジュールの関数が受ける型の一覧にする小さな部品。
using System.Collections.Generic;
using System.Numerics;

namespace HikariKitRunner
{
    internal static class ListArgs
    {
        public static List<long> Longs(object v)
        {
            var r = new List<long>();
            foreach (object x in (List<object>)v) r.Add((long)x);
            return r;
        }

        public static List<int> Ints(object v)
        {
            var r = new List<int>();
            foreach (object x in (List<object>)v) r.Add((int)x);
            return r;
        }

        public static List<string> Strings(object v)
        {
            var r = new List<string>();
            foreach (object x in (List<object>)v) r.Add((string)x);
            return r;
        }

        public static List<bool> Bools(object v)
        {
            var r = new List<bool>();
            foreach (object x in (List<object>)v) r.Add((bool)x);
            return r;
        }

        public static List<System.DateTime> Dates(object v)
        {
            var r = new List<System.DateTime>();
            foreach (object x in (List<object>)v) r.Add((System.DateTime)x);
            return r;
        }

        /// <summary>table 型の引数（List&lt;string[]&gt;）</summary>
        public static List<string[]> Table(object v)
        {
            return (List<string[]>)v;
        }
    }
}
