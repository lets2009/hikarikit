#if HAS_ENCODING
using System.Collections.Generic;
using MileageTechno.HikariKit.CharEncoding;

namespace HikariKitRunner
{
    internal static class EncodingFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "encoding.convert.apply_replace_table", "string string", "string", a => CharConvert.ApplyReplaceTable((string)a[0], (string)a[1]));
            Program.Add(t, "encoding.utf8.encode", "string", "bytes", a => Utf8.Encode((string)a[0]));
            Program.Add(t, "encoding.utf8.decode", "bytes", "string", a => Utf8.Decode((byte[])a[0]));
            Program.Add(t, "encoding.utf8.is_valid", "bytes", "bool", a => Utf8.IsValid((byte[])a[0]));
            Program.Add(t, "encoding.utf16.encode", "string enum bool", "bytes", a => Utf16.Encode((string)a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "encoding.utf16.decode", "bytes enum", "string", a => Utf16.Decode((byte[])a[0], (int)a[1]));
            Program.Add(t, "encoding.bom.detect", "bytes", "string", a => Bom.Detect((byte[])a[0]));
            Program.Add(t, "encoding.bom.strip", "bytes", "bytes", a => Bom.Strip((byte[])a[0]));
            Program.Add(t, "encoding.cp932.encode", "string enum string", "bytes", a => Cp932.Encode((string)a[0], (int)a[1], (string)a[2]));
            Program.Add(t, "encoding.cp932.find_unconvertible", "string string", "long", a => Cp932.FindUnconvertible((string)a[0], (string)a[1]));
            Program.Add(t, "encoding.cp932.decode", "bytes enum", "string", a => Cp932.Decode((byte[])a[0], (int)a[1]));
            Program.Add(t, "encoding.ebcdic.encode", "string enum enum", "bytes", a => Ebcdic.Encode((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "encoding.ebcdic.decode", "bytes enum enum", "string", a => Ebcdic.Decode((byte[])a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "encoding.ebcdic.find_unconvertible", "string enum", "long", a => Ebcdic.FindUnconvertible((string)a[0], (int)a[1]));
            Program.Add(t, "encoding.ebcdic.is_valid", "bytes enum", "bool", a => Ebcdic.IsValid((byte[])a[0], (int)a[1]));
            Program.Add(t, "encoding.custom.check_table", "string", "long", a => Custom.CheckTable((string)a[0]));
            Program.Add(t, "encoding.custom.encode", "string string enum", "bytes", a => Custom.Encode((string)a[0], (string)a[1], (int)a[2]));
            Program.Add(t, "encoding.custom.decode", "bytes string enum", "string", a => Custom.Decode((byte[])a[0], (string)a[1], (int)a[2]));
        }
    }
}
#endif
