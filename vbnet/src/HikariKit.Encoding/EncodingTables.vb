' JP Hikari Kit 文字コードモジュールの表（VB.NET 版）。tools/embed_encoding.py が data/encoding/ から作る。手で編集しない。
'
' EbcdicData の表は、ICU（International Components for Unicode）の変換表（.ucm）を小さな表にしたもの。権利表示:
'   Copyright (C) 2016 and later: Unicode, Inc. and others.
'   Copyright (C) 1995-2007 International Business Machines Corporation and others.
'   License: Unicode License v3（全文は data/encoding/LICENSE-ICU-DATA-UNICODE-V3.txt、説明は LICENSE-THIRD-PARTY.md の 5）。
' Cp932Data の表は、CP932 の 2 バイト文字と Unicode の対応（事実の対応表）。

Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.CharEncoding

    ''' <summary>CP932（Windows の Shift_JIS）の 2 バイト文字 → Unicode の表。</summary>
    Friend NotInheritable Class Cp932Data

        Private Sub New()
        End Sub

        ''' <summary>表の本文（data/encoding/cp932.txt の全行。つなぎ合わせて読む）</summary>
        Friend Shared ReadOnly Parts As String() = New String() {
            "# CP932 の 2 バイト文字 → Unicode（tools/gen_encoding_tables.py が作る。手で編集しない）" & vbLf &
            "# 形式: バイト列(16進4桁) Unicode(16進) 個数。連続は 1 行にまとめる。1 バイトの文字は規則（00-7F は同じ・A1-DF は U+FF61〜）" & vbLf &
            "# 元: Python の cp932 を全件読んだもの（標準ライブラリ）" & vbLf &
            "8140 3000 3" & vbLf &
            "8143 FF0C 1" & vbLf &
            "8144 FF0E 1" & vbLf &
            "8145 30FB 1" & vbLf &
            "8146 FF1A 2" & vbLf &
            "8148 FF1F 1" & vbLf &
            "8149 FF01 1" & vbLf &
            "814A 309B 2" & vbLf &
            "814C 00B4 1" & vbLf &
            "814D FF40 1" & vbLf &
            "814E 00A8 1" & vbLf &
            "814F FF3E 1" & vbLf &
            "8150 FFE3 1" & vbLf &
            "8151 FF3F 1" & vbLf &
            "8152 30FD 2" & vbLf &
            "8154 309D 2" & vbLf &
            "8156 3003 1" & vbLf &
            "8157 4EDD 1" & vbLf &
            "8158 3005 3" & vbLf &
            "815B 30FC 1" & vbLf &
            "815C 2015 1" & vbLf &
            "815D 2010 1" & vbLf &
            "815E FF0F 1" & vbLf &
            "815F FF3C 1" & vbLf &
            "8160 FF5E 1" & vbLf &
            "8161 2225 1" & vbLf &
            "8162 FF5C 1" & vbLf &
            "8163 2026 1" & vbLf &
            "8164 2025 1" & vbLf &
            "8165 2018 2" & vbLf &
            "8167 201C 2" & vbLf &
            "8169 FF08 2" & vbLf &
            "816B 3014 2" & vbLf &
            "816D FF3B 1" & vbLf &
            "816E FF3D 1" & vbLf &
            "816F FF5B 1" & vbLf &
            "8170 FF5D 1" & vbLf &
            "8171 3008 10" & vbLf &
            "817B FF0B 1" & vbLf &
            "817C FF0D 1" & vbLf &
            "817D 00B1 1" & vbLf &
            "817E 00D7 1" & vbLf &
            "8180 00F7 1" & vbLf &
            "8181 FF1D 1" & vbLf &
            "8182 2260 1" & vbLf &
            "8183 FF1C 1" & vbLf &
            "8184 FF1E 1" & vbLf &
            "8185 2266 2" & vbLf &
            "8187 221E 1" & vbLf &
            "8188 2234 1" & vbLf &
            "8189 2642 1" & vbLf &
            "818A 2640 1" & vbLf &
            "818B 00B0 1" & vbLf &
            "818C 2032 2" & vbLf &
            "818E 2103 1" & vbLf &
            "818F FFE5 1" & vbLf &
            "8190 FF04 1" & vbLf &
            "8191 FFE0 2" & vbLf &
            "8193 FF05 1" & vbLf &
            "8194 FF03 1" & vbLf &
            "8195 FF06 1" & vbLf &
            "8196 FF0A 1" & vbLf &
            "8197 FF20 1" & vbLf &
            "8198 00A7 1" & vbLf &
            "8199 2606 1" & vbLf &
            "819A 2605 1" & vbLf &
            "819B 25CB 1" & vbLf &
            "819C 25CF 1" & vbLf &
            "819D 25CE 1" & vbLf &
            "819E 25C7 1" & vbLf &
            "819F 25C6 1" & vbLf &
            "81A0 25A1 1" & vbLf &
            "81A1 25A0 1" & vbLf &
            "81A2 25B3 1" & vbLf &
            "81A3 25B2 1" & vbLf &
            "81A4 25BD 1" & vbLf &
            "81A5 25BC 1" & vbLf &
            "81A6 203B 1" & vbLf &
            "81A7 3012 1" & vbLf &
            "81A8 2192 1" & vbLf &
            "81A9 2190 2" & vbLf &
            "81AB 2193 1" & vbLf &
            "81AC 3013 1" & vbLf &
            "81B8 2208 1" & vbLf &
            "81B9 220B 1" & vbLf &
            "81BA 2286 2" & vbLf &
            "81BC 2282 2" & vbLf &
            "81BE 222A 1" & vbLf &
            "81BF 2229 1" & vbLf &
            "81C8 2227 2" & vbLf &
            "81CA FFE2 1" & vbLf &
            "81CB 21D2 1" & vbLf &
            "81CC 21D4 1" & vbLf &
            "81CD 2200 1" & vbLf &
            "81CE 2203 1" & vbLf &
            "81DA 2220 1" & vbLf &
            "81DB 22A5 1" & vbLf &
            "81DC 2312 1" & vbLf &
            "81DD 2202 1" & vbLf &
            "81DE 2207 1" & vbLf &
            "81DF 2261 1" & vbLf &
            "81E0 2252 1" & vbLf &
            "81E1 226A 2" & vbLf &
            "81E3 221A 1" & vbLf &
            "81E4 223D 1" & vbLf &
            "81E5 221D 1" & vbLf &
            "81E6 2235 1" & vbLf &
            "81E7 222B 2" & vbLf &
            "81F0 212B 1" & vbLf &
            "81F1 2030 1" & vbLf &
            "81F2 266F 1" & vbLf &
            "81F3 266D 1" & vbLf &
            "81F4 266A 1" & vbLf &
            "81F5 2020 2" & vbLf &
            "81F7 00B6 1" & vbLf &
            "81FC 25EF 1" & vbLf &
            "824F FF10 10" & vbLf &
            "8260 FF21 26" & vbLf &
            "8281 FF41 26" & vbLf &
            "829F 3041 83" & vbLf &
            "8340 30A1 63" & vbLf &
            "8380 30E0 23" & vbLf &
            "839F 0391 17" & vbLf &
            "83B0 03A3 7" & vbLf &
            "83BF 03B1 17" & vbLf &
            "83D0 03C3 7" & vbLf &
            "8440 0410 6" & vbLf &
            "8446 0401 1" & vbLf &
            "8447 0416 26" & vbLf &
            "8470 0430 6" & vbLf &
            "8476 0451 1" & vbLf &
            "8477 0436 8" & vbLf &
            "8480 043E 18" & vbLf &
            "849F 2500 1" & vbLf &
            "84A0 2502 1" & vbLf &
            "84A1 250C 1" & vbLf &
            "84A2 2510 1" & vbLf &
            "84A3 2518 1" & vbLf &
            "84A4 2514 1" & vbLf &
            "84A5 251C 1" & vbLf &
            "84A6 252C 1" & vbLf &
            "84A7 2524 1" & vbLf &
            "84A8 2534 1" & vbLf &
            "84A9 253C 1" & vbLf &
            "84AA 2501 1" & vbLf &
            "84AB 2503 1" & vbLf &
            "84AC 250F 1" & vbLf &
            "84AD 2513 1" & vbLf &
            "84AE 251B 1" & vbLf &
            "84AF 2517 1" & vbLf &
            "84B0 2523 1" & vbLf &
            "84B1 2533 1" & vbLf &
            "84B2 252B 1" & vbLf &
            "84B3 253B 1" & vbLf &
            "84B4 254B 1" & vbLf &
            "84B5 2520 1" & vbLf &
            "84B6 252F 1" & vbLf &
            "84B7 2528 1" & vbLf &
            "84B8 2537 1" & vbLf &
            "84B9 253F 1" & vbLf &
            "84BA 251D 1" & vbLf &
            "84BB 2530 1" & vbLf &
            "84BC 2525 1" & vbLf &
            "84BD 2538 1" & vbLf &
            "84BE 2542 1" & vbLf &
            "8740 2460 20" & vbLf &
            "8754 2160 10" & vbLf &
            "875F 3349 1" & vbLf &
            "8760 3314 1" & vbLf &
            "8761 3322 1" & vbLf &
            "8762 334D 1" & vbLf &
            "8763 3318 1" & vbLf &
            "8764 3327 1" & vbLf &
            "8765 3303 1" & vbLf &
            "8766 3336 1" & vbLf &
            "8767 3351 1" & vbLf &
            "8768 3357 1" & vbLf &
            "8769 330D 1" & vbLf &
            "876A 3326 1" & vbLf &
            "876B 3323 1" & vbLf &
            "876C 332B 1" & vbLf &
            "876D 334A 1" & vbLf &
            "876E 333B 1" & vbLf &
            "876F 339C 3" & vbLf &
            "8772 338E 2" & vbLf &
            "8774 33C4 1" & vbLf &
            "8775 33A1 1" & vbLf &
            "877E 337B 1" & vbLf &
            "8780 301D 1" & vbLf &
            "8781 301F 1" & vbLf &
            "8782 2116 1" & vbLf &
            "8783 33CD 1" & vbLf &
            "8784 2121 1" & vbLf &
            "8785 32A4 5" & vbLf &
            "878A 3231 2" & vbLf &
            "878C 3239 1" & vbLf &
            "878D 337E 1" & vbLf &
            "878E 337D 1" & vbLf &
            "878F 337C 1" & vbLf &
            "8790 2252 1" & vbLf &
            "8791 2261 1" & vbLf &
            "8792 222B 1" & vbLf &
            "8793 222E 1" & vbLf &
            "8794 2211 1" & vbLf &
            "8795 221A 1" & vbLf &
            "8796 22A5 1" & vbLf &
            "8797 2220 1" & vbLf &
            "8798 221F 1" & vbLf &
            "8799 22BF 1" & vbLf &
            "879A 2235 1" & vbLf &
            "879B 2229 2" & vbLf &
            "889F 4E9C 1" & vbLf &
            "88A0 5516 1" & vbLf &
            "88A1 5A03 1" & vbLf &
            "88A2 963F 1" & vbLf &
            "88A3 54C0 1" & vbLf &
            "88A4 611B 1" & vbLf &
            "88A5 6328 1" & vbLf &
            "88A6 59F6 1" & vbLf &
            "88A7 9022 1" & vbLf &
            "88A8 8475 1" & vbLf &
            "88A9 831C 1" & vbLf &
            "88AA 7A50 1" & vbLf &
            "88AB 60AA 1" & vbLf &
            "88AC 63E1 1" & vbLf &
            "88AD 6E25 1" & vbLf &
            "88AE 65ED 1" & vbLf &
            "88AF 8466 1" & vbLf &
            "88B0 82A6 1" & vbLf &
            "88B1 9BF5 1" & vbLf &
            "88B2 6893 1" & vbLf &
            "88B3 5727 1" & vbLf &
            "88B4 65A1 1" & vbLf,
            "88B5 6271 1" & vbLf &
            "88B6 5B9B 1" & vbLf &
            "88B7 59D0 1" & vbLf &
            "88B8 867B 1" & vbLf &
            "88B9 98F4 1" & vbLf &
            "88BA 7D62 1" & vbLf &
            "88BB 7DBE 1" & vbLf &
            "88BC 9B8E 1" & vbLf &
            "88BD 6216 1" & vbLf &
            "88BE 7C9F 1" & vbLf &
            "88BF 88B7 1" & vbLf &
            "88C0 5B89 1" & vbLf &
            "88C1 5EB5 1" & vbLf &
            "88C2 6309 1" & vbLf &
            "88C3 6697 1" & vbLf &
            "88C4 6848 1" & vbLf &
            "88C5 95C7 1" & vbLf &
            "88C6 978D 1" & vbLf &
            "88C7 674F 1" & vbLf &
            "88C8 4EE5 1" & vbLf &
            "88C9 4F0A 1" & vbLf &
            "88CA 4F4D 1" & vbLf &
            "88CB 4F9D 1" & vbLf &
            "88CC 5049 1" & vbLf &
            "88CD 56F2 1" & vbLf &
            "88CE 5937 1" & vbLf &
            "88CF 59D4 1" & vbLf &
            "88D0 5A01 1" & vbLf &
            "88D1 5C09 1" & vbLf &
            "88D2 60DF 1" & vbLf &
            "88D3 610F 1" & vbLf &
            "88D4 6170 1" & vbLf &
            "88D5 6613 1" & vbLf &
            "88D6 6905 1" & vbLf &
            "88D7 70BA 1" & vbLf &
            "88D8 754F 1" & vbLf &
            "88D9 7570 1" & vbLf &
            "88DA 79FB 1" & vbLf &
            "88DB 7DAD 1" & vbLf &
            "88DC 7DEF 1" & vbLf &
            "88DD 80C3 1" & vbLf &
            "88DE 840E 1" & vbLf &
            "88DF 8863 1" & vbLf &
            "88E0 8B02 1" & vbLf &
            "88E1 9055 1" & vbLf &
            "88E2 907A 1" & vbLf &
            "88E3 533B 1" & vbLf &
            "88E4 4E95 1" & vbLf &
            "88E5 4EA5 1" & vbLf &
            "88E6 57DF 1" & vbLf &
            "88E7 80B2 1" & vbLf &
            "88E8 90C1 1" & vbLf &
            "88E9 78EF 1" & vbLf &
            "88EA 4E00 1" & vbLf &
            "88EB 58F1 1" & vbLf &
            "88EC 6EA2 1" & vbLf &
            "88ED 9038 1" & vbLf &
            "88EE 7A32 1" & vbLf &
            "88EF 8328 1" & vbLf &
            "88F0 828B 1" & vbLf &
            "88F1 9C2F 1" & vbLf &
            "88F2 5141 1" & vbLf &
            "88F3 5370 1" & vbLf &
            "88F4 54BD 1" & vbLf &
            "88F5 54E1 1" & vbLf &
            "88F6 56E0 1" & vbLf &
            "88F7 59FB 1" & vbLf &
            "88F8 5F15 1" & vbLf &
            "88F9 98F2 1" & vbLf &
            "88FA 6DEB 1" & vbLf &
            "88FB 80E4 1" & vbLf &
            "88FC 852D 1" & vbLf &
            "8940 9662 1" & vbLf &
            "8941 9670 1" & vbLf &
            "8942 96A0 1" & vbLf &
            "8943 97FB 1" & vbLf &
            "8944 540B 1" & vbLf &
            "8945 53F3 1" & vbLf &
            "8946 5B87 1" & vbLf &
            "8947 70CF 1" & vbLf &
            "8948 7FBD 1" & vbLf &
            "8949 8FC2 1" & vbLf &
            "894A 96E8 1" & vbLf &
            "894B 536F 1" & vbLf &
            "894C 9D5C 1" & vbLf &
            "894D 7ABA 1" & vbLf &
            "894E 4E11 1" & vbLf &
            "894F 7893 1" & vbLf &
            "8950 81FC 1" & vbLf &
            "8951 6E26 1" & vbLf &
            "8952 5618 1" & vbLf &
            "8953 5504 1" & vbLf &
            "8954 6B1D 1" & vbLf &
            "8955 851A 1" & vbLf &
            "8956 9C3B 1" & vbLf &
            "8957 59E5 1" & vbLf &
            "8958 53A9 1" & vbLf &
            "8959 6D66 1" & vbLf &
            "895A 74DC 1" & vbLf &
            "895B 958F 1" & vbLf &
            "895C 5642 1" & vbLf &
            "895D 4E91 1" & vbLf &
            "895E 904B 1" & vbLf &
            "895F 96F2 1" & vbLf &
            "8960 834F 1" & vbLf &
            "8961 990C 1" & vbLf &
            "8962 53E1 1" & vbLf &
            "8963 55B6 1" & vbLf &
            "8964 5B30 1" & vbLf &
            "8965 5F71 1" & vbLf &
            "8966 6620 1" & vbLf &
            "8967 66F3 1" & vbLf &
            "8968 6804 1" & vbLf &
            "8969 6C38 1" & vbLf &
            "896A 6CF3 1" & vbLf &
            "896B 6D29 1" & vbLf &
            "896C 745B 1" & vbLf &
            "896D 76C8 1" & vbLf &
            "896E 7A4E 1" & vbLf &
            "896F 9834 1" & vbLf &
            "8970 82F1 1" & vbLf &
            "8971 885B 1" & vbLf &
            "8972 8A60 1" & vbLf &
            "8973 92ED 1" & vbLf &
            "8974 6DB2 1" & vbLf &
            "8975 75AB 1" & vbLf &
            "8976 76CA 1" & vbLf &
            "8977 99C5 1" & vbLf &
            "8978 60A6 1" & vbLf &
            "8979 8B01 1" & vbLf &
            "897A 8D8A 1" & vbLf &
            "897B 95B2 1" & vbLf &
            "897C 698E 1" & vbLf &
            "897D 53AD 1" & vbLf &
            "897E 5186 1" & vbLf &
            "8980 5712 1" & vbLf &
            "8981 5830 1" & vbLf &
            "8982 5944 1" & vbLf &
            "8983 5BB4 1" & vbLf &
            "8984 5EF6 1" & vbLf &
            "8985 6028 1" & vbLf &
            "8986 63A9 1" & vbLf &
            "8987 63F4 1" & vbLf &
            "8988 6CBF 1" & vbLf &
            "8989 6F14 1" & vbLf &
            "898A 708E 1" & vbLf &
            "898B 7114 1" & vbLf &
            "898C 7159 1" & vbLf &
            "898D 71D5 1" & vbLf &
            "898E 733F 1" & vbLf &
            "898F 7E01 1" & vbLf &
            "8990 8276 1" & vbLf &
            "8991 82D1 1" & vbLf &
            "8992 8597 1" & vbLf &
            "8993 9060 1" & vbLf &
            "8994 925B 1" & vbLf &
            "8995 9D1B 1" & vbLf &
            "8996 5869 1" & vbLf &
            "8997 65BC 1" & vbLf &
            "8998 6C5A 1" & vbLf &
            "8999 7525 1" & vbLf &
            "899A 51F9 1" & vbLf &
            "899B 592E 1" & vbLf &
            "899C 5965 1" & vbLf &
            "899D 5F80 1" & vbLf &
            "899E 5FDC 1" & vbLf &
            "899F 62BC 1" & vbLf &
            "89A0 65FA 1" & vbLf &
            "89A1 6A2A 1" & vbLf &
            "89A2 6B27 1" & vbLf &
            "89A3 6BB4 1" & vbLf &
            "89A4 738B 1" & vbLf &
            "89A5 7FC1 1" & vbLf &
            "89A6 8956 1" & vbLf &
            "89A7 9D2C 1" & vbLf &
            "89A8 9D0E 1" & vbLf &
            "89A9 9EC4 1" & vbLf &
            "89AA 5CA1 1" & vbLf &
            "89AB 6C96 1" & vbLf &
            "89AC 837B 1" & vbLf &
            "89AD 5104 1" & vbLf &
            "89AE 5C4B 1" & vbLf &
            "89AF 61B6 1" & vbLf &
            "89B0 81C6 1" & vbLf &
            "89B1 6876 1" & vbLf &
            "89B2 7261 1" & vbLf &
            "89B3 4E59 1" & vbLf &
            "89B4 4FFA 1" & vbLf &
            "89B5 5378 1" & vbLf &
            "89B6 6069 1" & vbLf &
            "89B7 6E29 1" & vbLf &
            "89B8 7A4F 1" & vbLf &
            "89B9 97F3 1" & vbLf &
            "89BA 4E0B 1" & vbLf &
            "89BB 5316 1" & vbLf &
            "89BC 4EEE 1" & vbLf &
            "89BD 4F55 1" & vbLf &
            "89BE 4F3D 1" & vbLf &
            "89BF 4FA1 1" & vbLf &
            "89C0 4F73 1" & vbLf &
            "89C1 52A0 1" & vbLf &
            "89C2 53EF 1" & vbLf &
            "89C3 5609 1" & vbLf &
            "89C4 590F 1" & vbLf &
            "89C5 5AC1 1" & vbLf &
            "89C6 5BB6 1" & vbLf &
            "89C7 5BE1 1" & vbLf &
            "89C8 79D1 1" & vbLf &
            "89C9 6687 1" & vbLf &
            "89CA 679C 1" & vbLf &
            "89CB 67B6 1" & vbLf &
            "89CC 6B4C 1" & vbLf &
            "89CD 6CB3 1" & vbLf &
            "89CE 706B 1" & vbLf &
            "89CF 73C2 1" & vbLf &
            "89D0 798D 1" & vbLf &
            "89D1 79BE 1" & vbLf &
            "89D2 7A3C 1" & vbLf &
            "89D3 7B87 1" & vbLf &
            "89D4 82B1 1" & vbLf &
            "89D5 82DB 1" & vbLf &
            "89D6 8304 1" & vbLf &
            "89D7 8377 1" & vbLf &
            "89D8 83EF 1" & vbLf &
            "89D9 83D3 1" & vbLf &
            "89DA 8766 1" & vbLf &
            "89DB 8AB2 1" & vbLf &
            "89DC 5629 1" & vbLf &
            "89DD 8CA8 1" & vbLf &
            "89DE 8FE6 1" & vbLf &
            "89DF 904E 1" & vbLf &
            "89E0 971E 1" & vbLf &
            "89E1 868A 1" & vbLf &
            "89E2 4FC4 1" & vbLf &
            "89E3 5CE8 1" & vbLf &
            "89E4 6211 1" & vbLf &
            "89E5 7259 1" & vbLf &
            "89E6 753B 1" & vbLf &
            "89E7 81E5 1" & vbLf &
            "89E8 82BD 1" & vbLf &
            "89E9 86FE 1" & vbLf &
            "89EA 8CC0 1" & vbLf &
            "89EB 96C5 1" & vbLf &
            "89EC 9913 1" & vbLf &
            "89ED 99D5 1" & vbLf &
            "89EE 4ECB 1" & vbLf &
            "89EF 4F1A 1" & vbLf &
            "89F0 89E3 1" & vbLf &
            "89F1 56DE 1" & vbLf &
            "89F2 584A 1" & vbLf,
            "89F3 58CA 1" & vbLf &
            "89F4 5EFB 1" & vbLf &
            "89F5 5FEB 1" & vbLf &
            "89F6 602A 1" & vbLf &
            "89F7 6094 1" & vbLf &
            "89F8 6062 1" & vbLf &
            "89F9 61D0 1" & vbLf &
            "89FA 6212 1" & vbLf &
            "89FB 62D0 1" & vbLf &
            "89FC 6539 1" & vbLf &
            "8A40 9B41 1" & vbLf &
            "8A41 6666 1" & vbLf &
            "8A42 68B0 1" & vbLf &
            "8A43 6D77 1" & vbLf &
            "8A44 7070 1" & vbLf &
            "8A45 754C 1" & vbLf &
            "8A46 7686 1" & vbLf &
            "8A47 7D75 1" & vbLf &
            "8A48 82A5 1" & vbLf &
            "8A49 87F9 1" & vbLf &
            "8A4A 958B 1" & vbLf &
            "8A4B 968E 1" & vbLf &
            "8A4C 8C9D 1" & vbLf &
            "8A4D 51F1 1" & vbLf &
            "8A4E 52BE 1" & vbLf &
            "8A4F 5916 1" & vbLf &
            "8A50 54B3 1" & vbLf &
            "8A51 5BB3 1" & vbLf &
            "8A52 5D16 1" & vbLf &
            "8A53 6168 1" & vbLf &
            "8A54 6982 1" & vbLf &
            "8A55 6DAF 1" & vbLf &
            "8A56 788D 1" & vbLf &
            "8A57 84CB 1" & vbLf &
            "8A58 8857 1" & vbLf &
            "8A59 8A72 1" & vbLf &
            "8A5A 93A7 1" & vbLf &
            "8A5B 9AB8 1" & vbLf &
            "8A5C 6D6C 1" & vbLf &
            "8A5D 99A8 1" & vbLf &
            "8A5E 86D9 1" & vbLf &
            "8A5F 57A3 1" & vbLf &
            "8A60 67FF 1" & vbLf &
            "8A61 86CE 1" & vbLf &
            "8A62 920E 1" & vbLf &
            "8A63 5283 1" & vbLf &
            "8A64 5687 1" & vbLf &
            "8A65 5404 1" & vbLf &
            "8A66 5ED3 1" & vbLf &
            "8A67 62E1 1" & vbLf &
            "8A68 64B9 1" & vbLf &
            "8A69 683C 1" & vbLf &
            "8A6A 6838 1" & vbLf &
            "8A6B 6BBB 1" & vbLf &
            "8A6C 7372 1" & vbLf &
            "8A6D 78BA 1" & vbLf &
            "8A6E 7A6B 1" & vbLf &
            "8A6F 899A 1" & vbLf &
            "8A70 89D2 1" & vbLf &
            "8A71 8D6B 1" & vbLf &
            "8A72 8F03 1" & vbLf &
            "8A73 90ED 1" & vbLf &
            "8A74 95A3 1" & vbLf &
            "8A75 9694 1" & vbLf &
            "8A76 9769 1" & vbLf &
            "8A77 5B66 1" & vbLf &
            "8A78 5CB3 1" & vbLf &
            "8A79 697D 1" & vbLf &
            "8A7A 984D 2" & vbLf &
            "8A7C 639B 1" & vbLf &
            "8A7D 7B20 1" & vbLf &
            "8A7E 6A2B 1" & vbLf &
            "8A80 6A7F 1" & vbLf &
            "8A81 68B6 1" & vbLf &
            "8A82 9C0D 1" & vbLf &
            "8A83 6F5F 1" & vbLf &
            "8A84 5272 1" & vbLf &
            "8A85 559D 1" & vbLf &
            "8A86 6070 1" & vbLf &
            "8A87 62EC 1" & vbLf &
            "8A88 6D3B 1" & vbLf &
            "8A89 6E07 1" & vbLf &
            "8A8A 6ED1 1" & vbLf &
            "8A8B 845B 1" & vbLf &
            "8A8C 8910 1" & vbLf &
            "8A8D 8F44 1" & vbLf &
            "8A8E 4E14 1" & vbLf &
            "8A8F 9C39 1" & vbLf &
            "8A90 53F6 1" & vbLf &
            "8A91 691B 1" & vbLf &
            "8A92 6A3A 1" & vbLf &
            "8A93 9784 1" & vbLf &
            "8A94 682A 1" & vbLf &
            "8A95 515C 1" & vbLf &
            "8A96 7AC3 1" & vbLf &
            "8A97 84B2 1" & vbLf &
            "8A98 91DC 1" & vbLf &
            "8A99 938C 1" & vbLf &
            "8A9A 565B 1" & vbLf &
            "8A9B 9D28 1" & vbLf &
            "8A9C 6822 1" & vbLf &
            "8A9D 8305 1" & vbLf &
            "8A9E 8431 1" & vbLf &
            "8A9F 7CA5 1" & vbLf &
            "8AA0 5208 1" & vbLf &
            "8AA1 82C5 1" & vbLf &
            "8AA2 74E6 1" & vbLf &
            "8AA3 4E7E 1" & vbLf &
            "8AA4 4F83 1" & vbLf &
            "8AA5 51A0 1" & vbLf &
            "8AA6 5BD2 1" & vbLf &
            "8AA7 520A 1" & vbLf &
            "8AA8 52D8 1" & vbLf &
            "8AA9 52E7 1" & vbLf &
            "8AAA 5DFB 1" & vbLf &
            "8AAB 559A 1" & vbLf &
            "8AAC 582A 1" & vbLf &
            "8AAD 59E6 1" & vbLf &
            "8AAE 5B8C 1" & vbLf &
            "8AAF 5B98 1" & vbLf &
            "8AB0 5BDB 1" & vbLf &
            "8AB1 5E72 1" & vbLf &
            "8AB2 5E79 1" & vbLf &
            "8AB3 60A3 1" & vbLf &
            "8AB4 611F 1" & vbLf &
            "8AB5 6163 1" & vbLf &
            "8AB6 61BE 1" & vbLf &
            "8AB7 63DB 1" & vbLf &
            "8AB8 6562 1" & vbLf &
            "8AB9 67D1 1" & vbLf &
            "8ABA 6853 1" & vbLf &
            "8ABB 68FA 1" & vbLf &
            "8ABC 6B3E 1" & vbLf &
            "8ABD 6B53 1" & vbLf &
            "8ABE 6C57 1" & vbLf &
            "8ABF 6F22 1" & vbLf &
            "8AC0 6F97 1" & vbLf &
            "8AC1 6F45 1" & vbLf &
            "8AC2 74B0 1" & vbLf &
            "8AC3 7518 1" & vbLf &
            "8AC4 76E3 1" & vbLf &
            "8AC5 770B 1" & vbLf &
            "8AC6 7AFF 1" & vbLf &
            "8AC7 7BA1 1" & vbLf &
            "8AC8 7C21 1" & vbLf &
            "8AC9 7DE9 1" & vbLf &
            "8ACA 7F36 1" & vbLf &
            "8ACB 7FF0 1" & vbLf &
            "8ACC 809D 1" & vbLf &
            "8ACD 8266 1" & vbLf &
            "8ACE 839E 1" & vbLf &
            "8ACF 89B3 1" & vbLf &
            "8AD0 8ACC 1" & vbLf &
            "8AD1 8CAB 1" & vbLf &
            "8AD2 9084 1" & vbLf &
            "8AD3 9451 1" & vbLf &
            "8AD4 9593 1" & vbLf &
            "8AD5 9591 1" & vbLf &
            "8AD6 95A2 1" & vbLf &
            "8AD7 9665 1" & vbLf &
            "8AD8 97D3 1" & vbLf &
            "8AD9 9928 1" & vbLf &
            "8ADA 8218 1" & vbLf &
            "8ADB 4E38 1" & vbLf &
            "8ADC 542B 1" & vbLf &
            "8ADD 5CB8 1" & vbLf &
            "8ADE 5DCC 1" & vbLf &
            "8ADF 73A9 1" & vbLf &
            "8AE0 764C 1" & vbLf &
            "8AE1 773C 1" & vbLf &
            "8AE2 5CA9 1" & vbLf &
            "8AE3 7FEB 1" & vbLf &
            "8AE4 8D0B 1" & vbLf &
            "8AE5 96C1 1" & vbLf &
            "8AE6 9811 1" & vbLf &
            "8AE7 9854 1" & vbLf &
            "8AE8 9858 1" & vbLf &
            "8AE9 4F01 1" & vbLf &
            "8AEA 4F0E 1" & vbLf &
            "8AEB 5371 1" & vbLf &
            "8AEC 559C 1" & vbLf &
            "8AED 5668 1" & vbLf &
            "8AEE 57FA 1" & vbLf &
            "8AEF 5947 1" & vbLf &
            "8AF0 5B09 1" & vbLf &
            "8AF1 5BC4 1" & vbLf &
            "8AF2 5C90 1" & vbLf &
            "8AF3 5E0C 1" & vbLf &
            "8AF4 5E7E 1" & vbLf &
            "8AF5 5FCC 1" & vbLf &
            "8AF6 63EE 1" & vbLf &
            "8AF7 673A 1" & vbLf &
            "8AF8 65D7 1" & vbLf &
            "8AF9 65E2 1" & vbLf &
            "8AFA 671F 1" & vbLf &
            "8AFB 68CB 1" & vbLf &
            "8AFC 68C4 1" & vbLf &
            "8B40 6A5F 1" & vbLf &
            "8B41 5E30 1" & vbLf &
            "8B42 6BC5 1" & vbLf &
            "8B43 6C17 1" & vbLf &
            "8B44 6C7D 1" & vbLf &
            "8B45 757F 1" & vbLf &
            "8B46 7948 1" & vbLf &
            "8B47 5B63 1" & vbLf &
            "8B48 7A00 1" & vbLf &
            "8B49 7D00 1" & vbLf &
            "8B4A 5FBD 1" & vbLf &
            "8B4B 898F 1" & vbLf &
            "8B4C 8A18 1" & vbLf &
            "8B4D 8CB4 1" & vbLf &
            "8B4E 8D77 1" & vbLf &
            "8B4F 8ECC 1" & vbLf &
            "8B50 8F1D 1" & vbLf &
            "8B51 98E2 1" & vbLf &
            "8B52 9A0E 1" & vbLf &
            "8B53 9B3C 1" & vbLf &
            "8B54 4E80 1" & vbLf &
            "8B55 507D 1" & vbLf &
            "8B56 5100 1" & vbLf &
            "8B57 5993 1" & vbLf &
            "8B58 5B9C 1" & vbLf &
            "8B59 622F 1" & vbLf &
            "8B5A 6280 1" & vbLf &
            "8B5B 64EC 1" & vbLf &
            "8B5C 6B3A 1" & vbLf &
            "8B5D 72A0 1" & vbLf &
            "8B5E 7591 1" & vbLf &
            "8B5F 7947 1" & vbLf &
            "8B60 7FA9 1" & vbLf &
            "8B61 87FB 1" & vbLf &
            "8B62 8ABC 1" & vbLf &
            "8B63 8B70 1" & vbLf &
            "8B64 63AC 1" & vbLf &
            "8B65 83CA 1" & vbLf &
            "8B66 97A0 1" & vbLf &
            "8B67 5409 1" & vbLf &
            "8B68 5403 1" & vbLf &
            "8B69 55AB 1" & vbLf &
            "8B6A 6854 1" & vbLf &
            "8B6B 6A58 1" & vbLf &
            "8B6C 8A70 1" & vbLf &
            "8B6D 7827 1" & vbLf &
            "8B6E 6775 1" & vbLf &
            "8B6F 9ECD 1" & vbLf &
            "8B70 5374 1" & vbLf &
            "8B71 5BA2 1" & vbLf &
            "8B72 811A 1" & vbLf &
            "8B73 8650 1" & vbLf &
            "8B74 9006 1" & vbLf,
            "8B75 4E18 1" & vbLf &
            "8B76 4E45 1" & vbLf &
            "8B77 4EC7 1" & vbLf &
            "8B78 4F11 1" & vbLf &
            "8B79 53CA 1" & vbLf &
            "8B7A 5438 1" & vbLf &
            "8B7B 5BAE 1" & vbLf &
            "8B7C 5F13 1" & vbLf &
            "8B7D 6025 1" & vbLf &
            "8B7E 6551 1" & vbLf &
            "8B80 673D 1" & vbLf &
            "8B81 6C42 1" & vbLf &
            "8B82 6C72 1" & vbLf &
            "8B83 6CE3 1" & vbLf &
            "8B84 7078 1" & vbLf &
            "8B85 7403 1" & vbLf &
            "8B86 7A76 1" & vbLf &
            "8B87 7AAE 1" & vbLf &
            "8B88 7B08 1" & vbLf &
            "8B89 7D1A 1" & vbLf &
            "8B8A 7CFE 1" & vbLf &
            "8B8B 7D66 1" & vbLf &
            "8B8C 65E7 1" & vbLf &
            "8B8D 725B 1" & vbLf &
            "8B8E 53BB 1" & vbLf &
            "8B8F 5C45 1" & vbLf &
            "8B90 5DE8 1" & vbLf &
            "8B91 62D2 1" & vbLf &
            "8B92 62E0 1" & vbLf &
            "8B93 6319 1" & vbLf &
            "8B94 6E20 1" & vbLf &
            "8B95 865A 1" & vbLf &
            "8B96 8A31 1" & vbLf &
            "8B97 8DDD 1" & vbLf &
            "8B98 92F8 1" & vbLf &
            "8B99 6F01 1" & vbLf &
            "8B9A 79A6 1" & vbLf &
            "8B9B 9B5A 1" & vbLf &
            "8B9C 4EA8 1" & vbLf &
            "8B9D 4EAB 2" & vbLf &
            "8B9F 4F9B 1" & vbLf &
            "8BA0 4FA0 1" & vbLf &
            "8BA1 50D1 1" & vbLf &
            "8BA2 5147 1" & vbLf &
            "8BA3 7AF6 1" & vbLf &
            "8BA4 5171 1" & vbLf &
            "8BA5 51F6 1" & vbLf &
            "8BA6 5354 1" & vbLf &
            "8BA7 5321 1" & vbLf &
            "8BA8 537F 1" & vbLf &
            "8BA9 53EB 1" & vbLf &
            "8BAA 55AC 1" & vbLf &
            "8BAB 5883 1" & vbLf &
            "8BAC 5CE1 1" & vbLf &
            "8BAD 5F37 1" & vbLf &
            "8BAE 5F4A 1" & vbLf &
            "8BAF 602F 1" & vbLf &
            "8BB0 6050 1" & vbLf &
            "8BB1 606D 1" & vbLf &
            "8BB2 631F 1" & vbLf &
            "8BB3 6559 1" & vbLf &
            "8BB4 6A4B 1" & vbLf &
            "8BB5 6CC1 1" & vbLf &
            "8BB6 72C2 1" & vbLf &
            "8BB7 72ED 1" & vbLf &
            "8BB8 77EF 1" & vbLf &
            "8BB9 80F8 1" & vbLf &
            "8BBA 8105 1" & vbLf &
            "8BBB 8208 1" & vbLf &
            "8BBC 854E 1" & vbLf &
            "8BBD 90F7 1" & vbLf &
            "8BBE 93E1 1" & vbLf &
            "8BBF 97FF 1" & vbLf &
            "8BC0 9957 1" & vbLf &
            "8BC1 9A5A 1" & vbLf &
            "8BC2 4EF0 1" & vbLf &
            "8BC3 51DD 1" & vbLf &
            "8BC4 5C2D 1" & vbLf &
            "8BC5 6681 1" & vbLf &
            "8BC6 696D 1" & vbLf &
            "8BC7 5C40 1" & vbLf &
            "8BC8 66F2 1" & vbLf &
            "8BC9 6975 1" & vbLf &
            "8BCA 7389 1" & vbLf &
            "8BCB 6850 1" & vbLf &
            "8BCC 7C81 1" & vbLf &
            "8BCD 50C5 1" & vbLf &
            "8BCE 52E4 1" & vbLf &
            "8BCF 5747 1" & vbLf &
            "8BD0 5DFE 1" & vbLf &
            "8BD1 9326 1" & vbLf &
            "8BD2 65A4 1" & vbLf &
            "8BD3 6B23 1" & vbLf &
            "8BD4 6B3D 1" & vbLf &
            "8BD5 7434 1" & vbLf &
            "8BD6 7981 1" & vbLf &
            "8BD7 79BD 1" & vbLf &
            "8BD8 7B4B 1" & vbLf &
            "8BD9 7DCA 1" & vbLf &
            "8BDA 82B9 1" & vbLf &
            "8BDB 83CC 1" & vbLf &
            "8BDC 887F 1" & vbLf &
            "8BDD 895F 1" & vbLf &
            "8BDE 8B39 1" & vbLf &
            "8BDF 8FD1 1" & vbLf &
            "8BE0 91D1 1" & vbLf &
            "8BE1 541F 1" & vbLf &
            "8BE2 9280 1" & vbLf &
            "8BE3 4E5D 1" & vbLf &
            "8BE4 5036 1" & vbLf &
            "8BE5 53E5 1" & vbLf &
            "8BE6 533A 1" & vbLf &
            "8BE7 72D7 1" & vbLf &
            "8BE8 7396 1" & vbLf &
            "8BE9 77E9 1" & vbLf &
            "8BEA 82E6 1" & vbLf &
            "8BEB 8EAF 1" & vbLf &
            "8BEC 99C6 1" & vbLf &
            "8BED 99C8 1" & vbLf &
            "8BEE 99D2 1" & vbLf &
            "8BEF 5177 1" & vbLf &
            "8BF0 611A 1" & vbLf &
            "8BF1 865E 1" & vbLf &
            "8BF2 55B0 1" & vbLf &
            "8BF3 7A7A 1" & vbLf &
            "8BF4 5076 1" & vbLf &
            "8BF5 5BD3 1" & vbLf &
            "8BF6 9047 1" & vbLf &
            "8BF7 9685 1" & vbLf &
            "8BF8 4E32 1" & vbLf &
            "8BF9 6ADB 1" & vbLf &
            "8BFA 91E7 1" & vbLf &
            "8BFB 5C51 1" & vbLf &
            "8BFC 5C48 1" & vbLf &
            "8C40 6398 1" & vbLf &
            "8C41 7A9F 1" & vbLf &
            "8C42 6C93 1" & vbLf &
            "8C43 9774 1" & vbLf &
            "8C44 8F61 1" & vbLf &
            "8C45 7AAA 1" & vbLf &
            "8C46 718A 1" & vbLf &
            "8C47 9688 1" & vbLf &
            "8C48 7C82 1" & vbLf &
            "8C49 6817 1" & vbLf &
            "8C4A 7E70 1" & vbLf &
            "8C4B 6851 1" & vbLf &
            "8C4C 936C 1" & vbLf &
            "8C4D 52F2 1" & vbLf &
            "8C4E 541B 1" & vbLf &
            "8C4F 85AB 1" & vbLf &
            "8C50 8A13 1" & vbLf &
            "8C51 7FA4 1" & vbLf &
            "8C52 8ECD 1" & vbLf &
            "8C53 90E1 1" & vbLf &
            "8C54 5366 1" & vbLf &
            "8C55 8888 1" & vbLf &
            "8C56 7941 1" & vbLf &
            "8C57 4FC2 1" & vbLf &
            "8C58 50BE 1" & vbLf &
            "8C59 5211 1" & vbLf &
            "8C5A 5144 1" & vbLf &
            "8C5B 5553 1" & vbLf &
            "8C5C 572D 1" & vbLf &
            "8C5D 73EA 1" & vbLf &
            "8C5E 578B 1" & vbLf &
            "8C5F 5951 1" & vbLf &
            "8C60 5F62 1" & vbLf &
            "8C61 5F84 1" & vbLf &
            "8C62 6075 1" & vbLf &
            "8C63 6176 1" & vbLf &
            "8C64 6167 1" & vbLf &
            "8C65 61A9 1" & vbLf &
            "8C66 63B2 1" & vbLf &
            "8C67 643A 1" & vbLf &
            "8C68 656C 1" & vbLf &
            "8C69 666F 1" & vbLf &
            "8C6A 6842 1" & vbLf &
            "8C6B 6E13 1" & vbLf &
            "8C6C 7566 1" & vbLf &
            "8C6D 7A3D 1" & vbLf &
            "8C6E 7CFB 1" & vbLf &
            "8C6F 7D4C 1" & vbLf &
            "8C70 7D99 1" & vbLf &
            "8C71 7E4B 1" & vbLf &
            "8C72 7F6B 1" & vbLf &
            "8C73 830E 1" & vbLf &
            "8C74 834A 1" & vbLf &
            "8C75 86CD 1" & vbLf &
            "8C76 8A08 1" & vbLf &
            "8C77 8A63 1" & vbLf &
            "8C78 8B66 1" & vbLf &
            "8C79 8EFD 1" & vbLf &
            "8C7A 981A 1" & vbLf &
            "8C7B 9D8F 1" & vbLf &
            "8C7C 82B8 1" & vbLf &
            "8C7D 8FCE 1" & vbLf &
            "8C7E 9BE8 1" & vbLf &
            "8C80 5287 1" & vbLf &
            "8C81 621F 1" & vbLf &
            "8C82 6483 1" & vbLf &
            "8C83 6FC0 1" & vbLf &
            "8C84 9699 1" & vbLf &
            "8C85 6841 1" & vbLf &
            "8C86 5091 1" & vbLf &
            "8C87 6B20 1" & vbLf &
            "8C88 6C7A 1" & vbLf &
            "8C89 6F54 1" & vbLf &
            "8C8A 7A74 1" & vbLf &
            "8C8B 7D50 1" & vbLf &
            "8C8C 8840 1" & vbLf &
            "8C8D 8A23 1" & vbLf &
            "8C8E 6708 1" & vbLf &
            "8C8F 4EF6 1" & vbLf &
            "8C90 5039 1" & vbLf &
            "8C91 5026 1" & vbLf &
            "8C92 5065 1" & vbLf &
            "8C93 517C 1" & vbLf &
            "8C94 5238 1" & vbLf &
            "8C95 5263 1" & vbLf &
            "8C96 55A7 1" & vbLf &
            "8C97 570F 1" & vbLf &
            "8C98 5805 1" & vbLf &
            "8C99 5ACC 1" & vbLf &
            "8C9A 5EFA 1" & vbLf &
            "8C9B 61B2 1" & vbLf &
            "8C9C 61F8 1" & vbLf &
            "8C9D 62F3 1" & vbLf &
            "8C9E 6372 1" & vbLf &
            "8C9F 691C 1" & vbLf &
            "8CA0 6A29 1" & vbLf &
            "8CA1 727D 1" & vbLf &
            "8CA2 72AC 1" & vbLf &
            "8CA3 732E 1" & vbLf &
            "8CA4 7814 1" & vbLf &
            "8CA5 786F 1" & vbLf &
            "8CA6 7D79 1" & vbLf &
            "8CA7 770C 1" & vbLf &
            "8CA8 80A9 1" & vbLf &
            "8CA9 898B 1" & vbLf &
            "8CAA 8B19 1" & vbLf &
            "8CAB 8CE2 1" & vbLf &
            "8CAC 8ED2 1" & vbLf &
            "8CAD 9063 1" & vbLf &
            "8CAE 9375 1" & vbLf &
            "8CAF 967A 1" & vbLf &
            "8CB0 9855 1" & vbLf &
            "8CB1 9A13 1" & vbLf &
            "8CB2 9E78 1" & vbLf &
            "8CB3 5143 1" & vbLf &
            "8CB4 539F 1" & vbLf,
            "8CB5 53B3 1" & vbLf &
            "8CB6 5E7B 1" & vbLf &
            "8CB7 5F26 1" & vbLf &
            "8CB8 6E1B 1" & vbLf &
            "8CB9 6E90 1" & vbLf &
            "8CBA 7384 1" & vbLf &
            "8CBB 73FE 1" & vbLf &
            "8CBC 7D43 1" & vbLf &
            "8CBD 8237 1" & vbLf &
            "8CBE 8A00 1" & vbLf &
            "8CBF 8AFA 1" & vbLf &
            "8CC0 9650 1" & vbLf &
            "8CC1 4E4E 1" & vbLf &
            "8CC2 500B 1" & vbLf &
            "8CC3 53E4 1" & vbLf &
            "8CC4 547C 1" & vbLf &
            "8CC5 56FA 1" & vbLf &
            "8CC6 59D1 1" & vbLf &
            "8CC7 5B64 1" & vbLf &
            "8CC8 5DF1 1" & vbLf &
            "8CC9 5EAB 1" & vbLf &
            "8CCA 5F27 1" & vbLf &
            "8CCB 6238 1" & vbLf &
            "8CCC 6545 1" & vbLf &
            "8CCD 67AF 1" & vbLf &
            "8CCE 6E56 1" & vbLf &
            "8CCF 72D0 1" & vbLf &
            "8CD0 7CCA 1" & vbLf &
            "8CD1 88B4 1" & vbLf &
            "8CD2 80A1 1" & vbLf &
            "8CD3 80E1 1" & vbLf &
            "8CD4 83F0 1" & vbLf &
            "8CD5 864E 1" & vbLf &
            "8CD6 8A87 1" & vbLf &
            "8CD7 8DE8 1" & vbLf &
            "8CD8 9237 1" & vbLf &
            "8CD9 96C7 1" & vbLf &
            "8CDA 9867 1" & vbLf &
            "8CDB 9F13 1" & vbLf &
            "8CDC 4E94 1" & vbLf &
            "8CDD 4E92 1" & vbLf &
            "8CDE 4F0D 1" & vbLf &
            "8CDF 5348 1" & vbLf &
            "8CE0 5449 1" & vbLf &
            "8CE1 543E 1" & vbLf &
            "8CE2 5A2F 1" & vbLf &
            "8CE3 5F8C 1" & vbLf &
            "8CE4 5FA1 1" & vbLf &
            "8CE5 609F 1" & vbLf &
            "8CE6 68A7 1" & vbLf &
            "8CE7 6A8E 1" & vbLf &
            "8CE8 745A 1" & vbLf &
            "8CE9 7881 1" & vbLf &
            "8CEA 8A9E 1" & vbLf &
            "8CEB 8AA4 1" & vbLf &
            "8CEC 8B77 1" & vbLf &
            "8CED 9190 1" & vbLf &
            "8CEE 4E5E 1" & vbLf &
            "8CEF 9BC9 1" & vbLf &
            "8CF0 4EA4 1" & vbLf &
            "8CF1 4F7C 1" & vbLf &
            "8CF2 4FAF 1" & vbLf &
            "8CF3 5019 1" & vbLf &
            "8CF4 5016 1" & vbLf &
            "8CF5 5149 1" & vbLf &
            "8CF6 516C 1" & vbLf &
            "8CF7 529F 1" & vbLf &
            "8CF8 52B9 1" & vbLf &
            "8CF9 52FE 1" & vbLf &
            "8CFA 539A 1" & vbLf &
            "8CFB 53E3 1" & vbLf &
            "8CFC 5411 1" & vbLf &
            "8D40 540E 1" & vbLf &
            "8D41 5589 1" & vbLf &
            "8D42 5751 1" & vbLf &
            "8D43 57A2 1" & vbLf &
            "8D44 597D 1" & vbLf &
            "8D45 5B54 1" & vbLf &
            "8D46 5B5D 1" & vbLf &
            "8D47 5B8F 1" & vbLf &
            "8D48 5DE5 1" & vbLf &
            "8D49 5DE7 1" & vbLf &
            "8D4A 5DF7 1" & vbLf &
            "8D4B 5E78 1" & vbLf &
            "8D4C 5E83 1" & vbLf &
            "8D4D 5E9A 1" & vbLf &
            "8D4E 5EB7 1" & vbLf &
            "8D4F 5F18 1" & vbLf &
            "8D50 6052 1" & vbLf &
            "8D51 614C 1" & vbLf &
            "8D52 6297 1" & vbLf &
            "8D53 62D8 1" & vbLf &
            "8D54 63A7 1" & vbLf &
            "8D55 653B 1" & vbLf &
            "8D56 6602 1" & vbLf &
            "8D57 6643 1" & vbLf &
            "8D58 66F4 1" & vbLf &
            "8D59 676D 1" & vbLf &
            "8D5A 6821 1" & vbLf &
            "8D5B 6897 1" & vbLf &
            "8D5C 69CB 1" & vbLf &
            "8D5D 6C5F 1" & vbLf &
            "8D5E 6D2A 1" & vbLf &
            "8D5F 6D69 1" & vbLf &
            "8D60 6E2F 1" & vbLf &
            "8D61 6E9D 1" & vbLf &
            "8D62 7532 1" & vbLf &
            "8D63 7687 1" & vbLf &
            "8D64 786C 1" & vbLf &
            "8D65 7A3F 1" & vbLf &
            "8D66 7CE0 1" & vbLf &
            "8D67 7D05 1" & vbLf &
            "8D68 7D18 1" & vbLf &
            "8D69 7D5E 1" & vbLf &
            "8D6A 7DB1 1" & vbLf &
            "8D6B 8015 1" & vbLf &
            "8D6C 8003 1" & vbLf &
            "8D6D 80AF 1" & vbLf &
            "8D6E 80B1 1" & vbLf &
            "8D6F 8154 1" & vbLf &
            "8D70 818F 1" & vbLf &
            "8D71 822A 1" & vbLf &
            "8D72 8352 1" & vbLf &
            "8D73 884C 1" & vbLf &
            "8D74 8861 1" & vbLf &
            "8D75 8B1B 1" & vbLf &
            "8D76 8CA2 1" & vbLf &
            "8D77 8CFC 1" & vbLf &
            "8D78 90CA 1" & vbLf &
            "8D79 9175 1" & vbLf &
            "8D7A 9271 1" & vbLf &
            "8D7B 783F 1" & vbLf &
            "8D7C 92FC 1" & vbLf &
            "8D7D 95A4 1" & vbLf &
            "8D7E 964D 1" & vbLf &
            "8D80 9805 1" & vbLf &
            "8D81 9999 1" & vbLf &
            "8D82 9AD8 1" & vbLf &
            "8D83 9D3B 1" & vbLf &
            "8D84 525B 1" & vbLf &
            "8D85 52AB 1" & vbLf &
            "8D86 53F7 1" & vbLf &
            "8D87 5408 1" & vbLf &
            "8D88 58D5 1" & vbLf &
            "8D89 62F7 1" & vbLf &
            "8D8A 6FE0 1" & vbLf &
            "8D8B 8C6A 1" & vbLf &
            "8D8C 8F5F 1" & vbLf &
            "8D8D 9EB9 1" & vbLf &
            "8D8E 514B 1" & vbLf &
            "8D8F 523B 1" & vbLf &
            "8D90 544A 1" & vbLf &
            "8D91 56FD 1" & vbLf &
            "8D92 7A40 1" & vbLf &
            "8D93 9177 1" & vbLf &
            "8D94 9D60 1" & vbLf &
            "8D95 9ED2 1" & vbLf &
            "8D96 7344 1" & vbLf &
            "8D97 6F09 1" & vbLf &
            "8D98 8170 1" & vbLf &
            "8D99 7511 1" & vbLf &
            "8D9A 5FFD 1" & vbLf &
            "8D9B 60DA 1" & vbLf &
            "8D9C 9AA8 1" & vbLf &
            "8D9D 72DB 1" & vbLf &
            "8D9E 8FBC 1" & vbLf &
            "8D9F 6B64 1" & vbLf &
            "8DA0 9803 1" & vbLf &
            "8DA1 4ECA 1" & vbLf &
            "8DA2 56F0 1" & vbLf &
            "8DA3 5764 1" & vbLf &
            "8DA4 58BE 1" & vbLf &
            "8DA5 5A5A 1" & vbLf &
            "8DA6 6068 1" & vbLf &
            "8DA7 61C7 1" & vbLf &
            "8DA8 660F 1" & vbLf &
            "8DA9 6606 1" & vbLf &
            "8DAA 6839 1" & vbLf &
            "8DAB 68B1 1" & vbLf &
            "8DAC 6DF7 1" & vbLf &
            "8DAD 75D5 1" & vbLf &
            "8DAE 7D3A 1" & vbLf &
            "8DAF 826E 1" & vbLf &
            "8DB0 9B42 1" & vbLf &
            "8DB1 4E9B 1" & vbLf &
            "8DB2 4F50 1" & vbLf &
            "8DB3 53C9 1" & vbLf &
            "8DB4 5506 1" & vbLf &
            "8DB5 5D6F 1" & vbLf &
            "8DB6 5DE6 1" & vbLf &
            "8DB7 5DEE 1" & vbLf &
            "8DB8 67FB 1" & vbLf &
            "8DB9 6C99 1" & vbLf &
            "8DBA 7473 1" & vbLf &
            "8DBB 7802 1" & vbLf &
            "8DBC 8A50 1" & vbLf &
            "8DBD 9396 1" & vbLf &
            "8DBE 88DF 1" & vbLf &
            "8DBF 5750 1" & vbLf &
            "8DC0 5EA7 1" & vbLf &
            "8DC1 632B 1" & vbLf &
            "8DC2 50B5 1" & vbLf &
            "8DC3 50AC 1" & vbLf &
            "8DC4 518D 1" & vbLf &
            "8DC5 6700 1" & vbLf &
            "8DC6 54C9 1" & vbLf &
            "8DC7 585E 1" & vbLf &
            "8DC8 59BB 1" & vbLf &
            "8DC9 5BB0 1" & vbLf &
            "8DCA 5F69 1" & vbLf &
            "8DCB 624D 1" & vbLf &
            "8DCC 63A1 1" & vbLf &
            "8DCD 683D 1" & vbLf &
            "8DCE 6B73 1" & vbLf &
            "8DCF 6E08 1" & vbLf &
            "8DD0 707D 1" & vbLf &
            "8DD1 91C7 1" & vbLf &
            "8DD2 7280 1" & vbLf &
            "8DD3 7815 1" & vbLf &
            "8DD4 7826 1" & vbLf &
            "8DD5 796D 1" & vbLf &
            "8DD6 658E 1" & vbLf &
            "8DD7 7D30 1" & vbLf &
            "8DD8 83DC 1" & vbLf &
            "8DD9 88C1 1" & vbLf &
            "8DDA 8F09 1" & vbLf &
            "8DDB 969B 1" & vbLf &
            "8DDC 5264 1" & vbLf &
            "8DDD 5728 1" & vbLf &
            "8DDE 6750 1" & vbLf &
            "8DDF 7F6A 1" & vbLf &
            "8DE0 8CA1 1" & vbLf &
            "8DE1 51B4 1" & vbLf &
            "8DE2 5742 1" & vbLf &
            "8DE3 962A 1" & vbLf &
            "8DE4 583A 1" & vbLf &
            "8DE5 698A 1" & vbLf &
            "8DE6 80B4 1" & vbLf &
            "8DE7 54B2 1" & vbLf &
            "8DE8 5D0E 1" & vbLf &
            "8DE9 57FC 1" & vbLf &
            "8DEA 7895 1" & vbLf &
            "8DEB 9DFA 1" & vbLf &
            "8DEC 4F5C 1" & vbLf &
            "8DED 524A 1" & vbLf &
            "8DEE 548B 1" & vbLf &
            "8DEF 643E 1" & vbLf &
            "8DF0 6628 1" & vbLf &
            "8DF1 6714 1" & vbLf &
            "8DF2 67F5 1" & vbLf,
            "8DF3 7A84 1" & vbLf &
            "8DF4 7B56 1" & vbLf &
            "8DF5 7D22 1" & vbLf &
            "8DF6 932F 1" & vbLf &
            "8DF7 685C 1" & vbLf &
            "8DF8 9BAD 1" & vbLf &
            "8DF9 7B39 1" & vbLf &
            "8DFA 5319 1" & vbLf &
            "8DFB 518A 1" & vbLf &
            "8DFC 5237 1" & vbLf &
            "8E40 5BDF 1" & vbLf &
            "8E41 62F6 1" & vbLf &
            "8E42 64AE 1" & vbLf &
            "8E43 64E6 1" & vbLf &
            "8E44 672D 1" & vbLf &
            "8E45 6BBA 1" & vbLf &
            "8E46 85A9 1" & vbLf &
            "8E47 96D1 1" & vbLf &
            "8E48 7690 1" & vbLf &
            "8E49 9BD6 1" & vbLf &
            "8E4A 634C 1" & vbLf &
            "8E4B 9306 1" & vbLf &
            "8E4C 9BAB 1" & vbLf &
            "8E4D 76BF 1" & vbLf &
            "8E4E 6652 1" & vbLf &
            "8E4F 4E09 1" & vbLf &
            "8E50 5098 1" & vbLf &
            "8E51 53C2 1" & vbLf &
            "8E52 5C71 1" & vbLf &
            "8E53 60E8 1" & vbLf &
            "8E54 6492 1" & vbLf &
            "8E55 6563 1" & vbLf &
            "8E56 685F 1" & vbLf &
            "8E57 71E6 1" & vbLf &
            "8E58 73CA 1" & vbLf &
            "8E59 7523 1" & vbLf &
            "8E5A 7B97 1" & vbLf &
            "8E5B 7E82 1" & vbLf &
            "8E5C 8695 1" & vbLf &
            "8E5D 8B83 1" & vbLf &
            "8E5E 8CDB 1" & vbLf &
            "8E5F 9178 1" & vbLf &
            "8E60 9910 1" & vbLf &
            "8E61 65AC 1" & vbLf &
            "8E62 66AB 1" & vbLf &
            "8E63 6B8B 1" & vbLf &
            "8E64 4ED5 1" & vbLf &
            "8E65 4ED4 1" & vbLf &
            "8E66 4F3A 1" & vbLf &
            "8E67 4F7F 1" & vbLf &
            "8E68 523A 1" & vbLf &
            "8E69 53F8 1" & vbLf &
            "8E6A 53F2 1" & vbLf &
            "8E6B 55E3 1" & vbLf &
            "8E6C 56DB 1" & vbLf &
            "8E6D 58EB 1" & vbLf &
            "8E6E 59CB 1" & vbLf &
            "8E6F 59C9 1" & vbLf &
            "8E70 59FF 1" & vbLf &
            "8E71 5B50 1" & vbLf &
            "8E72 5C4D 1" & vbLf &
            "8E73 5E02 1" & vbLf &
            "8E74 5E2B 1" & vbLf &
            "8E75 5FD7 1" & vbLf &
            "8E76 601D 1" & vbLf &
            "8E77 6307 1" & vbLf &
            "8E78 652F 1" & vbLf &
            "8E79 5B5C 1" & vbLf &
            "8E7A 65AF 1" & vbLf &
            "8E7B 65BD 1" & vbLf &
            "8E7C 65E8 1" & vbLf &
            "8E7D 679D 1" & vbLf &
            "8E7E 6B62 1" & vbLf &
            "8E80 6B7B 1" & vbLf &
            "8E81 6C0F 1" & vbLf &
            "8E82 7345 1" & vbLf &
            "8E83 7949 1" & vbLf &
            "8E84 79C1 1" & vbLf &
            "8E85 7CF8 1" & vbLf &
            "8E86 7D19 1" & vbLf &
            "8E87 7D2B 1" & vbLf &
            "8E88 80A2 1" & vbLf &
            "8E89 8102 1" & vbLf &
            "8E8A 81F3 1" & vbLf &
            "8E8B 8996 1" & vbLf &
            "8E8C 8A5E 1" & vbLf &
            "8E8D 8A69 1" & vbLf &
            "8E8E 8A66 1" & vbLf &
            "8E8F 8A8C 1" & vbLf &
            "8E90 8AEE 1" & vbLf &
            "8E91 8CC7 1" & vbLf &
            "8E92 8CDC 1" & vbLf &
            "8E93 96CC 1" & vbLf &
            "8E94 98FC 1" & vbLf &
            "8E95 6B6F 1" & vbLf &
            "8E96 4E8B 1" & vbLf &
            "8E97 4F3C 1" & vbLf &
            "8E98 4F8D 1" & vbLf &
            "8E99 5150 1" & vbLf &
            "8E9A 5B57 1" & vbLf &
            "8E9B 5BFA 1" & vbLf &
            "8E9C 6148 1" & vbLf &
            "8E9D 6301 1" & vbLf &
            "8E9E 6642 1" & vbLf &
            "8E9F 6B21 1" & vbLf &
            "8EA0 6ECB 1" & vbLf &
            "8EA1 6CBB 1" & vbLf &
            "8EA2 723E 1" & vbLf &
            "8EA3 74BD 1" & vbLf &
            "8EA4 75D4 1" & vbLf &
            "8EA5 78C1 1" & vbLf &
            "8EA6 793A 1" & vbLf &
            "8EA7 800C 1" & vbLf &
            "8EA8 8033 1" & vbLf &
            "8EA9 81EA 1" & vbLf &
            "8EAA 8494 1" & vbLf &
            "8EAB 8F9E 1" & vbLf &
            "8EAC 6C50 1" & vbLf &
            "8EAD 9E7F 1" & vbLf &
            "8EAE 5F0F 1" & vbLf &
            "8EAF 8B58 1" & vbLf &
            "8EB0 9D2B 1" & vbLf &
            "8EB1 7AFA 1" & vbLf &
            "8EB2 8EF8 1" & vbLf &
            "8EB3 5B8D 1" & vbLf &
            "8EB4 96EB 1" & vbLf &
            "8EB5 4E03 1" & vbLf &
            "8EB6 53F1 1" & vbLf &
            "8EB7 57F7 1" & vbLf &
            "8EB8 5931 1" & vbLf &
            "8EB9 5AC9 1" & vbLf &
            "8EBA 5BA4 1" & vbLf &
            "8EBB 6089 1" & vbLf &
            "8EBC 6E7F 1" & vbLf &
            "8EBD 6F06 1" & vbLf &
            "8EBE 75BE 1" & vbLf &
            "8EBF 8CEA 1" & vbLf &
            "8EC0 5B9F 1" & vbLf &
            "8EC1 8500 1" & vbLf &
            "8EC2 7BE0 1" & vbLf &
            "8EC3 5072 1" & vbLf &
            "8EC4 67F4 1" & vbLf &
            "8EC5 829D 1" & vbLf &
            "8EC6 5C61 1" & vbLf &
            "8EC7 854A 1" & vbLf &
            "8EC8 7E1E 1" & vbLf &
            "8EC9 820E 1" & vbLf &
            "8ECA 5199 1" & vbLf &
            "8ECB 5C04 1" & vbLf &
            "8ECC 6368 1" & vbLf &
            "8ECD 8D66 1" & vbLf &
            "8ECE 659C 1" & vbLf &
            "8ECF 716E 1" & vbLf &
            "8ED0 793E 1" & vbLf &
            "8ED1 7D17 1" & vbLf &
            "8ED2 8005 1" & vbLf &
            "8ED3 8B1D 1" & vbLf &
            "8ED4 8ECA 1" & vbLf &
            "8ED5 906E 1" & vbLf &
            "8ED6 86C7 1" & vbLf &
            "8ED7 90AA 1" & vbLf &
            "8ED8 501F 1" & vbLf &
            "8ED9 52FA 1" & vbLf &
            "8EDA 5C3A 1" & vbLf &
            "8EDB 6753 1" & vbLf &
            "8EDC 707C 1" & vbLf &
            "8EDD 7235 1" & vbLf &
            "8EDE 914C 1" & vbLf &
            "8EDF 91C8 1" & vbLf &
            "8EE0 932B 1" & vbLf &
            "8EE1 82E5 1" & vbLf &
            "8EE2 5BC2 1" & vbLf &
            "8EE3 5F31 1" & vbLf &
            "8EE4 60F9 1" & vbLf &
            "8EE5 4E3B 1" & vbLf &
            "8EE6 53D6 1" & vbLf &
            "8EE7 5B88 1" & vbLf &
            "8EE8 624B 1" & vbLf &
            "8EE9 6731 1" & vbLf &
            "8EEA 6B8A 1" & vbLf &
            "8EEB 72E9 1" & vbLf &
            "8EEC 73E0 1" & vbLf &
            "8EED 7A2E 1" & vbLf &
            "8EEE 816B 1" & vbLf &
            "8EEF 8DA3 1" & vbLf &
            "8EF0 9152 1" & vbLf &
            "8EF1 9996 1" & vbLf &
            "8EF2 5112 1" & vbLf &
            "8EF3 53D7 1" & vbLf &
            "8EF4 546A 1" & vbLf &
            "8EF5 5BFF 1" & vbLf &
            "8EF6 6388 1" & vbLf &
            "8EF7 6A39 1" & vbLf &
            "8EF8 7DAC 1" & vbLf &
            "8EF9 9700 1" & vbLf &
            "8EFA 56DA 1" & vbLf &
            "8EFB 53CE 1" & vbLf &
            "8EFC 5468 1" & vbLf &
            "8F40 5B97 1" & vbLf &
            "8F41 5C31 1" & vbLf &
            "8F42 5DDE 1" & vbLf &
            "8F43 4FEE 1" & vbLf &
            "8F44 6101 1" & vbLf &
            "8F45 62FE 1" & vbLf &
            "8F46 6D32 1" & vbLf &
            "8F47 79C0 1" & vbLf &
            "8F48 79CB 1" & vbLf &
            "8F49 7D42 1" & vbLf &
            "8F4A 7E4D 1" & vbLf &
            "8F4B 7FD2 1" & vbLf &
            "8F4C 81ED 1" & vbLf &
            "8F4D 821F 1" & vbLf &
            "8F4E 8490 1" & vbLf &
            "8F4F 8846 1" & vbLf &
            "8F50 8972 1" & vbLf &
            "8F51 8B90 1" & vbLf &
            "8F52 8E74 1" & vbLf &
            "8F53 8F2F 1" & vbLf &
            "8F54 9031 1" & vbLf &
            "8F55 914B 1" & vbLf &
            "8F56 916C 1" & vbLf &
            "8F57 96C6 1" & vbLf &
            "8F58 919C 1" & vbLf &
            "8F59 4EC0 1" & vbLf &
            "8F5A 4F4F 1" & vbLf &
            "8F5B 5145 1" & vbLf &
            "8F5C 5341 1" & vbLf &
            "8F5D 5F93 1" & vbLf &
            "8F5E 620E 1" & vbLf &
            "8F5F 67D4 1" & vbLf &
            "8F60 6C41 1" & vbLf &
            "8F61 6E0B 1" & vbLf &
            "8F62 7363 1" & vbLf &
            "8F63 7E26 1" & vbLf &
            "8F64 91CD 1" & vbLf &
            "8F65 9283 1" & vbLf &
            "8F66 53D4 1" & vbLf &
            "8F67 5919 1" & vbLf &
            "8F68 5BBF 1" & vbLf &
            "8F69 6DD1 1" & vbLf &
            "8F6A 795D 1" & vbLf &
            "8F6B 7E2E 1" & vbLf &
            "8F6C 7C9B 1" & vbLf &
            "8F6D 587E 1" & vbLf &
            "8F6E 719F 1" & vbLf &
            "8F6F 51FA 1" & vbLf &
            "8F70 8853 1" & vbLf &
            "8F71 8FF0 1" & vbLf &
            "8F72 4FCA 1" & vbLf &
            "8F73 5CFB 1" & vbLf,
            "8F74 6625 1" & vbLf &
            "8F75 77AC 1" & vbLf &
            "8F76 7AE3 1" & vbLf &
            "8F77 821C 1" & vbLf &
            "8F78 99FF 1" & vbLf &
            "8F79 51C6 1" & vbLf &
            "8F7A 5FAA 1" & vbLf &
            "8F7B 65EC 1" & vbLf &
            "8F7C 696F 1" & vbLf &
            "8F7D 6B89 1" & vbLf &
            "8F7E 6DF3 1" & vbLf &
            "8F80 6E96 1" & vbLf &
            "8F81 6F64 1" & vbLf &
            "8F82 76FE 1" & vbLf &
            "8F83 7D14 1" & vbLf &
            "8F84 5DE1 1" & vbLf &
            "8F85 9075 1" & vbLf &
            "8F86 9187 1" & vbLf &
            "8F87 9806 1" & vbLf &
            "8F88 51E6 1" & vbLf &
            "8F89 521D 1" & vbLf &
            "8F8A 6240 1" & vbLf &
            "8F8B 6691 1" & vbLf &
            "8F8C 66D9 1" & vbLf &
            "8F8D 6E1A 1" & vbLf &
            "8F8E 5EB6 1" & vbLf &
            "8F8F 7DD2 1" & vbLf &
            "8F90 7F72 1" & vbLf &
            "8F91 66F8 1" & vbLf &
            "8F92 85AF 1" & vbLf &
            "8F93 85F7 1" & vbLf &
            "8F94 8AF8 1" & vbLf &
            "8F95 52A9 1" & vbLf &
            "8F96 53D9 1" & vbLf &
            "8F97 5973 1" & vbLf &
            "8F98 5E8F 1" & vbLf &
            "8F99 5F90 1" & vbLf &
            "8F9A 6055 1" & vbLf &
            "8F9B 92E4 1" & vbLf &
            "8F9C 9664 1" & vbLf &
            "8F9D 50B7 1" & vbLf &
            "8F9E 511F 1" & vbLf &
            "8F9F 52DD 1" & vbLf &
            "8FA0 5320 1" & vbLf &
            "8FA1 5347 1" & vbLf &
            "8FA2 53EC 1" & vbLf &
            "8FA3 54E8 1" & vbLf &
            "8FA4 5546 1" & vbLf &
            "8FA5 5531 1" & vbLf &
            "8FA6 5617 1" & vbLf &
            "8FA7 5968 1" & vbLf &
            "8FA8 59BE 1" & vbLf &
            "8FA9 5A3C 1" & vbLf &
            "8FAA 5BB5 1" & vbLf &
            "8FAB 5C06 1" & vbLf &
            "8FAC 5C0F 1" & vbLf &
            "8FAD 5C11 1" & vbLf &
            "8FAE 5C1A 1" & vbLf &
            "8FAF 5E84 1" & vbLf &
            "8FB0 5E8A 1" & vbLf &
            "8FB1 5EE0 1" & vbLf &
            "8FB2 5F70 1" & vbLf &
            "8FB3 627F 1" & vbLf &
            "8FB4 6284 1" & vbLf &
            "8FB5 62DB 1" & vbLf &
            "8FB6 638C 1" & vbLf &
            "8FB7 6377 1" & vbLf &
            "8FB8 6607 1" & vbLf &
            "8FB9 660C 1" & vbLf &
            "8FBA 662D 1" & vbLf &
            "8FBB 6676 1" & vbLf &
            "8FBC 677E 1" & vbLf &
            "8FBD 68A2 1" & vbLf &
            "8FBE 6A1F 1" & vbLf &
            "8FBF 6A35 1" & vbLf &
            "8FC0 6CBC 1" & vbLf &
            "8FC1 6D88 1" & vbLf &
            "8FC2 6E09 1" & vbLf &
            "8FC3 6E58 1" & vbLf &
            "8FC4 713C 1" & vbLf &
            "8FC5 7126 1" & vbLf &
            "8FC6 7167 1" & vbLf &
            "8FC7 75C7 1" & vbLf &
            "8FC8 7701 1" & vbLf &
            "8FC9 785D 1" & vbLf &
            "8FCA 7901 1" & vbLf &
            "8FCB 7965 1" & vbLf &
            "8FCC 79F0 1" & vbLf &
            "8FCD 7AE0 1" & vbLf &
            "8FCE 7B11 1" & vbLf &
            "8FCF 7CA7 1" & vbLf &
            "8FD0 7D39 1" & vbLf &
            "8FD1 8096 1" & vbLf &
            "8FD2 83D6 1" & vbLf &
            "8FD3 848B 1" & vbLf &
            "8FD4 8549 1" & vbLf &
            "8FD5 885D 1" & vbLf &
            "8FD6 88F3 1" & vbLf &
            "8FD7 8A1F 1" & vbLf &
            "8FD8 8A3C 1" & vbLf &
            "8FD9 8A54 1" & vbLf &
            "8FDA 8A73 1" & vbLf &
            "8FDB 8C61 1" & vbLf &
            "8FDC 8CDE 1" & vbLf &
            "8FDD 91A4 1" & vbLf &
            "8FDE 9266 1" & vbLf &
            "8FDF 937E 1" & vbLf &
            "8FE0 9418 1" & vbLf &
            "8FE1 969C 1" & vbLf &
            "8FE2 9798 1" & vbLf &
            "8FE3 4E0A 1" & vbLf &
            "8FE4 4E08 1" & vbLf &
            "8FE5 4E1E 1" & vbLf &
            "8FE6 4E57 1" & vbLf &
            "8FE7 5197 1" & vbLf &
            "8FE8 5270 1" & vbLf &
            "8FE9 57CE 1" & vbLf &
            "8FEA 5834 1" & vbLf &
            "8FEB 58CC 1" & vbLf &
            "8FEC 5B22 1" & vbLf &
            "8FED 5E38 1" & vbLf &
            "8FEE 60C5 1" & vbLf &
            "8FEF 64FE 1" & vbLf &
            "8FF0 6761 1" & vbLf &
            "8FF1 6756 1" & vbLf &
            "8FF2 6D44 1" & vbLf &
            "8FF3 72B6 1" & vbLf &
            "8FF4 7573 1" & vbLf &
            "8FF5 7A63 1" & vbLf &
            "8FF6 84B8 1" & vbLf &
            "8FF7 8B72 1" & vbLf &
            "8FF8 91B8 1" & vbLf &
            "8FF9 9320 1" & vbLf &
            "8FFA 5631 1" & vbLf &
            "8FFB 57F4 1" & vbLf &
            "8FFC 98FE 1" & vbLf &
            "9040 62ED 1" & vbLf &
            "9041 690D 1" & vbLf &
            "9042 6B96 1" & vbLf &
            "9043 71ED 1" & vbLf &
            "9044 7E54 1" & vbLf &
            "9045 8077 1" & vbLf &
            "9046 8272 1" & vbLf &
            "9047 89E6 1" & vbLf &
            "9048 98DF 1" & vbLf &
            "9049 8755 1" & vbLf &
            "904A 8FB1 1" & vbLf &
            "904B 5C3B 1" & vbLf &
            "904C 4F38 1" & vbLf &
            "904D 4FE1 1" & vbLf &
            "904E 4FB5 1" & vbLf &
            "904F 5507 1" & vbLf &
            "9050 5A20 1" & vbLf &
            "9051 5BDD 1" & vbLf &
            "9052 5BE9 1" & vbLf &
            "9053 5FC3 1" & vbLf &
            "9054 614E 1" & vbLf &
            "9055 632F 1" & vbLf &
            "9056 65B0 1" & vbLf &
            "9057 664B 1" & vbLf &
            "9058 68EE 1" & vbLf &
            "9059 699B 1" & vbLf &
            "905A 6D78 1" & vbLf &
            "905B 6DF1 1" & vbLf &
            "905C 7533 1" & vbLf &
            "905D 75B9 1" & vbLf &
            "905E 771F 1" & vbLf &
            "905F 795E 1" & vbLf &
            "9060 79E6 1" & vbLf &
            "9061 7D33 1" & vbLf &
            "9062 81E3 1" & vbLf &
            "9063 82AF 1" & vbLf &
            "9064 85AA 1" & vbLf &
            "9065 89AA 1" & vbLf &
            "9066 8A3A 1" & vbLf &
            "9067 8EAB 1" & vbLf &
            "9068 8F9B 1" & vbLf &
            "9069 9032 1" & vbLf &
            "906A 91DD 1" & vbLf &
            "906B 9707 1" & vbLf &
            "906C 4EBA 1" & vbLf &
            "906D 4EC1 1" & vbLf &
            "906E 5203 1" & vbLf &
            "906F 5875 1" & vbLf &
            "9070 58EC 1" & vbLf &
            "9071 5C0B 1" & vbLf &
            "9072 751A 1" & vbLf &
            "9073 5C3D 1" & vbLf &
            "9074 814E 1" & vbLf &
            "9075 8A0A 1" & vbLf &
            "9076 8FC5 1" & vbLf &
            "9077 9663 1" & vbLf &
            "9078 976D 1" & vbLf &
            "9079 7B25 1" & vbLf &
            "907A 8ACF 1" & vbLf &
            "907B 9808 1" & vbLf &
            "907C 9162 1" & vbLf &
            "907D 56F3 1" & vbLf &
            "907E 53A8 1" & vbLf &
            "9080 9017 1" & vbLf &
            "9081 5439 1" & vbLf &
            "9082 5782 1" & vbLf &
            "9083 5E25 1" & vbLf &
            "9084 63A8 1" & vbLf &
            "9085 6C34 1" & vbLf &
            "9086 708A 1" & vbLf &
            "9087 7761 1" & vbLf &
            "9088 7C8B 1" & vbLf &
            "9089 7FE0 1" & vbLf &
            "908A 8870 1" & vbLf &
            "908B 9042 1" & vbLf &
            "908C 9154 1" & vbLf &
            "908D 9310 1" & vbLf &
            "908E 9318 1" & vbLf &
            "908F 968F 1" & vbLf &
            "9090 745E 1" & vbLf &
            "9091 9AC4 1" & vbLf &
            "9092 5D07 1" & vbLf &
            "9093 5D69 1" & vbLf &
            "9094 6570 1" & vbLf &
            "9095 67A2 1" & vbLf &
            "9096 8DA8 1" & vbLf &
            "9097 96DB 1" & vbLf &
            "9098 636E 1" & vbLf &
            "9099 6749 1" & vbLf &
            "909A 6919 1" & vbLf &
            "909B 83C5 1" & vbLf &
            "909C 9817 1" & vbLf &
            "909D 96C0 1" & vbLf &
            "909E 88FE 1" & vbLf &
            "909F 6F84 1" & vbLf &
            "90A0 647A 1" & vbLf &
            "90A1 5BF8 1" & vbLf &
            "90A2 4E16 1" & vbLf &
            "90A3 702C 1" & vbLf &
            "90A4 755D 1" & vbLf &
            "90A5 662F 1" & vbLf &
            "90A6 51C4 1" & vbLf &
            "90A7 5236 1" & vbLf &
            "90A8 52E2 1" & vbLf &
            "90A9 59D3 1" & vbLf &
            "90AA 5F81 1" & vbLf &
            "90AB 6027 1" & vbLf &
            "90AC 6210 1" & vbLf &
            "90AD 653F 1" & vbLf &
            "90AE 6574 1" & vbLf &
            "90AF 661F 1" & vbLf &
            "90B0 6674 1" & vbLf &
            "90B1 68F2 1" & vbLf &
            "90B2 6816 1" & vbLf,
            "90B3 6B63 1" & vbLf &
            "90B4 6E05 1" & vbLf &
            "90B5 7272 1" & vbLf &
            "90B6 751F 1" & vbLf &
            "90B7 76DB 1" & vbLf &
            "90B8 7CBE 1" & vbLf &
            "90B9 8056 1" & vbLf &
            "90BA 58F0 1" & vbLf &
            "90BB 88FD 1" & vbLf &
            "90BC 897F 1" & vbLf &
            "90BD 8AA0 1" & vbLf &
            "90BE 8A93 1" & vbLf &
            "90BF 8ACB 1" & vbLf &
            "90C0 901D 1" & vbLf &
            "90C1 9192 1" & vbLf &
            "90C2 9752 1" & vbLf &
            "90C3 9759 1" & vbLf &
            "90C4 6589 1" & vbLf &
            "90C5 7A0E 1" & vbLf &
            "90C6 8106 1" & vbLf &
            "90C7 96BB 1" & vbLf &
            "90C8 5E2D 1" & vbLf &
            "90C9 60DC 1" & vbLf &
            "90CA 621A 1" & vbLf &
            "90CB 65A5 1" & vbLf &
            "90CC 6614 1" & vbLf &
            "90CD 6790 1" & vbLf &
            "90CE 77F3 1" & vbLf &
            "90CF 7A4D 1" & vbLf &
            "90D0 7C4D 1" & vbLf &
            "90D1 7E3E 1" & vbLf &
            "90D2 810A 1" & vbLf &
            "90D3 8CAC 1" & vbLf &
            "90D4 8D64 1" & vbLf &
            "90D5 8DE1 1" & vbLf &
            "90D6 8E5F 1" & vbLf &
            "90D7 78A9 1" & vbLf &
            "90D8 5207 1" & vbLf &
            "90D9 62D9 1" & vbLf &
            "90DA 63A5 1" & vbLf &
            "90DB 6442 1" & vbLf &
            "90DC 6298 1" & vbLf &
            "90DD 8A2D 1" & vbLf &
            "90DE 7A83 1" & vbLf &
            "90DF 7BC0 1" & vbLf &
            "90E0 8AAC 1" & vbLf &
            "90E1 96EA 1" & vbLf &
            "90E2 7D76 1" & vbLf &
            "90E3 820C 1" & vbLf &
            "90E4 8749 1" & vbLf &
            "90E5 4ED9 1" & vbLf &
            "90E6 5148 1" & vbLf &
            "90E7 5343 1" & vbLf &
            "90E8 5360 1" & vbLf &
            "90E9 5BA3 1" & vbLf &
            "90EA 5C02 1" & vbLf &
            "90EB 5C16 1" & vbLf &
            "90EC 5DDD 1" & vbLf &
            "90ED 6226 1" & vbLf &
            "90EE 6247 1" & vbLf &
            "90EF 64B0 1" & vbLf &
            "90F0 6813 1" & vbLf &
            "90F1 6834 1" & vbLf &
            "90F2 6CC9 1" & vbLf &
            "90F3 6D45 1" & vbLf &
            "90F4 6D17 1" & vbLf &
            "90F5 67D3 1" & vbLf &
            "90F6 6F5C 1" & vbLf &
            "90F7 714E 1" & vbLf &
            "90F8 717D 1" & vbLf &
            "90F9 65CB 1" & vbLf &
            "90FA 7A7F 1" & vbLf &
            "90FB 7BAD 1" & vbLf &
            "90FC 7DDA 1" & vbLf &
            "9140 7E4A 1" & vbLf &
            "9141 7FA8 1" & vbLf &
            "9142 817A 1" & vbLf &
            "9143 821B 1" & vbLf &
            "9144 8239 1" & vbLf &
            "9145 85A6 1" & vbLf &
            "9146 8A6E 1" & vbLf &
            "9147 8CCE 1" & vbLf &
            "9148 8DF5 1" & vbLf &
            "9149 9078 1" & vbLf &
            "914A 9077 1" & vbLf &
            "914B 92AD 1" & vbLf &
            "914C 9291 1" & vbLf &
            "914D 9583 1" & vbLf &
            "914E 9BAE 1" & vbLf &
            "914F 524D 1" & vbLf &
            "9150 5584 1" & vbLf &
            "9151 6F38 1" & vbLf &
            "9152 7136 1" & vbLf &
            "9153 5168 1" & vbLf &
            "9154 7985 1" & vbLf &
            "9155 7E55 1" & vbLf &
            "9156 81B3 1" & vbLf &
            "9157 7CCE 1" & vbLf &
            "9158 564C 1" & vbLf &
            "9159 5851 1" & vbLf &
            "915A 5CA8 1" & vbLf &
            "915B 63AA 1" & vbLf &
            "915C 66FE 1" & vbLf &
            "915D 66FD 1" & vbLf &
            "915E 695A 1" & vbLf &
            "915F 72D9 1" & vbLf &
            "9160 758F 1" & vbLf &
            "9161 758E 1" & vbLf &
            "9162 790E 1" & vbLf &
            "9163 7956 1" & vbLf &
            "9164 79DF 1" & vbLf &
            "9165 7C97 1" & vbLf &
            "9166 7D20 1" & vbLf &
            "9167 7D44 1" & vbLf &
            "9168 8607 1" & vbLf &
            "9169 8A34 1" & vbLf &
            "916A 963B 1" & vbLf &
            "916B 9061 1" & vbLf &
            "916C 9F20 1" & vbLf &
            "916D 50E7 1" & vbLf &
            "916E 5275 1" & vbLf &
            "916F 53CC 1" & vbLf &
            "9170 53E2 1" & vbLf &
            "9171 5009 1" & vbLf &
            "9172 55AA 1" & vbLf &
            "9173 58EE 1" & vbLf &
            "9174 594F 1" & vbLf &
            "9175 723D 1" & vbLf &
            "9176 5B8B 1" & vbLf &
            "9177 5C64 1" & vbLf &
            "9178 531D 1" & vbLf &
            "9179 60E3 1" & vbLf &
            "917A 60F3 1" & vbLf &
            "917B 635C 1" & vbLf &
            "917C 6383 1" & vbLf &
            "917D 633F 1" & vbLf &
            "917E 63BB 1" & vbLf &
            "9180 64CD 1" & vbLf &
            "9181 65E9 1" & vbLf &
            "9182 66F9 1" & vbLf &
            "9183 5DE3 1" & vbLf &
            "9184 69CD 1" & vbLf &
            "9185 69FD 1" & vbLf &
            "9186 6F15 1" & vbLf &
            "9187 71E5 1" & vbLf &
            "9188 4E89 1" & vbLf &
            "9189 75E9 1" & vbLf &
            "918A 76F8 1" & vbLf &
            "918B 7A93 1" & vbLf &
            "918C 7CDF 1" & vbLf &
            "918D 7DCF 1" & vbLf &
            "918E 7D9C 1" & vbLf &
            "918F 8061 1" & vbLf &
            "9190 8349 1" & vbLf &
            "9191 8358 1" & vbLf &
            "9192 846C 1" & vbLf &
            "9193 84BC 1" & vbLf &
            "9194 85FB 1" & vbLf &
            "9195 88C5 1" & vbLf &
            "9196 8D70 1" & vbLf &
            "9197 9001 1" & vbLf &
            "9198 906D 1" & vbLf &
            "9199 9397 1" & vbLf &
            "919A 971C 1" & vbLf &
            "919B 9A12 1" & vbLf &
            "919C 50CF 1" & vbLf &
            "919D 5897 1" & vbLf &
            "919E 618E 1" & vbLf &
            "919F 81D3 1" & vbLf &
            "91A0 8535 1" & vbLf &
            "91A1 8D08 1" & vbLf &
            "91A2 9020 1" & vbLf &
            "91A3 4FC3 1" & vbLf &
            "91A4 5074 1" & vbLf &
            "91A5 5247 1" & vbLf &
            "91A6 5373 1" & vbLf &
            "91A7 606F 1" & vbLf &
            "91A8 6349 1" & vbLf &
            "91A9 675F 1" & vbLf &
            "91AA 6E2C 1" & vbLf &
            "91AB 8DB3 1" & vbLf &
            "91AC 901F 1" & vbLf &
            "91AD 4FD7 1" & vbLf &
            "91AE 5C5E 1" & vbLf &
            "91AF 8CCA 1" & vbLf &
            "91B0 65CF 1" & vbLf &
            "91B1 7D9A 1" & vbLf &
            "91B2 5352 1" & vbLf &
            "91B3 8896 1" & vbLf &
            "91B4 5176 1" & vbLf &
            "91B5 63C3 1" & vbLf &
            "91B6 5B58 1" & vbLf &
            "91B7 5B6B 1" & vbLf &
            "91B8 5C0A 1" & vbLf &
            "91B9 640D 1" & vbLf &
            "91BA 6751 1" & vbLf &
            "91BB 905C 1" & vbLf &
            "91BC 4ED6 1" & vbLf &
            "91BD 591A 1" & vbLf &
            "91BE 592A 1" & vbLf &
            "91BF 6C70 1" & vbLf &
            "91C0 8A51 1" & vbLf &
            "91C1 553E 1" & vbLf &
            "91C2 5815 1" & vbLf &
            "91C3 59A5 1" & vbLf &
            "91C4 60F0 1" & vbLf &
            "91C5 6253 1" & vbLf &
            "91C6 67C1 1" & vbLf &
            "91C7 8235 1" & vbLf &
            "91C8 6955 1" & vbLf &
            "91C9 9640 1" & vbLf &
            "91CA 99C4 1" & vbLf &
            "91CB 9A28 1" & vbLf &
            "91CC 4F53 1" & vbLf &
            "91CD 5806 1" & vbLf &
            "91CE 5BFE 1" & vbLf &
            "91CF 8010 1" & vbLf &
            "91D0 5CB1 1" & vbLf &
            "91D1 5E2F 1" & vbLf &
            "91D2 5F85 1" & vbLf &
            "91D3 6020 1" & vbLf &
            "91D4 614B 1" & vbLf &
            "91D5 6234 1" & vbLf &
            "91D6 66FF 1" & vbLf &
            "91D7 6CF0 1" & vbLf &
            "91D8 6EDE 1" & vbLf &
            "91D9 80CE 1" & vbLf &
            "91DA 817F 1" & vbLf &
            "91DB 82D4 1" & vbLf &
            "91DC 888B 1" & vbLf &
            "91DD 8CB8 1" & vbLf &
            "91DE 9000 1" & vbLf &
            "91DF 902E 1" & vbLf &
            "91E0 968A 1" & vbLf &
            "91E1 9EDB 1" & vbLf &
            "91E2 9BDB 1" & vbLf &
            "91E3 4EE3 1" & vbLf &
            "91E4 53F0 1" & vbLf &
            "91E5 5927 1" & vbLf &
            "91E6 7B2C 1" & vbLf &
            "91E7 918D 1" & vbLf &
            "91E8 984C 1" & vbLf &
            "91E9 9DF9 1" & vbLf &
            "91EA 6EDD 1" & vbLf &
            "91EB 7027 1" & vbLf &
            "91EC 5353 1" & vbLf &
            "91ED 5544 1" & vbLf &
            "91EE 5B85 1" & vbLf &
            "91EF 6258 1" & vbLf &
            "91F0 629E 1" & vbLf,
            "91F1 62D3 1" & vbLf &
            "91F2 6CA2 1" & vbLf &
            "91F3 6FEF 1" & vbLf &
            "91F4 7422 1" & vbLf &
            "91F5 8A17 1" & vbLf &
            "91F6 9438 1" & vbLf &
            "91F7 6FC1 1" & vbLf &
            "91F8 8AFE 1" & vbLf &
            "91F9 8338 1" & vbLf &
            "91FA 51E7 1" & vbLf &
            "91FB 86F8 1" & vbLf &
            "91FC 53EA 1" & vbLf &
            "9240 53E9 1" & vbLf &
            "9241 4F46 1" & vbLf &
            "9242 9054 1" & vbLf &
            "9243 8FB0 1" & vbLf &
            "9244 596A 1" & vbLf &
            "9245 8131 1" & vbLf &
            "9246 5DFD 1" & vbLf &
            "9247 7AEA 1" & vbLf &
            "9248 8FBF 1" & vbLf &
            "9249 68DA 1" & vbLf &
            "924A 8C37 1" & vbLf &
            "924B 72F8 1" & vbLf &
            "924C 9C48 1" & vbLf &
            "924D 6A3D 1" & vbLf &
            "924E 8AB0 1" & vbLf &
            "924F 4E39 1" & vbLf &
            "9250 5358 1" & vbLf &
            "9251 5606 1" & vbLf &
            "9252 5766 1" & vbLf &
            "9253 62C5 1" & vbLf &
            "9254 63A2 1" & vbLf &
            "9255 65E6 1" & vbLf &
            "9256 6B4E 1" & vbLf &
            "9257 6DE1 1" & vbLf &
            "9258 6E5B 1" & vbLf &
            "9259 70AD 1" & vbLf &
            "925A 77ED 1" & vbLf &
            "925B 7AEF 1" & vbLf &
            "925C 7BAA 1" & vbLf &
            "925D 7DBB 1" & vbLf &
            "925E 803D 1" & vbLf &
            "925F 80C6 1" & vbLf &
            "9260 86CB 1" & vbLf &
            "9261 8A95 1" & vbLf &
            "9262 935B 1" & vbLf &
            "9263 56E3 1" & vbLf &
            "9264 58C7 1" & vbLf &
            "9265 5F3E 1" & vbLf &
            "9266 65AD 1" & vbLf &
            "9267 6696 1" & vbLf &
            "9268 6A80 1" & vbLf &
            "9269 6BB5 1" & vbLf &
            "926A 7537 1" & vbLf &
            "926B 8AC7 1" & vbLf &
            "926C 5024 1" & vbLf &
            "926D 77E5 1" & vbLf &
            "926E 5730 1" & vbLf &
            "926F 5F1B 1" & vbLf &
            "9270 6065 1" & vbLf &
            "9271 667A 1" & vbLf &
            "9272 6C60 1" & vbLf &
            "9273 75F4 1" & vbLf &
            "9274 7A1A 1" & vbLf &
            "9275 7F6E 1" & vbLf &
            "9276 81F4 1" & vbLf &
            "9277 8718 1" & vbLf &
            "9278 9045 1" & vbLf &
            "9279 99B3 1" & vbLf &
            "927A 7BC9 1" & vbLf &
            "927B 755C 1" & vbLf &
            "927C 7AF9 1" & vbLf &
            "927D 7B51 1" & vbLf &
            "927E 84C4 1" & vbLf &
            "9280 9010 1" & vbLf &
            "9281 79E9 1" & vbLf &
            "9282 7A92 1" & vbLf &
            "9283 8336 1" & vbLf &
            "9284 5AE1 1" & vbLf &
            "9285 7740 1" & vbLf &
            "9286 4E2D 1" & vbLf &
            "9287 4EF2 1" & vbLf &
            "9288 5B99 1" & vbLf &
            "9289 5FE0 1" & vbLf &
            "928A 62BD 1" & vbLf &
            "928B 663C 1" & vbLf &
            "928C 67F1 1" & vbLf &
            "928D 6CE8 1" & vbLf &
            "928E 866B 1" & vbLf &
            "928F 8877 1" & vbLf &
            "9290 8A3B 1" & vbLf &
            "9291 914E 1" & vbLf &
            "9292 92F3 1" & vbLf &
            "9293 99D0 1" & vbLf &
            "9294 6A17 1" & vbLf &
            "9295 7026 1" & vbLf &
            "9296 732A 1" & vbLf &
            "9297 82E7 1" & vbLf &
            "9298 8457 1" & vbLf &
            "9299 8CAF 1" & vbLf &
            "929A 4E01 1" & vbLf &
            "929B 5146 1" & vbLf &
            "929C 51CB 1" & vbLf &
            "929D 558B 1" & vbLf &
            "929E 5BF5 1" & vbLf &
            "929F 5E16 1" & vbLf &
            "92A0 5E33 1" & vbLf &
            "92A1 5E81 1" & vbLf &
            "92A2 5F14 1" & vbLf &
            "92A3 5F35 1" & vbLf &
            "92A4 5F6B 1" & vbLf &
            "92A5 5FB4 1" & vbLf &
            "92A6 61F2 1" & vbLf &
            "92A7 6311 1" & vbLf &
            "92A8 66A2 1" & vbLf &
            "92A9 671D 1" & vbLf &
            "92AA 6F6E 1" & vbLf &
            "92AB 7252 1" & vbLf &
            "92AC 753A 1" & vbLf &
            "92AD 773A 1" & vbLf &
            "92AE 8074 1" & vbLf &
            "92AF 8139 1" & vbLf &
            "92B0 8178 1" & vbLf &
            "92B1 8776 1" & vbLf &
            "92B2 8ABF 1" & vbLf &
            "92B3 8ADC 1" & vbLf &
            "92B4 8D85 1" & vbLf &
            "92B5 8DF3 1" & vbLf &
            "92B6 929A 1" & vbLf &
            "92B7 9577 1" & vbLf &
            "92B8 9802 1" & vbLf &
            "92B9 9CE5 1" & vbLf &
            "92BA 52C5 1" & vbLf &
            "92BB 6357 1" & vbLf &
            "92BC 76F4 1" & vbLf &
            "92BD 6715 1" & vbLf &
            "92BE 6C88 1" & vbLf &
            "92BF 73CD 1" & vbLf &
            "92C0 8CC3 1" & vbLf &
            "92C1 93AE 1" & vbLf &
            "92C2 9673 1" & vbLf &
            "92C3 6D25 1" & vbLf &
            "92C4 589C 1" & vbLf &
            "92C5 690E 1" & vbLf &
            "92C6 69CC 1" & vbLf &
            "92C7 8FFD 1" & vbLf &
            "92C8 939A 1" & vbLf &
            "92C9 75DB 1" & vbLf &
            "92CA 901A 1" & vbLf &
            "92CB 585A 1" & vbLf &
            "92CC 6802 1" & vbLf &
            "92CD 63B4 1" & vbLf &
            "92CE 69FB 1" & vbLf &
            "92CF 4F43 1" & vbLf &
            "92D0 6F2C 1" & vbLf &
            "92D1 67D8 1" & vbLf &
            "92D2 8FBB 1" & vbLf &
            "92D3 8526 1" & vbLf &
            "92D4 7DB4 1" & vbLf &
            "92D5 9354 1" & vbLf &
            "92D6 693F 1" & vbLf &
            "92D7 6F70 1" & vbLf &
            "92D8 576A 1" & vbLf &
            "92D9 58F7 1" & vbLf &
            "92DA 5B2C 1" & vbLf &
            "92DB 7D2C 1" & vbLf &
            "92DC 722A 1" & vbLf &
            "92DD 540A 1" & vbLf &
            "92DE 91E3 1" & vbLf &
            "92DF 9DB4 1" & vbLf &
            "92E0 4EAD 1" & vbLf &
            "92E1 4F4E 1" & vbLf &
            "92E2 505C 1" & vbLf &
            "92E3 5075 1" & vbLf &
            "92E4 5243 1" & vbLf &
            "92E5 8C9E 1" & vbLf &
            "92E6 5448 1" & vbLf &
            "92E7 5824 1" & vbLf &
            "92E8 5B9A 1" & vbLf &
            "92E9 5E1D 1" & vbLf &
            "92EA 5E95 1" & vbLf &
            "92EB 5EAD 1" & vbLf &
            "92EC 5EF7 1" & vbLf &
            "92ED 5F1F 1" & vbLf &
            "92EE 608C 1" & vbLf &
            "92EF 62B5 1" & vbLf &
            "92F0 633A 1" & vbLf &
            "92F1 63D0 1" & vbLf &
            "92F2 68AF 1" & vbLf &
            "92F3 6C40 1" & vbLf &
            "92F4 7887 1" & vbLf &
            "92F5 798E 1" & vbLf &
            "92F6 7A0B 1" & vbLf &
            "92F7 7DE0 1" & vbLf &
            "92F8 8247 1" & vbLf &
            "92F9 8A02 1" & vbLf &
            "92FA 8AE6 1" & vbLf &
            "92FB 8E44 1" & vbLf &
            "92FC 9013 1" & vbLf &
            "9340 90B8 1" & vbLf &
            "9341 912D 1" & vbLf &
            "9342 91D8 1" & vbLf &
            "9343 9F0E 1" & vbLf &
            "9344 6CE5 1" & vbLf &
            "9345 6458 1" & vbLf &
            "9346 64E2 1" & vbLf &
            "9347 6575 1" & vbLf &
            "9348 6EF4 1" & vbLf &
            "9349 7684 1" & vbLf &
            "934A 7B1B 1" & vbLf &
            "934B 9069 1" & vbLf &
            "934C 93D1 1" & vbLf &
            "934D 6EBA 1" & vbLf &
            "934E 54F2 1" & vbLf &
            "934F 5FB9 1" & vbLf &
            "9350 64A4 1" & vbLf &
            "9351 8F4D 1" & vbLf &
            "9352 8FED 1" & vbLf &
            "9353 9244 1" & vbLf &
            "9354 5178 1" & vbLf &
            "9355 586B 1" & vbLf &
            "9356 5929 1" & vbLf &
            "9357 5C55 1" & vbLf &
            "9358 5E97 1" & vbLf &
            "9359 6DFB 1" & vbLf &
            "935A 7E8F 1" & vbLf &
            "935B 751C 1" & vbLf &
            "935C 8CBC 1" & vbLf &
            "935D 8EE2 1" & vbLf &
            "935E 985B 1" & vbLf &
            "935F 70B9 1" & vbLf &
            "9360 4F1D 1" & vbLf &
            "9361 6BBF 1" & vbLf &
            "9362 6FB1 1" & vbLf &
            "9363 7530 1" & vbLf &
            "9364 96FB 1" & vbLf &
            "9365 514E 1" & vbLf &
            "9366 5410 1" & vbLf &
            "9367 5835 1" & vbLf &
            "9368 5857 1" & vbLf &
            "9369 59AC 1" & vbLf &
            "936A 5C60 1" & vbLf &
            "936B 5F92 1" & vbLf &
            "936C 6597 1" & vbLf &
            "936D 675C 1" & vbLf &
            "936E 6E21 1" & vbLf &
            "936F 767B 1" & vbLf &
            "9370 83DF 1" & vbLf &
            "9371 8CED 1" & vbLf,
            "9372 9014 1" & vbLf &
            "9373 90FD 1" & vbLf &
            "9374 934D 1" & vbLf &
            "9375 7825 1" & vbLf &
            "9376 783A 1" & vbLf &
            "9377 52AA 1" & vbLf &
            "9378 5EA6 1" & vbLf &
            "9379 571F 1" & vbLf &
            "937A 5974 1" & vbLf &
            "937B 6012 1" & vbLf &
            "937C 5012 1" & vbLf &
            "937D 515A 1" & vbLf &
            "937E 51AC 1" & vbLf &
            "9380 51CD 1" & vbLf &
            "9381 5200 1" & vbLf &
            "9382 5510 1" & vbLf &
            "9383 5854 1" & vbLf &
            "9384 5858 1" & vbLf &
            "9385 5957 1" & vbLf &
            "9386 5B95 1" & vbLf &
            "9387 5CF6 1" & vbLf &
            "9388 5D8B 1" & vbLf &
            "9389 60BC 1" & vbLf &
            "938A 6295 1" & vbLf &
            "938B 642D 1" & vbLf &
            "938C 6771 1" & vbLf &
            "938D 6843 1" & vbLf &
            "938E 68BC 1" & vbLf &
            "938F 68DF 1" & vbLf &
            "9390 76D7 1" & vbLf &
            "9391 6DD8 1" & vbLf &
            "9392 6E6F 1" & vbLf &
            "9393 6D9B 1" & vbLf &
            "9394 706F 1" & vbLf &
            "9395 71C8 1" & vbLf &
            "9396 5F53 1" & vbLf &
            "9397 75D8 1" & vbLf &
            "9398 7977 1" & vbLf &
            "9399 7B49 1" & vbLf &
            "939A 7B54 1" & vbLf &
            "939B 7B52 1" & vbLf &
            "939C 7CD6 1" & vbLf &
            "939D 7D71 1" & vbLf &
            "939E 5230 1" & vbLf &
            "939F 8463 1" & vbLf &
            "93A0 8569 1" & vbLf &
            "93A1 85E4 1" & vbLf &
            "93A2 8A0E 1" & vbLf &
            "93A3 8B04 1" & vbLf &
            "93A4 8C46 1" & vbLf &
            "93A5 8E0F 1" & vbLf &
            "93A6 9003 1" & vbLf &
            "93A7 900F 1" & vbLf &
            "93A8 9419 1" & vbLf &
            "93A9 9676 1" & vbLf &
            "93AA 982D 1" & vbLf &
            "93AB 9A30 1" & vbLf &
            "93AC 95D8 1" & vbLf &
            "93AD 50CD 1" & vbLf &
            "93AE 52D5 1" & vbLf &
            "93AF 540C 1" & vbLf &
            "93B0 5802 1" & vbLf &
            "93B1 5C0E 1" & vbLf &
            "93B2 61A7 1" & vbLf &
            "93B3 649E 1" & vbLf &
            "93B4 6D1E 1" & vbLf &
            "93B5 77B3 1" & vbLf &
            "93B6 7AE5 1" & vbLf &
            "93B7 80F4 1" & vbLf &
            "93B8 8404 1" & vbLf &
            "93B9 9053 1" & vbLf &
            "93BA 9285 1" & vbLf &
            "93BB 5CE0 1" & vbLf &
            "93BC 9D07 1" & vbLf &
            "93BD 533F 1" & vbLf &
            "93BE 5F97 1" & vbLf &
            "93BF 5FB3 1" & vbLf &
            "93C0 6D9C 1" & vbLf &
            "93C1 7279 1" & vbLf &
            "93C2 7763 1" & vbLf &
            "93C3 79BF 1" & vbLf &
            "93C4 7BE4 1" & vbLf &
            "93C5 6BD2 1" & vbLf &
            "93C6 72EC 1" & vbLf &
            "93C7 8AAD 1" & vbLf &
            "93C8 6803 1" & vbLf &
            "93C9 6A61 1" & vbLf &
            "93CA 51F8 1" & vbLf &
            "93CB 7A81 1" & vbLf &
            "93CC 6934 1" & vbLf &
            "93CD 5C4A 1" & vbLf &
            "93CE 9CF6 1" & vbLf &
            "93CF 82EB 1" & vbLf &
            "93D0 5BC5 1" & vbLf &
            "93D1 9149 1" & vbLf &
            "93D2 701E 1" & vbLf &
            "93D3 5678 1" & vbLf &
            "93D4 5C6F 1" & vbLf &
            "93D5 60C7 1" & vbLf &
            "93D6 6566 1" & vbLf &
            "93D7 6C8C 1" & vbLf &
            "93D8 8C5A 1" & vbLf &
            "93D9 9041 1" & vbLf &
            "93DA 9813 1" & vbLf &
            "93DB 5451 1" & vbLf &
            "93DC 66C7 1" & vbLf &
            "93DD 920D 1" & vbLf &
            "93DE 5948 1" & vbLf &
            "93DF 90A3 1" & vbLf &
            "93E0 5185 1" & vbLf &
            "93E1 4E4D 1" & vbLf &
            "93E2 51EA 1" & vbLf &
            "93E3 8599 1" & vbLf &
            "93E4 8B0E 1" & vbLf &
            "93E5 7058 1" & vbLf &
            "93E6 637A 1" & vbLf &
            "93E7 934B 1" & vbLf &
            "93E8 6962 1" & vbLf &
            "93E9 99B4 1" & vbLf &
            "93EA 7E04 1" & vbLf &
            "93EB 7577 1" & vbLf &
            "93EC 5357 1" & vbLf &
            "93ED 6960 1" & vbLf &
            "93EE 8EDF 1" & vbLf &
            "93EF 96E3 1" & vbLf &
            "93F0 6C5D 1" & vbLf &
            "93F1 4E8C 1" & vbLf &
            "93F2 5C3C 1" & vbLf &
            "93F3 5F10 1" & vbLf &
            "93F4 8FE9 1" & vbLf &
            "93F5 5302 1" & vbLf &
            "93F6 8CD1 1" & vbLf &
            "93F7 8089 1" & vbLf &
            "93F8 8679 1" & vbLf &
            "93F9 5EFF 1" & vbLf &
            "93FA 65E5 1" & vbLf &
            "93FB 4E73 1" & vbLf &
            "93FC 5165 1" & vbLf &
            "9440 5982 1" & vbLf &
            "9441 5C3F 1" & vbLf &
            "9442 97EE 1" & vbLf &
            "9443 4EFB 1" & vbLf &
            "9444 598A 1" & vbLf &
            "9445 5FCD 1" & vbLf &
            "9446 8A8D 1" & vbLf &
            "9447 6FE1 1" & vbLf &
            "9448 79B0 1" & vbLf &
            "9449 7962 1" & vbLf &
            "944A 5BE7 1" & vbLf &
            "944B 8471 1" & vbLf &
            "944C 732B 1" & vbLf &
            "944D 71B1 1" & vbLf &
            "944E 5E74 1" & vbLf &
            "944F 5FF5 1" & vbLf &
            "9450 637B 1" & vbLf &
            "9451 649A 1" & vbLf &
            "9452 71C3 1" & vbLf &
            "9453 7C98 1" & vbLf &
            "9454 4E43 1" & vbLf &
            "9455 5EFC 1" & vbLf &
            "9456 4E4B 1" & vbLf &
            "9457 57DC 1" & vbLf &
            "9458 56A2 1" & vbLf &
            "9459 60A9 1" & vbLf &
            "945A 6FC3 1" & vbLf &
            "945B 7D0D 1" & vbLf &
            "945C 80FD 1" & vbLf &
            "945D 8133 1" & vbLf &
            "945E 81BF 1" & vbLf &
            "945F 8FB2 1" & vbLf &
            "9460 8997 1" & vbLf &
            "9461 86A4 1" & vbLf &
            "9462 5DF4 1" & vbLf &
            "9463 628A 1" & vbLf &
            "9464 64AD 1" & vbLf &
            "9465 8987 1" & vbLf &
            "9466 6777 1" & vbLf &
            "9467 6CE2 1" & vbLf &
            "9468 6D3E 1" & vbLf &
            "9469 7436 1" & vbLf &
            "946A 7834 1" & vbLf &
            "946B 5A46 1" & vbLf &
            "946C 7F75 1" & vbLf &
            "946D 82AD 1" & vbLf &
            "946E 99AC 1" & vbLf &
            "946F 4FF3 1" & vbLf &
            "9470 5EC3 1" & vbLf &
            "9471 62DD 1" & vbLf &
            "9472 6392 1" & vbLf &
            "9473 6557 1" & vbLf &
            "9474 676F 1" & vbLf &
            "9475 76C3 1" & vbLf &
            "9476 724C 1" & vbLf &
            "9477 80CC 1" & vbLf &
            "9478 80BA 1" & vbLf &
            "9479 8F29 1" & vbLf &
            "947A 914D 1" & vbLf &
            "947B 500D 1" & vbLf &
            "947C 57F9 1" & vbLf &
            "947D 5A92 1" & vbLf &
            "947E 6885 1" & vbLf &
            "9480 6973 1" & vbLf &
            "9481 7164 1" & vbLf &
            "9482 72FD 1" & vbLf &
            "9483 8CB7 1" & vbLf &
            "9484 58F2 1" & vbLf &
            "9485 8CE0 1" & vbLf &
            "9486 966A 1" & vbLf &
            "9487 9019 1" & vbLf &
            "9488 877F 1" & vbLf &
            "9489 79E4 1" & vbLf &
            "948A 77E7 1" & vbLf &
            "948B 8429 1" & vbLf &
            "948C 4F2F 1" & vbLf &
            "948D 5265 1" & vbLf &
            "948E 535A 1" & vbLf &
            "948F 62CD 1" & vbLf &
            "9490 67CF 1" & vbLf &
            "9491 6CCA 1" & vbLf &
            "9492 767D 1" & vbLf &
            "9493 7B94 1" & vbLf &
            "9494 7C95 1" & vbLf &
            "9495 8236 1" & vbLf &
            "9496 8584 1" & vbLf &
            "9497 8FEB 1" & vbLf &
            "9498 66DD 1" & vbLf &
            "9499 6F20 1" & vbLf &
            "949A 7206 1" & vbLf &
            "949B 7E1B 1" & vbLf &
            "949C 83AB 1" & vbLf &
            "949D 99C1 1" & vbLf &
            "949E 9EA6 1" & vbLf &
            "949F 51FD 1" & vbLf &
            "94A0 7BB1 1" & vbLf &
            "94A1 7872 1" & vbLf &
            "94A2 7BB8 1" & vbLf &
            "94A3 8087 1" & vbLf &
            "94A4 7B48 1" & vbLf &
            "94A5 6AE8 1" & vbLf &
            "94A6 5E61 1" & vbLf &
            "94A7 808C 1" & vbLf &
            "94A8 7551 1" & vbLf &
            "94A9 7560 1" & vbLf &
            "94AA 516B 1" & vbLf &
            "94AB 9262 1" & vbLf &
            "94AC 6E8C 1" & vbLf &
            "94AD 767A 1" & vbLf &
            "94AE 9197 1" & vbLf &
            "94AF 9AEA 1" & vbLf &
            "94B0 4F10 1" & vbLf,
            "94B1 7F70 1" & vbLf &
            "94B2 629C 1" & vbLf &
            "94B3 7B4F 1" & vbLf &
            "94B4 95A5 1" & vbLf &
            "94B5 9CE9 1" & vbLf &
            "94B6 567A 1" & vbLf &
            "94B7 5859 1" & vbLf &
            "94B8 86E4 1" & vbLf &
            "94B9 96BC 1" & vbLf &
            "94BA 4F34 1" & vbLf &
            "94BB 5224 1" & vbLf &
            "94BC 534A 1" & vbLf &
            "94BD 53CD 1" & vbLf &
            "94BE 53DB 1" & vbLf &
            "94BF 5E06 1" & vbLf &
            "94C0 642C 1" & vbLf &
            "94C1 6591 1" & vbLf &
            "94C2 677F 1" & vbLf &
            "94C3 6C3E 1" & vbLf &
            "94C4 6C4E 1" & vbLf &
            "94C5 7248 1" & vbLf &
            "94C6 72AF 1" & vbLf &
            "94C7 73ED 1" & vbLf &
            "94C8 7554 1" & vbLf &
            "94C9 7E41 1" & vbLf &
            "94CA 822C 1" & vbLf &
            "94CB 85E9 1" & vbLf &
            "94CC 8CA9 1" & vbLf &
            "94CD 7BC4 1" & vbLf &
            "94CE 91C6 1" & vbLf &
            "94CF 7169 1" & vbLf &
            "94D0 9812 1" & vbLf &
            "94D1 98EF 1" & vbLf &
            "94D2 633D 1" & vbLf &
            "94D3 6669 1" & vbLf &
            "94D4 756A 1" & vbLf &
            "94D5 76E4 1" & vbLf &
            "94D6 78D0 1" & vbLf &
            "94D7 8543 1" & vbLf &
            "94D8 86EE 1" & vbLf &
            "94D9 532A 1" & vbLf &
            "94DA 5351 1" & vbLf &
            "94DB 5426 1" & vbLf &
            "94DC 5983 1" & vbLf &
            "94DD 5E87 1" & vbLf &
            "94DE 5F7C 1" & vbLf &
            "94DF 60B2 1" & vbLf &
            "94E0 6249 1" & vbLf &
            "94E1 6279 1" & vbLf &
            "94E2 62AB 1" & vbLf &
            "94E3 6590 1" & vbLf &
            "94E4 6BD4 1" & vbLf &
            "94E5 6CCC 1" & vbLf &
            "94E6 75B2 1" & vbLf &
            "94E7 76AE 1" & vbLf &
            "94E8 7891 1" & vbLf &
            "94E9 79D8 1" & vbLf &
            "94EA 7DCB 1" & vbLf &
            "94EB 7F77 1" & vbLf &
            "94EC 80A5 1" & vbLf &
            "94ED 88AB 1" & vbLf &
            "94EE 8AB9 1" & vbLf &
            "94EF 8CBB 1" & vbLf &
            "94F0 907F 1" & vbLf &
            "94F1 975E 1" & vbLf &
            "94F2 98DB 1" & vbLf &
            "94F3 6A0B 1" & vbLf &
            "94F4 7C38 1" & vbLf &
            "94F5 5099 1" & vbLf &
            "94F6 5C3E 1" & vbLf &
            "94F7 5FAE 1" & vbLf &
            "94F8 6787 1" & vbLf &
            "94F9 6BD8 1" & vbLf &
            "94FA 7435 1" & vbLf &
            "94FB 7709 1" & vbLf &
            "94FC 7F8E 1" & vbLf &
            "9540 9F3B 1" & vbLf &
            "9541 67CA 1" & vbLf &
            "9542 7A17 1" & vbLf &
            "9543 5339 1" & vbLf &
            "9544 758B 1" & vbLf &
            "9545 9AED 1" & vbLf &
            "9546 5F66 1" & vbLf &
            "9547 819D 1" & vbLf &
            "9548 83F1 1" & vbLf &
            "9549 8098 1" & vbLf &
            "954A 5F3C 1" & vbLf &
            "954B 5FC5 1" & vbLf &
            "954C 7562 1" & vbLf &
            "954D 7B46 1" & vbLf &
            "954E 903C 1" & vbLf &
            "954F 6867 1" & vbLf &
            "9550 59EB 1" & vbLf &
            "9551 5A9B 1" & vbLf &
            "9552 7D10 1" & vbLf &
            "9553 767E 1" & vbLf &
            "9554 8B2C 1" & vbLf &
            "9555 4FF5 1" & vbLf &
            "9556 5F6A 1" & vbLf &
            "9557 6A19 1" & vbLf &
            "9558 6C37 1" & vbLf &
            "9559 6F02 1" & vbLf &
            "955A 74E2 1" & vbLf &
            "955B 7968 1" & vbLf &
            "955C 8868 1" & vbLf &
            "955D 8A55 1" & vbLf &
            "955E 8C79 1" & vbLf &
            "955F 5EDF 1" & vbLf &
            "9560 63CF 1" & vbLf &
            "9561 75C5 1" & vbLf &
            "9562 79D2 1" & vbLf &
            "9563 82D7 1" & vbLf &
            "9564 9328 1" & vbLf &
            "9565 92F2 1" & vbLf &
            "9566 849C 1" & vbLf &
            "9567 86ED 1" & vbLf &
            "9568 9C2D 1" & vbLf &
            "9569 54C1 1" & vbLf &
            "956A 5F6C 1" & vbLf &
            "956B 658C 1" & vbLf &
            "956C 6D5C 1" & vbLf &
            "956D 7015 1" & vbLf &
            "956E 8CA7 1" & vbLf &
            "956F 8CD3 1" & vbLf &
            "9570 983B 1" & vbLf &
            "9571 654F 1" & vbLf &
            "9572 74F6 1" & vbLf &
            "9573 4E0D 1" & vbLf &
            "9574 4ED8 1" & vbLf &
            "9575 57E0 1" & vbLf &
            "9576 592B 1" & vbLf &
            "9577 5A66 1" & vbLf &
            "9578 5BCC 1" & vbLf &
            "9579 51A8 1" & vbLf &
            "957A 5E03 1" & vbLf &
            "957B 5E9C 1" & vbLf &
            "957C 6016 1" & vbLf &
            "957D 6276 1" & vbLf &
            "957E 6577 1" & vbLf &
            "9580 65A7 1" & vbLf &
            "9581 666E 1" & vbLf &
            "9582 6D6E 1" & vbLf &
            "9583 7236 1" & vbLf &
            "9584 7B26 1" & vbLf &
            "9585 8150 1" & vbLf &
            "9586 819A 1" & vbLf &
            "9587 8299 1" & vbLf &
            "9588 8B5C 1" & vbLf &
            "9589 8CA0 1" & vbLf &
            "958A 8CE6 1" & vbLf &
            "958B 8D74 1" & vbLf &
            "958C 961C 1" & vbLf &
            "958D 9644 1" & vbLf &
            "958E 4FAE 1" & vbLf &
            "958F 64AB 1" & vbLf &
            "9590 6B66 1" & vbLf &
            "9591 821E 1" & vbLf &
            "9592 8461 1" & vbLf &
            "9593 856A 1" & vbLf &
            "9594 90E8 1" & vbLf &
            "9595 5C01 1" & vbLf &
            "9596 6953 1" & vbLf &
            "9597 98A8 1" & vbLf &
            "9598 847A 1" & vbLf &
            "9599 8557 1" & vbLf &
            "959A 4F0F 1" & vbLf &
            "959B 526F 1" & vbLf &
            "959C 5FA9 1" & vbLf &
            "959D 5E45 1" & vbLf &
            "959E 670D 1" & vbLf &
            "959F 798F 1" & vbLf &
            "95A0 8179 1" & vbLf &
            "95A1 8907 1" & vbLf &
            "95A2 8986 1" & vbLf &
            "95A3 6DF5 1" & vbLf &
            "95A4 5F17 1" & vbLf &
            "95A5 6255 1" & vbLf &
            "95A6 6CB8 1" & vbLf &
            "95A7 4ECF 1" & vbLf &
            "95A8 7269 1" & vbLf &
            "95A9 9B92 1" & vbLf &
            "95AA 5206 1" & vbLf &
            "95AB 543B 1" & vbLf &
            "95AC 5674 1" & vbLf &
            "95AD 58B3 1" & vbLf &
            "95AE 61A4 1" & vbLf &
            "95AF 626E 1" & vbLf &
            "95B0 711A 1" & vbLf &
            "95B1 596E 1" & vbLf &
            "95B2 7C89 1" & vbLf &
            "95B3 7CDE 1" & vbLf &
            "95B4 7D1B 1" & vbLf &
            "95B5 96F0 1" & vbLf &
            "95B6 6587 1" & vbLf &
            "95B7 805E 1" & vbLf &
            "95B8 4E19 1" & vbLf &
            "95B9 4F75 1" & vbLf &
            "95BA 5175 1" & vbLf &
            "95BB 5840 1" & vbLf &
            "95BC 5E63 1" & vbLf &
            "95BD 5E73 1" & vbLf &
            "95BE 5F0A 1" & vbLf &
            "95BF 67C4 1" & vbLf &
            "95C0 4E26 1" & vbLf &
            "95C1 853D 1" & vbLf &
            "95C2 9589 1" & vbLf &
            "95C3 965B 1" & vbLf &
            "95C4 7C73 1" & vbLf &
            "95C5 9801 1" & vbLf &
            "95C6 50FB 1" & vbLf &
            "95C7 58C1 1" & vbLf &
            "95C8 7656 1" & vbLf &
            "95C9 78A7 1" & vbLf &
            "95CA 5225 1" & vbLf &
            "95CB 77A5 1" & vbLf &
            "95CC 8511 1" & vbLf &
            "95CD 7B86 1" & vbLf &
            "95CE 504F 1" & vbLf &
            "95CF 5909 1" & vbLf &
            "95D0 7247 1" & vbLf &
            "95D1 7BC7 1" & vbLf &
            "95D2 7DE8 1" & vbLf &
            "95D3 8FBA 1" & vbLf &
            "95D4 8FD4 1" & vbLf &
            "95D5 904D 1" & vbLf &
            "95D6 4FBF 1" & vbLf &
            "95D7 52C9 1" & vbLf &
            "95D8 5A29 1" & vbLf &
            "95D9 5F01 1" & vbLf &
            "95DA 97AD 1" & vbLf &
            "95DB 4FDD 1" & vbLf &
            "95DC 8217 1" & vbLf &
            "95DD 92EA 1" & vbLf &
            "95DE 5703 1" & vbLf &
            "95DF 6355 1" & vbLf &
            "95E0 6B69 1" & vbLf &
            "95E1 752B 1" & vbLf &
            "95E2 88DC 1" & vbLf &
            "95E3 8F14 1" & vbLf &
            "95E4 7A42 1" & vbLf &
            "95E5 52DF 1" & vbLf &
            "95E6 5893 1" & vbLf &
            "95E7 6155 1" & vbLf &
            "95E8 620A 1" & vbLf &
            "95E9 66AE 1" & vbLf &
            "95EA 6BCD 1" & vbLf &
            "95EB 7C3F 1" & vbLf &
            "95EC 83E9 1" & vbLf &
            "95ED 5023 1" & vbLf &
            "95EE 4FF8 1" & vbLf,
            "95EF 5305 1" & vbLf &
            "95F0 5446 1" & vbLf &
            "95F1 5831 1" & vbLf &
            "95F2 5949 1" & vbLf &
            "95F3 5B9D 1" & vbLf &
            "95F4 5CF0 1" & vbLf &
            "95F5 5CEF 1" & vbLf &
            "95F6 5D29 1" & vbLf &
            "95F7 5E96 1" & vbLf &
            "95F8 62B1 1" & vbLf &
            "95F9 6367 1" & vbLf &
            "95FA 653E 1" & vbLf &
            "95FB 65B9 1" & vbLf &
            "95FC 670B 1" & vbLf &
            "9640 6CD5 1" & vbLf &
            "9641 6CE1 1" & vbLf &
            "9642 70F9 1" & vbLf &
            "9643 7832 1" & vbLf &
            "9644 7E2B 1" & vbLf &
            "9645 80DE 1" & vbLf &
            "9646 82B3 1" & vbLf &
            "9647 840C 1" & vbLf &
            "9648 84EC 1" & vbLf &
            "9649 8702 1" & vbLf &
            "964A 8912 1" & vbLf &
            "964B 8A2A 1" & vbLf &
            "964C 8C4A 1" & vbLf &
            "964D 90A6 1" & vbLf &
            "964E 92D2 1" & vbLf &
            "964F 98FD 1" & vbLf &
            "9650 9CF3 1" & vbLf &
            "9651 9D6C 1" & vbLf &
            "9652 4E4F 1" & vbLf &
            "9653 4EA1 1" & vbLf &
            "9654 508D 1" & vbLf &
            "9655 5256 1" & vbLf &
            "9656 574A 1" & vbLf &
            "9657 59A8 1" & vbLf &
            "9658 5E3D 1" & vbLf &
            "9659 5FD8 2" & vbLf &
            "965B 623F 1" & vbLf &
            "965C 66B4 1" & vbLf &
            "965D 671B 1" & vbLf &
            "965E 67D0 1" & vbLf &
            "965F 68D2 1" & vbLf &
            "9660 5192 1" & vbLf &
            "9661 7D21 1" & vbLf &
            "9662 80AA 1" & vbLf &
            "9663 81A8 1" & vbLf &
            "9664 8B00 1" & vbLf &
            "9665 8C8C 1" & vbLf &
            "9666 8CBF 1" & vbLf &
            "9667 927E 1" & vbLf &
            "9668 9632 1" & vbLf &
            "9669 5420 1" & vbLf &
            "966A 982C 1" & vbLf &
            "966B 5317 1" & vbLf &
            "966C 50D5 1" & vbLf &
            "966D 535C 1" & vbLf &
            "966E 58A8 1" & vbLf &
            "966F 64B2 1" & vbLf &
            "9670 6734 1" & vbLf &
            "9671 7267 1" & vbLf &
            "9672 7766 1" & vbLf &
            "9673 7A46 1" & vbLf &
            "9674 91E6 1" & vbLf &
            "9675 52C3 1" & vbLf &
            "9676 6CA1 1" & vbLf &
            "9677 6B86 1" & vbLf &
            "9678 5800 1" & vbLf &
            "9679 5E4C 1" & vbLf &
            "967A 5954 1" & vbLf &
            "967B 672C 1" & vbLf &
            "967C 7FFB 1" & vbLf &
            "967D 51E1 1" & vbLf &
            "967E 76C6 1" & vbLf &
            "9680 6469 1" & vbLf &
            "9681 78E8 1" & vbLf &
            "9682 9B54 1" & vbLf &
            "9683 9EBB 1" & vbLf &
            "9684 57CB 1" & vbLf &
            "9685 59B9 1" & vbLf &
            "9686 6627 1" & vbLf &
            "9687 679A 1" & vbLf &
            "9688 6BCE 1" & vbLf &
            "9689 54E9 1" & vbLf &
            "968A 69D9 1" & vbLf &
            "968B 5E55 1" & vbLf &
            "968C 819C 1" & vbLf &
            "968D 6795 1" & vbLf &
            "968E 9BAA 1" & vbLf &
            "968F 67FE 1" & vbLf &
            "9690 9C52 1" & vbLf &
            "9691 685D 1" & vbLf &
            "9692 4EA6 1" & vbLf &
            "9693 4FE3 1" & vbLf &
            "9694 53C8 1" & vbLf &
            "9695 62B9 1" & vbLf &
            "9696 672B 1" & vbLf &
            "9697 6CAB 1" & vbLf &
            "9698 8FC4 1" & vbLf &
            "9699 4FAD 1" & vbLf &
            "969A 7E6D 1" & vbLf &
            "969B 9EBF 1" & vbLf &
            "969C 4E07 1" & vbLf &
            "969D 6162 1" & vbLf &
            "969E 6E80 1" & vbLf &
            "969F 6F2B 1" & vbLf &
            "96A0 8513 1" & vbLf &
            "96A1 5473 1" & vbLf &
            "96A2 672A 1" & vbLf &
            "96A3 9B45 1" & vbLf &
            "96A4 5DF3 1" & vbLf &
            "96A5 7B95 1" & vbLf &
            "96A6 5CAC 1" & vbLf &
            "96A7 5BC6 1" & vbLf &
            "96A8 871C 1" & vbLf &
            "96A9 6E4A 1" & vbLf &
            "96AA 84D1 1" & vbLf &
            "96AB 7A14 1" & vbLf &
            "96AC 8108 1" & vbLf &
            "96AD 5999 1" & vbLf &
            "96AE 7C8D 1" & vbLf &
            "96AF 6C11 1" & vbLf &
            "96B0 7720 1" & vbLf &
            "96B1 52D9 1" & vbLf &
            "96B2 5922 1" & vbLf &
            "96B3 7121 1" & vbLf &
            "96B4 725F 1" & vbLf &
            "96B5 77DB 1" & vbLf &
            "96B6 9727 1" & vbLf &
            "96B7 9D61 1" & vbLf &
            "96B8 690B 1" & vbLf &
            "96B9 5A7F 1" & vbLf &
            "96BA 5A18 1" & vbLf &
            "96BB 51A5 1" & vbLf &
            "96BC 540D 1" & vbLf &
            "96BD 547D 1" & vbLf &
            "96BE 660E 1" & vbLf &
            "96BF 76DF 1" & vbLf &
            "96C0 8FF7 1" & vbLf &
            "96C1 9298 1" & vbLf &
            "96C2 9CF4 1" & vbLf &
            "96C3 59EA 1" & vbLf &
            "96C4 725D 1" & vbLf &
            "96C5 6EC5 1" & vbLf &
            "96C6 514D 1" & vbLf &
            "96C7 68C9 1" & vbLf &
            "96C8 7DBF 1" & vbLf &
            "96C9 7DEC 1" & vbLf &
            "96CA 9762 1" & vbLf &
            "96CB 9EBA 1" & vbLf &
            "96CC 6478 1" & vbLf &
            "96CD 6A21 1" & vbLf &
            "96CE 8302 1" & vbLf &
            "96CF 5984 1" & vbLf &
            "96D0 5B5F 1" & vbLf &
            "96D1 6BDB 1" & vbLf &
            "96D2 731B 1" & vbLf &
            "96D3 76F2 1" & vbLf &
            "96D4 7DB2 1" & vbLf &
            "96D5 8017 1" & vbLf &
            "96D6 8499 1" & vbLf &
            "96D7 5132 1" & vbLf &
            "96D8 6728 1" & vbLf &
            "96D9 9ED9 1" & vbLf &
            "96DA 76EE 1" & vbLf &
            "96DB 6762 1" & vbLf &
            "96DC 52FF 1" & vbLf &
            "96DD 9905 1" & vbLf &
            "96DE 5C24 1" & vbLf &
            "96DF 623B 1" & vbLf &
            "96E0 7C7E 1" & vbLf &
            "96E1 8CB0 1" & vbLf &
            "96E2 554F 1" & vbLf &
            "96E3 60B6 1" & vbLf &
            "96E4 7D0B 1" & vbLf &
            "96E5 9580 1" & vbLf &
            "96E6 5301 1" & vbLf &
            "96E7 4E5F 1" & vbLf &
            "96E8 51B6 1" & vbLf &
            "96E9 591C 1" & vbLf &
            "96EA 723A 1" & vbLf &
            "96EB 8036 1" & vbLf &
            "96EC 91CE 1" & vbLf &
            "96ED 5F25 1" & vbLf &
            "96EE 77E2 1" & vbLf &
            "96EF 5384 1" & vbLf &
            "96F0 5F79 1" & vbLf &
            "96F1 7D04 1" & vbLf &
            "96F2 85AC 1" & vbLf &
            "96F3 8A33 1" & vbLf &
            "96F4 8E8D 1" & vbLf &
            "96F5 9756 1" & vbLf &
            "96F6 67F3 1" & vbLf &
            "96F7 85AE 1" & vbLf &
            "96F8 9453 1" & vbLf &
            "96F9 6109 1" & vbLf &
            "96FA 6108 1" & vbLf &
            "96FB 6CB9 1" & vbLf &
            "96FC 7652 1" & vbLf &
            "9740 8AED 1" & vbLf &
            "9741 8F38 1" & vbLf &
            "9742 552F 1" & vbLf &
            "9743 4F51 1" & vbLf &
            "9744 512A 1" & vbLf &
            "9745 52C7 1" & vbLf &
            "9746 53CB 1" & vbLf &
            "9747 5BA5 1" & vbLf &
            "9748 5E7D 1" & vbLf &
            "9749 60A0 1" & vbLf &
            "974A 6182 1" & vbLf &
            "974B 63D6 1" & vbLf &
            "974C 6709 1" & vbLf &
            "974D 67DA 1" & vbLf &
            "974E 6E67 1" & vbLf &
            "974F 6D8C 1" & vbLf &
            "9750 7336 2" & vbLf &
            "9752 7531 1" & vbLf &
            "9753 7950 1" & vbLf &
            "9754 88D5 1" & vbLf &
            "9755 8A98 1" & vbLf &
            "9756 904A 1" & vbLf &
            "9757 9091 1" & vbLf &
            "9758 90F5 1" & vbLf &
            "9759 96C4 1" & vbLf &
            "975A 878D 1" & vbLf &
            "975B 5915 1" & vbLf &
            "975C 4E88 1" & vbLf &
            "975D 4F59 1" & vbLf &
            "975E 4E0E 1" & vbLf &
            "975F 8A89 1" & vbLf &
            "9760 8F3F 1" & vbLf &
            "9761 9810 1" & vbLf &
            "9762 50AD 1" & vbLf &
            "9763 5E7C 1" & vbLf &
            "9764 5996 1" & vbLf &
            "9765 5BB9 1" & vbLf &
            "9766 5EB8 1" & vbLf &
            "9767 63DA 1" & vbLf &
            "9768 63FA 1" & vbLf &
            "9769 64C1 1" & vbLf &
            "976A 66DC 1" & vbLf &
            "976B 694A 1" & vbLf &
            "976C 69D8 1" & vbLf &
            "976D 6D0B 1" & vbLf &
            "976E 6EB6 1" & vbLf &
            "976F 7194 1" & vbLf &
            "9770 7528 1" & vbLf &
            "9771 7AAF 1" & vbLf,
            "9772 7F8A 1" & vbLf &
            "9773 8000 1" & vbLf &
            "9774 8449 1" & vbLf &
            "9775 84C9 1" & vbLf &
            "9776 8981 1" & vbLf &
            "9777 8B21 1" & vbLf &
            "9778 8E0A 1" & vbLf &
            "9779 9065 1" & vbLf &
            "977A 967D 1" & vbLf &
            "977B 990A 1" & vbLf &
            "977C 617E 1" & vbLf &
            "977D 6291 1" & vbLf &
            "977E 6B32 1" & vbLf &
            "9780 6C83 1" & vbLf &
            "9781 6D74 1" & vbLf &
            "9782 7FCC 1" & vbLf &
            "9783 7FFC 1" & vbLf &
            "9784 6DC0 1" & vbLf &
            "9785 7F85 1" & vbLf &
            "9786 87BA 1" & vbLf &
            "9787 88F8 1" & vbLf &
            "9788 6765 1" & vbLf &
            "9789 83B1 1" & vbLf &
            "978A 983C 1" & vbLf &
            "978B 96F7 1" & vbLf &
            "978C 6D1B 1" & vbLf &
            "978D 7D61 1" & vbLf &
            "978E 843D 1" & vbLf &
            "978F 916A 1" & vbLf &
            "9790 4E71 1" & vbLf &
            "9791 5375 1" & vbLf &
            "9792 5D50 1" & vbLf &
            "9793 6B04 1" & vbLf &
            "9794 6FEB 1" & vbLf &
            "9795 85CD 1" & vbLf &
            "9796 862D 1" & vbLf &
            "9797 89A7 1" & vbLf &
            "9798 5229 1" & vbLf &
            "9799 540F 1" & vbLf &
            "979A 5C65 1" & vbLf &
            "979B 674E 1" & vbLf &
            "979C 68A8 1" & vbLf &
            "979D 7406 1" & vbLf &
            "979E 7483 1" & vbLf &
            "979F 75E2 1" & vbLf &
            "97A0 88CF 1" & vbLf &
            "97A1 88E1 1" & vbLf &
            "97A2 91CC 1" & vbLf &
            "97A3 96E2 1" & vbLf &
            "97A4 9678 1" & vbLf &
            "97A5 5F8B 1" & vbLf &
            "97A6 7387 1" & vbLf &
            "97A7 7ACB 1" & vbLf &
            "97A8 844E 1" & vbLf &
            "97A9 63A0 1" & vbLf &
            "97AA 7565 1" & vbLf &
            "97AB 5289 1" & vbLf &
            "97AC 6D41 1" & vbLf &
            "97AD 6E9C 1" & vbLf &
            "97AE 7409 1" & vbLf &
            "97AF 7559 1" & vbLf &
            "97B0 786B 1" & vbLf &
            "97B1 7C92 1" & vbLf &
            "97B2 9686 1" & vbLf &
            "97B3 7ADC 1" & vbLf &
            "97B4 9F8D 1" & vbLf &
            "97B5 4FB6 1" & vbLf &
            "97B6 616E 1" & vbLf &
            "97B7 65C5 1" & vbLf &
            "97B8 865C 1" & vbLf &
            "97B9 4E86 1" & vbLf &
            "97BA 4EAE 1" & vbLf &
            "97BB 50DA 1" & vbLf &
            "97BC 4E21 1" & vbLf &
            "97BD 51CC 1" & vbLf &
            "97BE 5BEE 1" & vbLf &
            "97BF 6599 1" & vbLf &
            "97C0 6881 1" & vbLf &
            "97C1 6DBC 1" & vbLf &
            "97C2 731F 1" & vbLf &
            "97C3 7642 1" & vbLf &
            "97C4 77AD 1" & vbLf &
            "97C5 7A1C 1" & vbLf &
            "97C6 7CE7 1" & vbLf &
            "97C7 826F 1" & vbLf &
            "97C8 8AD2 1" & vbLf &
            "97C9 907C 1" & vbLf &
            "97CA 91CF 1" & vbLf &
            "97CB 9675 1" & vbLf &
            "97CC 9818 1" & vbLf &
            "97CD 529B 1" & vbLf &
            "97CE 7DD1 1" & vbLf &
            "97CF 502B 1" & vbLf &
            "97D0 5398 1" & vbLf &
            "97D1 6797 1" & vbLf &
            "97D2 6DCB 1" & vbLf &
            "97D3 71D0 1" & vbLf &
            "97D4 7433 1" & vbLf &
            "97D5 81E8 1" & vbLf &
            "97D6 8F2A 1" & vbLf &
            "97D7 96A3 1" & vbLf &
            "97D8 9C57 1" & vbLf &
            "97D9 9E9F 1" & vbLf &
            "97DA 7460 1" & vbLf &
            "97DB 5841 1" & vbLf &
            "97DC 6D99 1" & vbLf &
            "97DD 7D2F 1" & vbLf &
            "97DE 985E 1" & vbLf &
            "97DF 4EE4 1" & vbLf &
            "97E0 4F36 1" & vbLf &
            "97E1 4F8B 1" & vbLf &
            "97E2 51B7 1" & vbLf &
            "97E3 52B1 1" & vbLf &
            "97E4 5DBA 1" & vbLf &
            "97E5 601C 1" & vbLf &
            "97E6 73B2 1" & vbLf &
            "97E7 793C 1" & vbLf &
            "97E8 82D3 1" & vbLf &
            "97E9 9234 1" & vbLf &
            "97EA 96B7 1" & vbLf &
            "97EB 96F6 1" & vbLf &
            "97EC 970A 1" & vbLf &
            "97ED 9E97 1" & vbLf &
            "97EE 9F62 1" & vbLf &
            "97EF 66A6 1" & vbLf &
            "97F0 6B74 1" & vbLf &
            "97F1 5217 1" & vbLf &
            "97F2 52A3 1" & vbLf &
            "97F3 70C8 1" & vbLf &
            "97F4 88C2 1" & vbLf &
            "97F5 5EC9 1" & vbLf &
            "97F6 604B 1" & vbLf &
            "97F7 6190 1" & vbLf &
            "97F8 6F23 1" & vbLf &
            "97F9 7149 1" & vbLf &
            "97FA 7C3E 1" & vbLf &
            "97FB 7DF4 1" & vbLf &
            "97FC 806F 1" & vbLf &
            "9840 84EE 1" & vbLf &
            "9841 9023 1" & vbLf &
            "9842 932C 1" & vbLf &
            "9843 5442 1" & vbLf &
            "9844 9B6F 1" & vbLf &
            "9845 6AD3 1" & vbLf &
            "9846 7089 1" & vbLf &
            "9847 8CC2 1" & vbLf &
            "9848 8DEF 1" & vbLf &
            "9849 9732 1" & vbLf &
            "984A 52B4 1" & vbLf &
            "984B 5A41 1" & vbLf &
            "984C 5ECA 1" & vbLf &
            "984D 5F04 1" & vbLf &
            "984E 6717 1" & vbLf &
            "984F 697C 1" & vbLf &
            "9850 6994 1" & vbLf &
            "9851 6D6A 1" & vbLf &
            "9852 6F0F 1" & vbLf &
            "9853 7262 1" & vbLf &
            "9854 72FC 1" & vbLf &
            "9855 7BED 1" & vbLf &
            "9856 8001 1" & vbLf &
            "9857 807E 1" & vbLf &
            "9858 874B 1" & vbLf &
            "9859 90CE 1" & vbLf &
            "985A 516D 1" & vbLf &
            "985B 9E93 1" & vbLf &
            "985C 7984 1" & vbLf &
            "985D 808B 1" & vbLf &
            "985E 9332 1" & vbLf &
            "985F 8AD6 1" & vbLf &
            "9860 502D 1" & vbLf &
            "9861 548C 1" & vbLf &
            "9862 8A71 1" & vbLf &
            "9863 6B6A 1" & vbLf &
            "9864 8CC4 1" & vbLf &
            "9865 8107 1" & vbLf &
            "9866 60D1 1" & vbLf &
            "9867 67A0 1" & vbLf &
            "9868 9DF2 1" & vbLf &
            "9869 4E99 1" & vbLf &
            "986A 4E98 1" & vbLf &
            "986B 9C10 1" & vbLf &
            "986C 8A6B 1" & vbLf &
            "986D 85C1 1" & vbLf &
            "986E 8568 1" & vbLf &
            "986F 6900 1" & vbLf &
            "9870 6E7E 1" & vbLf &
            "9871 7897 1" & vbLf &
            "9872 8155 1" & vbLf &
            "989F 5F0C 1" & vbLf &
            "98A0 4E10 1" & vbLf &
            "98A1 4E15 1" & vbLf &
            "98A2 4E2A 1" & vbLf &
            "98A3 4E31 1" & vbLf &
            "98A4 4E36 1" & vbLf &
            "98A5 4E3C 1" & vbLf &
            "98A6 4E3F 1" & vbLf &
            "98A7 4E42 1" & vbLf &
            "98A8 4E56 1" & vbLf &
            "98A9 4E58 1" & vbLf &
            "98AA 4E82 1" & vbLf &
            "98AB 4E85 1" & vbLf &
            "98AC 8C6B 1" & vbLf &
            "98AD 4E8A 1" & vbLf &
            "98AE 8212 1" & vbLf &
            "98AF 5F0D 1" & vbLf &
            "98B0 4E8E 1" & vbLf &
            "98B1 4E9E 3" & vbLf &
            "98B4 4EA2 1" & vbLf &
            "98B5 4EB0 1" & vbLf &
            "98B6 4EB3 1" & vbLf &
            "98B7 4EB6 1" & vbLf &
            "98B8 4ECE 1" & vbLf &
            "98B9 4ECD 1" & vbLf &
            "98BA 4EC4 1" & vbLf &
            "98BB 4EC6 1" & vbLf &
            "98BC 4EC2 1" & vbLf &
            "98BD 4ED7 1" & vbLf &
            "98BE 4EDE 1" & vbLf &
            "98BF 4EED 1" & vbLf &
            "98C0 4EDF 1" & vbLf &
            "98C1 4EF7 1" & vbLf &
            "98C2 4F09 1" & vbLf &
            "98C3 4F5A 1" & vbLf &
            "98C4 4F30 1" & vbLf &
            "98C5 4F5B 1" & vbLf &
            "98C6 4F5D 1" & vbLf &
            "98C7 4F57 1" & vbLf &
            "98C8 4F47 1" & vbLf &
            "98C9 4F76 1" & vbLf &
            "98CA 4F88 1" & vbLf &
            "98CB 4F8F 1" & vbLf &
            "98CC 4F98 1" & vbLf &
            "98CD 4F7B 1" & vbLf &
            "98CE 4F69 1" & vbLf &
            "98CF 4F70 1" & vbLf &
            "98D0 4F91 1" & vbLf &
            "98D1 4F6F 1" & vbLf &
            "98D2 4F86 1" & vbLf &
            "98D3 4F96 1" & vbLf &
            "98D4 5118 1" & vbLf &
            "98D5 4FD4 1" & vbLf &
            "98D6 4FDF 1" & vbLf &
            "98D7 4FCE 1" & vbLf &
            "98D8 4FD8 1" & vbLf &
            "98D9 4FDB 1" & vbLf &
            "98DA 4FD1 1" & vbLf &
            "98DB 4FDA 1" & vbLf &
            "98DC 4FD0 1" & vbLf &
            "98DD 4FE4 2" & vbLf,
            "98DF 501A 1" & vbLf &
            "98E0 5028 1" & vbLf &
            "98E1 5014 1" & vbLf &
            "98E2 502A 1" & vbLf &
            "98E3 5025 1" & vbLf &
            "98E4 5005 1" & vbLf &
            "98E5 4F1C 1" & vbLf &
            "98E6 4FF6 1" & vbLf &
            "98E7 5021 1" & vbLf &
            "98E8 5029 1" & vbLf &
            "98E9 502C 1" & vbLf &
            "98EA 4FFE 1" & vbLf &
            "98EB 4FEF 1" & vbLf &
            "98EC 5011 1" & vbLf &
            "98ED 5006 1" & vbLf &
            "98EE 5043 1" & vbLf &
            "98EF 5047 1" & vbLf &
            "98F0 6703 1" & vbLf &
            "98F1 5055 1" & vbLf &
            "98F2 5050 1" & vbLf &
            "98F3 5048 1" & vbLf &
            "98F4 505A 1" & vbLf &
            "98F5 5056 1" & vbLf &
            "98F6 506C 1" & vbLf &
            "98F7 5078 1" & vbLf &
            "98F8 5080 1" & vbLf &
            "98F9 509A 1" & vbLf &
            "98FA 5085 1" & vbLf &
            "98FB 50B4 1" & vbLf &
            "98FC 50B2 1" & vbLf &
            "9940 50C9 2" & vbLf &
            "9942 50B3 1" & vbLf &
            "9943 50C2 1" & vbLf &
            "9944 50D6 1" & vbLf &
            "9945 50DE 1" & vbLf &
            "9946 50E5 1" & vbLf &
            "9947 50ED 1" & vbLf &
            "9948 50E3 1" & vbLf &
            "9949 50EE 1" & vbLf &
            "994A 50F9 1" & vbLf &
            "994B 50F5 1" & vbLf &
            "994C 5109 1" & vbLf &
            "994D 5101 2" & vbLf &
            "994F 5116 1" & vbLf &
            "9950 5115 1" & vbLf &
            "9951 5114 1" & vbLf &
            "9952 511A 1" & vbLf &
            "9953 5121 1" & vbLf &
            "9954 513A 1" & vbLf &
            "9955 5137 1" & vbLf &
            "9956 513C 1" & vbLf &
            "9957 513B 1" & vbLf &
            "9958 513F 2" & vbLf &
            "995A 5152 1" & vbLf &
            "995B 514C 1" & vbLf &
            "995C 5154 1" & vbLf &
            "995D 5162 1" & vbLf &
            "995E 7AF8 1" & vbLf &
            "995F 5169 2" & vbLf &
            "9961 516E 1" & vbLf &
            "9962 5180 1" & vbLf &
            "9963 5182 1" & vbLf &
            "9964 56D8 1" & vbLf &
            "9965 518C 1" & vbLf &
            "9966 5189 1" & vbLf &
            "9967 518F 1" & vbLf &
            "9968 5191 1" & vbLf &
            "9969 5193 1" & vbLf &
            "996A 5195 2" & vbLf &
            "996C 51A4 1" & vbLf &
            "996D 51A6 1" & vbLf &
            "996E 51A2 1" & vbLf &
            "996F 51A9 3" & vbLf &
            "9972 51B3 1" & vbLf &
            "9973 51B1 2" & vbLf &
            "9975 51B0 1" & vbLf &
            "9976 51B5 1" & vbLf &
            "9977 51BD 1" & vbLf &
            "9978 51C5 1" & vbLf &
            "9979 51C9 1" & vbLf &
            "997A 51DB 1" & vbLf &
            "997B 51E0 1" & vbLf &
            "997C 8655 1" & vbLf &
            "997D 51E9 1" & vbLf &
            "997E 51ED 1" & vbLf &
            "9980 51F0 1" & vbLf &
            "9981 51F5 1" & vbLf &
            "9982 51FE 1" & vbLf &
            "9983 5204 1" & vbLf &
            "9984 520B 1" & vbLf &
            "9985 5214 1" & vbLf &
            "9986 520E 1" & vbLf &
            "9987 5227 1" & vbLf &
            "9988 522A 1" & vbLf &
            "9989 522E 1" & vbLf &
            "998A 5233 1" & vbLf &
            "998B 5239 1" & vbLf &
            "998C 524F 1" & vbLf &
            "998D 5244 1" & vbLf &
            "998E 524B 2" & vbLf &
            "9990 525E 1" & vbLf &
            "9991 5254 1" & vbLf &
            "9992 526A 1" & vbLf &
            "9993 5274 1" & vbLf &
            "9994 5269 1" & vbLf &
            "9995 5273 1" & vbLf &
            "9996 527F 1" & vbLf &
            "9997 527D 1" & vbLf &
            "9998 528D 1" & vbLf &
            "9999 5294 1" & vbLf &
            "999A 5292 1" & vbLf &
            "999B 5271 1" & vbLf &
            "999C 5288 1" & vbLf &
            "999D 5291 1" & vbLf &
            "999E 8FA8 1" & vbLf &
            "999F 8FA7 1" & vbLf &
            "99A0 52AC 2" & vbLf &
            "99A2 52BC 1" & vbLf &
            "99A3 52B5 1" & vbLf &
            "99A4 52C1 1" & vbLf &
            "99A5 52CD 1" & vbLf &
            "99A6 52D7 1" & vbLf &
            "99A7 52DE 1" & vbLf &
            "99A8 52E3 1" & vbLf &
            "99A9 52E6 1" & vbLf &
            "99AA 98ED 1" & vbLf &
            "99AB 52E0 1" & vbLf &
            "99AC 52F3 1" & vbLf &
            "99AD 52F5 1" & vbLf &
            "99AE 52F8 2" & vbLf &
            "99B0 5306 1" & vbLf &
            "99B1 5308 1" & vbLf &
            "99B2 7538 1" & vbLf &
            "99B3 530D 1" & vbLf &
            "99B4 5310 1" & vbLf &
            "99B5 530F 1" & vbLf &
            "99B6 5315 1" & vbLf &
            "99B7 531A 1" & vbLf &
            "99B8 5323 1" & vbLf &
            "99B9 532F 1" & vbLf &
            "99BA 5331 1" & vbLf &
            "99BB 5333 1" & vbLf &
            "99BC 5338 1" & vbLf &
            "99BD 5340 1" & vbLf &
            "99BE 5346 1" & vbLf &
            "99BF 5345 1" & vbLf &
            "99C0 4E17 1" & vbLf &
            "99C1 5349 1" & vbLf &
            "99C2 534D 1" & vbLf &
            "99C3 51D6 1" & vbLf &
            "99C4 535E 1" & vbLf &
            "99C5 5369 1" & vbLf &
            "99C6 536E 1" & vbLf &
            "99C7 5918 1" & vbLf &
            "99C8 537B 1" & vbLf &
            "99C9 5377 1" & vbLf &
            "99CA 5382 1" & vbLf &
            "99CB 5396 1" & vbLf &
            "99CC 53A0 1" & vbLf &
            "99CD 53A6 1" & vbLf &
            "99CE 53A5 1" & vbLf &
            "99CF 53AE 1" & vbLf &
            "99D0 53B0 1" & vbLf &
            "99D1 53B6 1" & vbLf &
            "99D2 53C3 1" & vbLf &
            "99D3 7C12 1" & vbLf &
            "99D4 96D9 1" & vbLf &
            "99D5 53DF 1" & vbLf &
            "99D6 66FC 1" & vbLf &
            "99D7 71EE 1" & vbLf &
            "99D8 53EE 1" & vbLf &
            "99D9 53E8 1" & vbLf &
            "99DA 53ED 1" & vbLf &
            "99DB 53FA 1" & vbLf &
            "99DC 5401 1" & vbLf &
            "99DD 543D 1" & vbLf &
            "99DE 5440 1" & vbLf &
            "99DF 542C 2" & vbLf &
            "99E1 543C 1" & vbLf &
            "99E2 542E 1" & vbLf &
            "99E3 5436 1" & vbLf &
            "99E4 5429 1" & vbLf &
            "99E5 541D 1" & vbLf &
            "99E6 544E 1" & vbLf &
            "99E7 548F 1" & vbLf &
            "99E8 5475 1" & vbLf &
            "99E9 548E 1" & vbLf &
            "99EA 545F 1" & vbLf &
            "99EB 5471 1" & vbLf &
            "99EC 5477 1" & vbLf &
            "99ED 5470 1" & vbLf &
            "99EE 5492 1" & vbLf &
            "99EF 547B 1" & vbLf &
            "99F0 5480 1" & vbLf &
            "99F1 5476 1" & vbLf &
            "99F2 5484 1" & vbLf &
            "99F3 5490 1" & vbLf &
            "99F4 5486 1" & vbLf &
            "99F5 54C7 1" & vbLf &
            "99F6 54A2 1" & vbLf &
            "99F7 54B8 1" & vbLf &
            "99F8 54A5 1" & vbLf &
            "99F9 54AC 1" & vbLf &
            "99FA 54C4 1" & vbLf &
            "99FB 54C8 1" & vbLf &
            "99FC 54A8 1" & vbLf &
            "9A40 54AB 1" & vbLf &
            "9A41 54C2 1" & vbLf &
            "9A42 54A4 1" & vbLf &
            "9A43 54BE 1" & vbLf &
            "9A44 54BC 1" & vbLf &
            "9A45 54D8 1" & vbLf &
            "9A46 54E5 2" & vbLf &
            "9A48 550F 1" & vbLf &
            "9A49 5514 1" & vbLf &
            "9A4A 54FD 1" & vbLf &
            "9A4B 54EE 1" & vbLf &
            "9A4C 54ED 1" & vbLf &
            "9A4D 54FA 1" & vbLf &
            "9A4E 54E2 1" & vbLf &
            "9A4F 5539 1" & vbLf &
            "9A50 5540 1" & vbLf &
            "9A51 5563 1" & vbLf &
            "9A52 554C 1" & vbLf &
            "9A53 552E 1" & vbLf &
            "9A54 555C 1" & vbLf &
            "9A55 5545 1" & vbLf &
            "9A56 5556 2" & vbLf &
            "9A58 5538 1" & vbLf &
            "9A59 5533 1" & vbLf &
            "9A5A 555D 1" & vbLf &
            "9A5B 5599 1" & vbLf &
            "9A5C 5580 1" & vbLf &
            "9A5D 54AF 1" & vbLf &
            "9A5E 558A 1" & vbLf &
            "9A5F 559F 1" & vbLf &
            "9A60 557B 1" & vbLf &
            "9A61 557E 1" & vbLf &
            "9A62 5598 1" & vbLf &
            "9A63 559E 1" & vbLf &
            "9A64 55AE 1" & vbLf &
            "9A65 557C 1" & vbLf &
            "9A66 5583 1" & vbLf &
            "9A67 55A9 1" & vbLf &
            "9A68 5587 1" & vbLf &
            "9A69 55A8 1" & vbLf &
            "9A6A 55DA 1" & vbLf &
            "9A6B 55C5 1" & vbLf &
            "9A6C 55DF 1" & vbLf &
            "9A6D 55C4 1" & vbLf,
            "9A6E 55DC 1" & vbLf &
            "9A6F 55E4 1" & vbLf &
            "9A70 55D4 1" & vbLf &
            "9A71 5614 1" & vbLf &
            "9A72 55F7 1" & vbLf &
            "9A73 5616 1" & vbLf &
            "9A74 55FE 1" & vbLf &
            "9A75 55FD 1" & vbLf &
            "9A76 561B 1" & vbLf &
            "9A77 55F9 1" & vbLf &
            "9A78 564E 1" & vbLf &
            "9A79 5650 1" & vbLf &
            "9A7A 71DF 1" & vbLf &
            "9A7B 5634 1" & vbLf &
            "9A7C 5636 1" & vbLf &
            "9A7D 5632 1" & vbLf &
            "9A7E 5638 1" & vbLf &
            "9A80 566B 1" & vbLf &
            "9A81 5664 1" & vbLf &
            "9A82 562F 1" & vbLf &
            "9A83 566C 1" & vbLf &
            "9A84 566A 1" & vbLf &
            "9A85 5686 1" & vbLf &
            "9A86 5680 1" & vbLf &
            "9A87 568A 1" & vbLf &
            "9A88 56A0 1" & vbLf &
            "9A89 5694 1" & vbLf &
            "9A8A 568F 1" & vbLf &
            "9A8B 56A5 1" & vbLf &
            "9A8C 56AE 1" & vbLf &
            "9A8D 56B6 1" & vbLf &
            "9A8E 56B4 1" & vbLf &
            "9A8F 56C2 1" & vbLf &
            "9A90 56BC 1" & vbLf &
            "9A91 56C1 1" & vbLf &
            "9A92 56C3 1" & vbLf &
            "9A93 56C0 1" & vbLf &
            "9A94 56C8 1" & vbLf &
            "9A95 56CE 1" & vbLf &
            "9A96 56D1 1" & vbLf &
            "9A97 56D3 1" & vbLf &
            "9A98 56D7 1" & vbLf &
            "9A99 56EE 1" & vbLf &
            "9A9A 56F9 1" & vbLf &
            "9A9B 5700 1" & vbLf &
            "9A9C 56FF 1" & vbLf &
            "9A9D 5704 1" & vbLf &
            "9A9E 5709 1" & vbLf &
            "9A9F 5708 1" & vbLf &
            "9AA0 570B 1" & vbLf &
            "9AA1 570D 1" & vbLf &
            "9AA2 5713 1" & vbLf &
            "9AA3 5718 1" & vbLf &
            "9AA4 5716 1" & vbLf &
            "9AA5 55C7 1" & vbLf &
            "9AA6 571C 1" & vbLf &
            "9AA7 5726 1" & vbLf &
            "9AA8 5737 2" & vbLf &
            "9AAA 574E 1" & vbLf &
            "9AAB 573B 1" & vbLf &
            "9AAC 5740 1" & vbLf &
            "9AAD 574F 1" & vbLf &
            "9AAE 5769 1" & vbLf &
            "9AAF 57C0 1" & vbLf &
            "9AB0 5788 1" & vbLf &
            "9AB1 5761 1" & vbLf &
            "9AB2 577F 1" & vbLf &
            "9AB3 5789 1" & vbLf &
            "9AB4 5793 1" & vbLf &
            "9AB5 57A0 1" & vbLf &
            "9AB6 57B3 1" & vbLf &
            "9AB7 57A4 1" & vbLf &
            "9AB8 57AA 1" & vbLf &
            "9AB9 57B0 1" & vbLf &
            "9ABA 57C3 1" & vbLf &
            "9ABB 57C6 1" & vbLf &
            "9ABC 57D4 1" & vbLf &
            "9ABD 57D2 2" & vbLf &
            "9ABF 580A 1" & vbLf &
            "9AC0 57D6 1" & vbLf &
            "9AC1 57E3 1" & vbLf &
            "9AC2 580B 1" & vbLf &
            "9AC3 5819 1" & vbLf &
            "9AC4 581D 1" & vbLf &
            "9AC5 5872 1" & vbLf &
            "9AC6 5821 1" & vbLf &
            "9AC7 5862 1" & vbLf &
            "9AC8 584B 1" & vbLf &
            "9AC9 5870 1" & vbLf &
            "9ACA 6BC0 1" & vbLf &
            "9ACB 5852 1" & vbLf &
            "9ACC 583D 1" & vbLf &
            "9ACD 5879 1" & vbLf &
            "9ACE 5885 1" & vbLf &
            "9ACF 58B9 1" & vbLf &
            "9AD0 589F 1" & vbLf &
            "9AD1 58AB 1" & vbLf &
            "9AD2 58BA 1" & vbLf &
            "9AD3 58DE 1" & vbLf &
            "9AD4 58BB 1" & vbLf &
            "9AD5 58B8 1" & vbLf &
            "9AD6 58AE 1" & vbLf &
            "9AD7 58C5 1" & vbLf &
            "9AD8 58D3 1" & vbLf &
            "9AD9 58D1 1" & vbLf &
            "9ADA 58D7 1" & vbLf &
            "9ADB 58D9 1" & vbLf &
            "9ADC 58D8 1" & vbLf &
            "9ADD 58E5 1" & vbLf &
            "9ADE 58DC 1" & vbLf &
            "9ADF 58E4 1" & vbLf &
            "9AE0 58DF 1" & vbLf &
            "9AE1 58EF 1" & vbLf &
            "9AE2 58FA 1" & vbLf &
            "9AE3 58F9 1" & vbLf &
            "9AE4 58FB 3" & vbLf &
            "9AE7 5902 1" & vbLf &
            "9AE8 590A 1" & vbLf &
            "9AE9 5910 1" & vbLf &
            "9AEA 591B 1" & vbLf &
            "9AEB 68A6 1" & vbLf &
            "9AEC 5925 1" & vbLf &
            "9AED 592C 2" & vbLf &
            "9AEF 5932 1" & vbLf &
            "9AF0 5938 1" & vbLf &
            "9AF1 593E 1" & vbLf &
            "9AF2 7AD2 1" & vbLf &
            "9AF3 5955 1" & vbLf &
            "9AF4 5950 1" & vbLf &
            "9AF5 594E 1" & vbLf &
            "9AF6 595A 1" & vbLf &
            "9AF7 5958 1" & vbLf &
            "9AF8 5962 1" & vbLf &
            "9AF9 5960 1" & vbLf &
            "9AFA 5967 1" & vbLf &
            "9AFB 596C 1" & vbLf &
            "9AFC 5969 1" & vbLf &
            "9B40 5978 1" & vbLf &
            "9B41 5981 1" & vbLf &
            "9B42 599D 1" & vbLf &
            "9B43 4F5E 1" & vbLf &
            "9B44 4FAB 1" & vbLf &
            "9B45 59A3 1" & vbLf &
            "9B46 59B2 1" & vbLf &
            "9B47 59C6 1" & vbLf &
            "9B48 59E8 1" & vbLf &
            "9B49 59DC 1" & vbLf &
            "9B4A 598D 1" & vbLf &
            "9B4B 59D9 2" & vbLf &
            "9B4D 5A25 1" & vbLf &
            "9B4E 5A1F 1" & vbLf &
            "9B4F 5A11 1" & vbLf &
            "9B50 5A1C 1" & vbLf &
            "9B51 5A09 1" & vbLf &
            "9B52 5A1A 1" & vbLf &
            "9B53 5A40 1" & vbLf &
            "9B54 5A6C 1" & vbLf &
            "9B55 5A49 1" & vbLf &
            "9B56 5A35 2" & vbLf &
            "9B58 5A62 1" & vbLf &
            "9B59 5A6A 1" & vbLf &
            "9B5A 5A9A 1" & vbLf &
            "9B5B 5ABC 1" & vbLf &
            "9B5C 5ABE 1" & vbLf &
            "9B5D 5ACB 1" & vbLf &
            "9B5E 5AC2 1" & vbLf &
            "9B5F 5ABD 1" & vbLf &
            "9B60 5AE3 1" & vbLf &
            "9B61 5AD7 1" & vbLf &
            "9B62 5AE6 1" & vbLf &
            "9B63 5AE9 1" & vbLf &
            "9B64 5AD6 1" & vbLf &
            "9B65 5AFA 2" & vbLf &
            "9B67 5B0C 1" & vbLf &
            "9B68 5B0B 1" & vbLf &
            "9B69 5B16 1" & vbLf &
            "9B6A 5B32 1" & vbLf &
            "9B6B 5AD0 1" & vbLf &
            "9B6C 5B2A 1" & vbLf &
            "9B6D 5B36 1" & vbLf &
            "9B6E 5B3E 1" & vbLf &
            "9B6F 5B43 1" & vbLf &
            "9B70 5B45 1" & vbLf &
            "9B71 5B40 1" & vbLf &
            "9B72 5B51 1" & vbLf &
            "9B73 5B55 1" & vbLf &
            "9B74 5B5A 2" & vbLf &
            "9B76 5B65 1" & vbLf &
            "9B77 5B69 1" & vbLf &
            "9B78 5B70 1" & vbLf &
            "9B79 5B73 1" & vbLf &
            "9B7A 5B75 1" & vbLf &
            "9B7B 5B78 1" & vbLf &
            "9B7C 6588 1" & vbLf &
            "9B7D 5B7A 1" & vbLf &
            "9B7E 5B80 1" & vbLf &
            "9B80 5B83 1" & vbLf &
            "9B81 5BA6 1" & vbLf &
            "9B82 5BB8 1" & vbLf &
            "9B83 5BC3 1" & vbLf &
            "9B84 5BC7 1" & vbLf &
            "9B85 5BC9 1" & vbLf &
            "9B86 5BD4 1" & vbLf &
            "9B87 5BD0 1" & vbLf &
            "9B88 5BE4 1" & vbLf &
            "9B89 5BE6 1" & vbLf &
            "9B8A 5BE2 1" & vbLf &
            "9B8B 5BDE 1" & vbLf &
            "9B8C 5BE5 1" & vbLf &
            "9B8D 5BEB 1" & vbLf &
            "9B8E 5BF0 1" & vbLf &
            "9B8F 5BF6 1" & vbLf &
            "9B90 5BF3 1" & vbLf &
            "9B91 5C05 1" & vbLf &
            "9B92 5C07 2" & vbLf &
            "9B94 5C0D 1" & vbLf &
            "9B95 5C13 1" & vbLf &
            "9B96 5C20 1" & vbLf &
            "9B97 5C22 1" & vbLf &
            "9B98 5C28 1" & vbLf &
            "9B99 5C38 2" & vbLf &
            "9B9B 5C41 1" & vbLf &
            "9B9C 5C46 1" & vbLf &
            "9B9D 5C4E 1" & vbLf &
            "9B9E 5C53 1" & vbLf &
            "9B9F 5C50 1" & vbLf &
            "9BA0 5C4F 1" & vbLf &
            "9BA1 5B71 1" & vbLf &
            "9BA2 5C6C 1" & vbLf &
            "9BA3 5C6E 1" & vbLf &
            "9BA4 4E62 1" & vbLf &
            "9BA5 5C76 1" & vbLf &
            "9BA6 5C79 1" & vbLf &
            "9BA7 5C8C 1" & vbLf &
            "9BA8 5C91 1" & vbLf &
            "9BA9 5C94 1" & vbLf &
            "9BAA 599B 1" & vbLf &
            "9BAB 5CAB 1" & vbLf &
            "9BAC 5CBB 1" & vbLf &
            "9BAD 5CB6 1" & vbLf &
            "9BAE 5CBC 1" & vbLf &
            "9BAF 5CB7 1" & vbLf &
            "9BB0 5CC5 1" & vbLf &
            "9BB1 5CBE 1" & vbLf &
            "9BB2 5CC7 1" & vbLf &
            "9BB3 5CD9 1" & vbLf &
            "9BB4 5CE9 1" & vbLf &
            "9BB5 5CFD 1" & vbLf &
            "9BB6 5CFA 1" & vbLf &
            "9BB7 5CED 1" & vbLf,
            "9BB8 5D8C 1" & vbLf &
            "9BB9 5CEA 1" & vbLf &
            "9BBA 5D0B 1" & vbLf &
            "9BBB 5D15 1" & vbLf &
            "9BBC 5D17 1" & vbLf &
            "9BBD 5D5C 1" & vbLf &
            "9BBE 5D1F 1" & vbLf &
            "9BBF 5D1B 1" & vbLf &
            "9BC0 5D11 1" & vbLf &
            "9BC1 5D14 1" & vbLf &
            "9BC2 5D22 1" & vbLf &
            "9BC3 5D1A 1" & vbLf &
            "9BC4 5D19 1" & vbLf &
            "9BC5 5D18 1" & vbLf &
            "9BC6 5D4C 1" & vbLf &
            "9BC7 5D52 1" & vbLf &
            "9BC8 5D4E 1" & vbLf &
            "9BC9 5D4B 1" & vbLf &
            "9BCA 5D6C 1" & vbLf &
            "9BCB 5D73 1" & vbLf &
            "9BCC 5D76 1" & vbLf &
            "9BCD 5D87 1" & vbLf &
            "9BCE 5D84 1" & vbLf &
            "9BCF 5D82 1" & vbLf &
            "9BD0 5DA2 1" & vbLf &
            "9BD1 5D9D 1" & vbLf &
            "9BD2 5DAC 1" & vbLf &
            "9BD3 5DAE 1" & vbLf &
            "9BD4 5DBD 1" & vbLf &
            "9BD5 5D90 1" & vbLf &
            "9BD6 5DB7 1" & vbLf &
            "9BD7 5DBC 1" & vbLf &
            "9BD8 5DC9 1" & vbLf &
            "9BD9 5DCD 1" & vbLf &
            "9BDA 5DD3 1" & vbLf &
            "9BDB 5DD2 1" & vbLf &
            "9BDC 5DD6 1" & vbLf &
            "9BDD 5DDB 1" & vbLf &
            "9BDE 5DEB 1" & vbLf &
            "9BDF 5DF2 1" & vbLf &
            "9BE0 5DF5 1" & vbLf &
            "9BE1 5E0B 1" & vbLf &
            "9BE2 5E1A 1" & vbLf &
            "9BE3 5E19 1" & vbLf &
            "9BE4 5E11 1" & vbLf &
            "9BE5 5E1B 1" & vbLf &
            "9BE6 5E36 2" & vbLf &
            "9BE8 5E44 1" & vbLf &
            "9BE9 5E43 1" & vbLf &
            "9BEA 5E40 1" & vbLf &
            "9BEB 5E4E 1" & vbLf &
            "9BEC 5E57 1" & vbLf &
            "9BED 5E54 1" & vbLf &
            "9BEE 5E5F 1" & vbLf &
            "9BEF 5E62 1" & vbLf &
            "9BF0 5E64 1" & vbLf &
            "9BF1 5E47 1" & vbLf &
            "9BF2 5E75 2" & vbLf &
            "9BF4 5E7A 1" & vbLf &
            "9BF5 9EBC 1" & vbLf &
            "9BF6 5E7F 1" & vbLf &
            "9BF7 5EA0 1" & vbLf &
            "9BF8 5EC1 2" & vbLf &
            "9BFA 5EC8 1" & vbLf &
            "9BFB 5ED0 1" & vbLf &
            "9BFC 5ECF 1" & vbLf &
            "9C40 5ED6 1" & vbLf &
            "9C41 5EE3 1" & vbLf &
            "9C42 5EDD 1" & vbLf &
            "9C43 5EDA 2" & vbLf &
            "9C45 5EE2 1" & vbLf &
            "9C46 5EE1 1" & vbLf &
            "9C47 5EE8 2" & vbLf &
            "9C49 5EEC 1" & vbLf &
            "9C4A 5EF1 1" & vbLf &
            "9C4B 5EF3 1" & vbLf &
            "9C4C 5EF0 1" & vbLf &
            "9C4D 5EF4 1" & vbLf &
            "9C4E 5EF8 1" & vbLf &
            "9C4F 5EFE 1" & vbLf &
            "9C50 5F03 1" & vbLf &
            "9C51 5F09 1" & vbLf &
            "9C52 5F5D 1" & vbLf &
            "9C53 5F5C 1" & vbLf &
            "9C54 5F0B 1" & vbLf &
            "9C55 5F11 1" & vbLf &
            "9C56 5F16 1" & vbLf &
            "9C57 5F29 1" & vbLf &
            "9C58 5F2D 1" & vbLf &
            "9C59 5F38 1" & vbLf &
            "9C5A 5F41 1" & vbLf &
            "9C5B 5F48 1" & vbLf &
            "9C5C 5F4C 1" & vbLf &
            "9C5D 5F4E 1" & vbLf &
            "9C5E 5F2F 1" & vbLf &
            "9C5F 5F51 1" & vbLf &
            "9C60 5F56 2" & vbLf &
            "9C62 5F59 1" & vbLf &
            "9C63 5F61 1" & vbLf &
            "9C64 5F6D 1" & vbLf &
            "9C65 5F73 1" & vbLf &
            "9C66 5F77 1" & vbLf &
            "9C67 5F83 1" & vbLf &
            "9C68 5F82 1" & vbLf &
            "9C69 5F7F 1" & vbLf &
            "9C6A 5F8A 1" & vbLf &
            "9C6B 5F88 1" & vbLf &
            "9C6C 5F91 1" & vbLf &
            "9C6D 5F87 1" & vbLf &
            "9C6E 5F9E 1" & vbLf &
            "9C6F 5F99 1" & vbLf &
            "9C70 5F98 1" & vbLf &
            "9C71 5FA0 1" & vbLf &
            "9C72 5FA8 1" & vbLf &
            "9C73 5FAD 1" & vbLf &
            "9C74 5FBC 1" & vbLf &
            "9C75 5FD6 1" & vbLf &
            "9C76 5FFB 1" & vbLf &
            "9C77 5FE4 1" & vbLf &
            "9C78 5FF8 1" & vbLf &
            "9C79 5FF1 1" & vbLf &
            "9C7A 5FDD 1" & vbLf &
            "9C7B 60B3 1" & vbLf &
            "9C7C 5FFF 1" & vbLf &
            "9C7D 6021 1" & vbLf &
            "9C7E 6060 1" & vbLf &
            "9C80 6019 1" & vbLf &
            "9C81 6010 1" & vbLf &
            "9C82 6029 1" & vbLf &
            "9C83 600E 1" & vbLf &
            "9C84 6031 1" & vbLf &
            "9C85 601B 1" & vbLf &
            "9C86 6015 1" & vbLf &
            "9C87 602B 1" & vbLf &
            "9C88 6026 1" & vbLf &
            "9C89 600F 1" & vbLf &
            "9C8A 603A 1" & vbLf &
            "9C8B 605A 1" & vbLf &
            "9C8C 6041 1" & vbLf &
            "9C8D 606A 1" & vbLf &
            "9C8E 6077 1" & vbLf &
            "9C8F 605F 1" & vbLf &
            "9C90 604A 1" & vbLf &
            "9C91 6046 1" & vbLf &
            "9C92 604D 1" & vbLf &
            "9C93 6063 1" & vbLf &
            "9C94 6043 1" & vbLf &
            "9C95 6064 1" & vbLf &
            "9C96 6042 1" & vbLf &
            "9C97 606C 1" & vbLf &
            "9C98 606B 1" & vbLf &
            "9C99 6059 1" & vbLf &
            "9C9A 6081 1" & vbLf &
            "9C9B 608D 1" & vbLf &
            "9C9C 60E7 1" & vbLf &
            "9C9D 6083 1" & vbLf &
            "9C9E 609A 1" & vbLf &
            "9C9F 6084 1" & vbLf &
            "9CA0 609B 1" & vbLf &
            "9CA1 6096 2" & vbLf &
            "9CA3 6092 1" & vbLf &
            "9CA4 60A7 1" & vbLf &
            "9CA5 608B 1" & vbLf &
            "9CA6 60E1 1" & vbLf &
            "9CA7 60B8 1" & vbLf &
            "9CA8 60E0 1" & vbLf &
            "9CA9 60D3 1" & vbLf &
            "9CAA 60B4 1" & vbLf &
            "9CAB 5FF0 1" & vbLf &
            "9CAC 60BD 1" & vbLf &
            "9CAD 60C6 1" & vbLf &
            "9CAE 60B5 1" & vbLf &
            "9CAF 60D8 1" & vbLf &
            "9CB0 614D 1" & vbLf &
            "9CB1 6115 1" & vbLf &
            "9CB2 6106 1" & vbLf &
            "9CB3 60F6 2" & vbLf &
            "9CB5 6100 1" & vbLf &
            "9CB6 60F4 1" & vbLf &
            "9CB7 60FA 1" & vbLf &
            "9CB8 6103 1" & vbLf &
            "9CB9 6121 1" & vbLf &
            "9CBA 60FB 1" & vbLf &
            "9CBB 60F1 1" & vbLf &
            "9CBC 610D 2" & vbLf &
            "9CBE 6147 1" & vbLf &
            "9CBF 613E 1" & vbLf &
            "9CC0 6128 1" & vbLf &
            "9CC1 6127 1" & vbLf &
            "9CC2 614A 1" & vbLf &
            "9CC3 613F 1" & vbLf &
            "9CC4 613C 1" & vbLf &
            "9CC5 612C 1" & vbLf &
            "9CC6 6134 1" & vbLf &
            "9CC7 613D 1" & vbLf &
            "9CC8 6142 1" & vbLf &
            "9CC9 6144 1" & vbLf &
            "9CCA 6173 1" & vbLf &
            "9CCB 6177 1" & vbLf &
            "9CCC 6158 3" & vbLf &
            "9CCF 616B 1" & vbLf &
            "9CD0 6174 1" & vbLf &
            "9CD1 616F 1" & vbLf &
            "9CD2 6165 1" & vbLf &
            "9CD3 6171 1" & vbLf &
            "9CD4 615F 1" & vbLf &
            "9CD5 615D 1" & vbLf &
            "9CD6 6153 1" & vbLf &
            "9CD7 6175 1" & vbLf &
            "9CD8 6199 1" & vbLf &
            "9CD9 6196 1" & vbLf &
            "9CDA 6187 1" & vbLf &
            "9CDB 61AC 1" & vbLf &
            "9CDC 6194 1" & vbLf &
            "9CDD 619A 1" & vbLf &
            "9CDE 618A 1" & vbLf &
            "9CDF 6191 1" & vbLf &
            "9CE0 61AB 1" & vbLf &
            "9CE1 61AE 1" & vbLf &
            "9CE2 61CC 1" & vbLf &
            "9CE3 61CA 1" & vbLf &
            "9CE4 61C9 1" & vbLf &
            "9CE5 61F7 1" & vbLf &
            "9CE6 61C8 1" & vbLf &
            "9CE7 61C3 1" & vbLf &
            "9CE8 61C6 1" & vbLf &
            "9CE9 61BA 1" & vbLf &
            "9CEA 61CB 1" & vbLf &
            "9CEB 7F79 1" & vbLf &
            "9CEC 61CD 1" & vbLf &
            "9CED 61E6 1" & vbLf &
            "9CEE 61E3 1" & vbLf &
            "9CEF 61F6 1" & vbLf &
            "9CF0 61FA 1" & vbLf &
            "9CF1 61F4 1" & vbLf &
            "9CF2 61FF 1" & vbLf &
            "9CF3 61FD 1" & vbLf &
            "9CF4 61FC 1" & vbLf &
            "9CF5 61FE 1" & vbLf &
            "9CF6 6200 1" & vbLf &
            "9CF7 6208 2" & vbLf &
            "9CF9 620D 1" & vbLf &
            "9CFA 620C 1" & vbLf &
            "9CFB 6214 1" & vbLf &
            "9CFC 621B 1" & vbLf &
            "9D40 621E 1" & vbLf &
            "9D41 6221 1" & vbLf &
            "9D42 622A 1" & vbLf &
            "9D43 622E 1" & vbLf &
            "9D44 6230 1" & vbLf,
            "9D45 6232 2" & vbLf &
            "9D47 6241 1" & vbLf &
            "9D48 624E 1" & vbLf &
            "9D49 625E 1" & vbLf &
            "9D4A 6263 1" & vbLf &
            "9D4B 625B 1" & vbLf &
            "9D4C 6260 1" & vbLf &
            "9D4D 6268 1" & vbLf &
            "9D4E 627C 1" & vbLf &
            "9D4F 6282 1" & vbLf &
            "9D50 6289 1" & vbLf &
            "9D51 627E 1" & vbLf &
            "9D52 6292 2" & vbLf &
            "9D54 6296 1" & vbLf &
            "9D55 62D4 1" & vbLf &
            "9D56 6283 1" & vbLf &
            "9D57 6294 1" & vbLf &
            "9D58 62D7 1" & vbLf &
            "9D59 62D1 1" & vbLf &
            "9D5A 62BB 1" & vbLf &
            "9D5B 62CF 1" & vbLf &
            "9D5C 62FF 1" & vbLf &
            "9D5D 62C6 1" & vbLf &
            "9D5E 64D4 1" & vbLf &
            "9D5F 62C8 1" & vbLf &
            "9D60 62DC 1" & vbLf &
            "9D61 62CC 1" & vbLf &
            "9D62 62CA 1" & vbLf &
            "9D63 62C2 1" & vbLf &
            "9D64 62C7 1" & vbLf &
            "9D65 629B 1" & vbLf &
            "9D66 62C9 1" & vbLf &
            "9D67 630C 1" & vbLf &
            "9D68 62EE 1" & vbLf &
            "9D69 62F1 1" & vbLf &
            "9D6A 6327 1" & vbLf &
            "9D6B 6302 1" & vbLf &
            "9D6C 6308 1" & vbLf &
            "9D6D 62EF 1" & vbLf &
            "9D6E 62F5 1" & vbLf &
            "9D6F 6350 1" & vbLf &
            "9D70 633E 1" & vbLf &
            "9D71 634D 1" & vbLf &
            "9D72 641C 1" & vbLf &
            "9D73 634F 1" & vbLf &
            "9D74 6396 1" & vbLf &
            "9D75 638E 1" & vbLf &
            "9D76 6380 1" & vbLf &
            "9D77 63AB 1" & vbLf &
            "9D78 6376 1" & vbLf &
            "9D79 63A3 1" & vbLf &
            "9D7A 638F 1" & vbLf &
            "9D7B 6389 1" & vbLf &
            "9D7C 639F 1" & vbLf &
            "9D7D 63B5 1" & vbLf &
            "9D7E 636B 1" & vbLf &
            "9D80 6369 1" & vbLf &
            "9D81 63BE 1" & vbLf &
            "9D82 63E9 1" & vbLf &
            "9D83 63C0 1" & vbLf &
            "9D84 63C6 1" & vbLf &
            "9D85 63E3 1" & vbLf &
            "9D86 63C9 1" & vbLf &
            "9D87 63D2 1" & vbLf &
            "9D88 63F6 1" & vbLf &
            "9D89 63C4 1" & vbLf &
            "9D8A 6416 1" & vbLf &
            "9D8B 6434 1" & vbLf &
            "9D8C 6406 1" & vbLf &
            "9D8D 6413 1" & vbLf &
            "9D8E 6426 1" & vbLf &
            "9D8F 6436 1" & vbLf &
            "9D90 651D 1" & vbLf &
            "9D91 6417 1" & vbLf &
            "9D92 6428 1" & vbLf &
            "9D93 640F 1" & vbLf &
            "9D94 6467 1" & vbLf &
            "9D95 646F 1" & vbLf &
            "9D96 6476 1" & vbLf &
            "9D97 644E 1" & vbLf &
            "9D98 652A 1" & vbLf &
            "9D99 6495 1" & vbLf &
            "9D9A 6493 1" & vbLf &
            "9D9B 64A5 1" & vbLf &
            "9D9C 64A9 1" & vbLf &
            "9D9D 6488 1" & vbLf &
            "9D9E 64BC 1" & vbLf &
            "9D9F 64DA 1" & vbLf &
            "9DA0 64D2 1" & vbLf &
            "9DA1 64C5 1" & vbLf &
            "9DA2 64C7 1" & vbLf &
            "9DA3 64BB 1" & vbLf &
            "9DA4 64D8 1" & vbLf &
            "9DA5 64C2 1" & vbLf &
            "9DA6 64F1 1" & vbLf &
            "9DA7 64E7 1" & vbLf &
            "9DA8 8209 1" & vbLf &
            "9DA9 64E0 2" & vbLf &
            "9DAB 62AC 1" & vbLf &
            "9DAC 64E3 1" & vbLf &
            "9DAD 64EF 1" & vbLf &
            "9DAE 652C 1" & vbLf &
            "9DAF 64F6 1" & vbLf &
            "9DB0 64F4 1" & vbLf &
            "9DB1 64F2 1" & vbLf &
            "9DB2 64FA 1" & vbLf &
            "9DB3 6500 1" & vbLf &
            "9DB4 64FD 1" & vbLf &
            "9DB5 6518 1" & vbLf &
            "9DB6 651C 1" & vbLf &
            "9DB7 6505 1" & vbLf &
            "9DB8 6524 1" & vbLf &
            "9DB9 6523 1" & vbLf &
            "9DBA 652B 1" & vbLf &
            "9DBB 6534 2" & vbLf &
            "9DBD 6537 1" & vbLf &
            "9DBE 6536 1" & vbLf &
            "9DBF 6538 1" & vbLf &
            "9DC0 754B 1" & vbLf &
            "9DC1 6548 1" & vbLf &
            "9DC2 6556 1" & vbLf &
            "9DC3 6555 1" & vbLf &
            "9DC4 654D 1" & vbLf &
            "9DC5 6558 1" & vbLf &
            "9DC6 655E 1" & vbLf &
            "9DC7 655D 1" & vbLf &
            "9DC8 6572 1" & vbLf &
            "9DC9 6578 1" & vbLf &
            "9DCA 6582 2" & vbLf &
            "9DCC 8B8A 1" & vbLf &
            "9DCD 659B 1" & vbLf &
            "9DCE 659F 1" & vbLf &
            "9DCF 65AB 1" & vbLf &
            "9DD0 65B7 1" & vbLf &
            "9DD1 65C3 1" & vbLf &
            "9DD2 65C6 1" & vbLf &
            "9DD3 65C1 1" & vbLf &
            "9DD4 65C4 1" & vbLf &
            "9DD5 65CC 1" & vbLf &
            "9DD6 65D2 1" & vbLf &
            "9DD7 65DB 1" & vbLf &
            "9DD8 65D9 1" & vbLf &
            "9DD9 65E0 2" & vbLf &
            "9DDB 65F1 1" & vbLf &
            "9DDC 6772 1" & vbLf &
            "9DDD 660A 1" & vbLf &
            "9DDE 6603 1" & vbLf &
            "9DDF 65FB 1" & vbLf &
            "9DE0 6773 1" & vbLf &
            "9DE1 6635 2" & vbLf &
            "9DE3 6634 1" & vbLf &
            "9DE4 661C 1" & vbLf &
            "9DE5 664F 1" & vbLf &
            "9DE6 6644 1" & vbLf &
            "9DE7 6649 1" & vbLf &
            "9DE8 6641 1" & vbLf &
            "9DE9 665E 1" & vbLf &
            "9DEA 665D 1" & vbLf &
            "9DEB 6664 1" & vbLf &
            "9DEC 6667 2" & vbLf &
            "9DEE 665F 1" & vbLf &
            "9DEF 6662 1" & vbLf &
            "9DF0 6670 1" & vbLf &
            "9DF1 6683 1" & vbLf &
            "9DF2 6688 1" & vbLf &
            "9DF3 668E 1" & vbLf &
            "9DF4 6689 1" & vbLf &
            "9DF5 6684 1" & vbLf &
            "9DF6 6698 1" & vbLf &
            "9DF7 669D 1" & vbLf &
            "9DF8 66C1 1" & vbLf &
            "9DF9 66B9 1" & vbLf &
            "9DFA 66C9 1" & vbLf &
            "9DFB 66BE 1" & vbLf &
            "9DFC 66BC 1" & vbLf &
            "9E40 66C4 1" & vbLf &
            "9E41 66B8 1" & vbLf &
            "9E42 66D6 1" & vbLf &
            "9E43 66DA 1" & vbLf &
            "9E44 66E0 1" & vbLf &
            "9E45 663F 1" & vbLf &
            "9E46 66E6 1" & vbLf &
            "9E47 66E9 1" & vbLf &
            "9E48 66F0 1" & vbLf &
            "9E49 66F5 1" & vbLf &
            "9E4A 66F7 1" & vbLf &
            "9E4B 670F 1" & vbLf &
            "9E4C 6716 1" & vbLf &
            "9E4D 671E 1" & vbLf &
            "9E4E 6726 2" & vbLf &
            "9E50 9738 1" & vbLf &
            "9E51 672E 1" & vbLf &
            "9E52 673F 1" & vbLf &
            "9E53 6736 1" & vbLf &
            "9E54 6741 1" & vbLf &
            "9E55 6738 1" & vbLf &
            "9E56 6737 1" & vbLf &
            "9E57 6746 1" & vbLf &
            "9E58 675E 1" & vbLf &
            "9E59 6760 1" & vbLf &
            "9E5A 6759 1" & vbLf &
            "9E5B 6763 2" & vbLf &
            "9E5D 6789 1" & vbLf &
            "9E5E 6770 1" & vbLf &
            "9E5F 67A9 1" & vbLf &
            "9E60 677C 1" & vbLf &
            "9E61 676A 1" & vbLf &
            "9E62 678C 1" & vbLf &
            "9E63 678B 1" & vbLf &
            "9E64 67A6 1" & vbLf &
            "9E65 67A1 1" & vbLf &
            "9E66 6785 1" & vbLf &
            "9E67 67B7 1" & vbLf &
            "9E68 67EF 1" & vbLf &
            "9E69 67B4 1" & vbLf &
            "9E6A 67EC 1" & vbLf &
            "9E6B 67B3 1" & vbLf &
            "9E6C 67E9 1" & vbLf &
            "9E6D 67B8 1" & vbLf &
            "9E6E 67E4 1" & vbLf &
            "9E6F 67DE 1" & vbLf &
            "9E70 67DD 1" & vbLf &
            "9E71 67E2 1" & vbLf &
            "9E72 67EE 1" & vbLf &
            "9E73 67B9 1" & vbLf &
            "9E74 67CE 1" & vbLf &
            "9E75 67C6 1" & vbLf &
            "9E76 67E7 1" & vbLf &
            "9E77 6A9C 1" & vbLf &
            "9E78 681E 1" & vbLf &
            "9E79 6846 1" & vbLf &
            "9E7A 6829 1" & vbLf &
            "9E7B 6840 1" & vbLf &
            "9E7C 684D 1" & vbLf &
            "9E7D 6832 1" & vbLf &
            "9E7E 684E 1" & vbLf &
            "9E80 68B3 1" & vbLf &
            "9E81 682B 1" & vbLf &
            "9E82 6859 1" & vbLf &
            "9E83 6863 1" & vbLf &
            "9E84 6877 1" & vbLf &
            "9E85 687F 1" & vbLf &
            "9E86 689F 1" & vbLf &
            "9E87 688F 1" & vbLf &
            "9E88 68AD 1" & vbLf &
            "9E89 6894 1" & vbLf &
            "9E8A 689D 1" & vbLf &
            "9E8B 689B 1" & vbLf &
            "9E8C 6883 1" & vbLf &
            "9E8D 6AAE 1" & vbLf,
            "9E8E 68B9 1" & vbLf &
            "9E8F 6874 1" & vbLf &
            "9E90 68B5 1" & vbLf &
            "9E91 68A0 1" & vbLf &
            "9E92 68BA 1" & vbLf &
            "9E93 690F 1" & vbLf &
            "9E94 688D 1" & vbLf &
            "9E95 687E 1" & vbLf &
            "9E96 6901 1" & vbLf &
            "9E97 68CA 1" & vbLf &
            "9E98 6908 1" & vbLf &
            "9E99 68D8 1" & vbLf &
            "9E9A 6922 1" & vbLf &
            "9E9B 6926 1" & vbLf &
            "9E9C 68E1 1" & vbLf &
            "9E9D 690C 1" & vbLf &
            "9E9E 68CD 1" & vbLf &
            "9E9F 68D4 1" & vbLf &
            "9EA0 68E7 1" & vbLf &
            "9EA1 68D5 1" & vbLf &
            "9EA2 6936 1" & vbLf &
            "9EA3 6912 1" & vbLf &
            "9EA4 6904 1" & vbLf &
            "9EA5 68D7 1" & vbLf &
            "9EA6 68E3 1" & vbLf &
            "9EA7 6925 1" & vbLf &
            "9EA8 68F9 1" & vbLf &
            "9EA9 68E0 1" & vbLf &
            "9EAA 68EF 1" & vbLf &
            "9EAB 6928 1" & vbLf &
            "9EAC 692A 1" & vbLf &
            "9EAD 691A 1" & vbLf &
            "9EAE 6923 1" & vbLf &
            "9EAF 6921 1" & vbLf &
            "9EB0 68C6 1" & vbLf &
            "9EB1 6979 1" & vbLf &
            "9EB2 6977 1" & vbLf &
            "9EB3 695C 1" & vbLf &
            "9EB4 6978 1" & vbLf &
            "9EB5 696B 1" & vbLf &
            "9EB6 6954 1" & vbLf &
            "9EB7 697E 1" & vbLf &
            "9EB8 696E 1" & vbLf &
            "9EB9 6939 1" & vbLf &
            "9EBA 6974 1" & vbLf &
            "9EBB 693D 1" & vbLf &
            "9EBC 6959 1" & vbLf &
            "9EBD 6930 1" & vbLf &
            "9EBE 6961 1" & vbLf &
            "9EBF 695E 1" & vbLf &
            "9EC0 695D 1" & vbLf &
            "9EC1 6981 1" & vbLf &
            "9EC2 696A 1" & vbLf &
            "9EC3 69B2 1" & vbLf &
            "9EC4 69AE 1" & vbLf &
            "9EC5 69D0 1" & vbLf &
            "9EC6 69BF 1" & vbLf &
            "9EC7 69C1 1" & vbLf &
            "9EC8 69D3 1" & vbLf &
            "9EC9 69BE 1" & vbLf &
            "9ECA 69CE 1" & vbLf &
            "9ECB 5BE8 1" & vbLf &
            "9ECC 69CA 1" & vbLf &
            "9ECD 69DD 1" & vbLf &
            "9ECE 69BB 1" & vbLf &
            "9ECF 69C3 1" & vbLf &
            "9ED0 69A7 1" & vbLf &
            "9ED1 6A2E 1" & vbLf &
            "9ED2 6991 1" & vbLf &
            "9ED3 69A0 1" & vbLf &
            "9ED4 699C 1" & vbLf &
            "9ED5 6995 1" & vbLf &
            "9ED6 69B4 1" & vbLf &
            "9ED7 69DE 1" & vbLf &
            "9ED8 69E8 1" & vbLf &
            "9ED9 6A02 1" & vbLf &
            "9EDA 6A1B 1" & vbLf &
            "9EDB 69FF 1" & vbLf &
            "9EDC 6B0A 1" & vbLf &
            "9EDD 69F9 1" & vbLf &
            "9EDE 69F2 1" & vbLf &
            "9EDF 69E7 1" & vbLf &
            "9EE0 6A05 1" & vbLf &
            "9EE1 69B1 1" & vbLf &
            "9EE2 6A1E 1" & vbLf &
            "9EE3 69ED 1" & vbLf &
            "9EE4 6A14 1" & vbLf &
            "9EE5 69EB 1" & vbLf &
            "9EE6 6A0A 1" & vbLf &
            "9EE7 6A12 1" & vbLf &
            "9EE8 6AC1 1" & vbLf &
            "9EE9 6A23 1" & vbLf &
            "9EEA 6A13 1" & vbLf &
            "9EEB 6A44 1" & vbLf &
            "9EEC 6A0C 1" & vbLf &
            "9EED 6A72 1" & vbLf &
            "9EEE 6A36 1" & vbLf &
            "9EEF 6A78 1" & vbLf &
            "9EF0 6A47 1" & vbLf &
            "9EF1 6A62 1" & vbLf &
            "9EF2 6A59 1" & vbLf &
            "9EF3 6A66 1" & vbLf &
            "9EF4 6A48 1" & vbLf &
            "9EF5 6A38 1" & vbLf &
            "9EF6 6A22 1" & vbLf &
            "9EF7 6A90 1" & vbLf &
            "9EF8 6A8D 1" & vbLf &
            "9EF9 6AA0 1" & vbLf &
            "9EFA 6A84 1" & vbLf &
            "9EFB 6AA2 2" & vbLf &
            "9F40 6A97 1" & vbLf &
            "9F41 8617 1" & vbLf &
            "9F42 6ABB 1" & vbLf &
            "9F43 6AC3 1" & vbLf &
            "9F44 6AC2 1" & vbLf &
            "9F45 6AB8 1" & vbLf &
            "9F46 6AB3 1" & vbLf &
            "9F47 6AAC 1" & vbLf &
            "9F48 6ADE 1" & vbLf &
            "9F49 6AD1 1" & vbLf &
            "9F4A 6ADF 1" & vbLf &
            "9F4B 6AAA 1" & vbLf &
            "9F4C 6ADA 1" & vbLf &
            "9F4D 6AEA 1" & vbLf &
            "9F4E 6AFB 1" & vbLf &
            "9F4F 6B05 1" & vbLf &
            "9F50 8616 1" & vbLf &
            "9F51 6AFA 1" & vbLf &
            "9F52 6B12 1" & vbLf &
            "9F53 6B16 1" & vbLf &
            "9F54 9B31 1" & vbLf &
            "9F55 6B1F 1" & vbLf &
            "9F56 6B38 1" & vbLf &
            "9F57 6B37 1" & vbLf &
            "9F58 76DC 1" & vbLf &
            "9F59 6B39 1" & vbLf &
            "9F5A 98EE 1" & vbLf &
            "9F5B 6B47 1" & vbLf &
            "9F5C 6B43 1" & vbLf &
            "9F5D 6B49 1" & vbLf &
            "9F5E 6B50 1" & vbLf &
            "9F5F 6B59 1" & vbLf &
            "9F60 6B54 1" & vbLf &
            "9F61 6B5B 1" & vbLf &
            "9F62 6B5F 1" & vbLf &
            "9F63 6B61 1" & vbLf &
            "9F64 6B78 2" & vbLf &
            "9F66 6B7F 2" & vbLf &
            "9F68 6B84 1" & vbLf &
            "9F69 6B83 1" & vbLf &
            "9F6A 6B8D 1" & vbLf &
            "9F6B 6B98 1" & vbLf &
            "9F6C 6B95 1" & vbLf &
            "9F6D 6B9E 1" & vbLf &
            "9F6E 6BA4 1" & vbLf &
            "9F6F 6BAA 2" & vbLf &
            "9F71 6BAF 1" & vbLf &
            "9F72 6BB2 1" & vbLf &
            "9F73 6BB1 1" & vbLf &
            "9F74 6BB3 1" & vbLf &
            "9F75 6BB7 1" & vbLf &
            "9F76 6BBC 1" & vbLf &
            "9F77 6BC6 1" & vbLf &
            "9F78 6BCB 1" & vbLf &
            "9F79 6BD3 1" & vbLf &
            "9F7A 6BDF 1" & vbLf &
            "9F7B 6BEC 1" & vbLf &
            "9F7C 6BEB 1" & vbLf &
            "9F7D 6BF3 1" & vbLf &
            "9F7E 6BEF 1" & vbLf &
            "9F80 9EBE 1" & vbLf &
            "9F81 6C08 1" & vbLf &
            "9F82 6C13 2" & vbLf &
            "9F84 6C1B 1" & vbLf &
            "9F85 6C24 1" & vbLf &
            "9F86 6C23 1" & vbLf &
            "9F87 6C5E 1" & vbLf &
            "9F88 6C55 1" & vbLf &
            "9F89 6C62 1" & vbLf &
            "9F8A 6C6A 1" & vbLf &
            "9F8B 6C82 1" & vbLf &
            "9F8C 6C8D 1" & vbLf &
            "9F8D 6C9A 1" & vbLf &
            "9F8E 6C81 1" & vbLf &
            "9F8F 6C9B 1" & vbLf &
            "9F90 6C7E 1" & vbLf &
            "9F91 6C68 1" & vbLf &
            "9F92 6C73 1" & vbLf &
            "9F93 6C92 1" & vbLf &
            "9F94 6C90 1" & vbLf &
            "9F95 6CC4 1" & vbLf &
            "9F96 6CF1 1" & vbLf &
            "9F97 6CD3 1" & vbLf &
            "9F98 6CBD 1" & vbLf &
            "9F99 6CD7 1" & vbLf &
            "9F9A 6CC5 1" & vbLf &
            "9F9B 6CDD 1" & vbLf &
            "9F9C 6CAE 1" & vbLf &
            "9F9D 6CB1 1" & vbLf &
            "9F9E 6CBE 1" & vbLf &
            "9F9F 6CBA 1" & vbLf &
            "9FA0 6CDB 1" & vbLf &
            "9FA1 6CEF 1" & vbLf &
            "9FA2 6CD9 1" & vbLf &
            "9FA3 6CEA 1" & vbLf &
            "9FA4 6D1F 1" & vbLf &
            "9FA5 884D 1" & vbLf &
            "9FA6 6D36 1" & vbLf &
            "9FA7 6D2B 1" & vbLf &
            "9FA8 6D3D 1" & vbLf &
            "9FA9 6D38 1" & vbLf &
            "9FAA 6D19 1" & vbLf &
            "9FAB 6D35 1" & vbLf &
            "9FAC 6D33 1" & vbLf &
            "9FAD 6D12 1" & vbLf &
            "9FAE 6D0C 1" & vbLf &
            "9FAF 6D63 1" & vbLf &
            "9FB0 6D93 1" & vbLf &
            "9FB1 6D64 1" & vbLf &
            "9FB2 6D5A 1" & vbLf &
            "9FB3 6D79 1" & vbLf &
            "9FB4 6D59 1" & vbLf &
            "9FB5 6D8E 1" & vbLf &
            "9FB6 6D95 1" & vbLf &
            "9FB7 6FE4 1" & vbLf &
            "9FB8 6D85 1" & vbLf &
            "9FB9 6DF9 1" & vbLf &
            "9FBA 6E15 1" & vbLf &
            "9FBB 6E0A 1" & vbLf &
            "9FBC 6DB5 1" & vbLf &
            "9FBD 6DC7 1" & vbLf &
            "9FBE 6DE6 1" & vbLf &
            "9FBF 6DB8 1" & vbLf &
            "9FC0 6DC6 1" & vbLf &
            "9FC1 6DEC 1" & vbLf &
            "9FC2 6DDE 1" & vbLf &
            "9FC3 6DCC 1" & vbLf &
            "9FC4 6DE8 1" & vbLf &
            "9FC5 6DD2 1" & vbLf &
            "9FC6 6DC5 1" & vbLf &
            "9FC7 6DFA 1" & vbLf &
            "9FC8 6DD9 1" & vbLf &
            "9FC9 6DE4 1" & vbLf &
            "9FCA 6DD5 1" & vbLf &
            "9FCB 6DEA 1" & vbLf &
            "9FCC 6DEE 1" & vbLf &
            "9FCD 6E2D 1" & vbLf &
            "9FCE 6E6E 1" & vbLf &
            "9FCF 6E2E 1" & vbLf &
            "9FD0 6E19 1" & vbLf,
            "9FD1 6E72 1" & vbLf &
            "9FD2 6E5F 1" & vbLf &
            "9FD3 6E3E 1" & vbLf &
            "9FD4 6E23 1" & vbLf &
            "9FD5 6E6B 1" & vbLf &
            "9FD6 6E2B 1" & vbLf &
            "9FD7 6E76 1" & vbLf &
            "9FD8 6E4D 1" & vbLf &
            "9FD9 6E1F 1" & vbLf &
            "9FDA 6E43 1" & vbLf &
            "9FDB 6E3A 1" & vbLf &
            "9FDC 6E4E 1" & vbLf &
            "9FDD 6E24 1" & vbLf &
            "9FDE 6EFF 1" & vbLf &
            "9FDF 6E1D 1" & vbLf &
            "9FE0 6E38 1" & vbLf &
            "9FE1 6E82 1" & vbLf &
            "9FE2 6EAA 1" & vbLf &
            "9FE3 6E98 1" & vbLf &
            "9FE4 6EC9 1" & vbLf &
            "9FE5 6EB7 1" & vbLf &
            "9FE6 6ED3 1" & vbLf &
            "9FE7 6EBD 1" & vbLf &
            "9FE8 6EAF 1" & vbLf &
            "9FE9 6EC4 1" & vbLf &
            "9FEA 6EB2 1" & vbLf &
            "9FEB 6ED4 2" & vbLf &
            "9FED 6E8F 1" & vbLf &
            "9FEE 6EA5 1" & vbLf &
            "9FEF 6EC2 1" & vbLf &
            "9FF0 6E9F 1" & vbLf &
            "9FF1 6F41 1" & vbLf &
            "9FF2 6F11 1" & vbLf &
            "9FF3 704C 1" & vbLf &
            "9FF4 6EEC 1" & vbLf &
            "9FF5 6EF8 1" & vbLf &
            "9FF6 6EFE 1" & vbLf &
            "9FF7 6F3F 1" & vbLf &
            "9FF8 6EF2 1" & vbLf &
            "9FF9 6F31 1" & vbLf &
            "9FFA 6EEF 1" & vbLf &
            "9FFB 6F32 1" & vbLf &
            "9FFC 6ECC 1" & vbLf &
            "E040 6F3E 1" & vbLf &
            "E041 6F13 1" & vbLf &
            "E042 6EF7 1" & vbLf &
            "E043 6F86 1" & vbLf &
            "E044 6F7A 1" & vbLf &
            "E045 6F78 1" & vbLf &
            "E046 6F81 1" & vbLf &
            "E047 6F80 1" & vbLf &
            "E048 6F6F 1" & vbLf &
            "E049 6F5B 1" & vbLf &
            "E04A 6FF3 1" & vbLf &
            "E04B 6F6D 1" & vbLf &
            "E04C 6F82 1" & vbLf &
            "E04D 6F7C 1" & vbLf &
            "E04E 6F58 1" & vbLf &
            "E04F 6F8E 1" & vbLf &
            "E050 6F91 1" & vbLf &
            "E051 6FC2 1" & vbLf &
            "E052 6F66 1" & vbLf &
            "E053 6FB3 1" & vbLf &
            "E054 6FA3 1" & vbLf &
            "E055 6FA1 1" & vbLf &
            "E056 6FA4 1" & vbLf &
            "E057 6FB9 1" & vbLf &
            "E058 6FC6 1" & vbLf &
            "E059 6FAA 1" & vbLf &
            "E05A 6FDF 1" & vbLf &
            "E05B 6FD5 1" & vbLf &
            "E05C 6FEC 1" & vbLf &
            "E05D 6FD4 1" & vbLf &
            "E05E 6FD8 1" & vbLf &
            "E05F 6FF1 1" & vbLf &
            "E060 6FEE 1" & vbLf &
            "E061 6FDB 1" & vbLf &
            "E062 7009 1" & vbLf &
            "E063 700B 1" & vbLf &
            "E064 6FFA 1" & vbLf &
            "E065 7011 1" & vbLf &
            "E066 7001 1" & vbLf &
            "E067 700F 1" & vbLf &
            "E068 6FFE 1" & vbLf &
            "E069 701B 1" & vbLf &
            "E06A 701A 1" & vbLf &
            "E06B 6F74 1" & vbLf &
            "E06C 701D 1" & vbLf &
            "E06D 7018 1" & vbLf &
            "E06E 701F 1" & vbLf &
            "E06F 7030 1" & vbLf &
            "E070 703E 1" & vbLf &
            "E071 7032 1" & vbLf &
            "E072 7051 1" & vbLf &
            "E073 7063 1" & vbLf &
            "E074 7099 1" & vbLf &
            "E075 7092 1" & vbLf &
            "E076 70AF 1" & vbLf &
            "E077 70F1 1" & vbLf &
            "E078 70AC 1" & vbLf &
            "E079 70B8 1" & vbLf &
            "E07A 70B3 1" & vbLf &
            "E07B 70AE 1" & vbLf &
            "E07C 70DF 1" & vbLf &
            "E07D 70CB 1" & vbLf &
            "E07E 70DD 1" & vbLf &
            "E080 70D9 1" & vbLf &
            "E081 7109 1" & vbLf &
            "E082 70FD 1" & vbLf &
            "E083 711C 1" & vbLf &
            "E084 7119 1" & vbLf &
            "E085 7165 1" & vbLf &
            "E086 7155 1" & vbLf &
            "E087 7188 1" & vbLf &
            "E088 7166 1" & vbLf &
            "E089 7162 1" & vbLf &
            "E08A 714C 1" & vbLf &
            "E08B 7156 1" & vbLf &
            "E08C 716C 1" & vbLf &
            "E08D 718F 1" & vbLf &
            "E08E 71FB 1" & vbLf &
            "E08F 7184 1" & vbLf &
            "E090 7195 1" & vbLf &
            "E091 71A8 1" & vbLf &
            "E092 71AC 1" & vbLf &
            "E093 71D7 1" & vbLf &
            "E094 71B9 1" & vbLf &
            "E095 71BE 1" & vbLf &
            "E096 71D2 1" & vbLf &
            "E097 71C9 1" & vbLf &
            "E098 71D4 1" & vbLf &
            "E099 71CE 1" & vbLf &
            "E09A 71E0 1" & vbLf &
            "E09B 71EC 1" & vbLf &
            "E09C 71E7 1" & vbLf &
            "E09D 71F5 1" & vbLf &
            "E09E 71FC 1" & vbLf &
            "E09F 71F9 1" & vbLf &
            "E0A0 71FF 1" & vbLf &
            "E0A1 720D 1" & vbLf &
            "E0A2 7210 1" & vbLf &
            "E0A3 721B 1" & vbLf &
            "E0A4 7228 1" & vbLf &
            "E0A5 722D 1" & vbLf &
            "E0A6 722C 1" & vbLf &
            "E0A7 7230 1" & vbLf &
            "E0A8 7232 1" & vbLf &
            "E0A9 723B 2" & vbLf &
            "E0AB 723F 2" & vbLf &
            "E0AD 7246 1" & vbLf &
            "E0AE 724B 1" & vbLf &
            "E0AF 7258 1" & vbLf &
            "E0B0 7274 1" & vbLf &
            "E0B1 727E 1" & vbLf &
            "E0B2 7282 1" & vbLf &
            "E0B3 7281 1" & vbLf &
            "E0B4 7287 1" & vbLf &
            "E0B5 7292 1" & vbLf &
            "E0B6 7296 1" & vbLf &
            "E0B7 72A2 1" & vbLf &
            "E0B8 72A7 1" & vbLf &
            "E0B9 72B9 1" & vbLf &
            "E0BA 72B2 1" & vbLf &
            "E0BB 72C3 1" & vbLf &
            "E0BC 72C6 1" & vbLf &
            "E0BD 72C4 1" & vbLf &
            "E0BE 72CE 1" & vbLf &
            "E0BF 72D2 1" & vbLf &
            "E0C0 72E2 1" & vbLf &
            "E0C1 72E0 2" & vbLf &
            "E0C3 72F9 1" & vbLf &
            "E0C4 72F7 1" & vbLf &
            "E0C5 500F 1" & vbLf &
            "E0C6 7317 1" & vbLf &
            "E0C7 730A 1" & vbLf &
            "E0C8 731C 1" & vbLf &
            "E0C9 7316 1" & vbLf &
            "E0CA 731D 1" & vbLf &
            "E0CB 7334 1" & vbLf &
            "E0CC 732F 1" & vbLf &
            "E0CD 7329 1" & vbLf &
            "E0CE 7325 1" & vbLf &
            "E0CF 733E 1" & vbLf &
            "E0D0 734E 2" & vbLf &
            "E0D2 9ED8 1" & vbLf &
            "E0D3 7357 1" & vbLf &
            "E0D4 736A 1" & vbLf &
            "E0D5 7368 1" & vbLf &
            "E0D6 7370 1" & vbLf &
            "E0D7 7378 1" & vbLf &
            "E0D8 7375 1" & vbLf &
            "E0D9 737B 1" & vbLf &
            "E0DA 737A 1" & vbLf &
            "E0DB 73C8 1" & vbLf &
            "E0DC 73B3 1" & vbLf &
            "E0DD 73CE 1" & vbLf &
            "E0DE 73BB 1" & vbLf &
            "E0DF 73C0 1" & vbLf &
            "E0E0 73E5 1" & vbLf &
            "E0E1 73EE 1" & vbLf &
            "E0E2 73DE 1" & vbLf &
            "E0E3 74A2 1" & vbLf &
            "E0E4 7405 1" & vbLf &
            "E0E5 746F 1" & vbLf &
            "E0E6 7425 1" & vbLf &
            "E0E7 73F8 1" & vbLf &
            "E0E8 7432 1" & vbLf &
            "E0E9 743A 1" & vbLf &
            "E0EA 7455 1" & vbLf &
            "E0EB 743F 1" & vbLf &
            "E0EC 745F 1" & vbLf &
            "E0ED 7459 1" & vbLf &
            "E0EE 7441 1" & vbLf &
            "E0EF 745C 1" & vbLf &
            "E0F0 7469 1" & vbLf &
            "E0F1 7470 1" & vbLf &
            "E0F2 7463 1" & vbLf &
            "E0F3 746A 1" & vbLf &
            "E0F4 7476 1" & vbLf &
            "E0F5 747E 1" & vbLf &
            "E0F6 748B 1" & vbLf &
            "E0F7 749E 1" & vbLf &
            "E0F8 74A7 1" & vbLf &
            "E0F9 74CA 1" & vbLf &
            "E0FA 74CF 1" & vbLf &
            "E0FB 74D4 1" & vbLf &
            "E0FC 73F1 1" & vbLf &
            "E140 74E0 1" & vbLf &
            "E141 74E3 1" & vbLf &
            "E142 74E7 1" & vbLf &
            "E143 74E9 1" & vbLf &
            "E144 74EE 1" & vbLf &
            "E145 74F2 1" & vbLf &
            "E146 74F0 2" & vbLf &
            "E148 74F8 1" & vbLf &
            "E149 74F7 1" & vbLf &
            "E14A 7504 1" & vbLf &
            "E14B 7503 1" & vbLf &
            "E14C 7505 1" & vbLf &
            "E14D 750C 1" & vbLf &
            "E14E 750E 1" & vbLf &
            "E14F 750D 1" & vbLf &
            "E150 7515 1" & vbLf &
            "E151 7513 1" & vbLf &
            "E152 751E 1" & vbLf &
            "E153 7526 1" & vbLf &
            "E154 752C 1" & vbLf &
            "E155 753C 1" & vbLf &
            "E156 7544 1" & vbLf &
            "E157 754D 1" & vbLf,
            "E158 754A 1" & vbLf &
            "E159 7549 1" & vbLf &
            "E15A 755B 1" & vbLf &
            "E15B 7546 1" & vbLf &
            "E15C 755A 1" & vbLf &
            "E15D 7569 1" & vbLf &
            "E15E 7564 1" & vbLf &
            "E15F 7567 1" & vbLf &
            "E160 756B 1" & vbLf &
            "E161 756D 1" & vbLf &
            "E162 7578 1" & vbLf &
            "E163 7576 1" & vbLf &
            "E164 7586 2" & vbLf &
            "E166 7574 1" & vbLf &
            "E167 758A 1" & vbLf &
            "E168 7589 1" & vbLf &
            "E169 7582 1" & vbLf &
            "E16A 7594 1" & vbLf &
            "E16B 759A 1" & vbLf &
            "E16C 759D 1" & vbLf &
            "E16D 75A5 1" & vbLf &
            "E16E 75A3 1" & vbLf &
            "E16F 75C2 1" & vbLf &
            "E170 75B3 1" & vbLf &
            "E171 75C3 1" & vbLf &
            "E172 75B5 1" & vbLf &
            "E173 75BD 1" & vbLf &
            "E174 75B8 1" & vbLf &
            "E175 75BC 1" & vbLf &
            "E176 75B1 1" & vbLf &
            "E177 75CD 1" & vbLf &
            "E178 75CA 1" & vbLf &
            "E179 75D2 1" & vbLf &
            "E17A 75D9 1" & vbLf &
            "E17B 75E3 1" & vbLf &
            "E17C 75DE 1" & vbLf &
            "E17D 75FE 2" & vbLf &
            "E180 75FC 1" & vbLf &
            "E181 7601 1" & vbLf &
            "E182 75F0 1" & vbLf &
            "E183 75FA 1" & vbLf &
            "E184 75F2 2" & vbLf &
            "E186 760B 1" & vbLf &
            "E187 760D 1" & vbLf &
            "E188 7609 1" & vbLf &
            "E189 761F 1" & vbLf &
            "E18A 7627 1" & vbLf &
            "E18B 7620 3" & vbLf &
            "E18E 7624 1" & vbLf &
            "E18F 7634 1" & vbLf &
            "E190 7630 1" & vbLf &
            "E191 763B 1" & vbLf &
            "E192 7647 2" & vbLf &
            "E194 7646 1" & vbLf &
            "E195 765C 1" & vbLf &
            "E196 7658 1" & vbLf &
            "E197 7661 2" & vbLf &
            "E199 7668 3" & vbLf &
            "E19C 7667 1" & vbLf &
            "E19D 766C 1" & vbLf &
            "E19E 7670 1" & vbLf &
            "E19F 7672 1" & vbLf &
            "E1A0 7676 1" & vbLf &
            "E1A1 7678 1" & vbLf &
            "E1A2 767C 1" & vbLf &
            "E1A3 7680 1" & vbLf &
            "E1A4 7683 1" & vbLf &
            "E1A5 7688 1" & vbLf &
            "E1A6 768B 1" & vbLf &
            "E1A7 768E 1" & vbLf &
            "E1A8 7696 1" & vbLf &
            "E1A9 7693 1" & vbLf &
            "E1AA 7699 2" & vbLf &
            "E1AC 76B0 1" & vbLf &
            "E1AD 76B4 1" & vbLf &
            "E1AE 76B8 3" & vbLf &
            "E1B1 76C2 1" & vbLf &
            "E1B2 76CD 1" & vbLf &
            "E1B3 76D6 1" & vbLf &
            "E1B4 76D2 1" & vbLf &
            "E1B5 76DE 1" & vbLf &
            "E1B6 76E1 1" & vbLf &
            "E1B7 76E5 1" & vbLf &
            "E1B8 76E7 1" & vbLf &
            "E1B9 76EA 1" & vbLf &
            "E1BA 862F 1" & vbLf &
            "E1BB 76FB 1" & vbLf &
            "E1BC 7708 1" & vbLf &
            "E1BD 7707 1" & vbLf &
            "E1BE 7704 1" & vbLf &
            "E1BF 7729 1" & vbLf &
            "E1C0 7724 1" & vbLf &
            "E1C1 771E 1" & vbLf &
            "E1C2 7725 2" & vbLf &
            "E1C4 771B 1" & vbLf &
            "E1C5 7737 2" & vbLf &
            "E1C7 7747 1" & vbLf &
            "E1C8 775A 1" & vbLf &
            "E1C9 7768 1" & vbLf &
            "E1CA 776B 1" & vbLf &
            "E1CB 775B 1" & vbLf &
            "E1CC 7765 1" & vbLf &
            "E1CD 777F 1" & vbLf &
            "E1CE 777E 1" & vbLf &
            "E1CF 7779 1" & vbLf &
            "E1D0 778E 1" & vbLf &
            "E1D1 778B 1" & vbLf &
            "E1D2 7791 1" & vbLf &
            "E1D3 77A0 1" & vbLf &
            "E1D4 779E 1" & vbLf &
            "E1D5 77B0 1" & vbLf &
            "E1D6 77B6 1" & vbLf &
            "E1D7 77B9 1" & vbLf &
            "E1D8 77BF 1" & vbLf &
            "E1D9 77BC 2" & vbLf &
            "E1DB 77BB 1" & vbLf &
            "E1DC 77C7 1" & vbLf &
            "E1DD 77CD 1" & vbLf &
            "E1DE 77D7 1" & vbLf &
            "E1DF 77DA 1" & vbLf &
            "E1E0 77DC 1" & vbLf &
            "E1E1 77E3 1" & vbLf &
            "E1E2 77EE 1" & vbLf &
            "E1E3 77FC 1" & vbLf &
            "E1E4 780C 1" & vbLf &
            "E1E5 7812 1" & vbLf &
            "E1E6 7926 1" & vbLf &
            "E1E7 7820 1" & vbLf &
            "E1E8 792A 1" & vbLf &
            "E1E9 7845 1" & vbLf &
            "E1EA 788E 1" & vbLf &
            "E1EB 7874 1" & vbLf &
            "E1EC 7886 1" & vbLf &
            "E1ED 787C 1" & vbLf &
            "E1EE 789A 1" & vbLf &
            "E1EF 788C 1" & vbLf &
            "E1F0 78A3 1" & vbLf &
            "E1F1 78B5 1" & vbLf &
            "E1F2 78AA 1" & vbLf &
            "E1F3 78AF 1" & vbLf &
            "E1F4 78D1 1" & vbLf &
            "E1F5 78C6 1" & vbLf &
            "E1F6 78CB 1" & vbLf &
            "E1F7 78D4 1" & vbLf &
            "E1F8 78BE 1" & vbLf &
            "E1F9 78BC 1" & vbLf &
            "E1FA 78C5 1" & vbLf &
            "E1FB 78CA 1" & vbLf &
            "E1FC 78EC 1" & vbLf &
            "E240 78E7 1" & vbLf &
            "E241 78DA 1" & vbLf &
            "E242 78FD 1" & vbLf &
            "E243 78F4 1" & vbLf &
            "E244 7907 1" & vbLf &
            "E245 7912 1" & vbLf &
            "E246 7911 1" & vbLf &
            "E247 7919 1" & vbLf &
            "E248 792C 1" & vbLf &
            "E249 792B 1" & vbLf &
            "E24A 7940 1" & vbLf &
            "E24B 7960 1" & vbLf &
            "E24C 7957 1" & vbLf &
            "E24D 795F 1" & vbLf &
            "E24E 795A 1" & vbLf &
            "E24F 7955 1" & vbLf &
            "E250 7953 1" & vbLf &
            "E251 797A 1" & vbLf &
            "E252 797F 1" & vbLf &
            "E253 798A 1" & vbLf &
            "E254 799D 1" & vbLf &
            "E255 79A7 1" & vbLf &
            "E256 9F4B 1" & vbLf &
            "E257 79AA 1" & vbLf &
            "E258 79AE 1" & vbLf &
            "E259 79B3 1" & vbLf &
            "E25A 79B9 2" & vbLf &
            "E25C 79C9 1" & vbLf &
            "E25D 79D5 1" & vbLf &
            "E25E 79E7 1" & vbLf &
            "E25F 79EC 1" & vbLf &
            "E260 79E1 1" & vbLf &
            "E261 79E3 1" & vbLf &
            "E262 7A08 1" & vbLf &
            "E263 7A0D 1" & vbLf &
            "E264 7A18 2" & vbLf &
            "E266 7A20 1" & vbLf &
            "E267 7A1F 1" & vbLf &
            "E268 7980 1" & vbLf &
            "E269 7A31 1" & vbLf &
            "E26A 7A3B 1" & vbLf &
            "E26B 7A3E 1" & vbLf &
            "E26C 7A37 1" & vbLf &
            "E26D 7A43 1" & vbLf &
            "E26E 7A57 1" & vbLf &
            "E26F 7A49 1" & vbLf &
            "E270 7A61 2" & vbLf &
            "E272 7A69 1" & vbLf &
            "E273 9F9D 1" & vbLf &
            "E274 7A70 1" & vbLf &
            "E275 7A79 1" & vbLf &
            "E276 7A7D 1" & vbLf &
            "E277 7A88 1" & vbLf &
            "E278 7A97 1" & vbLf &
            "E279 7A95 1" & vbLf &
            "E27A 7A98 1" & vbLf &
            "E27B 7A96 1" & vbLf &
            "E27C 7AA9 1" & vbLf &
            "E27D 7AC8 1" & vbLf &
            "E27E 7AB0 1" & vbLf &
            "E280 7AB6 1" & vbLf &
            "E281 7AC5 1" & vbLf &
            "E282 7AC4 1" & vbLf &
            "E283 7ABF 1" & vbLf &
            "E284 9083 1" & vbLf &
            "E285 7AC7 1" & vbLf &
            "E286 7ACA 1" & vbLf &
            "E287 7ACD 1" & vbLf &
            "E288 7ACF 1" & vbLf &
            "E289 7AD5 1" & vbLf &
            "E28A 7AD3 1" & vbLf &
            "E28B 7AD9 2" & vbLf &
            "E28D 7ADD 1" & vbLf &
            "E28E 7AE1 2" & vbLf &
            "E290 7AE6 1" & vbLf &
            "E291 7AED 1" & vbLf &
            "E292 7AF0 1" & vbLf &
            "E293 7B02 1" & vbLf &
            "E294 7B0F 1" & vbLf &
            "E295 7B0A 1" & vbLf &
            "E296 7B06 1" & vbLf &
            "E297 7B33 1" & vbLf &
            "E298 7B18 2" & vbLf &
            "E29A 7B1E 1" & vbLf &
            "E29B 7B35 1" & vbLf &
            "E29C 7B28 1" & vbLf &
            "E29D 7B36 1" & vbLf &
            "E29E 7B50 1" & vbLf &
            "E29F 7B7A 1" & vbLf &
            "E2A0 7B04 1" & vbLf &
            "E2A1 7B4D 1" & vbLf &
            "E2A2 7B0B 1" & vbLf &
            "E2A3 7B4C 1" & vbLf &
            "E2A4 7B45 1" & vbLf &
            "E2A5 7B75 1" & vbLf &
            "E2A6 7B65 1" & vbLf &
            "E2A7 7B74 1" & vbLf &
            "E2A8 7B67 1" & vbLf &
            "E2A9 7B70 2" & vbLf &
            "E2AB 7B6C 1" & vbLf &
            "E2AC 7B6E 1" & vbLf,
            "E2AD 7B9D 1" & vbLf &
            "E2AE 7B98 1" & vbLf &
            "E2AF 7B9F 1" & vbLf &
            "E2B0 7B8D 1" & vbLf &
            "E2B1 7B9C 1" & vbLf &
            "E2B2 7B9A 1" & vbLf &
            "E2B3 7B8B 1" & vbLf &
            "E2B4 7B92 1" & vbLf &
            "E2B5 7B8F 1" & vbLf &
            "E2B6 7B5D 1" & vbLf &
            "E2B7 7B99 1" & vbLf &
            "E2B8 7BCB 1" & vbLf &
            "E2B9 7BC1 1" & vbLf &
            "E2BA 7BCC 1" & vbLf &
            "E2BB 7BCF 1" & vbLf &
            "E2BC 7BB4 1" & vbLf &
            "E2BD 7BC6 1" & vbLf &
            "E2BE 7BDD 1" & vbLf &
            "E2BF 7BE9 1" & vbLf &
            "E2C0 7C11 1" & vbLf &
            "E2C1 7C14 1" & vbLf &
            "E2C2 7BE6 1" & vbLf &
            "E2C3 7BE5 1" & vbLf &
            "E2C4 7C60 1" & vbLf &
            "E2C5 7C00 1" & vbLf &
            "E2C6 7C07 1" & vbLf &
            "E2C7 7C13 1" & vbLf &
            "E2C8 7BF3 1" & vbLf &
            "E2C9 7BF7 1" & vbLf &
            "E2CA 7C17 1" & vbLf &
            "E2CB 7C0D 1" & vbLf &
            "E2CC 7BF6 1" & vbLf &
            "E2CD 7C23 1" & vbLf &
            "E2CE 7C27 1" & vbLf &
            "E2CF 7C2A 1" & vbLf &
            "E2D0 7C1F 1" & vbLf &
            "E2D1 7C37 1" & vbLf &
            "E2D2 7C2B 1" & vbLf &
            "E2D3 7C3D 1" & vbLf &
            "E2D4 7C4C 1" & vbLf &
            "E2D5 7C43 1" & vbLf &
            "E2D6 7C54 1" & vbLf &
            "E2D7 7C4F 1" & vbLf &
            "E2D8 7C40 1" & vbLf &
            "E2D9 7C50 1" & vbLf &
            "E2DA 7C58 1" & vbLf &
            "E2DB 7C5F 1" & vbLf &
            "E2DC 7C64 1" & vbLf &
            "E2DD 7C56 1" & vbLf &
            "E2DE 7C65 1" & vbLf &
            "E2DF 7C6C 1" & vbLf &
            "E2E0 7C75 1" & vbLf &
            "E2E1 7C83 1" & vbLf &
            "E2E2 7C90 1" & vbLf &
            "E2E3 7CA4 1" & vbLf &
            "E2E4 7CAD 1" & vbLf &
            "E2E5 7CA2 1" & vbLf &
            "E2E6 7CAB 1" & vbLf &
            "E2E7 7CA1 1" & vbLf &
            "E2E8 7CA8 1" & vbLf &
            "E2E9 7CB3 1" & vbLf &
            "E2EA 7CB2 1" & vbLf &
            "E2EB 7CB1 1" & vbLf &
            "E2EC 7CAE 1" & vbLf &
            "E2ED 7CB9 1" & vbLf &
            "E2EE 7CBD 1" & vbLf &
            "E2EF 7CC0 1" & vbLf &
            "E2F0 7CC5 1" & vbLf &
            "E2F1 7CC2 1" & vbLf &
            "E2F2 7CD8 1" & vbLf &
            "E2F3 7CD2 1" & vbLf &
            "E2F4 7CDC 1" & vbLf &
            "E2F5 7CE2 1" & vbLf &
            "E2F6 9B3B 1" & vbLf &
            "E2F7 7CEF 1" & vbLf &
            "E2F8 7CF2 1" & vbLf &
            "E2F9 7CF4 1" & vbLf &
            "E2FA 7CF6 1" & vbLf &
            "E2FB 7CFA 1" & vbLf &
            "E2FC 7D06 1" & vbLf &
            "E340 7D02 1" & vbLf &
            "E341 7D1C 1" & vbLf &
            "E342 7D15 1" & vbLf &
            "E343 7D0A 1" & vbLf &
            "E344 7D45 1" & vbLf &
            "E345 7D4B 1" & vbLf &
            "E346 7D2E 1" & vbLf &
            "E347 7D32 1" & vbLf &
            "E348 7D3F 1" & vbLf &
            "E349 7D35 1" & vbLf &
            "E34A 7D46 1" & vbLf &
            "E34B 7D73 1" & vbLf &
            "E34C 7D56 1" & vbLf &
            "E34D 7D4E 1" & vbLf &
            "E34E 7D72 1" & vbLf &
            "E34F 7D68 1" & vbLf &
            "E350 7D6E 1" & vbLf &
            "E351 7D4F 1" & vbLf &
            "E352 7D63 1" & vbLf &
            "E353 7D93 1" & vbLf &
            "E354 7D89 1" & vbLf &
            "E355 7D5B 1" & vbLf &
            "E356 7D8F 1" & vbLf &
            "E357 7D7D 1" & vbLf &
            "E358 7D9B 1" & vbLf &
            "E359 7DBA 1" & vbLf &
            "E35A 7DAE 1" & vbLf &
            "E35B 7DA3 1" & vbLf &
            "E35C 7DB5 1" & vbLf &
            "E35D 7DC7 1" & vbLf &
            "E35E 7DBD 1" & vbLf &
            "E35F 7DAB 1" & vbLf &
            "E360 7E3D 1" & vbLf &
            "E361 7DA2 1" & vbLf &
            "E362 7DAF 1" & vbLf &
            "E363 7DDC 1" & vbLf &
            "E364 7DB8 1" & vbLf &
            "E365 7D9F 1" & vbLf &
            "E366 7DB0 1" & vbLf &
            "E367 7DD8 1" & vbLf &
            "E368 7DDD 1" & vbLf &
            "E369 7DE4 1" & vbLf &
            "E36A 7DDE 1" & vbLf &
            "E36B 7DFB 1" & vbLf &
            "E36C 7DF2 1" & vbLf &
            "E36D 7DE1 1" & vbLf &
            "E36E 7E05 1" & vbLf &
            "E36F 7E0A 1" & vbLf &
            "E370 7E23 1" & vbLf &
            "E371 7E21 1" & vbLf &
            "E372 7E12 1" & vbLf &
            "E373 7E31 1" & vbLf &
            "E374 7E1F 1" & vbLf &
            "E375 7E09 1" & vbLf &
            "E376 7E0B 1" & vbLf &
            "E377 7E22 1" & vbLf &
            "E378 7E46 1" & vbLf &
            "E379 7E66 1" & vbLf &
            "E37A 7E3B 1" & vbLf &
            "E37B 7E35 1" & vbLf &
            "E37C 7E39 1" & vbLf &
            "E37D 7E43 1" & vbLf &
            "E37E 7E37 1" & vbLf &
            "E380 7E32 1" & vbLf &
            "E381 7E3A 1" & vbLf &
            "E382 7E67 1" & vbLf &
            "E383 7E5D 1" & vbLf &
            "E384 7E56 1" & vbLf &
            "E385 7E5E 1" & vbLf &
            "E386 7E59 2" & vbLf &
            "E388 7E79 1" & vbLf &
            "E389 7E6A 1" & vbLf &
            "E38A 7E69 1" & vbLf &
            "E38B 7E7C 1" & vbLf &
            "E38C 7E7B 1" & vbLf &
            "E38D 7E83 1" & vbLf &
            "E38E 7DD5 1" & vbLf &
            "E38F 7E7D 1" & vbLf &
            "E390 8FAE 1" & vbLf &
            "E391 7E7F 1" & vbLf &
            "E392 7E88 2" & vbLf &
            "E394 7E8C 1" & vbLf &
            "E395 7E92 1" & vbLf &
            "E396 7E90 1" & vbLf &
            "E397 7E93 2" & vbLf &
            "E399 7E96 1" & vbLf &
            "E39A 7E8E 1" & vbLf &
            "E39B 7E9B 2" & vbLf &
            "E39D 7F38 1" & vbLf &
            "E39E 7F3A 1" & vbLf &
            "E39F 7F45 1" & vbLf &
            "E3A0 7F4C 3" & vbLf &
            "E3A3 7F50 2" & vbLf &
            "E3A5 7F55 1" & vbLf &
            "E3A6 7F54 1" & vbLf &
            "E3A7 7F58 1" & vbLf &
            "E3A8 7F5F 2" & vbLf &
            "E3AA 7F68 2" & vbLf &
            "E3AC 7F67 1" & vbLf &
            "E3AD 7F78 1" & vbLf &
            "E3AE 7F82 1" & vbLf &
            "E3AF 7F86 1" & vbLf &
            "E3B0 7F83 1" & vbLf &
            "E3B1 7F88 1" & vbLf &
            "E3B2 7F87 1" & vbLf &
            "E3B3 7F8C 1" & vbLf &
            "E3B4 7F94 1" & vbLf &
            "E3B5 7F9E 1" & vbLf &
            "E3B6 7F9D 1" & vbLf &
            "E3B7 7F9A 1" & vbLf &
            "E3B8 7FA3 1" & vbLf &
            "E3B9 7FAF 1" & vbLf &
            "E3BA 7FB2 1" & vbLf &
            "E3BB 7FB9 1" & vbLf &
            "E3BC 7FAE 1" & vbLf &
            "E3BD 7FB6 1" & vbLf &
            "E3BE 7FB8 1" & vbLf &
            "E3BF 8B71 1" & vbLf &
            "E3C0 7FC5 2" & vbLf &
            "E3C2 7FCA 1" & vbLf &
            "E3C3 7FD5 1" & vbLf &
            "E3C4 7FD4 1" & vbLf &
            "E3C5 7FE1 1" & vbLf &
            "E3C6 7FE6 1" & vbLf &
            "E3C7 7FE9 1" & vbLf &
            "E3C8 7FF3 1" & vbLf &
            "E3C9 7FF9 1" & vbLf &
            "E3CA 98DC 1" & vbLf &
            "E3CB 8006 1" & vbLf &
            "E3CC 8004 1" & vbLf &
            "E3CD 800B 1" & vbLf &
            "E3CE 8012 1" & vbLf &
            "E3CF 8018 2" & vbLf &
            "E3D1 801C 1" & vbLf &
            "E3D2 8021 1" & vbLf &
            "E3D3 8028 1" & vbLf &
            "E3D4 803F 1" & vbLf &
            "E3D5 803B 1" & vbLf &
            "E3D6 804A 1" & vbLf &
            "E3D7 8046 1" & vbLf &
            "E3D8 8052 1" & vbLf &
            "E3D9 8058 1" & vbLf &
            "E3DA 805A 1" & vbLf &
            "E3DB 805F 1" & vbLf &
            "E3DC 8062 1" & vbLf &
            "E3DD 8068 1" & vbLf &
            "E3DE 8073 1" & vbLf &
            "E3DF 8072 1" & vbLf &
            "E3E0 8070 1" & vbLf &
            "E3E1 8076 1" & vbLf &
            "E3E2 8079 1" & vbLf &
            "E3E3 807D 1" & vbLf &
            "E3E4 807F 1" & vbLf &
            "E3E5 8084 1" & vbLf &
            "E3E6 8086 1" & vbLf &
            "E3E7 8085 1" & vbLf &
            "E3E8 809B 1" & vbLf &
            "E3E9 8093 1" & vbLf &
            "E3EA 809A 1" & vbLf &
            "E3EB 80AD 1" & vbLf &
            "E3EC 5190 1" & vbLf &
            "E3ED 80AC 1" & vbLf &
            "E3EE 80DB 1" & vbLf &
            "E3EF 80E5 1" & vbLf &
            "E3F0 80D9 1" & vbLf &
            "E3F1 80DD 1" & vbLf &
            "E3F2 80C4 1" & vbLf &
            "E3F3 80DA 1" & vbLf &
            "E3F4 80D6 1" & vbLf &
            "E3F5 8109 1" & vbLf,
            "E3F6 80EF 1" & vbLf &
            "E3F7 80F1 1" & vbLf &
            "E3F8 811B 1" & vbLf &
            "E3F9 8129 1" & vbLf &
            "E3FA 8123 1" & vbLf &
            "E3FB 812F 1" & vbLf &
            "E3FC 814B 1" & vbLf &
            "E440 968B 1" & vbLf &
            "E441 8146 1" & vbLf &
            "E442 813E 1" & vbLf &
            "E443 8153 1" & vbLf &
            "E444 8151 1" & vbLf &
            "E445 80FC 1" & vbLf &
            "E446 8171 1" & vbLf &
            "E447 816E 1" & vbLf &
            "E448 8165 2" & vbLf &
            "E44A 8174 1" & vbLf &
            "E44B 8183 1" & vbLf &
            "E44C 8188 1" & vbLf &
            "E44D 818A 1" & vbLf &
            "E44E 8180 1" & vbLf &
            "E44F 8182 1" & vbLf &
            "E450 81A0 1" & vbLf &
            "E451 8195 1" & vbLf &
            "E452 81A4 1" & vbLf &
            "E453 81A3 1" & vbLf &
            "E454 815F 1" & vbLf &
            "E455 8193 1" & vbLf &
            "E456 81A9 1" & vbLf &
            "E457 81B0 1" & vbLf &
            "E458 81B5 1" & vbLf &
            "E459 81BE 1" & vbLf &
            "E45A 81B8 1" & vbLf &
            "E45B 81BD 1" & vbLf &
            "E45C 81C0 1" & vbLf &
            "E45D 81C2 1" & vbLf &
            "E45E 81BA 1" & vbLf &
            "E45F 81C9 1" & vbLf &
            "E460 81CD 1" & vbLf &
            "E461 81D1 1" & vbLf &
            "E462 81D9 1" & vbLf &
            "E463 81D8 1" & vbLf &
            "E464 81C8 1" & vbLf &
            "E465 81DA 1" & vbLf &
            "E466 81DF 2" & vbLf &
            "E468 81E7 1" & vbLf &
            "E469 81FA 2" & vbLf &
            "E46B 81FE 1" & vbLf &
            "E46C 8201 2" & vbLf &
            "E46E 8205 1" & vbLf &
            "E46F 8207 1" & vbLf &
            "E470 820A 1" & vbLf &
            "E471 820D 1" & vbLf &
            "E472 8210 1" & vbLf &
            "E473 8216 1" & vbLf &
            "E474 8229 1" & vbLf &
            "E475 822B 1" & vbLf &
            "E476 8238 1" & vbLf &
            "E477 8233 1" & vbLf &
            "E478 8240 1" & vbLf &
            "E479 8259 1" & vbLf &
            "E47A 8258 1" & vbLf &
            "E47B 825D 1" & vbLf &
            "E47C 825A 1" & vbLf &
            "E47D 825F 1" & vbLf &
            "E47E 8264 1" & vbLf &
            "E480 8262 1" & vbLf &
            "E481 8268 1" & vbLf &
            "E482 826A 2" & vbLf &
            "E484 822E 1" & vbLf &
            "E485 8271 1" & vbLf &
            "E486 8277 2" & vbLf &
            "E488 827E 1" & vbLf &
            "E489 828D 1" & vbLf &
            "E48A 8292 1" & vbLf &
            "E48B 82AB 1" & vbLf &
            "E48C 829F 1" & vbLf &
            "E48D 82BB 1" & vbLf &
            "E48E 82AC 1" & vbLf &
            "E48F 82E1 1" & vbLf &
            "E490 82E3 1" & vbLf &
            "E491 82DF 1" & vbLf &
            "E492 82D2 1" & vbLf &
            "E493 82F4 1" & vbLf &
            "E494 82F3 1" & vbLf &
            "E495 82FA 1" & vbLf &
            "E496 8393 1" & vbLf &
            "E497 8303 1" & vbLf &
            "E498 82FB 1" & vbLf &
            "E499 82F9 1" & vbLf &
            "E49A 82DE 1" & vbLf &
            "E49B 8306 1" & vbLf &
            "E49C 82DC 1" & vbLf &
            "E49D 8309 1" & vbLf &
            "E49E 82D9 1" & vbLf &
            "E49F 8335 1" & vbLf &
            "E4A0 8334 1" & vbLf &
            "E4A1 8316 1" & vbLf &
            "E4A2 8332 1" & vbLf &
            "E4A3 8331 1" & vbLf &
            "E4A4 8340 1" & vbLf &
            "E4A5 8339 1" & vbLf &
            "E4A6 8350 1" & vbLf &
            "E4A7 8345 1" & vbLf &
            "E4A8 832F 1" & vbLf &
            "E4A9 832B 1" & vbLf &
            "E4AA 8317 2" & vbLf &
            "E4AC 8385 1" & vbLf &
            "E4AD 839A 1" & vbLf &
            "E4AE 83AA 1" & vbLf &
            "E4AF 839F 1" & vbLf &
            "E4B0 83A2 1" & vbLf &
            "E4B1 8396 1" & vbLf &
            "E4B2 8323 1" & vbLf &
            "E4B3 838E 1" & vbLf &
            "E4B4 8387 1" & vbLf &
            "E4B5 838A 1" & vbLf &
            "E4B6 837C 1" & vbLf &
            "E4B7 83B5 1" & vbLf &
            "E4B8 8373 1" & vbLf &
            "E4B9 8375 1" & vbLf &
            "E4BA 83A0 1" & vbLf &
            "E4BB 8389 1" & vbLf &
            "E4BC 83A8 1" & vbLf &
            "E4BD 83F4 1" & vbLf &
            "E4BE 8413 1" & vbLf &
            "E4BF 83EB 1" & vbLf &
            "E4C0 83CE 1" & vbLf &
            "E4C1 83FD 1" & vbLf &
            "E4C2 8403 1" & vbLf &
            "E4C3 83D8 1" & vbLf &
            "E4C4 840B 1" & vbLf &
            "E4C5 83C1 1" & vbLf &
            "E4C6 83F7 1" & vbLf &
            "E4C7 8407 1" & vbLf &
            "E4C8 83E0 1" & vbLf &
            "E4C9 83F2 1" & vbLf &
            "E4CA 840D 1" & vbLf &
            "E4CB 8422 1" & vbLf &
            "E4CC 8420 1" & vbLf &
            "E4CD 83BD 1" & vbLf &
            "E4CE 8438 1" & vbLf &
            "E4CF 8506 1" & vbLf &
            "E4D0 83FB 1" & vbLf &
            "E4D1 846D 1" & vbLf &
            "E4D2 842A 1" & vbLf &
            "E4D3 843C 1" & vbLf &
            "E4D4 855A 1" & vbLf &
            "E4D5 8484 1" & vbLf &
            "E4D6 8477 1" & vbLf &
            "E4D7 846B 1" & vbLf &
            "E4D8 84AD 1" & vbLf &
            "E4D9 846E 1" & vbLf &
            "E4DA 8482 1" & vbLf &
            "E4DB 8469 1" & vbLf &
            "E4DC 8446 1" & vbLf &
            "E4DD 842C 1" & vbLf &
            "E4DE 846F 1" & vbLf &
            "E4DF 8479 1" & vbLf &
            "E4E0 8435 1" & vbLf &
            "E4E1 84CA 1" & vbLf &
            "E4E2 8462 1" & vbLf &
            "E4E3 84B9 1" & vbLf &
            "E4E4 84BF 1" & vbLf &
            "E4E5 849F 1" & vbLf &
            "E4E6 84D9 1" & vbLf &
            "E4E7 84CD 1" & vbLf &
            "E4E8 84BB 1" & vbLf &
            "E4E9 84DA 1" & vbLf &
            "E4EA 84D0 1" & vbLf &
            "E4EB 84C1 1" & vbLf &
            "E4EC 84C6 1" & vbLf &
            "E4ED 84D6 1" & vbLf &
            "E4EE 84A1 1" & vbLf &
            "E4EF 8521 1" & vbLf &
            "E4F0 84FF 1" & vbLf &
            "E4F1 84F4 1" & vbLf &
            "E4F2 8517 2" & vbLf &
            "E4F4 852C 1" & vbLf &
            "E4F5 851F 1" & vbLf &
            "E4F6 8515 1" & vbLf &
            "E4F7 8514 1" & vbLf &
            "E4F8 84FC 1" & vbLf &
            "E4F9 8540 1" & vbLf &
            "E4FA 8563 1" & vbLf &
            "E4FB 8558 1" & vbLf &
            "E4FC 8548 1" & vbLf &
            "E540 8541 1" & vbLf &
            "E541 8602 1" & vbLf &
            "E542 854B 1" & vbLf &
            "E543 8555 1" & vbLf &
            "E544 8580 1" & vbLf &
            "E545 85A4 1" & vbLf &
            "E546 8588 1" & vbLf &
            "E547 8591 1" & vbLf &
            "E548 858A 1" & vbLf &
            "E549 85A8 1" & vbLf &
            "E54A 856D 1" & vbLf &
            "E54B 8594 1" & vbLf &
            "E54C 859B 1" & vbLf &
            "E54D 85EA 1" & vbLf &
            "E54E 8587 1" & vbLf &
            "E54F 859C 1" & vbLf &
            "E550 8577 1" & vbLf &
            "E551 857E 1" & vbLf &
            "E552 8590 1" & vbLf &
            "E553 85C9 1" & vbLf &
            "E554 85BA 1" & vbLf &
            "E555 85CF 1" & vbLf &
            "E556 85B9 1" & vbLf &
            "E557 85D0 1" & vbLf &
            "E558 85D5 1" & vbLf &
            "E559 85DD 1" & vbLf &
            "E55A 85E5 1" & vbLf &
            "E55B 85DC 1" & vbLf &
            "E55C 85F9 1" & vbLf &
            "E55D 860A 1" & vbLf &
            "E55E 8613 1" & vbLf &
            "E55F 860B 1" & vbLf &
            "E560 85FE 1" & vbLf &
            "E561 85FA 1" & vbLf &
            "E562 8606 1" & vbLf &
            "E563 8622 1" & vbLf &
            "E564 861A 1" & vbLf &
            "E565 8630 1" & vbLf &
            "E566 863F 1" & vbLf &
            "E567 864D 1" & vbLf &
            "E568 4E55 1" & vbLf &
            "E569 8654 1" & vbLf &
            "E56A 865F 1" & vbLf &
            "E56B 8667 1" & vbLf &
            "E56C 8671 1" & vbLf &
            "E56D 8693 1" & vbLf &
            "E56E 86A3 1" & vbLf &
            "E56F 86A9 2" & vbLf &
            "E571 868B 2" & vbLf &
            "E573 86B6 1" & vbLf &
            "E574 86AF 1" & vbLf &
            "E575 86C4 1" & vbLf &
            "E576 86C6 1" & vbLf &
            "E577 86B0 1" & vbLf &
            "E578 86C9 1" & vbLf &
            "E579 8823 1" & vbLf &
            "E57A 86AB 1" & vbLf &
            "E57B 86D4 1" & vbLf &
            "E57C 86DE 1" & vbLf &
            "E57D 86E9 1" & vbLf &
            "E57E 86EC 1" & vbLf &
            "E580 86DF 1" & vbLf &
            "E581 86DB 1" & vbLf,
            "E582 86EF 1" & vbLf &
            "E583 8712 1" & vbLf &
            "E584 8706 1" & vbLf &
            "E585 8708 1" & vbLf &
            "E586 8700 1" & vbLf &
            "E587 8703 1" & vbLf &
            "E588 86FB 1" & vbLf &
            "E589 8711 1" & vbLf &
            "E58A 8709 1" & vbLf &
            "E58B 870D 1" & vbLf &
            "E58C 86F9 1" & vbLf &
            "E58D 870A 1" & vbLf &
            "E58E 8734 1" & vbLf &
            "E58F 873F 1" & vbLf &
            "E590 8737 1" & vbLf &
            "E591 873B 1" & vbLf &
            "E592 8725 1" & vbLf &
            "E593 8729 1" & vbLf &
            "E594 871A 1" & vbLf &
            "E595 8760 1" & vbLf &
            "E596 875F 1" & vbLf &
            "E597 8778 1" & vbLf &
            "E598 874C 1" & vbLf &
            "E599 874E 1" & vbLf &
            "E59A 8774 1" & vbLf &
            "E59B 8757 1" & vbLf &
            "E59C 8768 1" & vbLf &
            "E59D 876E 1" & vbLf &
            "E59E 8759 1" & vbLf &
            "E59F 8753 1" & vbLf &
            "E5A0 8763 1" & vbLf &
            "E5A1 876A 1" & vbLf &
            "E5A2 8805 1" & vbLf &
            "E5A3 87A2 1" & vbLf &
            "E5A4 879F 1" & vbLf &
            "E5A5 8782 1" & vbLf &
            "E5A6 87AF 1" & vbLf &
            "E5A7 87CB 1" & vbLf &
            "E5A8 87BD 1" & vbLf &
            "E5A9 87C0 1" & vbLf &
            "E5AA 87D0 1" & vbLf &
            "E5AB 96D6 1" & vbLf &
            "E5AC 87AB 1" & vbLf &
            "E5AD 87C4 1" & vbLf &
            "E5AE 87B3 1" & vbLf &
            "E5AF 87C7 1" & vbLf &
            "E5B0 87C6 1" & vbLf &
            "E5B1 87BB 1" & vbLf &
            "E5B2 87EF 1" & vbLf &
            "E5B3 87F2 1" & vbLf &
            "E5B4 87E0 1" & vbLf &
            "E5B5 880F 1" & vbLf &
            "E5B6 880D 1" & vbLf &
            "E5B7 87FE 1" & vbLf &
            "E5B8 87F6 2" & vbLf &
            "E5BA 880E 1" & vbLf &
            "E5BB 87D2 1" & vbLf &
            "E5BC 8811 1" & vbLf &
            "E5BD 8816 1" & vbLf &
            "E5BE 8815 1" & vbLf &
            "E5BF 8822 1" & vbLf &
            "E5C0 8821 1" & vbLf &
            "E5C1 8831 1" & vbLf &
            "E5C2 8836 1" & vbLf &
            "E5C3 8839 1" & vbLf &
            "E5C4 8827 1" & vbLf &
            "E5C5 883B 1" & vbLf &
            "E5C6 8844 1" & vbLf &
            "E5C7 8842 1" & vbLf &
            "E5C8 8852 1" & vbLf &
            "E5C9 8859 1" & vbLf &
            "E5CA 885E 1" & vbLf &
            "E5CB 8862 1" & vbLf &
            "E5CC 886B 1" & vbLf &
            "E5CD 8881 1" & vbLf &
            "E5CE 887E 1" & vbLf &
            "E5CF 889E 1" & vbLf &
            "E5D0 8875 1" & vbLf &
            "E5D1 887D 1" & vbLf &
            "E5D2 88B5 1" & vbLf &
            "E5D3 8872 1" & vbLf &
            "E5D4 8882 1" & vbLf &
            "E5D5 8897 1" & vbLf &
            "E5D6 8892 1" & vbLf &
            "E5D7 88AE 1" & vbLf &
            "E5D8 8899 1" & vbLf &
            "E5D9 88A2 1" & vbLf &
            "E5DA 888D 1" & vbLf &
            "E5DB 88A4 1" & vbLf &
            "E5DC 88B0 1" & vbLf &
            "E5DD 88BF 1" & vbLf &
            "E5DE 88B1 1" & vbLf &
            "E5DF 88C3 2" & vbLf &
            "E5E1 88D4 1" & vbLf &
            "E5E2 88D8 2" & vbLf &
            "E5E4 88DD 1" & vbLf &
            "E5E5 88F9 1" & vbLf &
            "E5E6 8902 1" & vbLf &
            "E5E7 88FC 1" & vbLf &
            "E5E8 88F4 1" & vbLf &
            "E5E9 88E8 1" & vbLf &
            "E5EA 88F2 1" & vbLf &
            "E5EB 8904 1" & vbLf &
            "E5EC 890C 1" & vbLf &
            "E5ED 890A 1" & vbLf &
            "E5EE 8913 1" & vbLf &
            "E5EF 8943 1" & vbLf &
            "E5F0 891E 1" & vbLf &
            "E5F1 8925 1" & vbLf &
            "E5F2 892A 2" & vbLf &
            "E5F4 8941 1" & vbLf &
            "E5F5 8944 1" & vbLf &
            "E5F6 893B 1" & vbLf &
            "E5F7 8936 1" & vbLf &
            "E5F8 8938 1" & vbLf &
            "E5F9 894C 1" & vbLf &
            "E5FA 891D 1" & vbLf &
            "E5FB 8960 1" & vbLf &
            "E5FC 895E 1" & vbLf &
            "E640 8966 1" & vbLf &
            "E641 8964 1" & vbLf &
            "E642 896D 1" & vbLf &
            "E643 896A 1" & vbLf &
            "E644 896F 1" & vbLf &
            "E645 8974 1" & vbLf &
            "E646 8977 1" & vbLf &
            "E647 897E 1" & vbLf &
            "E648 8983 1" & vbLf &
            "E649 8988 1" & vbLf &
            "E64A 898A 1" & vbLf &
            "E64B 8993 1" & vbLf &
            "E64C 8998 1" & vbLf &
            "E64D 89A1 1" & vbLf &
            "E64E 89A9 1" & vbLf &
            "E64F 89A6 1" & vbLf &
            "E650 89AC 1" & vbLf &
            "E651 89AF 1" & vbLf &
            "E652 89B2 1" & vbLf &
            "E653 89BA 1" & vbLf &
            "E654 89BD 1" & vbLf &
            "E655 89BF 2" & vbLf &
            "E657 89DA 1" & vbLf &
            "E658 89DC 2" & vbLf &
            "E65A 89E7 1" & vbLf &
            "E65B 89F4 1" & vbLf &
            "E65C 89F8 1" & vbLf &
            "E65D 8A03 1" & vbLf &
            "E65E 8A16 1" & vbLf &
            "E65F 8A10 1" & vbLf &
            "E660 8A0C 1" & vbLf &
            "E661 8A1B 1" & vbLf &
            "E662 8A1D 1" & vbLf &
            "E663 8A25 1" & vbLf &
            "E664 8A36 1" & vbLf &
            "E665 8A41 1" & vbLf &
            "E666 8A5B 1" & vbLf &
            "E667 8A52 1" & vbLf &
            "E668 8A46 1" & vbLf &
            "E669 8A48 1" & vbLf &
            "E66A 8A7C 1" & vbLf &
            "E66B 8A6D 1" & vbLf &
            "E66C 8A6C 1" & vbLf &
            "E66D 8A62 1" & vbLf &
            "E66E 8A85 1" & vbLf &
            "E66F 8A82 1" & vbLf &
            "E670 8A84 1" & vbLf &
            "E671 8AA8 1" & vbLf &
            "E672 8AA1 1" & vbLf &
            "E673 8A91 1" & vbLf &
            "E674 8AA5 2" & vbLf &
            "E676 8A9A 1" & vbLf &
            "E677 8AA3 1" & vbLf &
            "E678 8AC4 1" & vbLf &
            "E679 8ACD 1" & vbLf &
            "E67A 8AC2 1" & vbLf &
            "E67B 8ADA 1" & vbLf &
            "E67C 8AEB 1" & vbLf &
            "E67D 8AF3 1" & vbLf &
            "E67E 8AE7 1" & vbLf &
            "E680 8AE4 1" & vbLf &
            "E681 8AF1 1" & vbLf &
            "E682 8B14 1" & vbLf &
            "E683 8AE0 1" & vbLf &
            "E684 8AE2 1" & vbLf &
            "E685 8AF7 1" & vbLf &
            "E686 8ADE 1" & vbLf &
            "E687 8ADB 1" & vbLf &
            "E688 8B0C 1" & vbLf &
            "E689 8B07 1" & vbLf &
            "E68A 8B1A 1" & vbLf &
            "E68B 8AE1 1" & vbLf &
            "E68C 8B16 1" & vbLf &
            "E68D 8B10 1" & vbLf &
            "E68E 8B17 1" & vbLf &
            "E68F 8B20 1" & vbLf &
            "E690 8B33 1" & vbLf &
            "E691 97AB 1" & vbLf &
            "E692 8B26 1" & vbLf &
            "E693 8B2B 1" & vbLf &
            "E694 8B3E 1" & vbLf &
            "E695 8B28 1" & vbLf &
            "E696 8B41 1" & vbLf &
            "E697 8B4C 1" & vbLf &
            "E698 8B4F 1" & vbLf &
            "E699 8B4E 1" & vbLf &
            "E69A 8B49 1" & vbLf &
            "E69B 8B56 1" & vbLf &
            "E69C 8B5B 1" & vbLf &
            "E69D 8B5A 1" & vbLf &
            "E69E 8B6B 1" & vbLf &
            "E69F 8B5F 1" & vbLf &
            "E6A0 8B6C 1" & vbLf &
            "E6A1 8B6F 1" & vbLf &
            "E6A2 8B74 1" & vbLf &
            "E6A3 8B7D 1" & vbLf &
            "E6A4 8B80 1" & vbLf &
            "E6A5 8B8C 1" & vbLf &
            "E6A6 8B8E 1" & vbLf &
            "E6A7 8B92 2" & vbLf &
            "E6A9 8B96 1" & vbLf &
            "E6AA 8B99 2" & vbLf &
            "E6AC 8C3A 1" & vbLf &
            "E6AD 8C41 1" & vbLf &
            "E6AE 8C3F 1" & vbLf &
            "E6AF 8C48 1" & vbLf &
            "E6B0 8C4C 1" & vbLf &
            "E6B1 8C4E 1" & vbLf &
            "E6B2 8C50 1" & vbLf &
            "E6B3 8C55 1" & vbLf &
            "E6B4 8C62 1" & vbLf &
            "E6B5 8C6C 1" & vbLf &
            "E6B6 8C78 1" & vbLf &
            "E6B7 8C7A 1" & vbLf &
            "E6B8 8C82 1" & vbLf &
            "E6B9 8C89 1" & vbLf &
            "E6BA 8C85 1" & vbLf &
            "E6BB 8C8A 1" & vbLf &
            "E6BC 8C8D 2" & vbLf &
            "E6BE 8C94 1" & vbLf &
            "E6BF 8C7C 1" & vbLf &
            "E6C0 8C98 1" & vbLf &
            "E6C1 621D 1" & vbLf &
            "E6C2 8CAD 1" & vbLf &
            "E6C3 8CAA 1" & vbLf &
            "E6C4 8CBD 1" & vbLf &
            "E6C5 8CB2 2" & vbLf &
            "E6C7 8CAE 1" & vbLf &
            "E6C8 8CB6 1" & vbLf &
            "E6C9 8CC8 1" & vbLf &
            "E6CA 8CC1 1" & vbLf,
            "E6CB 8CE4 1" & vbLf &
            "E6CC 8CE3 1" & vbLf &
            "E6CD 8CDA 1" & vbLf &
            "E6CE 8CFD 1" & vbLf &
            "E6CF 8CFA 2" & vbLf &
            "E6D1 8D04 2" & vbLf &
            "E6D3 8D0A 1" & vbLf &
            "E6D4 8D07 1" & vbLf &
            "E6D5 8D0F 1" & vbLf &
            "E6D6 8D0D 1" & vbLf &
            "E6D7 8D10 1" & vbLf &
            "E6D8 9F4E 1" & vbLf &
            "E6D9 8D13 1" & vbLf &
            "E6DA 8CCD 1" & vbLf &
            "E6DB 8D14 1" & vbLf &
            "E6DC 8D16 1" & vbLf &
            "E6DD 8D67 1" & vbLf &
            "E6DE 8D6D 1" & vbLf &
            "E6DF 8D71 1" & vbLf &
            "E6E0 8D73 1" & vbLf &
            "E6E1 8D81 1" & vbLf &
            "E6E2 8D99 1" & vbLf &
            "E6E3 8DC2 1" & vbLf &
            "E6E4 8DBE 1" & vbLf &
            "E6E5 8DBA 1" & vbLf &
            "E6E6 8DCF 1" & vbLf &
            "E6E7 8DDA 1" & vbLf &
            "E6E8 8DD6 1" & vbLf &
            "E6E9 8DCC 1" & vbLf &
            "E6EA 8DDB 1" & vbLf &
            "E6EB 8DCB 1" & vbLf &
            "E6EC 8DEA 2" & vbLf &
            "E6EE 8DDF 1" & vbLf &
            "E6EF 8DE3 1" & vbLf &
            "E6F0 8DFC 1" & vbLf &
            "E6F1 8E08 2" & vbLf &
            "E6F3 8DFF 1" & vbLf &
            "E6F4 8E1D 2" & vbLf &
            "E6F6 8E10 1" & vbLf &
            "E6F7 8E1F 1" & vbLf &
            "E6F8 8E42 1" & vbLf &
            "E6F9 8E35 1" & vbLf &
            "E6FA 8E30 1" & vbLf &
            "E6FB 8E34 1" & vbLf &
            "E6FC 8E4A 1" & vbLf &
            "E740 8E47 1" & vbLf &
            "E741 8E49 1" & vbLf &
            "E742 8E4C 1" & vbLf &
            "E743 8E50 1" & vbLf &
            "E744 8E48 1" & vbLf &
            "E745 8E59 1" & vbLf &
            "E746 8E64 1" & vbLf &
            "E747 8E60 1" & vbLf &
            "E748 8E2A 1" & vbLf &
            "E749 8E63 1" & vbLf &
            "E74A 8E55 1" & vbLf &
            "E74B 8E76 1" & vbLf &
            "E74C 8E72 1" & vbLf &
            "E74D 8E7C 1" & vbLf &
            "E74E 8E81 1" & vbLf &
            "E74F 8E87 1" & vbLf &
            "E750 8E85 1" & vbLf &
            "E751 8E84 1" & vbLf &
            "E752 8E8B 1" & vbLf &
            "E753 8E8A 1" & vbLf &
            "E754 8E93 1" & vbLf &
            "E755 8E91 1" & vbLf &
            "E756 8E94 1" & vbLf &
            "E757 8E99 1" & vbLf &
            "E758 8EAA 1" & vbLf &
            "E759 8EA1 1" & vbLf &
            "E75A 8EAC 1" & vbLf &
            "E75B 8EB0 1" & vbLf &
            "E75C 8EC6 1" & vbLf &
            "E75D 8EB1 1" & vbLf &
            "E75E 8EBE 1" & vbLf &
            "E75F 8EC5 1" & vbLf &
            "E760 8EC8 1" & vbLf &
            "E761 8ECB 1" & vbLf &
            "E762 8EDB 1" & vbLf &
            "E763 8EE3 1" & vbLf &
            "E764 8EFC 1" & vbLf &
            "E765 8EFB 1" & vbLf &
            "E766 8EEB 1" & vbLf &
            "E767 8EFE 1" & vbLf &
            "E768 8F0A 1" & vbLf &
            "E769 8F05 1" & vbLf &
            "E76A 8F15 1" & vbLf &
            "E76B 8F12 1" & vbLf &
            "E76C 8F19 1" & vbLf &
            "E76D 8F13 1" & vbLf &
            "E76E 8F1C 1" & vbLf &
            "E76F 8F1F 1" & vbLf &
            "E770 8F1B 1" & vbLf &
            "E771 8F0C 1" & vbLf &
            "E772 8F26 1" & vbLf &
            "E773 8F33 1" & vbLf &
            "E774 8F3B 1" & vbLf &
            "E775 8F39 1" & vbLf &
            "E776 8F45 1" & vbLf &
            "E777 8F42 1" & vbLf &
            "E778 8F3E 1" & vbLf &
            "E779 8F4C 1" & vbLf &
            "E77A 8F49 1" & vbLf &
            "E77B 8F46 1" & vbLf &
            "E77C 8F4E 1" & vbLf &
            "E77D 8F57 1" & vbLf &
            "E77E 8F5C 1" & vbLf &
            "E780 8F62 3" & vbLf &
            "E783 8F9C 1" & vbLf &
            "E784 8F9F 1" & vbLf &
            "E785 8FA3 1" & vbLf &
            "E786 8FAD 1" & vbLf &
            "E787 8FAF 1" & vbLf &
            "E788 8FB7 1" & vbLf &
            "E789 8FDA 1" & vbLf &
            "E78A 8FE5 1" & vbLf &
            "E78B 8FE2 1" & vbLf &
            "E78C 8FEA 1" & vbLf &
            "E78D 8FEF 1" & vbLf &
            "E78E 9087 1" & vbLf &
            "E78F 8FF4 1" & vbLf &
            "E790 9005 1" & vbLf &
            "E791 8FF9 2" & vbLf &
            "E793 9011 1" & vbLf &
            "E794 9015 1" & vbLf &
            "E795 9021 1" & vbLf &
            "E796 900D 1" & vbLf &
            "E797 901E 1" & vbLf &
            "E798 9016 1" & vbLf &
            "E799 900B 1" & vbLf &
            "E79A 9027 1" & vbLf &
            "E79B 9036 1" & vbLf &
            "E79C 9035 1" & vbLf &
            "E79D 9039 1" & vbLf &
            "E79E 8FF8 1" & vbLf &
            "E79F 904F 4" & vbLf &
            "E7A3 900E 1" & vbLf &
            "E7A4 9049 1" & vbLf &
            "E7A5 903E 1" & vbLf &
            "E7A6 9056 1" & vbLf &
            "E7A7 9058 1" & vbLf &
            "E7A8 905E 1" & vbLf &
            "E7A9 9068 1" & vbLf &
            "E7AA 906F 1" & vbLf &
            "E7AB 9076 1" & vbLf &
            "E7AC 96A8 1" & vbLf &
            "E7AD 9072 1" & vbLf &
            "E7AE 9082 1" & vbLf &
            "E7AF 907D 1" & vbLf &
            "E7B0 9081 1" & vbLf &
            "E7B1 9080 1" & vbLf &
            "E7B2 908A 1" & vbLf &
            "E7B3 9089 1" & vbLf &
            "E7B4 908F 1" & vbLf &
            "E7B5 90A8 1" & vbLf &
            "E7B6 90AF 1" & vbLf &
            "E7B7 90B1 1" & vbLf &
            "E7B8 90B5 1" & vbLf &
            "E7B9 90E2 1" & vbLf &
            "E7BA 90E4 1" & vbLf &
            "E7BB 6248 1" & vbLf &
            "E7BC 90DB 1" & vbLf &
            "E7BD 9102 1" & vbLf &
            "E7BE 9112 1" & vbLf &
            "E7BF 9119 1" & vbLf &
            "E7C0 9132 1" & vbLf &
            "E7C1 9130 1" & vbLf &
            "E7C2 914A 1" & vbLf &
            "E7C3 9156 1" & vbLf &
            "E7C4 9158 1" & vbLf &
            "E7C5 9163 1" & vbLf &
            "E7C6 9165 1" & vbLf &
            "E7C7 9169 1" & vbLf &
            "E7C8 9173 1" & vbLf &
            "E7C9 9172 1" & vbLf &
            "E7CA 918B 1" & vbLf &
            "E7CB 9189 1" & vbLf &
            "E7CC 9182 1" & vbLf &
            "E7CD 91A2 1" & vbLf &
            "E7CE 91AB 1" & vbLf &
            "E7CF 91AF 1" & vbLf &
            "E7D0 91AA 1" & vbLf &
            "E7D1 91B5 1" & vbLf &
            "E7D2 91B4 1" & vbLf &
            "E7D3 91BA 1" & vbLf &
            "E7D4 91C0 2" & vbLf &
            "E7D6 91C9 1" & vbLf &
            "E7D7 91CB 1" & vbLf &
            "E7D8 91D0 1" & vbLf &
            "E7D9 91D6 1" & vbLf &
            "E7DA 91DF 1" & vbLf &
            "E7DB 91E1 1" & vbLf &
            "E7DC 91DB 1" & vbLf &
            "E7DD 91FC 1" & vbLf &
            "E7DE 91F5 2" & vbLf &
            "E7E0 921E 1" & vbLf &
            "E7E1 91FF 1" & vbLf &
            "E7E2 9214 1" & vbLf &
            "E7E3 922C 1" & vbLf &
            "E7E4 9215 1" & vbLf &
            "E7E5 9211 1" & vbLf &
            "E7E6 925E 1" & vbLf &
            "E7E7 9257 1" & vbLf &
            "E7E8 9245 1" & vbLf &
            "E7E9 9249 1" & vbLf &
            "E7EA 9264 1" & vbLf &
            "E7EB 9248 1" & vbLf &
            "E7EC 9295 1" & vbLf &
            "E7ED 923F 1" & vbLf &
            "E7EE 924B 1" & vbLf &
            "E7EF 9250 1" & vbLf &
            "E7F0 929C 1" & vbLf &
            "E7F1 9296 1" & vbLf &
            "E7F2 9293 1" & vbLf &
            "E7F3 929B 1" & vbLf &
            "E7F4 925A 1" & vbLf &
            "E7F5 92CF 1" & vbLf &
            "E7F6 92B9 1" & vbLf &
            "E7F7 92B7 1" & vbLf &
            "E7F8 92E9 1" & vbLf &
            "E7F9 930F 1" & vbLf &
            "E7FA 92FA 1" & vbLf &
            "E7FB 9344 1" & vbLf &
            "E7FC 932E 1" & vbLf &
            "E840 9319 1" & vbLf &
            "E841 9322 1" & vbLf &
            "E842 931A 1" & vbLf &
            "E843 9323 1" & vbLf &
            "E844 933A 1" & vbLf &
            "E845 9335 1" & vbLf &
            "E846 933B 1" & vbLf &
            "E847 935C 1" & vbLf &
            "E848 9360 1" & vbLf &
            "E849 937C 1" & vbLf &
            "E84A 936E 1" & vbLf &
            "E84B 9356 1" & vbLf &
            "E84C 93B0 1" & vbLf &
            "E84D 93AC 2" & vbLf &
            "E84F 9394 1" & vbLf &
            "E850 93B9 1" & vbLf &
            "E851 93D6 2" & vbLf &
            "E853 93E8 1" & vbLf &
            "E854 93E5 1" & vbLf &
            "E855 93D8 1" & vbLf &
            "E856 93C3 1" & vbLf &
            "E857 93DD 1" & vbLf &
            "E858 93D0 1" & vbLf &
            "E859 93C8 1" & vbLf &
            "E85A 93E4 1" & vbLf,
            "E85B 941A 1" & vbLf &
            "E85C 9414 1" & vbLf &
            "E85D 9413 1" & vbLf &
            "E85E 9403 1" & vbLf &
            "E85F 9407 1" & vbLf &
            "E860 9410 1" & vbLf &
            "E861 9436 1" & vbLf &
            "E862 942B 1" & vbLf &
            "E863 9435 1" & vbLf &
            "E864 9421 1" & vbLf &
            "E865 943A 1" & vbLf &
            "E866 9441 1" & vbLf &
            "E867 9452 1" & vbLf &
            "E868 9444 1" & vbLf &
            "E869 945B 1" & vbLf &
            "E86A 9460 1" & vbLf &
            "E86B 9462 1" & vbLf &
            "E86C 945E 1" & vbLf &
            "E86D 946A 1" & vbLf &
            "E86E 9229 1" & vbLf &
            "E86F 9470 1" & vbLf &
            "E870 9475 1" & vbLf &
            "E871 9477 1" & vbLf &
            "E872 947D 1" & vbLf &
            "E873 945A 1" & vbLf &
            "E874 947C 1" & vbLf &
            "E875 947E 1" & vbLf &
            "E876 9481 1" & vbLf &
            "E877 947F 1" & vbLf &
            "E878 9582 1" & vbLf &
            "E879 9587 1" & vbLf &
            "E87A 958A 1" & vbLf &
            "E87B 9594 1" & vbLf &
            "E87C 9596 1" & vbLf &
            "E87D 9598 2" & vbLf &
            "E880 95A0 1" & vbLf &
            "E881 95A8 1" & vbLf &
            "E882 95A7 1" & vbLf &
            "E883 95AD 1" & vbLf &
            "E884 95BC 1" & vbLf &
            "E885 95BB 1" & vbLf &
            "E886 95B9 1" & vbLf &
            "E887 95BE 1" & vbLf &
            "E888 95CA 1" & vbLf &
            "E889 6FF6 1" & vbLf &
            "E88A 95C3 1" & vbLf &
            "E88B 95CD 1" & vbLf &
            "E88C 95CC 1" & vbLf &
            "E88D 95D5 1" & vbLf &
            "E88E 95D4 1" & vbLf &
            "E88F 95D6 1" & vbLf &
            "E890 95DC 1" & vbLf &
            "E891 95E1 1" & vbLf &
            "E892 95E5 1" & vbLf &
            "E893 95E2 1" & vbLf &
            "E894 9621 1" & vbLf &
            "E895 9628 1" & vbLf &
            "E896 962E 2" & vbLf &
            "E898 9642 1" & vbLf &
            "E899 964C 1" & vbLf &
            "E89A 964F 1" & vbLf &
            "E89B 964B 1" & vbLf &
            "E89C 9677 1" & vbLf &
            "E89D 965C 1" & vbLf &
            "E89E 965E 1" & vbLf &
            "E89F 965D 1" & vbLf &
            "E8A0 965F 1" & vbLf &
            "E8A1 9666 1" & vbLf &
            "E8A2 9672 1" & vbLf &
            "E8A3 966C 1" & vbLf &
            "E8A4 968D 1" & vbLf &
            "E8A5 9698 1" & vbLf &
            "E8A6 9695 1" & vbLf &
            "E8A7 9697 1" & vbLf &
            "E8A8 96AA 1" & vbLf &
            "E8A9 96A7 1" & vbLf &
            "E8AA 96B1 2" & vbLf &
            "E8AC 96B0 1" & vbLf &
            "E8AD 96B4 1" & vbLf &
            "E8AE 96B6 1" & vbLf &
            "E8AF 96B8 2" & vbLf &
            "E8B1 96CE 1" & vbLf &
            "E8B2 96CB 1" & vbLf &
            "E8B3 96C9 1" & vbLf &
            "E8B4 96CD 1" & vbLf &
            "E8B5 894D 1" & vbLf &
            "E8B6 96DC 1" & vbLf &
            "E8B7 970D 1" & vbLf &
            "E8B8 96D5 1" & vbLf &
            "E8B9 96F9 1" & vbLf &
            "E8BA 9704 1" & vbLf &
            "E8BB 9706 1" & vbLf &
            "E8BC 9708 1" & vbLf &
            "E8BD 9713 1" & vbLf &
            "E8BE 970E 1" & vbLf &
            "E8BF 9711 1" & vbLf &
            "E8C0 970F 1" & vbLf &
            "E8C1 9716 1" & vbLf &
            "E8C2 9719 1" & vbLf &
            "E8C3 9724 1" & vbLf &
            "E8C4 972A 1" & vbLf &
            "E8C5 9730 1" & vbLf &
            "E8C6 9739 1" & vbLf &
            "E8C7 973D 2" & vbLf &
            "E8C9 9744 1" & vbLf &
            "E8CA 9746 1" & vbLf &
            "E8CB 9748 1" & vbLf &
            "E8CC 9742 1" & vbLf &
            "E8CD 9749 1" & vbLf &
            "E8CE 975C 1" & vbLf &
            "E8CF 9760 1" & vbLf &
            "E8D0 9764 1" & vbLf &
            "E8D1 9766 1" & vbLf &
            "E8D2 9768 1" & vbLf &
            "E8D3 52D2 1" & vbLf &
            "E8D4 976B 1" & vbLf &
            "E8D5 9771 1" & vbLf &
            "E8D6 9779 1" & vbLf &
            "E8D7 9785 1" & vbLf &
            "E8D8 977C 1" & vbLf &
            "E8D9 9781 1" & vbLf &
            "E8DA 977A 1" & vbLf &
            "E8DB 9786 1" & vbLf &
            "E8DC 978B 1" & vbLf &
            "E8DD 978F 2" & vbLf &
            "E8DF 979C 1" & vbLf &
            "E8E0 97A8 1" & vbLf &
            "E8E1 97A6 1" & vbLf &
            "E8E2 97A3 1" & vbLf &
            "E8E3 97B3 2" & vbLf &
            "E8E5 97C3 1" & vbLf &
            "E8E6 97C6 1" & vbLf &
            "E8E7 97C8 1" & vbLf &
            "E8E8 97CB 1" & vbLf &
            "E8E9 97DC 1" & vbLf &
            "E8EA 97ED 1" & vbLf &
            "E8EB 9F4F 1" & vbLf &
            "E8EC 97F2 1" & vbLf &
            "E8ED 7ADF 1" & vbLf &
            "E8EE 97F6 1" & vbLf &
            "E8EF 97F5 1" & vbLf &
            "E8F0 980F 1" & vbLf &
            "E8F1 980C 1" & vbLf &
            "E8F2 9838 1" & vbLf &
            "E8F3 9824 1" & vbLf &
            "E8F4 9821 1" & vbLf &
            "E8F5 9837 1" & vbLf &
            "E8F6 983D 1" & vbLf &
            "E8F7 9846 1" & vbLf &
            "E8F8 984F 1" & vbLf &
            "E8F9 984B 1" & vbLf &
            "E8FA 986B 1" & vbLf &
            "E8FB 986F 2" & vbLf &
            "E940 9871 1" & vbLf &
            "E941 9874 1" & vbLf &
            "E942 9873 1" & vbLf &
            "E943 98AA 1" & vbLf &
            "E944 98AF 1" & vbLf &
            "E945 98B1 1" & vbLf &
            "E946 98B6 1" & vbLf &
            "E947 98C4 1" & vbLf &
            "E948 98C3 1" & vbLf &
            "E949 98C6 1" & vbLf &
            "E94A 98E9 1" & vbLf &
            "E94B 98EB 1" & vbLf &
            "E94C 9903 1" & vbLf &
            "E94D 9909 1" & vbLf &
            "E94E 9912 1" & vbLf &
            "E94F 9914 1" & vbLf &
            "E950 9918 1" & vbLf &
            "E951 9921 1" & vbLf &
            "E952 991D 2" & vbLf &
            "E954 9924 1" & vbLf &
            "E955 9920 1" & vbLf &
            "E956 992C 1" & vbLf &
            "E957 992E 1" & vbLf &
            "E958 993D 2" & vbLf &
            "E95A 9942 1" & vbLf &
            "E95B 9949 1" & vbLf &
            "E95C 9945 1" & vbLf &
            "E95D 9950 1" & vbLf &
            "E95E 994B 1" & vbLf &
            "E95F 9951 2" & vbLf &
            "E961 994C 1" & vbLf &
            "E962 9955 1" & vbLf &
            "E963 9997 2" & vbLf &
            "E965 99A5 1" & vbLf &
            "E966 99AD 2" & vbLf &
            "E968 99BC 1" & vbLf &
            "E969 99DF 1" & vbLf &
            "E96A 99DB 1" & vbLf &
            "E96B 99DD 1" & vbLf &
            "E96C 99D8 1" & vbLf &
            "E96D 99D1 1" & vbLf &
            "E96E 99ED 2" & vbLf &
            "E970 99F1 2" & vbLf &
            "E972 99FB 1" & vbLf &
            "E973 99F8 1" & vbLf &
            "E974 9A01 1" & vbLf &
            "E975 9A0F 1" & vbLf &
            "E976 9A05 1" & vbLf &
            "E977 99E2 1" & vbLf &
            "E978 9A19 1" & vbLf &
            "E979 9A2B 1" & vbLf &
            "E97A 9A37 1" & vbLf &
            "E97B 9A45 1" & vbLf &
            "E97C 9A42 1" & vbLf &
            "E97D 9A40 1" & vbLf &
            "E97E 9A43 1" & vbLf &
            "E980 9A3E 1" & vbLf &
            "E981 9A55 1" & vbLf &
            "E982 9A4D 1" & vbLf &
            "E983 9A5B 1" & vbLf &
            "E984 9A57 1" & vbLf &
            "E985 9A5F 1" & vbLf &
            "E986 9A62 1" & vbLf &
            "E987 9A65 1" & vbLf &
            "E988 9A64 1" & vbLf &
            "E989 9A69 1" & vbLf &
            "E98A 9A6B 1" & vbLf &
            "E98B 9A6A 1" & vbLf &
            "E98C 9AAD 1" & vbLf &
            "E98D 9AB0 1" & vbLf &
            "E98E 9ABC 1" & vbLf &
            "E98F 9AC0 1" & vbLf &
            "E990 9ACF 1" & vbLf &
            "E991 9AD1 1" & vbLf &
            "E992 9AD3 2" & vbLf &
            "E994 9ADE 2" & vbLf &
            "E996 9AE2 2" & vbLf &
            "E998 9AE6 1" & vbLf &
            "E999 9AEF 1" & vbLf &
            "E99A 9AEB 1" & vbLf &
            "E99B 9AEE 1" & vbLf &
            "E99C 9AF4 1" & vbLf &
            "E99D 9AF1 1" & vbLf &
            "E99E 9AF7 1" & vbLf &
            "E99F 9AFB 1" & vbLf &
            "E9A0 9B06 1" & vbLf &
            "E9A1 9B18 1" & vbLf &
            "E9A2 9B1A 1" & vbLf &
            "E9A3 9B1F 1" & vbLf &
            "E9A4 9B22 2" & vbLf &
            "E9A6 9B25 1" & vbLf &
            "E9A7 9B27 4" & vbLf &
            "E9AB 9B2E 2" & vbLf &
            "E9AD 9B32 1" & vbLf &
            "E9AE 9B44 1" & vbLf &
            "E9AF 9B43 1" & vbLf &
            "E9B0 9B4F 1" & vbLf,
            "E9B1 9B4D 2" & vbLf &
            "E9B3 9B51 1" & vbLf &
            "E9B4 9B58 1" & vbLf &
            "E9B5 9B74 1" & vbLf &
            "E9B6 9B93 1" & vbLf &
            "E9B7 9B83 1" & vbLf &
            "E9B8 9B91 1" & vbLf &
            "E9B9 9B96 2" & vbLf &
            "E9BB 9B9F 2" & vbLf &
            "E9BD 9BA8 1" & vbLf &
            "E9BE 9BB4 1" & vbLf &
            "E9BF 9BC0 1" & vbLf &
            "E9C0 9BCA 1" & vbLf &
            "E9C1 9BB9 1" & vbLf &
            "E9C2 9BC6 1" & vbLf &
            "E9C3 9BCF 1" & vbLf &
            "E9C4 9BD1 2" & vbLf &
            "E9C6 9BE3 1" & vbLf &
            "E9C7 9BE2 1" & vbLf &
            "E9C8 9BE4 1" & vbLf &
            "E9C9 9BD4 1" & vbLf &
            "E9CA 9BE1 1" & vbLf &
            "E9CB 9C3A 1" & vbLf &
            "E9CC 9BF2 1" & vbLf &
            "E9CD 9BF1 1" & vbLf &
            "E9CE 9BF0 1" & vbLf &
            "E9CF 9C15 1" & vbLf &
            "E9D0 9C14 1" & vbLf &
            "E9D1 9C09 1" & vbLf &
            "E9D2 9C13 1" & vbLf &
            "E9D3 9C0C 1" & vbLf &
            "E9D4 9C06 1" & vbLf &
            "E9D5 9C08 1" & vbLf &
            "E9D6 9C12 1" & vbLf &
            "E9D7 9C0A 1" & vbLf &
            "E9D8 9C04 1" & vbLf &
            "E9D9 9C2E 1" & vbLf &
            "E9DA 9C1B 1" & vbLf &
            "E9DB 9C25 1" & vbLf &
            "E9DC 9C24 1" & vbLf &
            "E9DD 9C21 1" & vbLf &
            "E9DE 9C30 1" & vbLf &
            "E9DF 9C47 1" & vbLf &
            "E9E0 9C32 1" & vbLf &
            "E9E1 9C46 1" & vbLf &
            "E9E2 9C3E 1" & vbLf &
            "E9E3 9C5A 1" & vbLf &
            "E9E4 9C60 1" & vbLf &
            "E9E5 9C67 1" & vbLf &
            "E9E6 9C76 1" & vbLf &
            "E9E7 9C78 1" & vbLf &
            "E9E8 9CE7 1" & vbLf &
            "E9E9 9CEC 1" & vbLf &
            "E9EA 9CF0 1" & vbLf &
            "E9EB 9D09 1" & vbLf &
            "E9EC 9D08 1" & vbLf &
            "E9ED 9CEB 1" & vbLf &
            "E9EE 9D03 1" & vbLf &
            "E9EF 9D06 1" & vbLf &
            "E9F0 9D2A 1" & vbLf &
            "E9F1 9D26 1" & vbLf &
            "E9F2 9DAF 1" & vbLf &
            "E9F3 9D23 1" & vbLf &
            "E9F4 9D1F 1" & vbLf &
            "E9F5 9D44 1" & vbLf &
            "E9F6 9D15 1" & vbLf &
            "E9F7 9D12 1" & vbLf &
            "E9F8 9D41 1" & vbLf &
            "E9F9 9D3F 1" & vbLf &
            "E9FA 9D3E 1" & vbLf &
            "E9FB 9D46 1" & vbLf &
            "E9FC 9D48 1" & vbLf &
            "EA40 9D5D 2" & vbLf &
            "EA42 9D64 1" & vbLf &
            "EA43 9D51 1" & vbLf &
            "EA44 9D50 1" & vbLf &
            "EA45 9D59 1" & vbLf &
            "EA46 9D72 1" & vbLf &
            "EA47 9D89 1" & vbLf &
            "EA48 9D87 1" & vbLf &
            "EA49 9DAB 1" & vbLf &
            "EA4A 9D6F 1" & vbLf &
            "EA4B 9D7A 1" & vbLf &
            "EA4C 9D9A 1" & vbLf &
            "EA4D 9DA4 1" & vbLf &
            "EA4E 9DA9 1" & vbLf &
            "EA4F 9DB2 1" & vbLf &
            "EA50 9DC4 1" & vbLf &
            "EA51 9DC1 1" & vbLf &
            "EA52 9DBB 1" & vbLf &
            "EA53 9DB8 1" & vbLf &
            "EA54 9DBA 1" & vbLf &
            "EA55 9DC6 1" & vbLf &
            "EA56 9DCF 1" & vbLf &
            "EA57 9DC2 1" & vbLf &
            "EA58 9DD9 1" & vbLf &
            "EA59 9DD3 1" & vbLf &
            "EA5A 9DF8 1" & vbLf &
            "EA5B 9DE6 1" & vbLf &
            "EA5C 9DED 1" & vbLf &
            "EA5D 9DEF 1" & vbLf &
            "EA5E 9DFD 1" & vbLf &
            "EA5F 9E1A 2" & vbLf &
            "EA61 9E1E 1" & vbLf &
            "EA62 9E75 1" & vbLf &
            "EA63 9E79 1" & vbLf &
            "EA64 9E7D 1" & vbLf &
            "EA65 9E81 1" & vbLf &
            "EA66 9E88 1" & vbLf &
            "EA67 9E8B 2" & vbLf &
            "EA69 9E92 1" & vbLf &
            "EA6A 9E95 1" & vbLf &
            "EA6B 9E91 1" & vbLf &
            "EA6C 9E9D 1" & vbLf &
            "EA6D 9EA5 1" & vbLf &
            "EA6E 9EA9 1" & vbLf &
            "EA6F 9EB8 1" & vbLf &
            "EA70 9EAA 1" & vbLf &
            "EA71 9EAD 1" & vbLf &
            "EA72 9761 1" & vbLf &
            "EA73 9ECC 1" & vbLf &
            "EA74 9ECE 3" & vbLf &
            "EA77 9ED4 1" & vbLf &
            "EA78 9EDC 1" & vbLf &
            "EA79 9EDE 1" & vbLf &
            "EA7A 9EDD 1" & vbLf &
            "EA7B 9EE0 1" & vbLf &
            "EA7C 9EE5 1" & vbLf &
            "EA7D 9EE8 1" & vbLf &
            "EA7E 9EEF 1" & vbLf &
            "EA80 9EF4 1" & vbLf &
            "EA81 9EF6 2" & vbLf &
            "EA83 9EF9 1" & vbLf &
            "EA84 9EFB 3" & vbLf &
            "EA87 9F07 2" & vbLf &
            "EA89 76B7 1" & vbLf &
            "EA8A 9F15 1" & vbLf &
            "EA8B 9F21 1" & vbLf &
            "EA8C 9F2C 1" & vbLf &
            "EA8D 9F3E 1" & vbLf &
            "EA8E 9F4A 1" & vbLf &
            "EA8F 9F52 1" & vbLf &
            "EA90 9F54 1" & vbLf &
            "EA91 9F63 1" & vbLf &
            "EA92 9F5F 3" & vbLf &
            "EA95 9F66 2" & vbLf &
            "EA97 9F6C 1" & vbLf &
            "EA98 9F6A 1" & vbLf &
            "EA99 9F77 1" & vbLf &
            "EA9A 9F72 1" & vbLf &
            "EA9B 9F76 1" & vbLf &
            "EA9C 9F95 1" & vbLf &
            "EA9D 9F9C 1" & vbLf &
            "EA9E 9FA0 1" & vbLf &
            "EA9F 582F 1" & vbLf &
            "EAA0 69C7 1" & vbLf &
            "EAA1 9059 1" & vbLf &
            "EAA2 7464 1" & vbLf &
            "EAA3 51DC 1" & vbLf &
            "EAA4 7199 1" & vbLf &
            "ED40 7E8A 1" & vbLf &
            "ED41 891C 1" & vbLf &
            "ED42 9348 1" & vbLf &
            "ED43 9288 1" & vbLf &
            "ED44 84DC 1" & vbLf &
            "ED45 4FC9 1" & vbLf &
            "ED46 70BB 1" & vbLf &
            "ED47 6631 1" & vbLf &
            "ED48 68C8 1" & vbLf &
            "ED49 92F9 1" & vbLf &
            "ED4A 66FB 1" & vbLf &
            "ED4B 5F45 1" & vbLf &
            "ED4C 4E28 1" & vbLf &
            "ED4D 4EE1 1" & vbLf &
            "ED4E 4EFC 1" & vbLf &
            "ED4F 4F00 1" & vbLf &
            "ED50 4F03 1" & vbLf &
            "ED51 4F39 1" & vbLf &
            "ED52 4F56 1" & vbLf &
            "ED53 4F92 1" & vbLf &
            "ED54 4F8A 1" & vbLf &
            "ED55 4F9A 1" & vbLf &
            "ED56 4F94 1" & vbLf &
            "ED57 4FCD 1" & vbLf &
            "ED58 5040 1" & vbLf &
            "ED59 5022 1" & vbLf &
            "ED5A 4FFF 1" & vbLf &
            "ED5B 501E 1" & vbLf &
            "ED5C 5046 1" & vbLf &
            "ED5D 5070 1" & vbLf &
            "ED5E 5042 1" & vbLf &
            "ED5F 5094 1" & vbLf &
            "ED60 50F4 1" & vbLf &
            "ED61 50D8 1" & vbLf &
            "ED62 514A 1" & vbLf &
            "ED63 5164 1" & vbLf &
            "ED64 519D 1" & vbLf &
            "ED65 51BE 1" & vbLf &
            "ED66 51EC 1" & vbLf &
            "ED67 5215 1" & vbLf &
            "ED68 529C 1" & vbLf &
            "ED69 52A6 1" & vbLf &
            "ED6A 52C0 1" & vbLf &
            "ED6B 52DB 1" & vbLf &
            "ED6C 5300 1" & vbLf &
            "ED6D 5307 1" & vbLf &
            "ED6E 5324 1" & vbLf &
            "ED6F 5372 1" & vbLf &
            "ED70 5393 1" & vbLf &
            "ED71 53B2 1" & vbLf &
            "ED72 53DD 1" & vbLf &
            "ED73 FA0E 1" & vbLf &
            "ED74 549C 1" & vbLf &
            "ED75 548A 1" & vbLf &
            "ED76 54A9 1" & vbLf &
            "ED77 54FF 1" & vbLf &
            "ED78 5586 1" & vbLf &
            "ED79 5759 1" & vbLf &
            "ED7A 5765 1" & vbLf &
            "ED7B 57AC 1" & vbLf &
            "ED7C 57C8 1" & vbLf &
            "ED7D 57C7 1" & vbLf &
            "ED7E FA0F 1" & vbLf &
            "ED80 FA10 1" & vbLf &
            "ED81 589E 1" & vbLf &
            "ED82 58B2 1" & vbLf &
            "ED83 590B 1" & vbLf &
            "ED84 5953 1" & vbLf &
            "ED85 595B 1" & vbLf &
            "ED86 595D 1" & vbLf &
            "ED87 5963 1" & vbLf &
            "ED88 59A4 1" & vbLf &
            "ED89 59BA 1" & vbLf &
            "ED8A 5B56 1" & vbLf &
            "ED8B 5BC0 1" & vbLf &
            "ED8C 752F 1" & vbLf &
            "ED8D 5BD8 1" & vbLf &
            "ED8E 5BEC 1" & vbLf &
            "ED8F 5C1E 1" & vbLf &
            "ED90 5CA6 1" & vbLf &
            "ED91 5CBA 1" & vbLf &
            "ED92 5CF5 1" & vbLf &
            "ED93 5D27 1" & vbLf &
            "ED94 5D53 1" & vbLf &
            "ED95 FA11 1" & vbLf &
            "ED96 5D42 1" & vbLf &
            "ED97 5D6D 1" & vbLf &
            "ED98 5DB8 2" & vbLf &
            "ED9A 5DD0 1" & vbLf &
            "ED9B 5F21 1" & vbLf,
            "ED9C 5F34 1" & vbLf &
            "ED9D 5F67 1" & vbLf &
            "ED9E 5FB7 1" & vbLf &
            "ED9F 5FDE 1" & vbLf &
            "EDA0 605D 1" & vbLf &
            "EDA1 6085 1" & vbLf &
            "EDA2 608A 1" & vbLf &
            "EDA3 60DE 1" & vbLf &
            "EDA4 60D5 1" & vbLf &
            "EDA5 6120 1" & vbLf &
            "EDA6 60F2 1" & vbLf &
            "EDA7 6111 1" & vbLf &
            "EDA8 6137 1" & vbLf &
            "EDA9 6130 1" & vbLf &
            "EDAA 6198 1" & vbLf &
            "EDAB 6213 1" & vbLf &
            "EDAC 62A6 1" & vbLf &
            "EDAD 63F5 1" & vbLf &
            "EDAE 6460 1" & vbLf &
            "EDAF 649D 1" & vbLf &
            "EDB0 64CE 1" & vbLf &
            "EDB1 654E 1" & vbLf &
            "EDB2 6600 1" & vbLf &
            "EDB3 6615 1" & vbLf &
            "EDB4 663B 1" & vbLf &
            "EDB5 6609 1" & vbLf &
            "EDB6 662E 1" & vbLf &
            "EDB7 661E 1" & vbLf &
            "EDB8 6624 1" & vbLf &
            "EDB9 6665 1" & vbLf &
            "EDBA 6657 1" & vbLf &
            "EDBB 6659 1" & vbLf &
            "EDBC FA12 1" & vbLf &
            "EDBD 6673 1" & vbLf &
            "EDBE 6699 1" & vbLf &
            "EDBF 66A0 1" & vbLf &
            "EDC0 66B2 1" & vbLf &
            "EDC1 66BF 1" & vbLf &
            "EDC2 66FA 1" & vbLf &
            "EDC3 670E 1" & vbLf &
            "EDC4 F929 1" & vbLf &
            "EDC5 6766 1" & vbLf &
            "EDC6 67BB 1" & vbLf &
            "EDC7 6852 1" & vbLf &
            "EDC8 67C0 1" & vbLf &
            "EDC9 6801 1" & vbLf &
            "EDCA 6844 1" & vbLf &
            "EDCB 68CF 1" & vbLf &
            "EDCC FA13 1" & vbLf &
            "EDCD 6968 1" & vbLf &
            "EDCE FA14 1" & vbLf &
            "EDCF 6998 1" & vbLf &
            "EDD0 69E2 1" & vbLf &
            "EDD1 6A30 1" & vbLf &
            "EDD2 6A6B 1" & vbLf &
            "EDD3 6A46 1" & vbLf &
            "EDD4 6A73 1" & vbLf &
            "EDD5 6A7E 1" & vbLf &
            "EDD6 6AE2 1" & vbLf &
            "EDD7 6AE4 1" & vbLf &
            "EDD8 6BD6 1" & vbLf &
            "EDD9 6C3F 1" & vbLf &
            "EDDA 6C5C 1" & vbLf &
            "EDDB 6C86 1" & vbLf &
            "EDDC 6C6F 1" & vbLf &
            "EDDD 6CDA 1" & vbLf &
            "EDDE 6D04 1" & vbLf &
            "EDDF 6D87 1" & vbLf &
            "EDE0 6D6F 1" & vbLf &
            "EDE1 6D96 1" & vbLf &
            "EDE2 6DAC 1" & vbLf &
            "EDE3 6DCF 1" & vbLf &
            "EDE4 6DF8 1" & vbLf &
            "EDE5 6DF2 1" & vbLf &
            "EDE6 6DFC 1" & vbLf &
            "EDE7 6E39 1" & vbLf &
            "EDE8 6E5C 1" & vbLf &
            "EDE9 6E27 1" & vbLf &
            "EDEA 6E3C 1" & vbLf &
            "EDEB 6EBF 1" & vbLf &
            "EDEC 6F88 1" & vbLf &
            "EDED 6FB5 1" & vbLf &
            "EDEE 6FF5 1" & vbLf &
            "EDEF 7005 1" & vbLf &
            "EDF0 7007 1" & vbLf &
            "EDF1 7028 1" & vbLf &
            "EDF2 7085 1" & vbLf &
            "EDF3 70AB 1" & vbLf &
            "EDF4 710F 1" & vbLf &
            "EDF5 7104 1" & vbLf &
            "EDF6 715C 1" & vbLf &
            "EDF7 7146 2" & vbLf &
            "EDF9 FA15 1" & vbLf &
            "EDFA 71C1 1" & vbLf &
            "EDFB 71FE 1" & vbLf &
            "EDFC 72B1 1" & vbLf &
            "EE40 72BE 1" & vbLf &
            "EE41 7324 1" & vbLf &
            "EE42 FA16 1" & vbLf &
            "EE43 7377 1" & vbLf &
            "EE44 73BD 1" & vbLf &
            "EE45 73C9 1" & vbLf &
            "EE46 73D6 1" & vbLf &
            "EE47 73E3 1" & vbLf &
            "EE48 73D2 1" & vbLf &
            "EE49 7407 1" & vbLf &
            "EE4A 73F5 1" & vbLf &
            "EE4B 7426 1" & vbLf &
            "EE4C 742A 1" & vbLf &
            "EE4D 7429 1" & vbLf &
            "EE4E 742E 1" & vbLf &
            "EE4F 7462 1" & vbLf &
            "EE50 7489 1" & vbLf &
            "EE51 749F 1" & vbLf &
            "EE52 7501 1" & vbLf &
            "EE53 756F 1" & vbLf &
            "EE54 7682 1" & vbLf &
            "EE55 769C 1" & vbLf &
            "EE56 769E 1" & vbLf &
            "EE57 769B 1" & vbLf &
            "EE58 76A6 1" & vbLf &
            "EE59 FA17 1" & vbLf &
            "EE5A 7746 1" & vbLf &
            "EE5B 52AF 1" & vbLf &
            "EE5C 7821 1" & vbLf &
            "EE5D 784E 1" & vbLf &
            "EE5E 7864 1" & vbLf &
            "EE5F 787A 1" & vbLf &
            "EE60 7930 1" & vbLf &
            "EE61 FA18 3" & vbLf &
            "EE64 7994 1" & vbLf &
            "EE65 FA1B 1" & vbLf &
            "EE66 799B 1" & vbLf &
            "EE67 7AD1 1" & vbLf &
            "EE68 7AE7 1" & vbLf &
            "EE69 FA1C 1" & vbLf &
            "EE6A 7AEB 1" & vbLf &
            "EE6B 7B9E 1" & vbLf &
            "EE6C FA1D 1" & vbLf &
            "EE6D 7D48 1" & vbLf &
            "EE6E 7D5C 1" & vbLf &
            "EE6F 7DB7 1" & vbLf &
            "EE70 7DA0 1" & vbLf &
            "EE71 7DD6 1" & vbLf &
            "EE72 7E52 1" & vbLf &
            "EE73 7F47 1" & vbLf &
            "EE74 7FA1 1" & vbLf &
            "EE75 FA1E 1" & vbLf &
            "EE76 8301 1" & vbLf &
            "EE77 8362 1" & vbLf &
            "EE78 837F 1" & vbLf &
            "EE79 83C7 1" & vbLf &
            "EE7A 83F6 1" & vbLf &
            "EE7B 8448 1" & vbLf &
            "EE7C 84B4 1" & vbLf &
            "EE7D 8553 1" & vbLf &
            "EE7E 8559 1" & vbLf &
            "EE80 856B 1" & vbLf &
            "EE81 FA1F 1" & vbLf &
            "EE82 85B0 1" & vbLf &
            "EE83 FA20 2" & vbLf &
            "EE85 8807 1" & vbLf &
            "EE86 88F5 1" & vbLf &
            "EE87 8A12 1" & vbLf &
            "EE88 8A37 1" & vbLf &
            "EE89 8A79 1" & vbLf &
            "EE8A 8AA7 1" & vbLf &
            "EE8B 8ABE 1" & vbLf &
            "EE8C 8ADF 1" & vbLf &
            "EE8D FA22 1" & vbLf &
            "EE8E 8AF6 1" & vbLf &
            "EE8F 8B53 1" & vbLf &
            "EE90 8B7F 1" & vbLf &
            "EE91 8CF0 1" & vbLf &
            "EE92 8CF4 1" & vbLf &
            "EE93 8D12 1" & vbLf &
            "EE94 8D76 1" & vbLf &
            "EE95 FA23 1" & vbLf &
            "EE96 8ECF 1" & vbLf &
            "EE97 FA24 2" & vbLf &
            "EE99 9067 1" & vbLf &
            "EE9A 90DE 1" & vbLf &
            "EE9B FA26 1" & vbLf &
            "EE9C 9115 1" & vbLf &
            "EE9D 9127 1" & vbLf &
            "EE9E 91DA 1" & vbLf &
            "EE9F 91D7 1" & vbLf &
            "EEA0 91DE 1" & vbLf &
            "EEA1 91ED 2" & vbLf &
            "EEA3 91E4 2" & vbLf &
            "EEA5 9206 1" & vbLf &
            "EEA6 9210 1" & vbLf &
            "EEA7 920A 1" & vbLf &
            "EEA8 923A 1" & vbLf &
            "EEA9 9240 1" & vbLf &
            "EEAA 923C 1" & vbLf &
            "EEAB 924E 1" & vbLf &
            "EEAC 9259 1" & vbLf &
            "EEAD 9251 1" & vbLf &
            "EEAE 9239 1" & vbLf &
            "EEAF 9267 1" & vbLf &
            "EEB0 92A7 1" & vbLf &
            "EEB1 9277 2" & vbLf &
            "EEB3 92E7 1" & vbLf &
            "EEB4 92D7 1" & vbLf &
            "EEB5 92D9 1" & vbLf &
            "EEB6 92D0 1" & vbLf &
            "EEB7 FA27 1" & vbLf &
            "EEB8 92D5 1" & vbLf &
            "EEB9 92E0 1" & vbLf &
            "EEBA 92D3 1" & vbLf &
            "EEBB 9325 1" & vbLf &
            "EEBC 9321 1" & vbLf &
            "EEBD 92FB 1" & vbLf &
            "EEBE FA28 1" & vbLf &
            "EEBF 931E 1" & vbLf &
            "EEC0 92FF 1" & vbLf &
            "EEC1 931D 1" & vbLf &
            "EEC2 9302 1" & vbLf &
            "EEC3 9370 1" & vbLf &
            "EEC4 9357 1" & vbLf &
            "EEC5 93A4 1" & vbLf &
            "EEC6 93C6 1" & vbLf &
            "EEC7 93DE 1" & vbLf &
            "EEC8 93F8 1" & vbLf &
            "EEC9 9431 1" & vbLf &
            "EECA 9445 1" & vbLf &
            "EECB 9448 1" & vbLf &
            "EECC 9592 1" & vbLf &
            "EECD F9DC 1" & vbLf &
            "EECE FA29 1" & vbLf &
            "EECF 969D 1" & vbLf &
            "EED0 96AF 1" & vbLf &
            "EED1 9733 1" & vbLf &
            "EED2 973B 1" & vbLf &
            "EED3 9743 1" & vbLf &
            "EED4 974D 1" & vbLf &
            "EED5 974F 1" & vbLf &
            "EED6 9751 1" & vbLf &
            "EED7 9755 1" & vbLf &
            "EED8 9857 1" & vbLf &
            "EED9 9865 1" & vbLf &
            "EEDA FA2A 2" & vbLf &
            "EEDC 9927 1" & vbLf &
            "EEDD FA2C 1" & vbLf &
            "EEDE 999E 1" & vbLf &
            "EEDF 9A4E 1" & vbLf &
            "EEE0 9AD9 1" & vbLf &
            "EEE1 9ADC 1" & vbLf &
            "EEE2 9B75 1" & vbLf,
            "EEE3 9B72 1" & vbLf &
            "EEE4 9B8F 1" & vbLf &
            "EEE5 9BB1 1" & vbLf &
            "EEE6 9BBB 1" & vbLf &
            "EEE7 9C00 1" & vbLf &
            "EEE8 9D70 1" & vbLf &
            "EEE9 9D6B 1" & vbLf &
            "EEEA FA2D 1" & vbLf &
            "EEEB 9E19 1" & vbLf &
            "EEEC 9ED1 1" & vbLf &
            "EEEF 2170 10" & vbLf &
            "EEF9 FFE2 1" & vbLf &
            "EEFA FFE4 1" & vbLf &
            "EEFB FF07 1" & vbLf &
            "EEFC FF02 1" & vbLf &
            "F040 E000 63" & vbLf &
            "F080 E03F 125" & vbLf &
            "F140 E0BC 63" & vbLf &
            "F180 E0FB 125" & vbLf &
            "F240 E178 63" & vbLf &
            "F280 E1B7 125" & vbLf &
            "F340 E234 63" & vbLf &
            "F380 E273 125" & vbLf &
            "F440 E2F0 63" & vbLf &
            "F480 E32F 125" & vbLf &
            "F540 E3AC 63" & vbLf &
            "F580 E3EB 125" & vbLf &
            "F640 E468 63" & vbLf &
            "F680 E4A7 125" & vbLf &
            "F740 E524 63" & vbLf &
            "F780 E563 125" & vbLf &
            "F840 E5E0 63" & vbLf &
            "F880 E61F 125" & vbLf &
            "F940 E69C 63" & vbLf &
            "F980 E6DB 125" & vbLf &
            "FA40 2170 10" & vbLf &
            "FA4A 2160 10" & vbLf &
            "FA54 FFE2 1" & vbLf &
            "FA55 FFE4 1" & vbLf &
            "FA56 FF07 1" & vbLf &
            "FA57 FF02 1" & vbLf &
            "FA58 3231 1" & vbLf &
            "FA59 2116 1" & vbLf &
            "FA5A 2121 1" & vbLf &
            "FA5B 2235 1" & vbLf &
            "FA5C 7E8A 1" & vbLf &
            "FA5D 891C 1" & vbLf &
            "FA5E 9348 1" & vbLf &
            "FA5F 9288 1" & vbLf &
            "FA60 84DC 1" & vbLf &
            "FA61 4FC9 1" & vbLf &
            "FA62 70BB 1" & vbLf &
            "FA63 6631 1" & vbLf &
            "FA64 68C8 1" & vbLf &
            "FA65 92F9 1" & vbLf &
            "FA66 66FB 1" & vbLf &
            "FA67 5F45 1" & vbLf &
            "FA68 4E28 1" & vbLf &
            "FA69 4EE1 1" & vbLf &
            "FA6A 4EFC 1" & vbLf &
            "FA6B 4F00 1" & vbLf &
            "FA6C 4F03 1" & vbLf &
            "FA6D 4F39 1" & vbLf &
            "FA6E 4F56 1" & vbLf &
            "FA6F 4F92 1" & vbLf &
            "FA70 4F8A 1" & vbLf &
            "FA71 4F9A 1" & vbLf &
            "FA72 4F94 1" & vbLf &
            "FA73 4FCD 1" & vbLf &
            "FA74 5040 1" & vbLf &
            "FA75 5022 1" & vbLf &
            "FA76 4FFF 1" & vbLf &
            "FA77 501E 1" & vbLf &
            "FA78 5046 1" & vbLf &
            "FA79 5070 1" & vbLf &
            "FA7A 5042 1" & vbLf &
            "FA7B 5094 1" & vbLf &
            "FA7C 50F4 1" & vbLf &
            "FA7D 50D8 1" & vbLf &
            "FA7E 514A 1" & vbLf &
            "FA80 5164 1" & vbLf &
            "FA81 519D 1" & vbLf &
            "FA82 51BE 1" & vbLf &
            "FA83 51EC 1" & vbLf &
            "FA84 5215 1" & vbLf &
            "FA85 529C 1" & vbLf &
            "FA86 52A6 1" & vbLf &
            "FA87 52C0 1" & vbLf &
            "FA88 52DB 1" & vbLf &
            "FA89 5300 1" & vbLf &
            "FA8A 5307 1" & vbLf &
            "FA8B 5324 1" & vbLf &
            "FA8C 5372 1" & vbLf &
            "FA8D 5393 1" & vbLf &
            "FA8E 53B2 1" & vbLf &
            "FA8F 53DD 1" & vbLf &
            "FA90 FA0E 1" & vbLf &
            "FA91 549C 1" & vbLf &
            "FA92 548A 1" & vbLf &
            "FA93 54A9 1" & vbLf &
            "FA94 54FF 1" & vbLf &
            "FA95 5586 1" & vbLf &
            "FA96 5759 1" & vbLf &
            "FA97 5765 1" & vbLf &
            "FA98 57AC 1" & vbLf &
            "FA99 57C8 1" & vbLf &
            "FA9A 57C7 1" & vbLf &
            "FA9B FA0F 2" & vbLf &
            "FA9D 589E 1" & vbLf &
            "FA9E 58B2 1" & vbLf &
            "FA9F 590B 1" & vbLf &
            "FAA0 5953 1" & vbLf &
            "FAA1 595B 1" & vbLf &
            "FAA2 595D 1" & vbLf &
            "FAA3 5963 1" & vbLf &
            "FAA4 59A4 1" & vbLf &
            "FAA5 59BA 1" & vbLf &
            "FAA6 5B56 1" & vbLf &
            "FAA7 5BC0 1" & vbLf &
            "FAA8 752F 1" & vbLf &
            "FAA9 5BD8 1" & vbLf &
            "FAAA 5BEC 1" & vbLf &
            "FAAB 5C1E 1" & vbLf &
            "FAAC 5CA6 1" & vbLf &
            "FAAD 5CBA 1" & vbLf &
            "FAAE 5CF5 1" & vbLf &
            "FAAF 5D27 1" & vbLf &
            "FAB0 5D53 1" & vbLf &
            "FAB1 FA11 1" & vbLf &
            "FAB2 5D42 1" & vbLf &
            "FAB3 5D6D 1" & vbLf &
            "FAB4 5DB8 2" & vbLf &
            "FAB6 5DD0 1" & vbLf &
            "FAB7 5F21 1" & vbLf &
            "FAB8 5F34 1" & vbLf &
            "FAB9 5F67 1" & vbLf &
            "FABA 5FB7 1" & vbLf &
            "FABB 5FDE 1" & vbLf &
            "FABC 605D 1" & vbLf &
            "FABD 6085 1" & vbLf &
            "FABE 608A 1" & vbLf &
            "FABF 60DE 1" & vbLf &
            "FAC0 60D5 1" & vbLf &
            "FAC1 6120 1" & vbLf &
            "FAC2 60F2 1" & vbLf &
            "FAC3 6111 1" & vbLf &
            "FAC4 6137 1" & vbLf &
            "FAC5 6130 1" & vbLf &
            "FAC6 6198 1" & vbLf &
            "FAC7 6213 1" & vbLf &
            "FAC8 62A6 1" & vbLf &
            "FAC9 63F5 1" & vbLf &
            "FACA 6460 1" & vbLf &
            "FACB 649D 1" & vbLf &
            "FACC 64CE 1" & vbLf &
            "FACD 654E 1" & vbLf &
            "FACE 6600 1" & vbLf &
            "FACF 6615 1" & vbLf &
            "FAD0 663B 1" & vbLf &
            "FAD1 6609 1" & vbLf &
            "FAD2 662E 1" & vbLf &
            "FAD3 661E 1" & vbLf &
            "FAD4 6624 1" & vbLf &
            "FAD5 6665 1" & vbLf &
            "FAD6 6657 1" & vbLf &
            "FAD7 6659 1" & vbLf &
            "FAD8 FA12 1" & vbLf &
            "FAD9 6673 1" & vbLf &
            "FADA 6699 1" & vbLf &
            "FADB 66A0 1" & vbLf &
            "FADC 66B2 1" & vbLf &
            "FADD 66BF 1" & vbLf &
            "FADE 66FA 1" & vbLf &
            "FADF 670E 1" & vbLf &
            "FAE0 F929 1" & vbLf &
            "FAE1 6766 1" & vbLf &
            "FAE2 67BB 1" & vbLf &
            "FAE3 6852 1" & vbLf &
            "FAE4 67C0 1" & vbLf &
            "FAE5 6801 1" & vbLf &
            "FAE6 6844 1" & vbLf &
            "FAE7 68CF 1" & vbLf &
            "FAE8 FA13 1" & vbLf &
            "FAE9 6968 1" & vbLf &
            "FAEA FA14 1" & vbLf &
            "FAEB 6998 1" & vbLf &
            "FAEC 69E2 1" & vbLf &
            "FAED 6A30 1" & vbLf &
            "FAEE 6A6B 1" & vbLf &
            "FAEF 6A46 1" & vbLf &
            "FAF0 6A73 1" & vbLf &
            "FAF1 6A7E 1" & vbLf &
            "FAF2 6AE2 1" & vbLf &
            "FAF3 6AE4 1" & vbLf &
            "FAF4 6BD6 1" & vbLf &
            "FAF5 6C3F 1" & vbLf &
            "FAF6 6C5C 1" & vbLf &
            "FAF7 6C86 1" & vbLf &
            "FAF8 6C6F 1" & vbLf &
            "FAF9 6CDA 1" & vbLf &
            "FAFA 6D04 1" & vbLf &
            "FAFB 6D87 1" & vbLf &
            "FAFC 6D6F 1" & vbLf &
            "FB40 6D96 1" & vbLf &
            "FB41 6DAC 1" & vbLf &
            "FB42 6DCF 1" & vbLf &
            "FB43 6DF8 1" & vbLf &
            "FB44 6DF2 1" & vbLf &
            "FB45 6DFC 1" & vbLf &
            "FB46 6E39 1" & vbLf &
            "FB47 6E5C 1" & vbLf &
            "FB48 6E27 1" & vbLf &
            "FB49 6E3C 1" & vbLf &
            "FB4A 6EBF 1" & vbLf &
            "FB4B 6F88 1" & vbLf &
            "FB4C 6FB5 1" & vbLf &
            "FB4D 6FF5 1" & vbLf &
            "FB4E 7005 1" & vbLf &
            "FB4F 7007 1" & vbLf &
            "FB50 7028 1" & vbLf &
            "FB51 7085 1" & vbLf &
            "FB52 70AB 1" & vbLf &
            "FB53 710F 1" & vbLf &
            "FB54 7104 1" & vbLf &
            "FB55 715C 1" & vbLf &
            "FB56 7146 2" & vbLf &
            "FB58 FA15 1" & vbLf &
            "FB59 71C1 1" & vbLf &
            "FB5A 71FE 1" & vbLf &
            "FB5B 72B1 1" & vbLf &
            "FB5C 72BE 1" & vbLf &
            "FB5D 7324 1" & vbLf &
            "FB5E FA16 1" & vbLf &
            "FB5F 7377 1" & vbLf &
            "FB60 73BD 1" & vbLf &
            "FB61 73C9 1" & vbLf &
            "FB62 73D6 1" & vbLf &
            "FB63 73E3 1" & vbLf &
            "FB64 73D2 1" & vbLf &
            "FB65 7407 1" & vbLf &
            "FB66 73F5 1" & vbLf &
            "FB67 7426 1" & vbLf &
            "FB68 742A 1" & vbLf &
            "FB69 7429 1" & vbLf &
            "FB6A 742E 1" & vbLf &
            "FB6B 7462 1" & vbLf &
            "FB6C 7489 1" & vbLf &
            "FB6D 749F 1" & vbLf,
            "FB6E 7501 1" & vbLf &
            "FB6F 756F 1" & vbLf &
            "FB70 7682 1" & vbLf &
            "FB71 769C 1" & vbLf &
            "FB72 769E 1" & vbLf &
            "FB73 769B 1" & vbLf &
            "FB74 76A6 1" & vbLf &
            "FB75 FA17 1" & vbLf &
            "FB76 7746 1" & vbLf &
            "FB77 52AF 1" & vbLf &
            "FB78 7821 1" & vbLf &
            "FB79 784E 1" & vbLf &
            "FB7A 7864 1" & vbLf &
            "FB7B 787A 1" & vbLf &
            "FB7C 7930 1" & vbLf &
            "FB7D FA18 2" & vbLf &
            "FB80 FA1A 1" & vbLf &
            "FB81 7994 1" & vbLf &
            "FB82 FA1B 1" & vbLf &
            "FB83 799B 1" & vbLf &
            "FB84 7AD1 1" & vbLf &
            "FB85 7AE7 1" & vbLf &
            "FB86 FA1C 1" & vbLf &
            "FB87 7AEB 1" & vbLf &
            "FB88 7B9E 1" & vbLf &
            "FB89 FA1D 1" & vbLf &
            "FB8A 7D48 1" & vbLf &
            "FB8B 7D5C 1" & vbLf &
            "FB8C 7DB7 1" & vbLf &
            "FB8D 7DA0 1" & vbLf &
            "FB8E 7DD6 1" & vbLf &
            "FB8F 7E52 1" & vbLf &
            "FB90 7F47 1" & vbLf &
            "FB91 7FA1 1" & vbLf &
            "FB92 FA1E 1" & vbLf &
            "FB93 8301 1" & vbLf &
            "FB94 8362 1" & vbLf &
            "FB95 837F 1" & vbLf &
            "FB96 83C7 1" & vbLf &
            "FB97 83F6 1" & vbLf &
            "FB98 8448 1" & vbLf &
            "FB99 84B4 1" & vbLf &
            "FB9A 8553 1" & vbLf &
            "FB9B 8559 1" & vbLf &
            "FB9C 856B 1" & vbLf &
            "FB9D FA1F 1" & vbLf &
            "FB9E 85B0 1" & vbLf &
            "FB9F FA20 2" & vbLf &
            "FBA1 8807 1" & vbLf &
            "FBA2 88F5 1" & vbLf &
            "FBA3 8A12 1" & vbLf &
            "FBA4 8A37 1" & vbLf &
            "FBA5 8A79 1" & vbLf &
            "FBA6 8AA7 1" & vbLf &
            "FBA7 8ABE 1" & vbLf &
            "FBA8 8ADF 1" & vbLf &
            "FBA9 FA22 1" & vbLf &
            "FBAA 8AF6 1" & vbLf &
            "FBAB 8B53 1" & vbLf &
            "FBAC 8B7F 1" & vbLf &
            "FBAD 8CF0 1" & vbLf &
            "FBAE 8CF4 1" & vbLf &
            "FBAF 8D12 1" & vbLf &
            "FBB0 8D76 1" & vbLf &
            "FBB1 FA23 1" & vbLf &
            "FBB2 8ECF 1" & vbLf &
            "FBB3 FA24 2" & vbLf &
            "FBB5 9067 1" & vbLf &
            "FBB6 90DE 1" & vbLf &
            "FBB7 FA26 1" & vbLf &
            "FBB8 9115 1" & vbLf &
            "FBB9 9127 1" & vbLf &
            "FBBA 91DA 1" & vbLf &
            "FBBB 91D7 1" & vbLf &
            "FBBC 91DE 1" & vbLf &
            "FBBD 91ED 2" & vbLf &
            "FBBF 91E4 2" & vbLf &
            "FBC1 9206 1" & vbLf &
            "FBC2 9210 1" & vbLf &
            "FBC3 920A 1" & vbLf &
            "FBC4 923A 1" & vbLf &
            "FBC5 9240 1" & vbLf &
            "FBC6 923C 1" & vbLf &
            "FBC7 924E 1" & vbLf &
            "FBC8 9259 1" & vbLf &
            "FBC9 9251 1" & vbLf &
            "FBCA 9239 1" & vbLf &
            "FBCB 9267 1" & vbLf &
            "FBCC 92A7 1" & vbLf &
            "FBCD 9277 2" & vbLf &
            "FBCF 92E7 1" & vbLf &
            "FBD0 92D7 1" & vbLf &
            "FBD1 92D9 1" & vbLf &
            "FBD2 92D0 1" & vbLf &
            "FBD3 FA27 1" & vbLf &
            "FBD4 92D5 1" & vbLf &
            "FBD5 92E0 1" & vbLf &
            "FBD6 92D3 1" & vbLf &
            "FBD7 9325 1" & vbLf &
            "FBD8 9321 1" & vbLf &
            "FBD9 92FB 1" & vbLf &
            "FBDA FA28 1" & vbLf &
            "FBDB 931E 1" & vbLf &
            "FBDC 92FF 1" & vbLf &
            "FBDD 931D 1" & vbLf &
            "FBDE 9302 1" & vbLf &
            "FBDF 9370 1" & vbLf &
            "FBE0 9357 1" & vbLf &
            "FBE1 93A4 1" & vbLf &
            "FBE2 93C6 1" & vbLf &
            "FBE3 93DE 1" & vbLf &
            "FBE4 93F8 1" & vbLf &
            "FBE5 9431 1" & vbLf &
            "FBE6 9445 1" & vbLf &
            "FBE7 9448 1" & vbLf &
            "FBE8 9592 1" & vbLf &
            "FBE9 F9DC 1" & vbLf &
            "FBEA FA29 1" & vbLf &
            "FBEB 969D 1" & vbLf &
            "FBEC 96AF 1" & vbLf &
            "FBED 9733 1" & vbLf &
            "FBEE 973B 1" & vbLf &
            "FBEF 9743 1" & vbLf &
            "FBF0 974D 1" & vbLf &
            "FBF1 974F 1" & vbLf &
            "FBF2 9751 1" & vbLf &
            "FBF3 9755 1" & vbLf &
            "FBF4 9857 1" & vbLf &
            "FBF5 9865 1" & vbLf &
            "FBF6 FA2A 2" & vbLf &
            "FBF8 9927 1" & vbLf &
            "FBF9 FA2C 1" & vbLf &
            "FBFA 999E 1" & vbLf &
            "FBFB 9A4E 1" & vbLf &
            "FBFC 9AD9 1" & vbLf &
            "FC40 9ADC 1" & vbLf &
            "FC41 9B75 1" & vbLf &
            "FC42 9B72 1" & vbLf &
            "FC43 9B8F 1" & vbLf &
            "FC44 9BB1 1" & vbLf &
            "FC45 9BBB 1" & vbLf &
            "FC46 9C00 1" & vbLf &
            "FC47 9D70 1" & vbLf &
            "FC48 9D6B 1" & vbLf &
            "FC49 FA2D 1" & vbLf &
            "FC4A 9E19 1" & vbLf &
            "FC4B 9ED1 1" & vbLf
        }
    End Class

    ''' <summary>IBM の EBCDIC（日本語）の変換表（ICU の .ucm 由来。権利表示はこのファイルの先頭）。</summary>
    Friend NotInheritable Class EbcdicData

        Private Sub New()
        End Sub

        ''' <summary>表の本文（data/encoding/ebcdic-ja.txt の全行。つなぎ合わせて読む）</summary>
        Friend Shared ReadOnly Parts As String() = New String() {
            "# IBM EBCDIC（日本語）の変換表（tools/gen_encoding_tables.py が作る。手で編集しない）" & vbLf &
            "# 元: ICU の .ucm（icu4c/source/data/mappings/）。権利表示: data/encoding/LICENSE-ICU-DATA-UNICODE-V3.txt（Unicode License v3）" & vbLf &
            "#   Copyright (C) 2016 and later: Unicode, Inc. and others. / Copyright (C) 1995-2007 International Business Machines Corporation and others." & vbLf &
            "# 1 バイトの行: `バイト(16進2桁) Unicode(16進、2 つ以上は +) 印`。2 バイトの行: `バイト列(16進4桁) Unicode 個数 印`（個数 2 以上は連続）" & vbLf &
            "# 印: 0 往復できる・1 Unicode→EBCDIC だけ・3 EBCDIC→Unicode だけ" & vbLf &
            "# [sbcs N] 英数カナの 1 バイトの表。[dbcs N] 漢字の 2 バイトの表（SO=0E で入り SI=0F で戻る）" & vbLf &
            "# [ccsid N] 使う表: 1 バイト部分と 2 バイト部分。[dbcs 1390] は [dbcs 930] との差だけ（`-XXXX` は 930 にあるが 1390 に無い、他は 1390 の行。同じコードの行は 930 の行を置き換える）" & vbLf &
            "[sbcs 37]" & vbLf &
            "00 0000 0" & vbLf &
            "01 0001 0" & vbLf &
            "02 0002 0" & vbLf &
            "03 0003 0" & vbLf &
            "04 009C 0" & vbLf &
            "05 0009 0" & vbLf &
            "06 0086 0" & vbLf &
            "07 007F 0" & vbLf &
            "08 0097 0" & vbLf &
            "09 008D 0" & vbLf &
            "0A 008E 0" & vbLf &
            "0B 000B 0" & vbLf &
            "0C 000C 0" & vbLf &
            "0D 000D 0" & vbLf &
            "0E 000E 0" & vbLf &
            "0F 000F 0" & vbLf &
            "10 0010 0" & vbLf &
            "11 0011 0" & vbLf &
            "12 0012 0" & vbLf &
            "13 0013 0" & vbLf &
            "14 009D 0" & vbLf &
            "15 0085 0" & vbLf &
            "16 0008 0" & vbLf &
            "17 0087 0" & vbLf &
            "18 0018 0" & vbLf &
            "19 0019 0" & vbLf &
            "1A 0092 0" & vbLf &
            "1B 008F 0" & vbLf &
            "1C 001C 0" & vbLf &
            "1D 001D 0" & vbLf &
            "1E 001E 0" & vbLf &
            "1F 001F 0" & vbLf &
            "20 0080 0" & vbLf &
            "21 0081 0" & vbLf &
            "22 0082 0" & vbLf &
            "23 0083 0" & vbLf &
            "24 0084 0" & vbLf &
            "25 000A 0" & vbLf &
            "26 0017 0" & vbLf &
            "27 001B 0" & vbLf &
            "28 0088 0" & vbLf &
            "29 0089 0" & vbLf &
            "2A 008A 0" & vbLf &
            "2B 008B 0" & vbLf &
            "2C 008C 0" & vbLf &
            "2D 0005 0" & vbLf &
            "2E 0006 0" & vbLf &
            "2F 0007 0" & vbLf &
            "30 0090 0" & vbLf &
            "31 0091 0" & vbLf &
            "32 0016 0" & vbLf &
            "33 0093 0" & vbLf &
            "34 0094 0" & vbLf &
            "35 0095 0" & vbLf &
            "36 0096 0" & vbLf &
            "37 0004 0" & vbLf &
            "38 0098 0" & vbLf &
            "39 0099 0" & vbLf &
            "3A 009A 0" & vbLf &
            "3B 009B 0" & vbLf &
            "3C 0014 0" & vbLf &
            "3D 0015 0" & vbLf &
            "3E 009E 0" & vbLf &
            "3F 001A 0" & vbLf &
            "40 0020 0" & vbLf &
            "41 00A0 0" & vbLf &
            "42 00E2 0" & vbLf &
            "43 00E4 0" & vbLf &
            "44 00E0 0" & vbLf &
            "45 00E1 0" & vbLf &
            "46 00E3 0" & vbLf &
            "47 00E5 0" & vbLf &
            "48 00E7 0" & vbLf &
            "49 00F1 0" & vbLf &
            "4A 00A2 0" & vbLf &
            "4B 002E 0" & vbLf &
            "4B FF0E 1" & vbLf &
            "4C 003C 0" & vbLf &
            "4C FF1C 1" & vbLf &
            "4D 0028 0" & vbLf &
            "4D FF08 1" & vbLf &
            "4E 002B 0" & vbLf &
            "4E FF0B 1" & vbLf &
            "4F 007C 0" & vbLf &
            "4F FF5C 1" & vbLf &
            "50 0026 0" & vbLf &
            "50 FF06 1" & vbLf &
            "51 00E9 0" & vbLf &
            "52 00EA 0" & vbLf &
            "53 00EB 0" & vbLf &
            "54 00E8 0" & vbLf &
            "55 00ED 0" & vbLf &
            "56 00EE 0" & vbLf &
            "57 00EF 0" & vbLf &
            "58 00EC 0" & vbLf &
            "59 00DF 0" & vbLf &
            "5A 0021 0" & vbLf &
            "5A FF01 1" & vbLf &
            "5B 0024 0" & vbLf &
            "5B FF04 1" & vbLf &
            "5C 002A 0" & vbLf &
            "5C FF0A 1" & vbLf &
            "5D 0029 0" & vbLf &
            "5D FF09 1" & vbLf &
            "5E 003B 0" & vbLf &
            "5E FF1B 1" & vbLf &
            "5F 00AC 0" & vbLf &
            "60 002D 0" & vbLf &
            "60 FF0D 1" & vbLf &
            "61 002F 0" & vbLf &
            "61 FF0F 1" & vbLf &
            "62 00C2 0" & vbLf &
            "63 00C4 0" & vbLf &
            "64 00C0 0" & vbLf &
            "65 00C1 0" & vbLf &
            "66 00C3 0" & vbLf &
            "67 00C5 0" & vbLf &
            "68 00C7 0" & vbLf &
            "69 00D1 0" & vbLf &
            "6A 00A6 0" & vbLf &
            "6B 002C 0" & vbLf &
            "6B FF0C 1" & vbLf &
            "6C 0025 0" & vbLf &
            "6C FF05 1" & vbLf &
            "6D 005F 0" & vbLf &
            "6D FF3F 1" & vbLf &
            "6E 003E 0" & vbLf &
            "6E FF1E 1" & vbLf &
            "6F 003F 0" & vbLf &
            "6F FF1F 1" & vbLf &
            "70 00F8 0" & vbLf &
            "71 00C9 0" & vbLf &
            "72 00CA 0" & vbLf &
            "73 00CB 0" & vbLf &
            "74 00C8 0" & vbLf &
            "75 00CD 0" & vbLf &
            "76 00CE 0" & vbLf &
            "77 00CF 0" & vbLf &
            "78 00CC 0" & vbLf &
            "79 0060 0" & vbLf &
            "79 FF40 1" & vbLf &
            "7A 003A 0" & vbLf &
            "7A FF1A 1" & vbLf &
            "7B 0023 0" & vbLf &
            "7B FF03 1" & vbLf &
            "7C 0040 0" & vbLf &
            "7C FF20 1" & vbLf &
            "7D 0027 0" & vbLf &
            "7D FF07 1" & vbLf &
            "7E 003D 0" & vbLf &
            "7E FF1D 1" & vbLf &
            "7F 0022 0" & vbLf &
            "7F FF02 1" & vbLf &
            "80 00D8 0" & vbLf &
            "81 0061 0" & vbLf &
            "81 FF41 1" & vbLf &
            "82 0062 0" & vbLf &
            "82 FF42 1" & vbLf &
            "83 0063 0" & vbLf &
            "83 FF43 1" & vbLf &
            "84 0064 0" & vbLf &
            "84 FF44 1" & vbLf &
            "85 0065 0" & vbLf &
            "85 FF45 1" & vbLf &
            "86 0066 0" & vbLf &
            "86 FF46 1" & vbLf &
            "87 0067 0" & vbLf &
            "87 FF47 1" & vbLf &
            "88 0068 0" & vbLf &
            "88 FF48 1" & vbLf &
            "89 0069 0" & vbLf &
            "89 FF49 1" & vbLf &
            "8A 00AB 0" & vbLf &
            "8B 00BB 0" & vbLf &
            "8C 00F0 0" & vbLf &
            "8D 00FD 0" & vbLf &
            "8E 00FE 0" & vbLf &
            "8F 00B1 0" & vbLf &
            "90 00B0 0" & vbLf &
            "91 006A 0" & vbLf &
            "91 FF4A 1" & vbLf &
            "92 006B 0" & vbLf &
            "92 FF4B 1" & vbLf &
            "93 006C 0" & vbLf &
            "93 FF4C 1" & vbLf &
            "94 006D 0" & vbLf &
            "94 FF4D 1" & vbLf &
            "95 006E 0" & vbLf &
            "95 FF4E 1" & vbLf &
            "96 006F 0" & vbLf &
            "96 FF4F 1" & vbLf &
            "97 0070 0" & vbLf &
            "97 FF50 1" & vbLf &
            "98 0071 0" & vbLf &
            "98 FF51 1" & vbLf &
            "99 0072 0" & vbLf &
            "99 FF52 1" & vbLf &
            "9A 00AA 0" & vbLf &
            "9B 00BA 0" & vbLf &
            "9C 00E6 0" & vbLf &
            "9D 00B8 0" & vbLf &
            "9E 00C6 0" & vbLf &
            "9F 00A4 0" & vbLf &
            "A0 00B5 0" & vbLf &
            "A1 007E 0" & vbLf &
            "A1 FF5E 1" & vbLf &
            "A2 0073 0" & vbLf &
            "A2 FF53 1" & vbLf &
            "A3 0074 0" & vbLf &
            "A3 FF54 1" & vbLf &
            "A4 0075 0" & vbLf &
            "A4 FF55 1" & vbLf &
            "A5 0076 0" & vbLf &
            "A5 FF56 1" & vbLf &
            "A6 0077 0" & vbLf &
            "A6 FF57 1" & vbLf &
            "A7 0078 0" & vbLf &
            "A7 FF58 1" & vbLf &
            "A8 0079 0" & vbLf &
            "A8 FF59 1" & vbLf &
            "A9 007A 0" & vbLf &
            "A9 FF5A 1" & vbLf &
            "AA 00A1 0" & vbLf &
            "AB 00BF 0" & vbLf &
            "AC 00D0 0" & vbLf &
            "AC 0110 1" & vbLf &
            "AD 00DD 0" & vbLf &
            "AE 00DE 0" & vbLf &
            "AF 00AE 0" & vbLf &
            "B0 005E 0" & vbLf &
            "B0 FF3E 1" & vbLf &
            "B1 00A3 0" & vbLf &
            "B2 00A5 0" & vbLf,
            "B3 00B7 0" & vbLf &
            "B4 00A9 0" & vbLf &
            "B5 00A7 0" & vbLf &
            "B6 00B6 0" & vbLf &
            "B7 00BC 0" & vbLf &
            "B8 00BD 0" & vbLf &
            "B9 00BE 0" & vbLf &
            "BA 005B 0" & vbLf &
            "BA FF3B 1" & vbLf &
            "BB 005D 0" & vbLf &
            "BB FF3D 1" & vbLf &
            "BC 00AF 0" & vbLf &
            "BC 203E 1" & vbLf &
            "BD 00A8 0" & vbLf &
            "BE 00B4 0" & vbLf &
            "BF 00D7 0" & vbLf &
            "C0 007B 0" & vbLf &
            "C0 FF5B 1" & vbLf &
            "C1 0041 0" & vbLf &
            "C1 FF21 1" & vbLf &
            "C2 0042 0" & vbLf &
            "C2 FF22 1" & vbLf &
            "C3 0043 0" & vbLf &
            "C3 FF23 1" & vbLf &
            "C4 0044 0" & vbLf &
            "C4 FF24 1" & vbLf &
            "C5 0045 0" & vbLf &
            "C5 FF25 1" & vbLf &
            "C6 0046 0" & vbLf &
            "C6 FF26 1" & vbLf &
            "C7 0047 0" & vbLf &
            "C7 FF27 1" & vbLf &
            "C8 0048 0" & vbLf &
            "C8 FF28 1" & vbLf &
            "C9 0049 0" & vbLf &
            "C9 FF29 1" & vbLf &
            "CA 00AD 0" & vbLf &
            "CB 00F4 0" & vbLf &
            "CC 00F6 0" & vbLf &
            "CD 00F2 0" & vbLf &
            "CE 00F3 0" & vbLf &
            "CF 00F5 0" & vbLf &
            "D0 007D 0" & vbLf &
            "D0 FF5D 1" & vbLf &
            "D1 004A 0" & vbLf &
            "D1 FF2A 1" & vbLf &
            "D2 004B 0" & vbLf &
            "D2 FF2B 1" & vbLf &
            "D3 004C 0" & vbLf &
            "D3 FF2C 1" & vbLf &
            "D4 004D 0" & vbLf &
            "D4 FF2D 1" & vbLf &
            "D5 004E 0" & vbLf &
            "D5 FF2E 1" & vbLf &
            "D6 004F 0" & vbLf &
            "D6 FF2F 1" & vbLf &
            "D7 0050 0" & vbLf &
            "D7 FF30 1" & vbLf &
            "D8 0051 0" & vbLf &
            "D8 FF31 1" & vbLf &
            "D9 0052 0" & vbLf &
            "D9 FF32 1" & vbLf &
            "DA 00B9 0" & vbLf &
            "DB 00FB 0" & vbLf &
            "DC 00FC 0" & vbLf &
            "DD 00F9 0" & vbLf &
            "DE 00FA 0" & vbLf &
            "DF 00FF 0" & vbLf &
            "E0 005C 0" & vbLf &
            "E0 FF3C 1" & vbLf &
            "E1 00F7 0" & vbLf &
            "E2 0053 0" & vbLf &
            "E2 FF33 1" & vbLf &
            "E3 0054 0" & vbLf &
            "E3 FF34 1" & vbLf &
            "E4 0055 0" & vbLf &
            "E4 FF35 1" & vbLf &
            "E5 0056 0" & vbLf &
            "E5 FF36 1" & vbLf &
            "E6 0057 0" & vbLf &
            "E6 FF37 1" & vbLf &
            "E7 0058 0" & vbLf &
            "E7 FF38 1" & vbLf &
            "E8 0059 0" & vbLf &
            "E8 FF39 1" & vbLf &
            "E9 005A 0" & vbLf &
            "E9 FF3A 1" & vbLf &
            "EA 00B2 0" & vbLf &
            "EB 00D4 0" & vbLf &
            "EC 00D6 0" & vbLf &
            "ED 00D2 0" & vbLf &
            "EE 00D3 0" & vbLf &
            "EF 00D5 0" & vbLf &
            "F0 0030 0" & vbLf &
            "F0 FF10 1" & vbLf &
            "F1 0031 0" & vbLf &
            "F1 FF11 1" & vbLf &
            "F2 0032 0" & vbLf &
            "F2 FF12 1" & vbLf &
            "F3 0033 0" & vbLf &
            "F3 FF13 1" & vbLf &
            "F4 0034 0" & vbLf &
            "F4 FF14 1" & vbLf &
            "F5 0035 0" & vbLf &
            "F5 FF15 1" & vbLf &
            "F6 0036 0" & vbLf &
            "F6 FF16 1" & vbLf &
            "F7 0037 0" & vbLf &
            "F7 FF17 1" & vbLf &
            "F8 0038 0" & vbLf &
            "F8 FF18 1" & vbLf &
            "F9 0039 0" & vbLf &
            "F9 FF19 1" & vbLf &
            "FA 00B3 0" & vbLf &
            "FB 00DB 0" & vbLf &
            "FC 00DC 0" & vbLf &
            "FD 00D9 0" & vbLf &
            "FE 00DA 0" & vbLf &
            "FF 009F 0" & vbLf &
            "[sbcs 290]" & vbLf &
            "00 0000 0" & vbLf &
            "01 0001 0" & vbLf &
            "02 0002 0" & vbLf &
            "03 0003 0" & vbLf &
            "04 009C 0" & vbLf &
            "05 0009 0" & vbLf &
            "06 0086 0" & vbLf &
            "07 007F 0" & vbLf &
            "08 0097 0" & vbLf &
            "09 008D 0" & vbLf &
            "0A 008E 0" & vbLf &
            "0B 000B 0" & vbLf &
            "0C 000C 0" & vbLf &
            "0D 000D 0" & vbLf &
            "0E 000E 0" & vbLf &
            "0F 000F 0" & vbLf &
            "10 0010 0" & vbLf &
            "11 0011 0" & vbLf &
            "12 0012 0" & vbLf &
            "13 0013 0" & vbLf &
            "14 009D 0" & vbLf &
            "15 0085 0" & vbLf &
            "16 0008 0" & vbLf &
            "17 0087 0" & vbLf &
            "18 0018 0" & vbLf &
            "19 0019 0" & vbLf &
            "1A 0092 0" & vbLf &
            "1B 008F 0" & vbLf &
            "1C 001C 0" & vbLf &
            "1D 001D 0" & vbLf &
            "1E 001E 0" & vbLf &
            "1F 001F 0" & vbLf &
            "20 0080 0" & vbLf &
            "21 0081 0" & vbLf &
            "22 0082 0" & vbLf &
            "23 0083 0" & vbLf &
            "24 0084 0" & vbLf &
            "25 000A 0" & vbLf &
            "26 0017 0" & vbLf &
            "27 001B 0" & vbLf &
            "28 0088 0" & vbLf &
            "29 0089 0" & vbLf &
            "2A 008A 0" & vbLf &
            "2B 008B 0" & vbLf &
            "2C 008C 0" & vbLf &
            "2D 0005 0" & vbLf &
            "2E 0006 0" & vbLf &
            "2F 0007 0" & vbLf &
            "30 0090 0" & vbLf &
            "31 0091 0" & vbLf &
            "32 0016 0" & vbLf &
            "33 0093 0" & vbLf &
            "34 0094 0" & vbLf &
            "35 0095 0" & vbLf &
            "36 0096 0" & vbLf &
            "37 0004 0" & vbLf &
            "38 0098 0" & vbLf &
            "39 0099 0" & vbLf &
            "3A 009A 0" & vbLf &
            "3B 009B 0" & vbLf &
            "3C 0014 0" & vbLf &
            "3D 0015 0" & vbLf &
            "3E 009E 0" & vbLf &
            "3F 001A 0" & vbLf &
            "40 0020 0" & vbLf &
            "41 FF61 0" & vbLf &
            "42 FF62 0" & vbLf &
            "43 FF63 0" & vbLf &
            "44 FF64 0" & vbLf &
            "45 FF65 0" & vbLf &
            "46 FF66 0" & vbLf &
            "47 FF67 0" & vbLf &
            "48 FF68 0" & vbLf &
            "49 FF69 0" & vbLf &
            "4A 00A3 0" & vbLf &
            "4B 002E 0" & vbLf &
            "4B FF0E 1" & vbLf &
            "4C 003C 0" & vbLf &
            "4C FF1C 1" & vbLf &
            "4D 0028 0" & vbLf &
            "4D FF08 1" & vbLf &
            "4E 002B 0" & vbLf &
            "4E FF0B 1" & vbLf &
            "4F 007C 0" & vbLf &
            "4F FF5C 1" & vbLf &
            "50 0026 0" & vbLf &
            "50 FF06 1" & vbLf &
            "51 FF6A 0" & vbLf &
            "52 FF6B 0" & vbLf &
            "53 FF6C 0" & vbLf &
            "54 FF6D 0" & vbLf &
            "55 FF6E 0" & vbLf &
            "56 FF6F 0" & vbLf &
            "58 FF70 0" & vbLf &
            "5A 0021 0" & vbLf &
            "5A FF01 1" & vbLf &
            "5B 00A5 0" & vbLf &
            "5C 002A 0" & vbLf &
            "5C FF0A 1" & vbLf &
            "5D 0029 0" & vbLf &
            "5D FF09 1" & vbLf &
            "5E 003B 0" & vbLf &
            "5E FF1B 1" & vbLf &
            "5F 00AC 0" & vbLf &
            "60 002D 0" & vbLf &
            "60 FF0D 1" & vbLf &
            "61 002F 0" & vbLf &
            "61 FF0F 1" & vbLf &
            "62 0061 0" & vbLf &
            "62 FF41 1" & vbLf &
            "63 0062 0" & vbLf &
            "63 FF42 1" & vbLf &
            "64 0063 0" & vbLf &
            "64 FF43 1" & vbLf &
            "65 0064 0" & vbLf &
            "65 FF44 1" & vbLf &
            "66 0065 0" & vbLf &
            "66 FF45 1" & vbLf &
            "67 0066 0" & vbLf &
            "67 FF46 1" & vbLf &
            "68 0067 0" & vbLf &
            "68 FF47 1" & vbLf &
            "69 0068 0" & vbLf &
            "69 FF48 1" & vbLf &
            "6B 002C 0" & vbLf &
            "6B FF0C 1" & vbLf &
            "6C 0025 0" & vbLf &
            "6C FF05 1" & vbLf &
            "6D 005F 0" & vbLf &
            "6D FF3F 1" & vbLf &
            "6E 003E 0" & vbLf &
            "6E FF1E 1" & vbLf &
            "6F 003F 0" & vbLf &
            "6F FF1F 1" & vbLf &
            "70 005B 0" & vbLf &
            "70 FF3B 1" & vbLf &
            "71 0069 0" & vbLf &
            "71 FF49 1" & vbLf &
            "72 006A 0" & vbLf &
            "72 FF4A 1" & vbLf &
            "73 006B 0" & vbLf &
            "73 FF4B 1" & vbLf &
            "74 006C 0" & vbLf &
            "74 FF4C 1" & vbLf &
            "75 006D 0" & vbLf &
            "75 FF4D 1" & vbLf &
            "76 006E 0" & vbLf &
            "76 FF4E 1" & vbLf &
            "77 006F 0" & vbLf &
            "77 FF4F 1" & vbLf &
            "78 0070 0" & vbLf &
            "78 FF50 1" & vbLf &
            "79 0060 0" & vbLf &
            "79 FF40 1" & vbLf &
            "7A 003A 0" & vbLf &
            "7A FF1A 1" & vbLf &
            "7B 0023 0" & vbLf &
            "7B FF03 1" & vbLf &
            "7C 0040 0" & vbLf &
            "7C FF20 1" & vbLf &
            "7D 0027 0" & vbLf &
            "7D FF07 1" & vbLf &
            "7E 003D 0" & vbLf &
            "7E FF1D 1" & vbLf &
            "7F 0022 0" & vbLf &
            "7F FF02 1" & vbLf &
            "80 005D 0" & vbLf &
            "80 FF3D 1" & vbLf &
            "81 FF71 0" & vbLf &
            "82 FF72 0" & vbLf &
            "83 FF73 0" & vbLf &
            "84 FF74 0" & vbLf &
            "85 FF75 0" & vbLf &
            "86 FF76 0" & vbLf &
            "87 FF77 0" & vbLf &
            "88 FF78 0" & vbLf &
            "89 FF79 0" & vbLf &
            "8A FF7A 0" & vbLf &
            "8B 0071 0" & vbLf &
            "8B FF51 1" & vbLf,
            "8C FF7B 0" & vbLf &
            "8D FF7C 0" & vbLf &
            "8E FF7D 0" & vbLf &
            "8F FF7E 0" & vbLf &
            "90 FF7F 0" & vbLf &
            "91 FF80 0" & vbLf &
            "92 FF81 0" & vbLf &
            "93 FF82 0" & vbLf &
            "94 FF83 0" & vbLf &
            "95 FF84 0" & vbLf &
            "96 FF85 0" & vbLf &
            "97 FF86 0" & vbLf &
            "98 FF87 0" & vbLf &
            "99 FF88 0" & vbLf &
            "9A FF89 0" & vbLf &
            "9B 0072 0" & vbLf &
            "9B FF52 1" & vbLf &
            "9D FF8A 0" & vbLf &
            "9E FF8B 0" & vbLf &
            "9F FF8C 0" & vbLf &
            "A0 007E 0" & vbLf &
            "A0 FF5E 1" & vbLf &
            "A1 203E 0" & vbLf &
            "A2 FF8D 0" & vbLf &
            "A3 FF8E 0" & vbLf &
            "A4 FF8F 0" & vbLf &
            "A5 FF90 0" & vbLf &
            "A6 FF91 0" & vbLf &
            "A7 FF92 0" & vbLf &
            "A8 FF93 0" & vbLf &
            "A9 FF94 0" & vbLf &
            "AA FF95 0" & vbLf &
            "AB 0073 0" & vbLf &
            "AB FF53 1" & vbLf &
            "AC FF96 0" & vbLf &
            "AD FF97 0" & vbLf &
            "AE FF98 0" & vbLf &
            "AF FF99 0" & vbLf &
            "B0 005E 0" & vbLf &
            "B0 FF3E 1" & vbLf &
            "B1 00A2 0" & vbLf &
            "B2 005C 0" & vbLf &
            "B2 FF3C 1" & vbLf &
            "B3 0074 0" & vbLf &
            "B3 FF54 1" & vbLf &
            "B4 0075 0" & vbLf &
            "B4 FF55 1" & vbLf &
            "B5 0076 0" & vbLf &
            "B5 FF56 1" & vbLf &
            "B6 0077 0" & vbLf &
            "B6 FF57 1" & vbLf &
            "B7 0078 0" & vbLf &
            "B7 FF58 1" & vbLf &
            "B8 0079 0" & vbLf &
            "B8 FF59 1" & vbLf &
            "B9 007A 0" & vbLf &
            "B9 FF5A 1" & vbLf &
            "BA FF9A 0" & vbLf &
            "BB FF9B 0" & vbLf &
            "BC FF9C 0" & vbLf &
            "BD FF9D 0" & vbLf &
            "BE FF9E 0" & vbLf &
            "BF FF9F 0" & vbLf &
            "C0 007B 0" & vbLf &
            "C0 FF5B 1" & vbLf &
            "C1 0041 0" & vbLf &
            "C1 FF21 1" & vbLf &
            "C2 0042 0" & vbLf &
            "C2 FF22 1" & vbLf &
            "C3 0043 0" & vbLf &
            "C3 FF23 1" & vbLf &
            "C4 0044 0" & vbLf &
            "C4 FF24 1" & vbLf &
            "C5 0045 0" & vbLf &
            "C5 FF25 1" & vbLf &
            "C6 0046 0" & vbLf &
            "C6 FF26 1" & vbLf &
            "C7 0047 0" & vbLf &
            "C7 FF27 1" & vbLf &
            "C8 0048 0" & vbLf &
            "C8 FF28 1" & vbLf &
            "C9 0049 0" & vbLf &
            "C9 FF29 1" & vbLf &
            "D0 007D 0" & vbLf &
            "D0 FF5D 1" & vbLf &
            "D1 004A 0" & vbLf &
            "D1 FF2A 1" & vbLf &
            "D2 004B 0" & vbLf &
            "D2 FF2B 1" & vbLf &
            "D3 004C 0" & vbLf &
            "D3 FF2C 1" & vbLf &
            "D4 004D 0" & vbLf &
            "D4 FF2D 1" & vbLf &
            "D5 004E 0" & vbLf &
            "D5 FF2E 1" & vbLf &
            "D6 004F 0" & vbLf &
            "D6 FF2F 1" & vbLf &
            "D7 0050 0" & vbLf &
            "D7 FF30 1" & vbLf &
            "D8 0051 0" & vbLf &
            "D8 FF31 1" & vbLf &
            "D9 0052 0" & vbLf &
            "D9 FF32 1" & vbLf &
            "E0 0024 0" & vbLf &
            "E0 FF04 1" & vbLf &
            "E2 0053 0" & vbLf &
            "E2 FF33 1" & vbLf &
            "E3 0054 0" & vbLf &
            "E3 FF34 1" & vbLf &
            "E4 0055 0" & vbLf &
            "E4 FF35 1" & vbLf &
            "E5 0056 0" & vbLf &
            "E5 FF36 1" & vbLf &
            "E6 0057 0" & vbLf &
            "E6 FF37 1" & vbLf &
            "E7 0058 0" & vbLf &
            "E7 FF38 1" & vbLf &
            "E8 0059 0" & vbLf &
            "E8 FF39 1" & vbLf &
            "E9 005A 0" & vbLf &
            "E9 FF3A 1" & vbLf &
            "F0 0030 0" & vbLf &
            "F0 FF10 1" & vbLf &
            "F1 0031 0" & vbLf &
            "F1 FF11 1" & vbLf &
            "F2 0032 0" & vbLf &
            "F2 FF12 1" & vbLf &
            "F3 0033 0" & vbLf &
            "F3 FF13 1" & vbLf &
            "F4 0034 0" & vbLf &
            "F4 FF14 1" & vbLf &
            "F5 0035 0" & vbLf &
            "F5 FF15 1" & vbLf &
            "F6 0036 0" & vbLf &
            "F6 FF16 1" & vbLf &
            "F7 0037 0" & vbLf &
            "F7 FF17 1" & vbLf &
            "F8 0038 0" & vbLf &
            "F8 FF18 1" & vbLf &
            "F9 0039 0" & vbLf &
            "F9 FF19 1" & vbLf &
            "FF 009F 0" & vbLf &
            "[sbcs 930]" & vbLf &
            "00 0000 0" & vbLf &
            "01 0001 0" & vbLf &
            "02 0002 0" & vbLf &
            "03 0003 0" & vbLf &
            "04 009C 0" & vbLf &
            "05 0009 0" & vbLf &
            "06 0086 0" & vbLf &
            "07 007F 0" & vbLf &
            "08 0097 0" & vbLf &
            "09 008D 0" & vbLf &
            "0A 008E 0" & vbLf &
            "0B 000B 0" & vbLf &
            "0C 000C 0" & vbLf &
            "0D 000D 0" & vbLf &
            "10 0010 0" & vbLf &
            "11 0011 0" & vbLf &
            "12 0012 0" & vbLf &
            "13 0013 0" & vbLf &
            "14 009D 0" & vbLf &
            "15 0085 0" & vbLf &
            "16 0008 0" & vbLf &
            "17 0087 0" & vbLf &
            "18 0018 0" & vbLf &
            "19 0019 0" & vbLf &
            "1A 0092 0" & vbLf &
            "1B 008F 0" & vbLf &
            "1C 001C 0" & vbLf &
            "1D 001D 0" & vbLf &
            "1E 001E 0" & vbLf &
            "1F 001F 0" & vbLf &
            "20 0080 0" & vbLf &
            "21 0081 0" & vbLf &
            "22 0082 0" & vbLf &
            "23 0083 0" & vbLf &
            "24 0084 0" & vbLf &
            "25 000A 0" & vbLf &
            "26 0017 0" & vbLf &
            "27 001B 0" & vbLf &
            "28 0088 0" & vbLf &
            "29 0089 0" & vbLf &
            "2A 008A 0" & vbLf &
            "2B 008B 0" & vbLf &
            "2C 008C 0" & vbLf &
            "2D 0005 0" & vbLf &
            "2E 0006 0" & vbLf &
            "2F 0007 0" & vbLf &
            "30 0090 0" & vbLf &
            "31 0091 0" & vbLf &
            "32 0016 0" & vbLf &
            "33 0093 0" & vbLf &
            "34 0094 0" & vbLf &
            "35 0095 0" & vbLf &
            "36 0096 0" & vbLf &
            "37 0004 0" & vbLf &
            "38 0098 0" & vbLf &
            "39 0099 0" & vbLf &
            "3A 009A 0" & vbLf &
            "3B 009B 0" & vbLf &
            "3C 0014 0" & vbLf &
            "3D 0015 0" & vbLf &
            "3E 009E 0" & vbLf &
            "3F 001A 0" & vbLf &
            "40 0020 0" & vbLf &
            "41 FF61 0" & vbLf &
            "42 FF62 0" & vbLf &
            "43 FF63 0" & vbLf &
            "44 FF64 0" & vbLf &
            "45 FF65 0" & vbLf &
            "46 FF66 0" & vbLf &
            "47 FF67 0" & vbLf &
            "48 FF68 0" & vbLf &
            "49 FF69 0" & vbLf &
            "4A 00A3 0" & vbLf &
            "4B 002E 0" & vbLf &
            "4C 003C 0" & vbLf &
            "4D 0028 0" & vbLf &
            "4E 002B 0" & vbLf &
            "4F 007C 0" & vbLf &
            "50 0026 0" & vbLf &
            "51 FF6A 0" & vbLf &
            "52 FF6B 0" & vbLf &
            "53 FF6C 0" & vbLf &
            "54 FF6D 0" & vbLf &
            "55 FF6E 0" & vbLf &
            "56 FF6F 0" & vbLf &
            "58 FF70 0" & vbLf &
            "5A 0021 0" & vbLf &
            "5B 00A5 0" & vbLf &
            "5C 002A 0" & vbLf &
            "5D 0029 0" & vbLf &
            "5E 003B 0" & vbLf &
            "5F 00AC 0" & vbLf &
            "60 002D 0" & vbLf &
            "61 002F 0" & vbLf &
            "62 0061 0" & vbLf &
            "63 0062 0" & vbLf &
            "64 0063 0" & vbLf &
            "65 0064 0" & vbLf &
            "66 0065 0" & vbLf &
            "67 0066 0" & vbLf &
            "68 0067 0" & vbLf &
            "69 0068 0" & vbLf &
            "6B 002C 0" & vbLf &
            "6C 0025 0" & vbLf &
            "6D 005F 0" & vbLf &
            "6E 003E 0" & vbLf &
            "6F 003F 0" & vbLf &
            "70 005B 0" & vbLf &
            "71 0069 0" & vbLf &
            "72 006A 0" & vbLf &
            "73 006B 0" & vbLf &
            "74 006C 0" & vbLf &
            "75 006D 0" & vbLf &
            "76 006E 0" & vbLf &
            "77 006F 0" & vbLf &
            "78 0070 0" & vbLf &
            "79 0060 0" & vbLf &
            "7A 003A 0" & vbLf &
            "7B 0023 0" & vbLf &
            "7C 0040 0" & vbLf &
            "7D 0027 0" & vbLf &
            "7E 003D 0" & vbLf &
            "7F 0022 0" & vbLf &
            "80 005D 0" & vbLf &
            "81 FF71 0" & vbLf &
            "82 FF72 0" & vbLf &
            "83 FF73 0" & vbLf &
            "84 FF74 0" & vbLf &
            "85 FF75 0" & vbLf &
            "86 FF76 0" & vbLf &
            "87 FF77 0" & vbLf &
            "88 FF78 0" & vbLf &
            "89 FF79 0" & vbLf &
            "8A FF7A 0" & vbLf &
            "8B 0071 0" & vbLf &
            "8C FF7B 0" & vbLf &
            "8D FF7C 0" & vbLf &
            "8E FF7D 0" & vbLf &
            "8F FF7E 0" & vbLf &
            "90 FF7F 0" & vbLf &
            "91 FF80 0" & vbLf &
            "92 FF81 0" & vbLf &
            "93 FF82 0" & vbLf &
            "94 FF83 0" & vbLf &
            "95 FF84 0" & vbLf &
            "96 FF85 0" & vbLf &
            "97 FF86 0" & vbLf &
            "98 FF87 0" & vbLf &
            "99 FF88 0" & vbLf &
            "9A FF89 0" & vbLf &
            "9B 0072 0" & vbLf &
            "9D FF8A 0" & vbLf &
            "9E FF8B 0" & vbLf &
            "9F FF8C 0" & vbLf &
            "A0 007E 0" & vbLf &
            "A1 203E 0" & vbLf &
            "A2 FF8D 0" & vbLf,
            "A3 FF8E 0" & vbLf &
            "A4 FF8F 0" & vbLf &
            "A5 FF90 0" & vbLf &
            "A6 FF91 0" & vbLf &
            "A7 FF92 0" & vbLf &
            "A8 FF93 0" & vbLf &
            "A9 FF94 0" & vbLf &
            "AA FF95 0" & vbLf &
            "AB 0073 0" & vbLf &
            "AC FF96 0" & vbLf &
            "AD FF97 0" & vbLf &
            "AE FF98 0" & vbLf &
            "AF FF99 0" & vbLf &
            "B0 005E 0" & vbLf &
            "B1 00A2 0" & vbLf &
            "B2 005C 0" & vbLf &
            "B3 0074 0" & vbLf &
            "B4 0075 0" & vbLf &
            "B5 0076 0" & vbLf &
            "B6 0077 0" & vbLf &
            "B7 0078 0" & vbLf &
            "B8 0079 0" & vbLf &
            "B9 007A 0" & vbLf &
            "BA FF9A 0" & vbLf &
            "BB FF9B 0" & vbLf &
            "BC FF9C 0" & vbLf &
            "BD FF9D 0" & vbLf &
            "BE FF9E 0" & vbLf &
            "BF FF9F 0" & vbLf &
            "C0 007B 0" & vbLf &
            "C1 0041 0" & vbLf &
            "C2 0042 0" & vbLf &
            "C3 0043 0" & vbLf &
            "C4 0044 0" & vbLf &
            "C5 0045 0" & vbLf &
            "C6 0046 0" & vbLf &
            "C7 0047 0" & vbLf &
            "C8 0048 0" & vbLf &
            "C9 0049 0" & vbLf &
            "D0 007D 0" & vbLf &
            "D1 004A 0" & vbLf &
            "D2 004B 0" & vbLf &
            "D3 004C 0" & vbLf &
            "D4 004D 0" & vbLf &
            "D5 004E 0" & vbLf &
            "D6 004F 0" & vbLf &
            "D7 0050 0" & vbLf &
            "D8 0051 0" & vbLf &
            "D9 0052 0" & vbLf &
            "E0 0024 0" & vbLf &
            "E2 0053 0" & vbLf &
            "E3 0054 0" & vbLf &
            "E4 0055 0" & vbLf &
            "E5 0056 0" & vbLf &
            "E6 0057 0" & vbLf &
            "E7 0058 0" & vbLf &
            "E8 0059 0" & vbLf &
            "E9 005A 0" & vbLf &
            "F0 0030 0" & vbLf &
            "F1 0031 0" & vbLf &
            "F2 0032 0" & vbLf &
            "F3 0033 0" & vbLf &
            "F4 0034 0" & vbLf &
            "F5 0035 0" & vbLf &
            "F6 0036 0" & vbLf &
            "F7 0037 0" & vbLf &
            "F8 0038 0" & vbLf &
            "F9 0039 0" & vbLf &
            "FF 009F 0" & vbLf &
            "[sbcs 939]" & vbLf &
            "00 0000 0" & vbLf &
            "01 0001 0" & vbLf &
            "02 0002 0" & vbLf &
            "03 0003 0" & vbLf &
            "04 009C 0" & vbLf &
            "05 0009 0" & vbLf &
            "06 0086 0" & vbLf &
            "07 007F 0" & vbLf &
            "08 0097 0" & vbLf &
            "09 008D 0" & vbLf &
            "0A 008E 0" & vbLf &
            "0B 000B 0" & vbLf &
            "0C 000C 0" & vbLf &
            "0D 000D 0" & vbLf &
            "10 0010 0" & vbLf &
            "11 0011 0" & vbLf &
            "12 0012 0" & vbLf &
            "13 0013 0" & vbLf &
            "14 009D 0" & vbLf &
            "15 0085 0" & vbLf &
            "16 0008 0" & vbLf &
            "17 0087 0" & vbLf &
            "18 0018 0" & vbLf &
            "19 0019 0" & vbLf &
            "1A 0092 0" & vbLf &
            "1B 008F 0" & vbLf &
            "1C 001C 0" & vbLf &
            "1D 001D 0" & vbLf &
            "1E 001E 0" & vbLf &
            "1F 001F 0" & vbLf &
            "20 0080 0" & vbLf &
            "21 0081 0" & vbLf &
            "22 0082 0" & vbLf &
            "23 0083 0" & vbLf &
            "24 0084 0" & vbLf &
            "25 000A 0" & vbLf &
            "26 0017 0" & vbLf &
            "27 001B 0" & vbLf &
            "28 0088 0" & vbLf &
            "29 0089 0" & vbLf &
            "2A 008A 0" & vbLf &
            "2B 008B 0" & vbLf &
            "2C 008C 0" & vbLf &
            "2D 0005 0" & vbLf &
            "2E 0006 0" & vbLf &
            "2F 0007 0" & vbLf &
            "30 0090 0" & vbLf &
            "31 0091 0" & vbLf &
            "32 0016 0" & vbLf &
            "33 0093 0" & vbLf &
            "34 0094 0" & vbLf &
            "35 0095 0" & vbLf &
            "36 0096 0" & vbLf &
            "37 0004 0" & vbLf &
            "38 0098 0" & vbLf &
            "39 0099 0" & vbLf &
            "3A 009A 0" & vbLf &
            "3B 009B 0" & vbLf &
            "3C 0014 0" & vbLf &
            "3D 0015 0" & vbLf &
            "3E 009E 0" & vbLf &
            "3F 001A 0" & vbLf &
            "40 0020 0" & vbLf &
            "42 FF61 0" & vbLf &
            "43 FF62 0" & vbLf &
            "44 FF63 0" & vbLf &
            "45 FF64 0" & vbLf &
            "46 FF65 0" & vbLf &
            "47 FF66 0" & vbLf &
            "48 FF67 0" & vbLf &
            "49 FF68 0" & vbLf &
            "4A 00A2 0" & vbLf &
            "4B 002E 0" & vbLf &
            "4C 003C 0" & vbLf &
            "4D 0028 0" & vbLf &
            "4E 002B 0" & vbLf &
            "4F 007C 0" & vbLf &
            "50 0026 0" & vbLf &
            "51 FF69 0" & vbLf &
            "52 FF6A 0" & vbLf &
            "53 FF6B 0" & vbLf &
            "54 FF6C 0" & vbLf &
            "55 FF6D 0" & vbLf &
            "56 FF6E 0" & vbLf &
            "57 FF6F 0" & vbLf &
            "58 FF70 0" & vbLf &
            "59 FF71 0" & vbLf &
            "5A 0021 0" & vbLf &
            "5B 0024 0" & vbLf &
            "5C 002A 0" & vbLf &
            "5D 0029 0" & vbLf &
            "5E 003B 0" & vbLf &
            "5F 00AC 0" & vbLf &
            "60 002D 0" & vbLf &
            "61 002F 0" & vbLf &
            "62 FF72 0" & vbLf &
            "63 FF73 0" & vbLf &
            "64 FF74 0" & vbLf &
            "65 FF75 0" & vbLf &
            "66 FF76 0" & vbLf &
            "67 FF77 0" & vbLf &
            "68 FF78 0" & vbLf &
            "69 FF79 0" & vbLf &
            "6B 002C 0" & vbLf &
            "6C 0025 0" & vbLf &
            "6D 005F 0" & vbLf &
            "6E 003E 0" & vbLf &
            "6F 003F 0" & vbLf &
            "70 FF7A 0" & vbLf &
            "71 FF7B 0" & vbLf &
            "72 FF7C 0" & vbLf &
            "73 FF7D 0" & vbLf &
            "74 FF7E 0" & vbLf &
            "75 FF7F 0" & vbLf &
            "76 FF80 0" & vbLf &
            "77 FF81 0" & vbLf &
            "78 FF82 0" & vbLf &
            "79 0060 0" & vbLf &
            "7A 003A 0" & vbLf &
            "7B 0023 0" & vbLf &
            "7C 0040 0" & vbLf &
            "7D 0027 0" & vbLf &
            "7E 003D 0" & vbLf &
            "7F 0022 0" & vbLf &
            "81 0061 0" & vbLf &
            "82 0062 0" & vbLf &
            "83 0063 0" & vbLf &
            "84 0064 0" & vbLf &
            "85 0065 0" & vbLf &
            "86 0066 0" & vbLf &
            "87 0067 0" & vbLf &
            "88 0068 0" & vbLf &
            "89 0069 0" & vbLf &
            "8A FF83 0" & vbLf &
            "8B FF84 0" & vbLf &
            "8C FF85 0" & vbLf &
            "8D FF86 0" & vbLf &
            "8E FF87 0" & vbLf &
            "8F FF88 0" & vbLf &
            "91 006A 0" & vbLf &
            "92 006B 0" & vbLf &
            "93 006C 0" & vbLf &
            "94 006D 0" & vbLf &
            "95 006E 0" & vbLf &
            "96 006F 0" & vbLf &
            "97 0070 0" & vbLf &
            "98 0071 0" & vbLf &
            "99 0072 0" & vbLf &
            "9A FF89 0" & vbLf &
            "9B FF8A 0" & vbLf &
            "9C FF8B 0" & vbLf &
            "9D FF8C 0" & vbLf &
            "9E FF8D 0" & vbLf &
            "9F FF8E 0" & vbLf &
            "A0 203E 0" & vbLf &
            "A1 007E 0" & vbLf &
            "A2 0073 0" & vbLf &
            "A3 0074 0" & vbLf &
            "A4 0075 0" & vbLf &
            "A5 0076 0" & vbLf &
            "A6 0077 0" & vbLf &
            "A7 0078 0" & vbLf &
            "A8 0079 0" & vbLf &
            "A9 007A 0" & vbLf &
            "AA FF8F 0" & vbLf &
            "AB FF90 0" & vbLf &
            "AC FF91 0" & vbLf &
            "AD 005B 0" & vbLf &
            "AE FF92 0" & vbLf &
            "AF FF93 0" & vbLf &
            "B0 005E 0" & vbLf &
            "B1 00A3 0" & vbLf &
            "B2 00A5 0" & vbLf &
            "B3 FF94 0" & vbLf &
            "B4 FF95 0" & vbLf &
            "B5 FF96 0" & vbLf &
            "B6 FF97 0" & vbLf &
            "B7 FF98 0" & vbLf &
            "B8 FF99 0" & vbLf &
            "B9 FF9A 0" & vbLf &
            "BA FF9B 0" & vbLf &
            "BB FF9C 0" & vbLf &
            "BC FF9D 0" & vbLf &
            "BD 005D 0" & vbLf &
            "BE FF9E 0" & vbLf &
            "BF FF9F 0" & vbLf &
            "C0 007B 0" & vbLf &
            "C1 0041 0" & vbLf &
            "C2 0042 0" & vbLf &
            "C3 0043 0" & vbLf &
            "C4 0044 0" & vbLf &
            "C5 0045 0" & vbLf &
            "C6 0046 0" & vbLf &
            "C7 0047 0" & vbLf &
            "C8 0048 0" & vbLf &
            "C9 0049 0" & vbLf &
            "D0 007D 0" & vbLf &
            "D1 004A 0" & vbLf &
            "D2 004B 0" & vbLf &
            "D3 004C 0" & vbLf &
            "D4 004D 0" & vbLf &
            "D5 004E 0" & vbLf &
            "D6 004F 0" & vbLf &
            "D7 0050 0" & vbLf &
            "D8 0051 0" & vbLf &
            "D9 0052 0" & vbLf &
            "E0 005C 0" & vbLf &
            "E2 0053 0" & vbLf &
            "E3 0054 0" & vbLf &
            "E4 0055 0" & vbLf &
            "E5 0056 0" & vbLf &
            "E6 0057 0" & vbLf &
            "E7 0058 0" & vbLf &
            "E8 0059 0" & vbLf &
            "E9 005A 0" & vbLf &
            "F0 0030 0" & vbLf &
            "F1 0031 0" & vbLf &
            "F2 0032 0" & vbLf &
            "F3 0033 0" & vbLf &
            "F4 0034 0" & vbLf &
            "F5 0035 0" & vbLf &
            "F6 0036 0" & vbLf &
            "F7 0037 0" & vbLf &
            "F8 0038 0" & vbLf &
            "F9 0039 0" & vbLf &
            "FF 009F 0" & vbLf &
            "[sbcs 1390]" & vbLf &
            "00 0000 0" & vbLf &
            "01 0001 0" & vbLf &
            "02 0002 0" & vbLf,
            "03 0003 0" & vbLf &
            "04 009C 0" & vbLf &
            "05 0009 0" & vbLf &
            "06 0086 0" & vbLf &
            "07 007F 0" & vbLf &
            "08 0097 0" & vbLf &
            "09 008D 0" & vbLf &
            "0A 008E 0" & vbLf &
            "0B 000B 0" & vbLf &
            "0C 000C 0" & vbLf &
            "0D 000D 0" & vbLf &
            "10 0010 0" & vbLf &
            "11 0011 0" & vbLf &
            "12 0012 0" & vbLf &
            "13 0013 0" & vbLf &
            "14 009D 0" & vbLf &
            "15 0085 0" & vbLf &
            "16 0008 0" & vbLf &
            "17 0087 0" & vbLf &
            "18 0018 0" & vbLf &
            "19 0019 0" & vbLf &
            "1A 0092 0" & vbLf &
            "1B 008F 0" & vbLf &
            "1C 001C 0" & vbLf &
            "1D 001D 0" & vbLf &
            "1E 001E 0" & vbLf &
            "1F 001F 0" & vbLf &
            "20 0080 0" & vbLf &
            "21 0081 0" & vbLf &
            "22 0082 0" & vbLf &
            "23 0083 0" & vbLf &
            "24 0084 0" & vbLf &
            "25 000A 0" & vbLf &
            "26 0017 0" & vbLf &
            "27 001B 0" & vbLf &
            "28 0088 0" & vbLf &
            "29 0089 0" & vbLf &
            "2A 008A 0" & vbLf &
            "2B 008B 0" & vbLf &
            "2C 008C 0" & vbLf &
            "2D 0005 0" & vbLf &
            "2E 0006 0" & vbLf &
            "2F 0007 0" & vbLf &
            "30 0090 0" & vbLf &
            "31 0091 0" & vbLf &
            "32 0016 0" & vbLf &
            "33 0093 0" & vbLf &
            "34 0094 0" & vbLf &
            "35 0095 0" & vbLf &
            "36 0096 0" & vbLf &
            "37 0004 0" & vbLf &
            "38 0098 0" & vbLf &
            "39 0099 0" & vbLf &
            "3A 009A 0" & vbLf &
            "3B 009B 0" & vbLf &
            "3C 0014 0" & vbLf &
            "3D 0015 0" & vbLf &
            "3E 009E 0" & vbLf &
            "3F 001A 0" & vbLf &
            "40 0020 0" & vbLf &
            "41 FF61 0" & vbLf &
            "42 FF62 0" & vbLf &
            "43 FF63 0" & vbLf &
            "44 FF64 0" & vbLf &
            "45 FF65 0" & vbLf &
            "46 FF66 0" & vbLf &
            "47 FF67 0" & vbLf &
            "48 FF68 0" & vbLf &
            "49 FF69 0" & vbLf &
            "4A 00A3 0" & vbLf &
            "4B 002E 0" & vbLf &
            "4C 003C 0" & vbLf &
            "4D 0028 0" & vbLf &
            "4E 002B 0" & vbLf &
            "4F 007C 0" & vbLf &
            "50 0026 0" & vbLf &
            "51 FF6A 0" & vbLf &
            "52 FF6B 0" & vbLf &
            "53 FF6C 0" & vbLf &
            "54 FF6D 0" & vbLf &
            "55 FF6E 0" & vbLf &
            "56 FF6F 0" & vbLf &
            "58 FF70 0" & vbLf &
            "5A 0021 0" & vbLf &
            "5B 00A5 0" & vbLf &
            "5C 002A 0" & vbLf &
            "5D 0029 0" & vbLf &
            "5E 003B 0" & vbLf &
            "5F 00AC 0" & vbLf &
            "60 002D 0" & vbLf &
            "61 002F 0" & vbLf &
            "62 0061 0" & vbLf &
            "63 0062 0" & vbLf &
            "64 0063 0" & vbLf &
            "65 0064 0" & vbLf &
            "66 0065 0" & vbLf &
            "67 0066 0" & vbLf &
            "68 0067 0" & vbLf &
            "69 0068 0" & vbLf &
            "6B 002C 0" & vbLf &
            "6C 0025 0" & vbLf &
            "6D 005F 0" & vbLf &
            "6E 003E 0" & vbLf &
            "6F 003F 0" & vbLf &
            "70 005B 0" & vbLf &
            "71 0069 0" & vbLf &
            "72 006A 0" & vbLf &
            "73 006B 0" & vbLf &
            "74 006C 0" & vbLf &
            "75 006D 0" & vbLf &
            "76 006E 0" & vbLf &
            "77 006F 0" & vbLf &
            "78 0070 0" & vbLf &
            "79 0060 0" & vbLf &
            "7A 003A 0" & vbLf &
            "7B 0023 0" & vbLf &
            "7C 0040 0" & vbLf &
            "7D 0027 0" & vbLf &
            "7E 003D 0" & vbLf &
            "7F 0022 0" & vbLf &
            "80 005D 0" & vbLf &
            "81 FF71 0" & vbLf &
            "82 FF72 0" & vbLf &
            "83 FF73 0" & vbLf &
            "84 FF74 0" & vbLf &
            "85 FF75 0" & vbLf &
            "86 FF76 0" & vbLf &
            "87 FF77 0" & vbLf &
            "88 FF78 0" & vbLf &
            "89 FF79 0" & vbLf &
            "8A FF7A 0" & vbLf &
            "8B 0071 0" & vbLf &
            "8C FF7B 0" & vbLf &
            "8D FF7C 0" & vbLf &
            "8E FF7D 0" & vbLf &
            "8F FF7E 0" & vbLf &
            "90 FF7F 0" & vbLf &
            "91 FF80 0" & vbLf &
            "92 FF81 0" & vbLf &
            "93 FF82 0" & vbLf &
            "94 FF83 0" & vbLf &
            "95 FF84 0" & vbLf &
            "96 FF85 0" & vbLf &
            "97 FF86 0" & vbLf &
            "98 FF87 0" & vbLf &
            "99 FF88 0" & vbLf &
            "9A FF89 0" & vbLf &
            "9B 0072 0" & vbLf &
            "9D FF8A 0" & vbLf &
            "9E FF8B 0" & vbLf &
            "9F FF8C 0" & vbLf &
            "A0 007E 0" & vbLf &
            "A1 203E 0" & vbLf &
            "A2 FF8D 0" & vbLf &
            "A3 FF8E 0" & vbLf &
            "A4 FF8F 0" & vbLf &
            "A5 FF90 0" & vbLf &
            "A6 FF91 0" & vbLf &
            "A7 FF92 0" & vbLf &
            "A8 FF93 0" & vbLf &
            "A9 FF94 0" & vbLf &
            "AA FF95 0" & vbLf &
            "AB 0073 0" & vbLf &
            "AC FF96 0" & vbLf &
            "AD FF97 0" & vbLf &
            "AE FF98 0" & vbLf &
            "AF FF99 0" & vbLf &
            "B0 005E 0" & vbLf &
            "B1 00A2 0" & vbLf &
            "B2 005C 0" & vbLf &
            "B3 0074 0" & vbLf &
            "B4 0075 0" & vbLf &
            "B5 0076 0" & vbLf &
            "B6 0077 0" & vbLf &
            "B7 0078 0" & vbLf &
            "B8 0079 0" & vbLf &
            "B9 007A 0" & vbLf &
            "BA FF9A 0" & vbLf &
            "BB FF9B 0" & vbLf &
            "BC FF9C 0" & vbLf &
            "BD FF9D 0" & vbLf &
            "BE FF9E 0" & vbLf &
            "BF FF9F 0" & vbLf &
            "C0 007B 0" & vbLf &
            "C1 0041 0" & vbLf &
            "C2 0042 0" & vbLf &
            "C3 0043 0" & vbLf &
            "C4 0044 0" & vbLf &
            "C5 0045 0" & vbLf &
            "C6 0046 0" & vbLf &
            "C7 0047 0" & vbLf &
            "C8 0048 0" & vbLf &
            "C9 0049 0" & vbLf &
            "D0 007D 0" & vbLf &
            "D1 004A 0" & vbLf &
            "D2 004B 0" & vbLf &
            "D3 004C 0" & vbLf &
            "D4 004D 0" & vbLf &
            "D5 004E 0" & vbLf &
            "D6 004F 0" & vbLf &
            "D7 0050 0" & vbLf &
            "D8 0051 0" & vbLf &
            "D9 0052 0" & vbLf &
            "E0 0024 0" & vbLf &
            "E1 20AC 0" & vbLf &
            "E2 0053 0" & vbLf &
            "E3 0054 0" & vbLf &
            "E4 0055 0" & vbLf &
            "E5 0056 0" & vbLf &
            "E6 0057 0" & vbLf &
            "E7 0058 0" & vbLf &
            "E8 0059 0" & vbLf &
            "E9 005A 0" & vbLf &
            "F0 0030 0" & vbLf &
            "F1 0031 0" & vbLf &
            "F2 0032 0" & vbLf &
            "F3 0033 0" & vbLf &
            "F4 0034 0" & vbLf &
            "F5 0035 0" & vbLf &
            "F6 0036 0" & vbLf &
            "F7 0037 0" & vbLf &
            "F8 0038 0" & vbLf &
            "F9 0039 0" & vbLf &
            "FF 009F 0" & vbLf &
            "[sbcs 1399]" & vbLf &
            "00 0000 0" & vbLf &
            "01 0001 0" & vbLf &
            "02 0002 0" & vbLf &
            "03 0003 0" & vbLf &
            "04 009C 0" & vbLf &
            "05 0009 0" & vbLf &
            "06 0086 0" & vbLf &
            "07 007F 0" & vbLf &
            "08 0097 0" & vbLf &
            "09 008D 0" & vbLf &
            "0A 008E 0" & vbLf &
            "0B 000B 0" & vbLf &
            "0C 000C 0" & vbLf &
            "0D 000D 0" & vbLf &
            "10 0010 0" & vbLf &
            "11 0011 0" & vbLf &
            "12 0012 0" & vbLf &
            "13 0013 0" & vbLf &
            "14 009D 0" & vbLf &
            "15 0085 0" & vbLf &
            "16 0008 0" & vbLf &
            "17 0087 0" & vbLf &
            "18 0018 0" & vbLf &
            "19 0019 0" & vbLf &
            "1A 0092 0" & vbLf &
            "1B 008F 0" & vbLf &
            "1C 001C 0" & vbLf &
            "1D 001D 0" & vbLf &
            "1E 001E 0" & vbLf &
            "1F 001F 0" & vbLf &
            "20 0080 0" & vbLf &
            "21 0081 0" & vbLf &
            "22 0082 0" & vbLf &
            "23 0083 0" & vbLf &
            "24 0084 0" & vbLf &
            "25 000A 0" & vbLf &
            "26 0017 0" & vbLf &
            "27 001B 0" & vbLf &
            "28 0088 0" & vbLf &
            "29 0089 0" & vbLf &
            "2A 008A 0" & vbLf &
            "2B 008B 0" & vbLf &
            "2C 008C 0" & vbLf &
            "2D 0005 0" & vbLf &
            "2E 0006 0" & vbLf &
            "2F 0007 0" & vbLf &
            "30 0090 0" & vbLf &
            "31 0091 0" & vbLf &
            "32 0016 0" & vbLf &
            "33 0093 0" & vbLf &
            "34 0094 0" & vbLf &
            "35 0095 0" & vbLf &
            "36 0096 0" & vbLf &
            "37 0004 0" & vbLf &
            "38 0098 0" & vbLf &
            "39 0099 0" & vbLf &
            "3A 009A 0" & vbLf &
            "3B 009B 0" & vbLf &
            "3C 0014 0" & vbLf &
            "3D 0015 0" & vbLf &
            "3E 009E 0" & vbLf &
            "3F 001A 0" & vbLf &
            "40 0020 0" & vbLf &
            "42 FF61 0" & vbLf &
            "43 FF62 0" & vbLf &
            "44 FF63 0" & vbLf &
            "45 FF64 0" & vbLf &
            "46 FF65 0" & vbLf &
            "47 FF66 0" & vbLf &
            "48 FF67 0" & vbLf &
            "49 FF68 0" & vbLf &
            "4A 00A2 0" & vbLf &
            "4B 002E 0" & vbLf &
            "4C 003C 0" & vbLf &
            "4D 0028 0" & vbLf,
            "4E 002B 0" & vbLf &
            "4F 007C 0" & vbLf &
            "50 0026 0" & vbLf &
            "51 FF69 0" & vbLf &
            "52 FF6A 0" & vbLf &
            "53 FF6B 0" & vbLf &
            "54 FF6C 0" & vbLf &
            "55 FF6D 0" & vbLf &
            "56 FF6E 0" & vbLf &
            "57 FF6F 0" & vbLf &
            "58 FF70 0" & vbLf &
            "59 FF71 0" & vbLf &
            "5A 0021 0" & vbLf &
            "5B 0024 0" & vbLf &
            "5C 002A 0" & vbLf &
            "5D 0029 0" & vbLf &
            "5E 003B 0" & vbLf &
            "5F 00AC 0" & vbLf &
            "60 002D 0" & vbLf &
            "61 002F 0" & vbLf &
            "62 FF72 0" & vbLf &
            "63 FF73 0" & vbLf &
            "64 FF74 0" & vbLf &
            "65 FF75 0" & vbLf &
            "66 FF76 0" & vbLf &
            "67 FF77 0" & vbLf &
            "68 FF78 0" & vbLf &
            "69 FF79 0" & vbLf &
            "6B 002C 0" & vbLf &
            "6C 0025 0" & vbLf &
            "6D 005F 0" & vbLf &
            "6E 003E 0" & vbLf &
            "6F 003F 0" & vbLf &
            "70 FF7A 0" & vbLf &
            "71 FF7B 0" & vbLf &
            "72 FF7C 0" & vbLf &
            "73 FF7D 0" & vbLf &
            "74 FF7E 0" & vbLf &
            "75 FF7F 0" & vbLf &
            "76 FF80 0" & vbLf &
            "77 FF81 0" & vbLf &
            "78 FF82 0" & vbLf &
            "79 0060 0" & vbLf &
            "7A 003A 0" & vbLf &
            "7B 0023 0" & vbLf &
            "7C 0040 0" & vbLf &
            "7D 0027 0" & vbLf &
            "7E 003D 0" & vbLf &
            "7F 0022 0" & vbLf &
            "81 0061 0" & vbLf &
            "82 0062 0" & vbLf &
            "83 0063 0" & vbLf &
            "84 0064 0" & vbLf &
            "85 0065 0" & vbLf &
            "86 0066 0" & vbLf &
            "87 0067 0" & vbLf &
            "88 0068 0" & vbLf &
            "89 0069 0" & vbLf &
            "8A FF83 0" & vbLf &
            "8B FF84 0" & vbLf &
            "8C FF85 0" & vbLf &
            "8D FF86 0" & vbLf &
            "8E FF87 0" & vbLf &
            "8F FF88 0" & vbLf &
            "91 006A 0" & vbLf &
            "92 006B 0" & vbLf &
            "93 006C 0" & vbLf &
            "94 006D 0" & vbLf &
            "95 006E 0" & vbLf &
            "96 006F 0" & vbLf &
            "97 0070 0" & vbLf &
            "98 0071 0" & vbLf &
            "99 0072 0" & vbLf &
            "9A FF89 0" & vbLf &
            "9B FF8A 0" & vbLf &
            "9C FF8B 0" & vbLf &
            "9D FF8C 0" & vbLf &
            "9E FF8D 0" & vbLf &
            "9F FF8E 0" & vbLf &
            "A0 203E 0" & vbLf &
            "A1 007E 0" & vbLf &
            "A2 0073 0" & vbLf &
            "A3 0074 0" & vbLf &
            "A4 0075 0" & vbLf &
            "A5 0076 0" & vbLf &
            "A6 0077 0" & vbLf &
            "A7 0078 0" & vbLf &
            "A8 0079 0" & vbLf &
            "A9 007A 0" & vbLf &
            "AA FF8F 0" & vbLf &
            "AB FF90 0" & vbLf &
            "AC FF91 0" & vbLf &
            "AD 005B 0" & vbLf &
            "AE FF92 0" & vbLf &
            "AF FF93 0" & vbLf &
            "B0 005E 0" & vbLf &
            "B1 00A3 0" & vbLf &
            "B2 00A5 0" & vbLf &
            "B3 FF94 0" & vbLf &
            "B4 FF95 0" & vbLf &
            "B5 FF96 0" & vbLf &
            "B6 FF97 0" & vbLf &
            "B7 FF98 0" & vbLf &
            "B8 FF99 0" & vbLf &
            "B9 FF9A 0" & vbLf &
            "BA FF9B 0" & vbLf &
            "BB FF9C 0" & vbLf &
            "BC FF9D 0" & vbLf &
            "BD 005D 0" & vbLf &
            "BE FF9E 0" & vbLf &
            "BF FF9F 0" & vbLf &
            "C0 007B 0" & vbLf &
            "C1 0041 0" & vbLf &
            "C2 0042 0" & vbLf &
            "C3 0043 0" & vbLf &
            "C4 0044 0" & vbLf &
            "C5 0045 0" & vbLf &
            "C6 0046 0" & vbLf &
            "C7 0047 0" & vbLf &
            "C8 0048 0" & vbLf &
            "C9 0049 0" & vbLf &
            "D0 007D 0" & vbLf &
            "D1 004A 0" & vbLf &
            "D2 004B 0" & vbLf &
            "D3 004C 0" & vbLf &
            "D4 004D 0" & vbLf &
            "D5 004E 0" & vbLf &
            "D6 004F 0" & vbLf &
            "D7 0050 0" & vbLf &
            "D8 0051 0" & vbLf &
            "D9 0052 0" & vbLf &
            "E0 005C 0" & vbLf &
            "E1 20AC 0" & vbLf &
            "E2 0053 0" & vbLf &
            "E3 0054 0" & vbLf &
            "E4 0055 0" & vbLf &
            "E5 0056 0" & vbLf &
            "E6 0057 0" & vbLf &
            "E7 0058 0" & vbLf &
            "E8 0059 0" & vbLf &
            "E9 005A 0" & vbLf &
            "F0 0030 0" & vbLf &
            "F1 0031 0" & vbLf &
            "F2 0032 0" & vbLf &
            "F3 0033 0" & vbLf &
            "F4 0034 0" & vbLf &
            "F5 0035 0" & vbLf &
            "F6 0036 0" & vbLf &
            "F7 0037 0" & vbLf &
            "F8 0038 0" & vbLf &
            "F9 0039 0" & vbLf &
            "FF 009F 0" & vbLf &
            "[dbcs 930]" & vbLf &
            "4040 3000 1 0" & vbLf &
            "4141 03B1 17 0" & vbLf &
            "4152 03C3 7 0" & vbLf &
            "4161 0391 17 0" & vbLf &
            "4172 03A3 7 0" & vbLf &
            "4180 0430 6 0" & vbLf &
            "4186 0451 1 0" & vbLf &
            "4187 0436 26 0" & vbLf &
            "41B1 2170 10 0" & vbLf &
            "41C0 0410 6 0" & vbLf &
            "41C6 0401 1 0" & vbLf &
            "41C7 0416 26 0" & vbLf &
            "41F1 2160 10 0" & vbLf &
            "424A FFE1 1 0" & vbLf &
            "424B FF0E 1 0" & vbLf &
            "424C FF1C 1 0" & vbLf &
            "424D FF08 1 0" & vbLf &
            "424E FF0B 1 0" & vbLf &
            "424F FF5C 1 0" & vbLf &
            "4250 FF06 1 0" & vbLf &
            "425A FF01 1 0" & vbLf &
            "425B FFE5 1 0" & vbLf &
            "425C FF0A 1 0" & vbLf &
            "425D FF09 1 0" & vbLf &
            "425E FF1B 1 0" & vbLf &
            "425F FFE2 1 0" & vbLf &
            "4260 2212 1 0" & vbLf &
            "4260 FF0D 1 1" & vbLf &
            "4261 FF0F 1 0" & vbLf &
            "426A 00A6 1 0" & vbLf &
            "426A FFE4 1 1" & vbLf &
            "426B FF0C 1 0" & vbLf &
            "426C FF05 1 0" & vbLf &
            "426D FF3F 1 0" & vbLf &
            "426E FF1E 2 0" & vbLf &
            "4279 FF40 1 0" & vbLf &
            "427A FF1A 1 0" & vbLf &
            "427B FF03 1 0" & vbLf &
            "427C FF20 1 0" & vbLf &
            "427D FF07 1 0" & vbLf &
            "427E FF1D 1 0" & vbLf &
            "427F FF02 1 0" & vbLf &
            "4281 FF41 9 0" & vbLf &
            "4291 FF4A 9 0" & vbLf &
            "42A1 FFE3 1 0" & vbLf &
            "42A2 FF53 8 0" & vbLf &
            "42C0 FF5B 1 0" & vbLf &
            "42C1 FF21 9 0" & vbLf &
            "42D0 FF5D 1 0" & vbLf &
            "42D1 FF2A 9 0" & vbLf &
            "42E0 FF04 1 0" & vbLf &
            "42E2 FF33 8 0" & vbLf &
            "42F0 FF10 10 0" & vbLf &
            "4341 3002 1 0" & vbLf &
            "4342 300C 2 0" & vbLf &
            "4344 3001 1 0" & vbLf &
            "4345 30FB 1 0" & vbLf &
            "4346 30F2 1 0" & vbLf &
            "4347 30A1 1 0" & vbLf &
            "4348 30A3 1 0" & vbLf &
            "4349 30A5 1 0" & vbLf &
            "434A FFE0 1 0" & vbLf &
            "434B 2220 1 0" & vbLf &
            "434C 22A5 1 0" & vbLf &
            "434D 2312 1 0" & vbLf &
            "434E 2202 1 0" & vbLf &
            "434F 2207 1 0" & vbLf &
            "4351 30A7 1 0" & vbLf &
            "4352 30A9 1 0" & vbLf &
            "4353 30E3 1 0" & vbLf &
            "4354 30E5 1 0" & vbLf &
            "4355 30E7 1 0" & vbLf &
            "4356 30C3 1 0" & vbLf &
            "4357 30EE 1 0" & vbLf &
            "4358 30FC 1 0" & vbLf &
            "4359 30F5 2 0" & vbLf &
            "435B 2261 1 0" & vbLf &
            "435C 2252 1 0" & vbLf &
            "435D 226A 2 0" & vbLf &
            "435F 221A 1 0" & vbLf &
            "4360 223D 1 0" & vbLf &
            "4361 221D 1 0" & vbLf &
            "4362 222B 2 0" & vbLf &
            "4364 2208 1 0" & vbLf &
            "4365 220B 1 0" & vbLf &
            "4366 2286 2 0" & vbLf &
            "4368 2282 2 0" & vbLf &
            "436A 222A 1 0" & vbLf &
            "436B 2229 1 0" & vbLf &
            "436C 2227 2 0" & vbLf &
            "436E 21D2 1 0" & vbLf &
            "436F 21D4 1 0" & vbLf &
            "4370 2200 1 0" & vbLf &
            "4371 2203 1 0" & vbLf &
            "4372 212B 1 0" & vbLf &
            "4373 2030 1 0" & vbLf &
            "4374 266F 1 0" & vbLf &
            "4375 266D 1 0" & vbLf &
            "4376 266A 1 0" & vbLf &
            "4377 2020 2 0" & vbLf &
            "4379 00B6 1 0" & vbLf &
            "437A 25EF 1 0" & vbLf &
            "437C 2500 1 0" & vbLf &
            "437D 2502 1 0" & vbLf &
            "437E 250C 1 0" & vbLf,
            "437F 2510 1 0" & vbLf &
            "4381 30A2 1 0" & vbLf &
            "4382 30A4 1 0" & vbLf &
            "4383 30A6 1 0" & vbLf &
            "4384 30A8 1 0" & vbLf &
            "4385 30AA 2 0" & vbLf &
            "4387 30AD 1 0" & vbLf &
            "4388 30AF 1 0" & vbLf &
            "4389 30B1 1 0" & vbLf &
            "438A 30B3 1 0" & vbLf &
            "438C 30B5 1 0" & vbLf &
            "438D 30B7 1 0" & vbLf &
            "438E 30B9 1 0" & vbLf &
            "438F 30BB 1 0" & vbLf &
            "4390 30BD 1 0" & vbLf &
            "4391 30BF 1 0" & vbLf &
            "4392 30C1 1 0" & vbLf &
            "4393 30C4 1 0" & vbLf &
            "4394 30C6 1 0" & vbLf &
            "4395 30C8 1 0" & vbLf &
            "4396 30CA 5 0" & vbLf &
            "439D 30CF 1 0" & vbLf &
            "439E 30D2 1 0" & vbLf &
            "439F 30D5 1 0" & vbLf &
            "43A1 301C 1 0" & vbLf &
            "43A1 FF5E 1 1" & vbLf &
            "43A2 30D8 1 0" & vbLf &
            "43A3 30DB 1 0" & vbLf &
            "43A4 30DE 5 0" & vbLf &
            "43A9 30E4 1 0" & vbLf &
            "43AA 30E6 1 0" & vbLf &
            "43AC 30E8 4 0" & vbLf &
            "43B0 2518 1 0" & vbLf &
            "43B1 2514 1 0" & vbLf &
            "43B2 251C 1 0" & vbLf &
            "43B3 252C 1 0" & vbLf &
            "43B4 2524 1 0" & vbLf &
            "43B5 2534 1 0" & vbLf &
            "43B6 253C 1 0" & vbLf &
            "43B7 2501 1 0" & vbLf &
            "43B8 2503 1 0" & vbLf &
            "43B9 250F 1 0" & vbLf &
            "43BA 30EC 2 0" & vbLf &
            "43BC 30EF 1 0" & vbLf &
            "43BD 30F3 1 0" & vbLf &
            "43BE 309B 2 0" & vbLf &
            "43C0 30AC 1 0" & vbLf &
            "43C1 30AE 1 0" & vbLf &
            "43C2 30B0 1 0" & vbLf &
            "43C3 30B2 1 0" & vbLf &
            "43C4 30B4 1 0" & vbLf &
            "43C5 30B6 1 0" & vbLf &
            "43C6 30B8 1 0" & vbLf &
            "43C7 30BA 1 0" & vbLf &
            "43C8 30BC 1 0" & vbLf &
            "43C9 30BE 1 0" & vbLf &
            "43CA 30C0 1 0" & vbLf &
            "43CB 30C2 1 0" & vbLf &
            "43CC 30C5 1 0" & vbLf &
            "43CD 30C7 1 0" & vbLf &
            "43CE 30C9 1 0" & vbLf &
            "43CF 30D0 1 0" & vbLf &
            "43D0 30D3 1 0" & vbLf &
            "43D1 30D6 1 0" & vbLf &
            "43D2 30D9 1 0" & vbLf &
            "43D3 30DC 1 0" & vbLf &
            "43D4 30F4 1 0" & vbLf &
            "43D5 30D1 1 0" & vbLf &
            "43D6 30D4 1 0" & vbLf &
            "43D7 30D7 1 0" & vbLf &
            "43D8 30DA 1 0" & vbLf &
            "43D9 30DD 1 0" & vbLf &
            "43DA 30F0 2 0" & vbLf &
            "43DC 30FD 2 0" & vbLf &
            "43E0 FF3C 1 0" & vbLf &
            "43E1 2513 1 0" & vbLf &
            "43E2 251B 1 0" & vbLf &
            "43E3 2517 1 0" & vbLf &
            "43E4 2523 1 0" & vbLf &
            "43E5 2533 1 0" & vbLf &
            "43E6 252B 1 0" & vbLf &
            "43E7 253B 1 0" & vbLf &
            "43E8 254B 1 0" & vbLf &
            "43E9 2520 1 0" & vbLf &
            "43EA 252F 1 0" & vbLf &
            "43EB 2528 1 0" & vbLf &
            "43EC 2537 1 0" & vbLf &
            "43ED 253F 1 0" & vbLf &
            "43EE 251D 1 0" & vbLf &
            "43EF 2530 1 0" & vbLf &
            "43F0 2525 1 0" & vbLf &
            "43F1 2538 1 0" & vbLf &
            "43F2 2542 1 0" & vbLf &
            "4442 300E 2 0" & vbLf &
            "4444 FF3B 1 0" & vbLf &
            "4445 FF3D 1 0" & vbLf &
            "4446 3092 1 0" & vbLf &
            "4447 3041 1 0" & vbLf &
            "4448 3043 1 0" & vbLf &
            "4449 3045 1 0" & vbLf &
            "444A 2014 1 0" & vbLf &
            "444A 2015 1 1" & vbLf &
            "444B 00B1 1 0" & vbLf &
            "444C 2260 1 0" & vbLf &
            "444D 221E 1 0" & vbLf &
            "444E 2103 1 0" & vbLf &
            "4450 00B4 1 0" & vbLf &
            "4451 3047 1 0" & vbLf &
            "4452 3049 1 0" & vbLf &
            "4453 3083 1 0" & vbLf &
            "4454 3085 1 0" & vbLf &
            "4455 3087 1 0" & vbLf &
            "4456 3063 1 0" & vbLf &
            "4457 308E 1 0" & vbLf &
            "445A 2010 1 0" & vbLf &
            "445B 3003 1 0" & vbLf &
            "445C 4EDD 1 0" & vbLf &
            "445D 3005 3 0" & vbLf &
            "4460 00A8 1 0" & vbLf &
            "4461 2018 1 0" & vbLf &
            "4462 201C 1 0" & vbLf &
            "4463 3014 1 0" & vbLf &
            "4464 3008 1 0" & vbLf &
            "4465 300A 1 0" & vbLf &
            "4466 3010 1 0" & vbLf &
            "4467 2266 1 0" & vbLf &
            "4468 2234 1 0" & vbLf &
            "4469 2642 1 0" & vbLf &
            "446A 00A7 1 0" & vbLf &
            "446B 203B 1 0" & vbLf &
            "446C 3012 1 0" & vbLf &
            "446D 3231 1 0" & vbLf &
            "446E 2116 1 0" & vbLf &
            "446E F86F 1 1" & vbLf &
            "446F 2121 1 0" & vbLf &
            "4470 FF3E 1 0" & vbLf &
            "4471 2019 1 0" & vbLf &
            "4472 201D 1 0" & vbLf &
            "4473 3015 1 0" & vbLf &
            "4474 3009 1 0" & vbLf &
            "4475 300B 1 0" & vbLf &
            "4476 3011 1 0" & vbLf &
            "4477 2267 1 0" & vbLf &
            "4478 2235 1 0" & vbLf &
            "4479 2640 1 0" & vbLf &
            "447A 00D7 1 0" & vbLf &
            "447B 00F7 1 0" & vbLf &
            "447C 2016 1 0" & vbLf &
            "447C 2225 1 1" & vbLf &
            "447D 3013 1 0" & vbLf &
            "447E 2025 2 0" & vbLf &
            "4481 3042 1 0" & vbLf &
            "4482 3044 1 0" & vbLf &
            "4483 3046 1 0" & vbLf &
            "4484 3048 1 0" & vbLf &
            "4485 304A 2 0" & vbLf &
            "4487 304D 1 0" & vbLf &
            "4488 304F 1 0" & vbLf &
            "4489 3051 1 0" & vbLf &
            "448A 3053 1 0" & vbLf &
            "448C 3055 1 0" & vbLf &
            "448D 3057 1 0" & vbLf &
            "448E 3059 1 0" & vbLf &
            "448F 305B 1 0" & vbLf &
            "4490 305D 1 0" & vbLf &
            "4491 305F 1 0" & vbLf &
            "4492 3061 1 0" & vbLf &
            "4493 3064 1 0" & vbLf &
            "4494 3066 1 0" & vbLf &
            "4495 3068 1 0" & vbLf &
            "4496 306A 5 0" & vbLf &
            "449D 306F 1 0" & vbLf &
            "449E 3072 1 0" & vbLf &
            "449F 3075 1 0" & vbLf &
            "44A2 3078 1 0" & vbLf &
            "44A3 307B 1 0" & vbLf &
            "44A4 307E 5 0" & vbLf &
            "44A9 3084 1 0" & vbLf &
            "44AA 3086 1 0" & vbLf &
            "44AC 3088 4 0" & vbLf &
            "44BA 308C 2 0" & vbLf &
            "44BC 308F 1 0" & vbLf &
            "44BD 3093 1 0" & vbLf &
            "44C0 304C 1 0" & vbLf &
            "44C1 304E 1 0" & vbLf &
            "44C2 3050 1 0" & vbLf &
            "44C3 3052 1 0" & vbLf &
            "44C4 3054 1 0" & vbLf &
            "44C5 3056 1 0" & vbLf &
            "44C6 3058 1 0" & vbLf &
            "44C7 305A 1 0" & vbLf &
            "44C8 305C 1 0" & vbLf &
            "44C9 305E 1 0" & vbLf &
            "44CA 3060 1 0" & vbLf &
            "44CB 3062 1 0" & vbLf &
            "44CC 3065 1 0" & vbLf &
            "44CD 3067 1 0" & vbLf &
            "44CE 3069 1 0" & vbLf &
            "44CF 3070 1 0" & vbLf &
            "44D0 3073 1 0" & vbLf &
            "44D1 3076 1 0" & vbLf &
            "44D2 3079 1 0" & vbLf &
            "44D3 307C 1 0" & vbLf &
            "44D5 3071 1 0" & vbLf &
            "44D6 3074 1 0" & vbLf &
            "44D7 3077 1 0" & vbLf &
            "44D8 307A 1 0" & vbLf &
            "44D9 307D 1 0" & vbLf &
            "44DA 3090 2 0" & vbLf &
            "44DC 309D 2 0" & vbLf &
            "44E0 25CB 1 0" & vbLf &
            "44E1 25CF 1 0" & vbLf &
            "44E2 25B3 1 0" & vbLf &
            "44E3 25B2 1 0" & vbLf &
            "44E4 25CE 1 0" & vbLf,
            "44E5 2606 1 0" & vbLf &
            "44E6 2605 1 0" & vbLf &
            "44E7 25C7 1 0" & vbLf &
            "44E8 25C6 1 0" & vbLf &
            "44E9 25A1 1 0" & vbLf &
            "44EA 25A0 1 0" & vbLf &
            "44EB 25BD 1 0" & vbLf &
            "44EC 25BC 1 0" & vbLf &
            "44ED 00B0 1 0" & vbLf &
            "44EE 2032 2 0" & vbLf &
            "44F0 2192 1 0" & vbLf &
            "44F1 2190 2 0" & vbLf &
            "44F3 2193 1 0" & vbLf &
            "4541 4E00 1 0" & vbLf &
            "4542 4E8C 1 0" & vbLf &
            "4543 4E09 1 0" & vbLf &
            "4544 56DB 1 0" & vbLf &
            "4545 4E94 1 0" & vbLf &
            "4546 516D 1 0" & vbLf &
            "4547 4E03 1 0" & vbLf &
            "4548 516B 1 0" & vbLf &
            "4549 4E5D 1 0" & vbLf &
            "454A 5341 1 0" & vbLf &
            "454B 767E 1 0" & vbLf &
            "454C 5343 1 0" & vbLf &
            "454D 4E07 1 0" & vbLf &
            "454E 5104 1 0" & vbLf &
            "454F 90FD 1 0" & vbLf &
            "4550 9053 1 0" & vbLf &
            "4551 5E9C 1 0" & vbLf &
            "4552 770C 1 0" & vbLf &
            "4553 5E02 1 0" & vbLf &
            "4554 533A 1 0" & vbLf &
            "4555 753A 1 0" & vbLf &
            "4556 6751 1 0" & vbLf &
            "4557 6771 1 0" & vbLf &
            "4558 897F 1 0" & vbLf &
            "4559 5357 1 0" & vbLf &
            "455A 5317 1 0" & vbLf &
            "455B 5927 1 0" & vbLf &
            "455C 4E2D 1 0" & vbLf &
            "455D 5C0F 1 0" & vbLf &
            "455E 4E0A 2 0" & vbLf &
            "4560 5E74 1 0" & vbLf &
            "4561 6708 1 0" & vbLf &
            "4562 65E5 1 0" & vbLf &
            "4563 7530 1 0" & vbLf &
            "4564 5B50 1 0" & vbLf &
            "4565 5C71 1 0" & vbLf &
            "4566 672C 1 0" & vbLf &
            "4567 5DDD 1 0" & vbLf &
            "4568 85E4 1 0" & vbLf &
            "4569 91CE 1 0" & vbLf &
            "456A 5DE5 1 0" & vbLf &
            "456B 696D 1 0" & vbLf &
            "456C 6728 1 0" & vbLf &
            "456D 4E95 1 0" & vbLf &
            "456E 90CE 1 0" & vbLf &
            "456F 5CF6 1 0" & vbLf &
            "4570 96C4 1 0" & vbLf &
            "4571 9AD8 1 0" & vbLf &
            "4572 5CA1 1 0" & vbLf &
            "4573 592B 1 0" & vbLf &
            "4574 539F 1 0" & vbLf &
            "4575 4EAC 1 0" & vbLf &
            "4576 4F50 1 0" & vbLf &
            "4577 6B63 1 0" & vbLf &
            "4578 677E 1 0" & vbLf &
            "4579 6A5F 1 0" & vbLf &
            "457A 548C 1 0" & vbLf &
            "457B 88FD 1 0" & vbLf &
            "457C 7537 1 0" & vbLf &
            "457D 7F8E 1 0" & vbLf &
            "457E 5409 1 0" & vbLf &
            "457F 5D0E 1 0" & vbLf &
            "4580 77F3 1 0" & vbLf &
            "4581 8C37 1 0" & vbLf &
            "4582 96FB 1 0" & vbLf &
            "4583 9577 1 0" & vbLf &
            "4584 6CBB 1 0" & vbLf &
            "4585 6CA2 1 0" & vbLf &
            "4586 91D1 1 0" & vbLf &
            "4587 65B0 1 0" & vbLf &
            "4588 53E3 1 0" & vbLf &
            "4589 6A4B 1 0" & vbLf &
            "458A 4E45 1 0" & vbLf &
            "458B 798F 1 0" & vbLf &
            "458C 6240 1 0" & vbLf &
            "458D 5E73 1 0" & vbLf &
            "458E 5185 1 0" & vbLf &
            "458F 56FD 1 0" & vbLf &
            "4590 5316 1 0" & vbLf &
            "4591 962A 1 0" & vbLf &
            "4592 5BAE 1 0" & vbLf &
            "4593 4EBA 1 0" & vbLf &
            "4594 4F5C 1 0" & vbLf &
            "4595 90E8 1 0" & vbLf &
            "4596 6E05 1 0" & vbLf &
            "4597 6B21 1 0" & vbLf &
            "4598 7FA9 1 0" & vbLf &
            "4599 751F 1 0" & vbLf &
            "459A 4EE3 1 0" & vbLf &
            "459B 51FA 1 0" & vbLf &
            "459C 6C34 1 0" & vbLf &
            "459D 68EE 1 0" & vbLf &
            "459E 5149 1 0" & vbLf &
            "459F 52A0 1 0" & vbLf &
            "45A0 5408 1 0" & vbLf &
            "45A1 795E 1 0" & vbLf &
            "45A2 6797 1 0" & vbLf &
            "45A3 91CD 1 0" & vbLf &
            "45A4 884C 1 0" & vbLf &
            "45A5 4FE1 1 0" & vbLf &
            "45A6 660E 1 0" & vbLf &
            "45A7 6D77 1 0" & vbLf &
            "45A8 5B89 1 0" & vbLf &
            "45A9 5E78 1 0" & vbLf &
            "45AA 4FDD 1 0" & vbLf &
            "45AB 592A 1 0" & vbLf &
            "45AC 5BCC 1 0" & vbLf &
            "45AD 6C5F 1 0" & vbLf &
            "45AE 9234 1 0" & vbLf &
            "45AF 524D 1 0" & vbLf &
            "45B0 77E5 1 0" & vbLf &
            "45B1 6B66 1 0" & vbLf &
            "45B2 4F0A 1 0" & vbLf &
            "45B3 662D 1 0" & vbLf &
            "45B4 5206 1 0" & vbLf &
            "45B5 52DD 1 0" & vbLf &
            "45B6 7528 1 0" & vbLf &
            "45B7 5E83 1 0" & vbLf &
            "45B8 9020 1 0" & vbLf &
            "45B9 6C17 1 0" & vbLf &
            "45BA 6210 1 0" & vbLf &
            "45BB 898B 1 0" & vbLf &
            "45BC 5229 1 0" & vbLf &
            "45BD 4F1A 1 0" & vbLf &
            "45BE 5B66 1 0" & vbLf &
            "45BF 5CA9 1 0" & vbLf &
            "45C0 7523 1 0" & vbLf &
            "45C1 9593 1 0" & vbLf &
            "45C2 5730 1 0" & vbLf &
            "45C3 81EA 1 0" & vbLf &
            "45C4 826F 1 0" & vbLf &
            "45C5 95A2 1 0" & vbLf &
            "45C6 611B 1 0" & vbLf &
            "45C7 653F 1 0" & vbLf &
            "45C8 5C3E 1 0" & vbLf &
            "45C9 8A08 1 0" & vbLf &
            "45CA 6587 1 0" & vbLf &
            "45CB 624B 1 0" & vbLf &
            "45CC 7236 1 0" & vbLf &
            "45CD 65B9 1 0" & vbLf &
            "45CE 4E8B 1 0" & vbLf &
            "45CF 6238 1 0" & vbLf &
            "45D0 54C1 1 0" & vbLf &
            "45D1 559C 1 0" & vbLf &
            "45D2 6E21 1 0" & vbLf &
            "45D3 5F18 1 0" & vbLf &
            "45D4 53E4 1 0" & vbLf &
            "45D5 8FBA 1 0" & vbLf &
            "45D6 5009 1 0" & vbLf &
            "45D7 9244 1 0" & vbLf &
            "45D8 4E4B 1 0" & vbLf &
            "45D9 5834 1 0" & vbLf &
            "45DA 6D0B 1 0" & vbLf &
            "45DB 57CE 1 0" & vbLf &
            "45DC 6D25 1 0" & vbLf &
            "45DD 7ACB 1 0" & vbLf &
            "45DE 5EA6 1 0" & vbLf &
            "45DF 5348 1 0" & vbLf &
            "45E0 4ECA 1 0" & vbLf &
            "45E1 5F66 1 0" & vbLf &
            "45E2 8A2D 1 0" & vbLf &
            "45E3 901A 1 0" & vbLf &
            "45E4 52D5 1 0" & vbLf &
            "45E5 5F8C 1 0" & vbLf &
            "45E6 5948 1 0" & vbLf &
            "45E7 5B9A 1 0" & vbLf &
            "45E8 6C60 1 0" & vbLf &
            "45E9 5C4B 1 0" & vbLf &
            "45EA 6D5C 1 0" & vbLf &
            "45EB 7406 1 0" & vbLf &
            "45EC 5742 1 0" & vbLf &
            "45ED 5B9F 1 0" & vbLf &
            "45EE 82F1 1 0" & vbLf &
            "45EF 7684 1 0" & vbLf &
            "45F0 53F8 1 0" & vbLf &
            "45F1 79C0 1 0" & vbLf &
            "45F2 6A2A 1 0" & vbLf &
            "45F3 540D 1 0" & vbLf &
            "45F4 5B5D 1 0" & vbLf &
            "45F5 7AF9 1 0" & vbLf &
            "45F6 535A 1 0" & vbLf &
            "45F7 529B 1 0" & vbLf &
            "45F8 5EAB 1 0" & vbLf &
            "45F9 8449 1 0" & vbLf &
            "45FA 6804 1 0" & vbLf &
            "45FB 6C38 1 0" & vbLf &
            "45FC 5668 1 0" & vbLf &
            "45FD 7389 1 0" & vbLf &
            "45FE 591A 1 0" & vbLf &
            "4641 8CC0 1 0" & vbLf &
            "4642 771F 1 0" & vbLf &
            "4643 6075 1 0" & vbLf &
            "4644 9759 1 0" & vbLf &
            "4645 5186 1 0" & vbLf &
            "4646 8302 1 0" & vbLf &
            "4647 654F 1 0" & vbLf &
            "4648 8C4A 1 0" & vbLf &
            "4649 5175 1 0" & vbLf &
            "464A 6CD5 1 0" & vbLf &
            "464B 767A 1 0" & vbLf &
            "464C 9752 1 0" & vbLf &
            "464D 5897 1 0" & vbLf,
            "464E 6599 1 0" & vbLf &
            "464F 5FE0 1 0" & vbLf &
            "4650 8CC7 1 0" & vbLf &
            "4651 6642 1 0" & vbLf &
            "4652 7269 1 0" & vbLf &
            "4653 8ECA 1 0" & vbLf &
            "4654 5FB3 1 0" & vbLf &
            "4655 8981 1 0" & vbLf &
            "4656 5BFE 1 0" & vbLf &
            "4657 585A 1 0" & vbLf &
            "4658 79CB 1 0" & vbLf &
            "4659 767D 1 0" & vbLf &
            "465A 6CB3 1 0" & vbLf &
            "465B 702C 1 0" & vbLf &
            "465C 6CB9 1 0" & vbLf &
            "465D 9686 1 0" & vbLf &
            "465E 8535 1 0" & vbLf &
            "465F 5F53 1 0" & vbLf &
            "4660 4FCA 1 0" & vbLf &
            "4661 5FD7 1 0" & vbLf &
            "4662 6625 1 0" & vbLf &
            "4663 793E 1 0" & vbLf &
            "4664 99AC 1 0" & vbLf &
            "4665 5165 1 0" & vbLf &
            "4666 5EFA 1 0" & vbLf &
            "4667 6839 1 0" & vbLf &
            "4668 6749 1 0" & vbLf &
            "4669 9032 1 0" & vbLf &
            "466A 8208 1 0" & vbLf &
            "466B 6D66 1 0" & vbLf &
            "466C 7CBE 1 0" & vbLf &
            "466D 540C 1 0" & vbLf &
            "466E 6027 1 0" & vbLf &
            "466F 7C73 1 0" & vbLf &
            "4670 8005 1 0" & vbLf &
            "4671 52A9 1 0" & vbLf &
            "4672 679D 1 0" & vbLf &
            "4673 8FD1 1 0" & vbLf &
            "4674 76F4 1 0" & vbLf &
            "4675 76EE 1 0" & vbLf &
            "4676 6765 1 0" & vbLf &
            "4677 753B 1 0" & vbLf &
            "4678 76F8 1 0" & vbLf &
            "4679 9ED2 1 0" & vbLf &
            "467A 4E38 1 0" & vbLf &
            "467B 8239 1 0" & vbLf &
            "467C 7531 1 0" & vbLf &
            "467D 58EB 1 0" & vbLf &
            "467E 7B2C 1 0" & vbLf &
            "467F 718A 1 0" & vbLf &
            "4680 7D19 1 0" & vbLf &
            "4681 5065 1 0" & vbLf &
            "4682 68B0 1 0" & vbLf &
            "4683 82B3 1 0" & vbLf &
            "4684 571F 1 0" & vbLf &
            "4685 6709 1 0" & vbLf &
            "4686 5BB6 1 0" & vbLf &
            "4687 7DDA 1 0" & vbLf &
            "4688 7D4C 1 0" & vbLf &
            "4689 8ABF 1 0" & vbLf &
            "468A 5929 1 0" & vbLf &
            "468B 671F 1 0" & vbLf &
            "468C 7F6E 1 0" & vbLf &
            "468D 6D45 1 0" & vbLf &
            "468E 6589 1 0" & vbLf &
            "468F 5F0F 1 0" & vbLf &
            "4690 5F62 1 0" & vbLf &
            "4691 9762 1 0" & vbLf &
            "4692 7A2E 1 0" & vbLf &
            "4693 8F38 1 0" & vbLf &
            "4694 5916 1 0" & vbLf &
            "4695 5143 1 0" & vbLf &
            "4696 4F53 1 0" & vbLf &
            "4697 9E7F 1 0" & vbLf &
            "4698 5FA1 1 0" & vbLf &
            "4699 5973 1 0" & vbLf &
            "469A 5EB7 1 0" & vbLf &
            "469B 4E16 1 0" & vbLf &
            "469C 52C7 1 0" & vbLf &
            "469D 5800 1 0" & vbLf &
            "469E 597D 1 0" & vbLf &
            "469F 5150 1 0" & vbLf &
            "46A0 5BFA 1 0" & vbLf &
            "46A1 92FC 1 0" & vbLf &
            "46A2 7279 1 0" & vbLf &
            "46A3 57FC 1 0" & vbLf &
            "46A4 9054 1 0" & vbLf &
            "46A5 5411 1 0" & vbLf &
            "46A6 53D6 1 0" & vbLf &
            "46A7 7B49 1 0" & vbLf &
            "46A8 667A 1 0" & vbLf &
            "46A9 56DE 1 0" & vbLf &
            "46AA 9580 1 0" & vbLf &
            "46AB 904B 1 0" & vbLf &
            "46AC 5099 1 0" & vbLf &
            "46AD 601D 1 0" & vbLf &
            "46AE 963F 1 0" & vbLf &
            "46AF 4E0D 1 0" & vbLf &
            "46B0 9808 1 0" & vbLf &
            "46B1 5168 1 0" & vbLf &
            "46B2 5BFF 1 0" & vbLf &
            "46B3 5584 1 0" & vbLf &
            "46B4 677F 1 0" & vbLf &
            "46B5 98EF 1 0" & vbLf &
            "46B6 8C9E 1 0" & vbLf &
            "46B7 73FE 1 0" & vbLf &
            "46B8 98DF 1 0" & vbLf &
            "46B9 7D44 1 0" & vbLf &
            "46BA 985E 1 0" & vbLf &
            "46BB 516C 1 0" & vbLf &
            "46BC 6750 1 0" & vbLf &
            "46BD 9999 1 0" & vbLf &
            "46BE 5546 1 0" & vbLf &
            "46BF 7D50 1 0" & vbLf &
            "46C0 8868 1 0" & vbLf &
            "46C1 77E2 1 0" & vbLf &
            "46C2 6F5F 1 0" & vbLf &
            "46C3 79C1 1 0" & vbLf &
            "46C4 5236 1 0" & vbLf &
            "46C5 90A6 1 0" & vbLf &
            "46C6 6CBC 1 0" & vbLf &
            "46C7 7CF8 1 0" & vbLf &
            "46C8 5B8F 1 0" & vbLf &
            "46C9 7B56 1 0" & vbLf &
            "46CA 6CE2 1 0" & vbLf &
            "46CB 54E1 1 0" & vbLf &
            "46CC 6570 1 0" & vbLf &
            "46CD 958B 1 0" & vbLf &
            "46CE 6E96 1 0" & vbLf &
            "46CF 6A39 1 0" & vbLf &
            "46D0 8CBB 1 0" & vbLf &
            "46D1 660C 1 0" & vbLf &
            "46D2 5F37 1 0" & vbLf &
            "46D3 7814 1 0" & vbLf &
            "46D4 53CB 1 0" & vbLf &
            "46D5 5B87 1 0" & vbLf &
            "46D6 82E5 1 0" & vbLf &
            "46D7 83CA 1 0" & vbLf &
            "46D8 6301 1 0" & vbLf &
            "46D9 82B1 1 0" & vbLf &
            "46DA 5F15 1 0" & vbLf &
            "46DB 7D00 1 0" & vbLf &
            "46DC 8352 1 0" & vbLf &
            "46DD 5225 1 0" & vbLf &
            "46DE 4FEE 1 0" & vbLf &
            "46DF 8D8A 1 0" & vbLf &
            "46E0 4F4F 1 0" & vbLf &
            "46E1 85AC 1 0" & vbLf &
            "46E2 6BDB 1 0" & vbLf &
            "46E3 9060 1 0" & vbLf &
            "46E4 554F 1 0" & vbLf &
            "46E5 5965 1 0" & vbLf &
            "46E6 578B 1 0" & vbLf &
            "46E7 5FC3 1 0" & vbLf &
            "46E8 767B 1 0" & vbLf &
            "46E9 65E9 1 0" & vbLf &
            "46EA 67F3 1 0" & vbLf &
            "46EB 6D69 1 0" & vbLf &
            "46EC 8CEA 1 0" & vbLf &
            "46ED 52D9 1 0" & vbLf &
            "46EE 6CC9 1 0" & vbLf &
            "46EF 5E38 1 0" & vbLf &
            "46F0 5B88 1 0" & vbLf &
            "46F1 57FA 1 0" & vbLf &
            "46F2 7BA1 1 0" & vbLf &
            "46F3 6CF0 1 0" & vbLf &
            "46F4 4F38 1 0" & vbLf &
            "46F5 6700 1 0" & vbLf &
            "46F6 4EE5 1 0" & vbLf &
            "46F7 6B4C 1 0" & vbLf &
            "46F8 88D5 1 0" & vbLf &
            "46F9 8D64 1 0" & vbLf &
            "46FA 8DB3 1 0" & vbLf &
            "46FB 898F 1 0" & vbLf &
            "46FC 6D41 1 0" & vbLf &
            "46FD 8AA0 1 0" & vbLf &
            "46FE 6607 1 0" & vbLf &
            "4741 5DDE 1 0" & vbLf &
            "4742 7167 1 0" & vbLf &
            "4743 5869 1 0" & vbLf &
            "4744 9001 1 0" & vbLf &
            "4745 96C5 1 0" & vbLf &
            "4746 672B 1 0" & vbLf &
            "4747 54F2 1 0" & vbLf &
            "4748 5CB8 1 0" & vbLf &
            "4749 4E5F 1 0" & vbLf &
            "474A 5C90 1 0" & vbLf &
            "474B 521D 1 0" & vbLf &
            "474C 8328 1 0" & vbLf &
            "474D 5247 1 0" & vbLf &
            "474E 6BD4 1 0" & vbLf &
            "474F 80FD 1 0" & vbLf &
            "4750 8A71 1 0" & vbLf &
            "4751 6295 1 0" & vbLf &
            "4752 8EE2 1 0" & vbLf &
            "4753 83C5 1 0" & vbLf &
            "4754 9023 1 0" & vbLf &
            "4755 4ED6 1 0" & vbLf &
            "4756 6C11 1 0" & vbLf &
            "4757 7D66 1 0" & vbLf &
            "4758 9152 1 0" & vbLf &
            "4759 7E41 1 0" & vbLf &
            "475A 4FA1 1 0" & vbLf &
            "475B 6E80 1 0" & vbLf &
            "475C 671D 1 0" & vbLf &
            "475D 4ED8 1 0" & vbLf &
            "475E 6761 1 0" & vbLf &
            "475F 7121 1 0" & vbLf &
            "4760 8003 1 0" & vbLf &
            "4761 697D 1 0" & vbLf &
            "4762 4E3B 1 0" & vbLf &
            "4763 610F 1 0" & vbLf &
            "4764 6226 1 0" & vbLf &
            "4765 5207 1 0" & vbLf &
            "4766 5264 1 0" & vbLf,
            "4767 7247 1 0" & vbLf &
            "4768 7D30 1 0" & vbLf &
            "4769 6E08 1 0" & vbLf &
            "476A 7A32 1 0" & vbLf &
            "476B 5E03 1 0" & vbLf &
            "476C 91CC 1 0" & vbLf &
            "476D 5C5E 1 0" & vbLf &
            "476E 7AE0 1 0" & vbLf &
            "476F 5909 1 0" & vbLf &
            "4770 4F55 1 0" & vbLf &
            "4771 685C 1 0" & vbLf &
            "4772 5F7C 1 0" & vbLf &
            "4773 67FB 1 0" & vbLf &
            "4774 76CA 1 0" & vbLf &
            "4775 58F2 1 0" & vbLf &
            "4776 4EC1 1 0" & vbLf &
            "4777 6DF1 1 0" & vbLf &
            "4778 53F0 1 0" & vbLf &
            "4779 9CE5 1 0" & vbLf &
            "477A 9DB4 1 0" & vbLf &
            "477B 652F 1 0" & vbLf &
            "477C 6574 1 0" & vbLf &
            "477D 89D2 1 0" & vbLf &
            "477E 5609 1 0" & vbLf &
            "477F 5473 1 0" & vbLf &
            "4780 885B 1 0" & vbLf &
            "4781 8B70 1 0" & vbLf &
            "4782 5727 1 0" & vbLf &
            "4783 7387 1 0" & vbLf &
            "4784 8DEF 1 0" & vbLf &
            "4785 706B 1 0" & vbLf &
            "4786 961C 1 0" & vbLf &
            "4787 8F1D 1 0" & vbLf &
            "4788 70B9 1 0" & vbLf &
            "4789 4E0E 1 0" & vbLf &
            "478A 6E1B 1 0" & vbLf &
            "478B 7551 1 0" & vbLf &
            "478C 9280 1 0" & vbLf &
            "478D 7A7A 1 0" & vbLf &
            "478E 4EA4 1 0" & vbLf &
            "478F 7FBD 1 0" & vbLf &
            "4790 534A 1 0" & vbLf &
            "4791 53CE 1 0" & vbLf &
            "4792 592E 1 0" & vbLf &
            "4793 7DCF 1 0" & vbLf &
            "4794 8A18 1 0" & vbLf &
            "4795 6674 1 0" & vbLf &
            "4796 69CB 1 0" & vbLf &
            "4797 969B 1 0" & vbLf &
            "4798 6885 1 0" & vbLf &
            "4799 5370 1 0" & vbLf &
            "479A 8A00 1 0" & vbLf &
            "479B 6817 1 0" & vbLf &
            "479C 8EAB 1 0" & vbLf &
            "479D 66F8 1 0" & vbLf &
            "479E 514B 1 0" & vbLf &
            "479F 7D20 1 0" & vbLf &
            "47A0 96C6 1 0" & vbLf &
            "47A1 7BC0 1 0" & vbLf &
            "47A2 5148 1 0" & vbLf &
            "47A3 6EDD 1 0" & vbLf &
            "47A4 6C7A 1 0" & vbLf &
            "47A5 6559 1 0" & vbLf &
            "47A6 7D14 1 0" & vbLf &
            "47A7 67F4 1 0" & vbLf &
            "47A8 63A5 1 0" & vbLf &
            "47A9 661F 1 0" & vbLf &
            "47AA 7740 1 0" & vbLf &
            "47AB 7559 1 0" & vbLf &
            "47AC 6620 1 0" & vbLf &
            "47AD 5DF1 1 0" & vbLf &
            "47AE 754C 1 0" & vbLf &
            "47AF 5177 1 0" & vbLf &
            "47B0 656C 1 0" & vbLf &
            "47B1 7FA4 1 0" & vbLf &
            "47B2 9806 1 0" & vbLf &
            "47B3 5171 1 0" & vbLf &
            "47B4 6D3B 1 0" & vbLf &
            "47B5 91CF 1 0" & vbLf &
            "47B6 6307 1 0" & vbLf &
            "47B7 89E3 1 0" & vbLf &
            "47B8 5BA4 1 0" & vbLf &
            "47B9 679C 1 0" & vbLf &
            "47BA 5404 1 0" & vbLf &
            "47BB 671B 1 0" & vbLf &
            "47BC 9632 1 0" & vbLf &
            "47BD 7D04 1 0" & vbLf &
            "47BE 61B2 1 0" & vbLf &
            "47BF 967D 1 0" & vbLf &
            "47C0 4E80 1 0" & vbLf &
            "47C1 56F3 1 0" & vbLf &
            "47C2 4E88 1 0" & vbLf &
            "47C3 8272 1 0" & vbLf &
            "47C4 7A0E 1 0" & vbLf &
            "47C5 690D 1 0" & vbLf &
            "47C6 53EF 1 0" & vbLf &
            "47C7 6052 1 0" & vbLf &
            "47C8 4F4D 1 0" & vbLf &
            "47C9 5178 1 0" & vbLf &
            "47CA 5FC5 1 0" & vbLf &
            "47CB 7D9A 1 0" & vbLf &
            "47CC 6025 1 0" & vbLf &
            "47CD 5728 1 0" & vbLf &
            "47CE 57A3 1 0" & vbLf &
            "47CF 541B 1 0" & vbLf &
            "47D0 5EF6 1 0" & vbLf &
            "47D1 5D8B 1 0" & vbLf &
            "47D2 4F01 1 0" & vbLf &
            "47D3 6803 1 0" & vbLf &
            "47D4 670D 1 0" & vbLf &
            "47D5 71B1 1 0" & vbLf &
            "47D6 5272 1 0" & vbLf &
            "47D7 5354 1 0" & vbLf &
            "47D8 6B69 1 0" & vbLf &
            "47D9 53F2 1 0" & vbLf &
            "47DA 512A 1 0" & vbLf &
            "47DB 658E 1 0" & vbLf &
            "47DC 623F 1 0" & vbLf &
            "47DD 5B97 1 0" & vbLf &
            "47DE 683C 1 0" & vbLf &
            "47DF 8FB0 1 0" & vbLf &
            "47E0 7B20 1 0" & vbLf &
            "47E1 5712 1 0" & vbLf &
            "47E2 8AF8 1 0" & vbLf &
            "47E3 8107 1 0" & vbLf &
            "47E4 5553 1 0" & vbLf &
            "47E5 8CE2 1 0" & vbLf &
            "47E6 5F25 1 0" & vbLf &
            "47E7 98A8 1 0" & vbLf &
            "47E8 5F97 1 0" & vbLf &
            "47E9 6613 1 0" & vbLf &
            "47EA 6253 1 0" & vbLf &
            "47EB 982D 1 0" & vbLf &
            "47EC 65ED 1 0" & vbLf &
            "47ED 6BB5 1 0" & vbLf &
            "47EE 52E2 1 0" & vbLf &
            "47EF 7136 1 0" & vbLf &
            "47F0 56E3 1 0" & vbLf &
            "47F1 984D 1 0" & vbLf &
            "47F2 843D 1 0" & vbLf &
            "47F3 914D 1 0" & vbLf &
            "47F4 7A0B 1 0" & vbLf &
            "47F5 8FBB 1 0" & vbLf &
            "47F6 543E 1 0" & vbLf &
            "47F7 611F 1 0" & vbLf &
            "47F8 5BDB 1 0" & vbLf &
            "47F9 53CD 1 0" & vbLf &
            "47FA 7A14 1 0" & vbLf &
            "47FB 9700 1 0" & vbLf &
            "47FC 6E90 1 0" & vbLf &
            "47FD 6C96 1 0" & vbLf &
            "47FE 984C 1 0" & vbLf &
            "4841 8FBC 1 0" & vbLf &
            "4842 8349 1 0" & vbLf &
            "4843 7B97 1 0" & vbLf &
            "4844 76DB 1 0" & vbLf &
            "4845 8FB2 1 0" & vbLf &
            "4846 90A3 1 0" & vbLf &
            "4847 7701 1 0" & vbLf &
            "4848 69D8 1 0" & vbLf &
            "4849 6BBF 1 0" & vbLf &
            "484A 5C11 1 0" & vbLf &
            "484B 4ECB 1 0" & vbLf &
            "484C 53D7 1 0" & vbLf &
            "484D 97F3 1 0" & vbLf &
            "484E 7DE8 1 0" & vbLf &
            "484F 59D4 1 0" & vbLf &
            "4850 5E84 1 0" & vbLf &
            "4851 4FC2 1 0" & vbLf &
            "4852 72B6 1 0" & vbLf &
            "4853 793A 1 0" & vbLf &
            "4854 5E97 1 0" & vbLf &
            "4855 5A9B 1 0" & vbLf &
            "4856 682A 1 0" & vbLf &
            "4857 6ECB 1 0" & vbLf &
            "4858 68A8 1 0" & vbLf &
            "4859 7E04 1 0" & vbLf &
            "485A 53F3 1 0" & vbLf &
            "485B 5DE6 1 0" & vbLf &
            "485C 53CA 1 0" & vbLf &
            "485D 9078 1 0" & vbLf &
            "485E 5C45 1 0" & vbLf &
            "485F 60C5 1 0" & vbLf &
            "4860 7DF4 1 0" & vbLf &
            "4861 70AD 1 0" & vbLf &
            "4862 9928 1 0" & vbLf &
            "4863 9271 1 0" & vbLf &
            "4864 6A21 1 0" & vbLf &
            "4865 6B8A 1 0" & vbLf &
            "4866 7E3E 1 0" & vbLf &
            "4867 4E9C 1 0" & vbLf &
            "4868 7E4A 1 0" & vbLf &
            "4869 4EF2 1 0" & vbLf &
            "486A 5857 1 0" & vbLf &
            "486B 6D88 1 0" & vbLf &
            "486C 8853 1 0" & vbLf &
            "486D 691C 1 0" & vbLf &
            "486E 6717 1 0" & vbLf &
            "486F 5B85 1 0" & vbLf &
            "4870 529F 1 0" & vbLf &
            "4871 5C1A 1 0" & vbLf &
            "4872 8CBF 1 0" & vbLf &
            "4873 60A6 1 0" & vbLf &
            "4874 8102 1 0" & vbLf &
            "4875 7BE0 1 0" & vbLf &
            "4876 4F73 1 0" & vbLf &
            "4877 7D21 1 0" & vbLf &
            "4878 51A8 1 0" & vbLf &
            "4879 6851 1 0" & vbLf &
            "487A 78BA 1 0" & vbLf &
            "487B 7267 1 0" & vbLf &
            "487C 4E26 1 0" & vbLf &
            "487D 5024 1 0" & vbLf &
            "487E 89B3 1 0" & vbLf &
            "487F 8CB4 1 0" & vbLf,
            "4880 7DAD 1 0" & vbLf &
            "4881 7D71 1 0" & vbLf &
            "4882 5BBF 1 0" & vbLf &
            "4883 4E21 1 0" & vbLf &
            "4884 7CD6 1 0" & vbLf &
            "4885 89AA 1 0" & vbLf &
            "4886 9332 1 0" & vbLf &
            "4887 6F84 1 0" & vbLf &
            "4888 65BD 1 0" & vbLf &
            "4889 5BB9 1 0" & vbLf &
            "488A 98DB 1 0" & vbLf &
            "488B 5C40 1 0" & vbLf &
            "488C 7950 1 0" & vbLf &
            "488D 904E 1 0" & vbLf &
            "488E 6C0F 1 0" & vbLf &
            "488F 6539 1 0" & vbLf &
            "4890 76E4 1 0" & vbLf &
            "4891 7A4D 1 0" & vbLf &
            "4892 6E0B 1 0" & vbLf &
            "4893 5DFB 1 0" & vbLf &
            "4894 6DF3 1 0" & vbLf &
            "4895 5FDC 1 0" & vbLf &
            "4896 4E89 1 0" & vbLf &
            "4897 8ECD 1 0" & vbLf &
            "4898 88C5 1 0" & vbLf &
            "4899 9178 1 0" & vbLf &
            "489A 7E54 1 0" & vbLf &
            "489B 67D3 1 0" & vbLf &
            "489C 5E1D 1 0" & vbLf &
            "489D 7DBF 1 0" & vbLf &
            "489E 7C89 1 0" & vbLf &
            "489F 822A 1 0" & vbLf &
            "48A0 7532 1 0" & vbLf &
            "48A1 5468 1 0" & vbLf &
            "48A2 4ED9 1 0" & vbLf &
            "48A3 5F85 1 0" & vbLf &
            "48A4 4F4E 1 0" & vbLf &
            "48A5 7DD1 1 0" & vbLf &
            "48A6 8EFD 1 0" & vbLf &
            "48A7 9EBB 1 0" & vbLf &
            "48A8 6176 1 0" & vbLf &
            "48A9 52B4 1 0" & vbLf &
            "48AA 78EF 1 0" & vbLf &
            "48AB 4E39 1 0" & vbLf &
            "48AC 80B2 1 0" & vbLf &
            "48AD 9650 1 0" & vbLf &
            "48AE 5C0E 1 0" & vbLf &
            "48AF 653E 1 0" & vbLf &
            "48B0 6643 1 0" & vbLf &
            "48B1 5EA7 1 0" & vbLf &
            "48B2 4EF6 1 0" & vbLf &
            "48B3 60F3 1 0" & vbLf &
            "48B4 9A13 1 0" & vbLf &
            "48B5 4ED5 1 0" & vbLf &
            "48B6 4F7F 1 0" & vbLf &
            "48B7 8F2A 1 0" & vbLf &
            "48B8 9854 1 0" & vbLf &
            "48B9 756A 1 0" & vbLf &
            "48BA 5F35 1 0" & vbLf &
            "48BB 805E 1 0" & vbLf &
            "48BC 4F9B 1 0" & vbLf &
            "48BD 6E6F 1 0" & vbLf &
            "48BE 6EB6 1 0" & vbLf &
            "48BF 6821 1 0" & vbLf &
            "48C0 9285 1 0" & vbLf &
            "48C1 92F3 1 0" & vbLf &
            "48C2 878D 1 0" & vbLf &
            "48C3 9756 1 0" & vbLf &
            "48C4 5199 1 0" & vbLf &
            "48C5 5B8C 1 0" & vbLf &
            "48C6 6E2F 1 0" & vbLf &
            "48C7 935B 1 0" & vbLf &
            "48C8 591C 1 0" & vbLf &
            "48C9 5145 1 0" & vbLf &
            "48CA 9F8D 1 0" & vbLf &
            "48CB 7DB1 1 0" & vbLf &
            "48CC 83F1 1 0" & vbLf &
            "48CD 901F 1 0" & vbLf &
            "48CE 52C9 1 0" & vbLf &
            "48CF 5237 1 0" & vbLf &
            "48D0 8D77 1 0" & vbLf &
            "48D1 6469 1 0" & vbLf &
            "48D2 53C2 1 0" & vbLf &
            "48D3 55B6 1 0" & vbLf &
            "48D4 7A42 1 0" & vbLf &
            "48D5 63A8 1 0" & vbLf &
            "48D6 8FD4 1 0" & vbLf &
            "48D7 8077 1 0" & vbLf &
            "48D8 6B62 1 0" & vbLf &
            "48D9 4F1D 1 0" & vbLf &
            "48DA 5E79 1 0" & vbLf &
            "48DB 7403 1 0" & vbLf &
            "48DC 6A29 1 0" & vbLf &
            "48DD 5C55 1 0" & vbLf &
            "48DE 5E61 1 0" & vbLf &
            "48DF 845B 1 0" & vbLf &
            "48E0 5EAD 1 0" & vbLf &
            "48E1 975E 1 0" & vbLf &
            "48E2 53F7 1 0" & vbLf &
            "48E3 5358 1 0" & vbLf &
            "48E4 6B73 1 0" & vbLf &
            "48E5 62E1 1 0" & vbLf &
            "48E6 51E6 1 0" & vbLf &
            "48E7 8A9E 1 0" & vbLf &
            "48E8 6628 1 0" & vbLf &
            "48E9 57DF 1 0" & vbLf &
            "48EA 6DF5 1 0" & vbLf &
            "48EB 518D 1 0" & vbLf &
            "48EC 50CD 1 0" & vbLf &
            "48ED 79D1 1 0" & vbLf &
            "48EE 9B5A 1 0" & vbLf &
            "48EF 7AEF 1 0" & vbLf &
            "48F0 9014 1 0" & vbLf &
            "48F1 6848 1 0" & vbLf &
            "48F2 5B57 1 0" & vbLf &
            "48F3 8AD6 1 0" & vbLf &
            "48F4 517C 1 0" & vbLf &
            "48F5 53C8 1 0" & vbLf &
            "48F6 632F 1 0" & vbLf &
            "48F7 6280 1 0" & vbLf &
            "48F8 5FB9 1 0" & vbLf &
            "48F9 672D 1 0" & vbLf &
            "48FA 7CFB 1 0" & vbLf &
            "48FB 5F93 1 0" & vbLf &
            "48FC 51B7 1 0" & vbLf &
            "48FD 614B 1 0" & vbLf &
            "48FE 5CF0 1 0" & vbLf &
            "4941 5931 1 0" & vbLf &
            "4942 539A 1 0" & vbLf &
            "4943 5074 1 0" & vbLf &
            "4944 6CE8 1 0" & vbLf &
            "4945 6E2C 1 0" & vbLf &
            "4946 9803 1 0" & vbLf &
            "4947 4E57 1 0" & vbLf &
            "4948 8A66 1 0" & vbLf &
            "4949 576A 1 0" & vbLf &
            "494A 8429 1 0" & vbLf &
            "494B 515A 1 0" & vbLf &
            "494C 6C7D 1 0" & vbLf &
            "494D 5B9D 1 0" & vbLf &
            "494E 606D 1 0" & vbLf &
            "494F 6A0B 1 0" & vbLf &
            "4950 6E29 1 0" & vbLf &
            "4951 6577 1 0" & vbLf &
            "4952 8AAC 1 0" & vbLf &
            "4953 82B8 1 0" & vbLf &
            "4954 544A 1 0" & vbLf &
            "4955 6B74 1 0" & vbLf &
            "4956 822C 1 0" & vbLf &
            "4957 98FE 1 0" & vbLf &
            "4958 793C 1 0" & vbLf &
            "4959 5C06 1 0" & vbLf &
            "495A 96E3 1 0" & vbLf &
            "495B 7802 1 0" & vbLf &
            "495C 5224 1 0" & vbLf &
            "495D 5F79 1 0" & vbLf &
            "495E 5F71 1 0" & vbLf &
            "495F 66FD 1 0" & vbLf &
            "4960 5E2F 1 0" & vbLf &
            "4961 9678 1 0" & vbLf &
            "4962 938C 1 0" & vbLf &
            "4963 8AC7 1 0" & vbLf &
            "4964 5F70 1 0" & vbLf &
            "4965 60AA 1 0" & vbLf &
            "4966 6A19 1 0" & vbLf &
            "4967 7533 1 0" & vbLf &
            "4968 5BB3 1 0" & vbLf &
            "4969 6BCD 1 0" & vbLf &
            "496A 88DC 1 0" & vbLf &
            "496B 5E4C 1 0" & vbLf &
            "496C 58F0 1 0" & vbLf &
            "496D 9664 1 0" & vbLf &
            "496E 7B39 1 0" & vbLf &
            "496F 5A66 1 0" & vbLf &
            "4970 4E7E 1 0" & vbLf &
            "4971 7AF6 1 0" & vbLf &
            "4972 829D 1 0" & vbLf &
            "4973 725B 1 0" & vbLf &
            "4974 8CB7 1 0" & vbLf &
            "4975 79FB 1 0" & vbLf &
            "4976 785D 1 0" & vbLf &
            "4977 8336 1 0" & vbLf &
            "4978 52B9 1 0" & vbLf &
            "4979 990A 1 0" & vbLf &
            "497A 52F2 1 0" & vbLf &
            "497B 80A5 1 0" & vbLf &
            "497C 8B19 1 0" & vbLf &
            "497D 7089 1 0" & vbLf &
            "497E 590F 1 0" & vbLf &
            "497F 5802 1 0" & vbLf &
            "4980 67CF 1 0" & vbLf &
            "4981 6255 1 0" & vbLf &
            "4982 5E30 1 0" & vbLf &
            "4983 713C 1 0" & vbLf &
            "4984 786B 1 0" & vbLf &
            "4985 8001 1 0" & vbLf &
            "4986 7A76 1 0" & vbLf &
            "4987 5BE9 1 0" & vbLf &
            "4988 91DD 1 0" & vbLf &
            "4989 65AD 1 0" & vbLf &
            "498A 5C04 1 0" & vbLf &
            "498B 5DEE 1 0" & vbLf &
            "498C 5D50 1 0" & vbLf &
            "498D 6298 1 0" & vbLf &
            "498E 8010 1 0" & vbLf &
            "498F 5BA3 1 0" & vbLf &
            "4990 59CB 1 0" & vbLf &
            "4991 5F8B 1 0" & vbLf &
            "4992 6B8B 1 0" & vbLf &
            "4993 666F 1 0" & vbLf &
            "4994 8C61 1 0" & vbLf &
            "4995 90F7 1 0" & vbLf &
            "4996 5353 1 0" & vbLf &
            "4997 96E2 1 0" & vbLf &
            "4998 85AB 1 0" & vbLf,
            "4999 6B7B 1 0" & vbLf &
            "499A 8015 1 0" & vbLf &
            "499B 64CD 1 0" & vbLf &
            "499C 4EAE 1 0" & vbLf &
            "499D 4E91 1 0" & vbLf &
            "499E 90E1 1 0" & vbLf &
            "499F 52E4 1 0" & vbLf &
            "49A0 6C42 1 0" & vbLf &
            "49A1 8CAB 1 0" & vbLf &
            "49A2 5B98 1 0" & vbLf &
            "49A3 59BB 1 0" & vbLf &
            "49A4 88CF 1 0" & vbLf &
            "49A5 773C 1 0" & vbLf &
            "49A6 4F2F 1 0" & vbLf &
            "49A7 7AAF 1 0" & vbLf &
            "49A8 7BC9 1 0" & vbLf &
            "49A9 968E 1 0" & vbLf &
            "49AA 63DB 1 0" & vbLf &
            "49AB 6842 1 0" & vbLf &
            "49AC 99C5 1 0" & vbLf &
            "49AD 68B6 1 0" & vbLf &
            "49AE 5747 1 0" & vbLf &
            "49AF 8CA1 1 0" & vbLf &
            "49B0 547D 1 0" & vbLf &
            "49B1 738B 1 0" & vbLf &
            "49B2 84B2 1 0" & vbLf &
            "49B3 90C1 1 0" & vbLf &
            "49B4 78E8 1 0" & vbLf &
            "49B5 7B11 1 0" & vbLf &
            "49B6 66F2 1 0" & vbLf &
            "49B7 6975 1 0" & vbLf &
            "49B8 5831 1 0" & vbLf &
            "49B9 63D0 1 0" & vbLf &
            "49BA 8A3C 1 0" & vbLf &
            "49BB 96EA 1 0" & vbLf &
            "49BC 9055 1 0" & vbLf &
            "49BD 88C1 1 0" & vbLf &
            "49BE 9996 1 0" & vbLf &
            "49BF 75C5 1 0" & vbLf &
            "49C0 6850 1 0" & vbLf &
            "49C1 4F59 1 0" & vbLf &
            "49C2 74E6 1 0" & vbLf &
            "49C3 4EE4 1 0" & vbLf &
            "49C4 5439 1 0" & vbLf &
            "49C5 732A 1 0" & vbLf &
            "49C6 672A 1 0" & vbLf &
            "49C7 525B 1 0" & vbLf &
            "49C8 8CA0 1 0" & vbLf &
            "49C9 4F34 1 0" & vbLf &
            "49CA 5100 1 0" & vbLf &
            "49CB 542B 1 0" & vbLf &
            "49CC 9069 1 0" & vbLf &
            "49CD 8FC4 1 0" & vbLf &
            "49CE 5C3B 1 0" & vbLf &
            "49CF 5DCC 1 0" & vbLf &
            "49D0 7B54 1 0" & vbLf &
            "49D1 8FFD 1 0" & vbLf &
            "49D2 8A0E 1 0" & vbLf &
            "49D3 4E08 1 0" & vbLf &
            "49D4 925B 1 0" & vbLf &
            "49D5 71C3 1 0" & vbLf &
            "49D6 8AB2 1 0" & vbLf &
            "49D7 70BA 1 0" & vbLf &
            "49D8 9662 1 0" & vbLf &
            "49D9 679A 1 0" & vbLf &
            "49DA 76AE 1 0" & vbLf &
            "49DB 8B77 1 0" & vbLf &
            "49DC 7DBE 1 0" & vbLf &
            "49DD 96E8 1 0" & vbLf &
            "49DE 6211 1 0" & vbLf &
            "49DF 5BC4 1 0" & vbLf &
            "49E0 837B 1 0" & vbLf &
            "49E1 62BC 1 0" & vbLf &
            "49E2 7D0D 1 0" & vbLf &
            "49E3 76E3 1 0" & vbLf &
            "49E4 7E2B 1 0" & vbLf &
            "49E5 964D 1 0" & vbLf &
            "49E6 572D 1 0" & vbLf &
            "49E7 7ADC 1 0" & vbLf &
            "49E8 7BC4 1 0" & vbLf &
            "49E9 6BBA 1 0" & vbLf &
            "49EA 8C9D 1 0" & vbLf &
            "49EB 698E 1 0" & vbLf &
            "49EC 9047 1 0" & vbLf &
            "49ED 6F14 1 0" & vbLf &
            "49EE 5360 1 0" & vbLf &
            "49EF 8FEB 1 0" & vbLf &
            "49F0 5287 1 0" & vbLf &
            "49F1 624D 1 0" & vbLf &
            "49F2 6566 1 0" & vbLf &
            "49F3 7D1A 1 0" & vbLf &
            "49F4 7D42 1 0" & vbLf &
            "49F5 6BCE 1 0" & vbLf &
            "49F6 7D79 1 0" & vbLf &
            "49F7 7E2E 1 0" & vbLf &
            "49F8 666E 1 0" & vbLf &
            "49F9 7965 1 0" & vbLf &
            "49FA 500B 1 0" & vbLf &
            "49FB 5C02 1 0" & vbLf &
            "49FC 99D2 1 0" & vbLf &
            "49FD 8A55 1 0" & vbLf &
            "49FE 7560 1 0" & vbLf &
            "4A41 5B58 1 0" & vbLf &
            "4A42 8089 1 0" & vbLf &
            "4A43 50BE 1 0" & vbLf &
            "4A44 5E2B 1 0" & vbLf &
            "4A45 6DB2 1 0" & vbLf &
            "4A46 4F8B 1 0" & vbLf &
            "4A47 81E3 1 0" & vbLf &
            "4A48 81F3 1 0" & vbLf &
            "4A49 56E0 1 0" & vbLf &
            "4A4A 7D99 1 0" & vbLf &
            "4A4B 5DF2 1 0" & vbLf &
            "4A4C 899A 1 0" & vbLf &
            "4A4D 6E9D 1 0" & vbLf &
            "4A4E 6D17 1 0" & vbLf &
            "4A4F 8AAD 1 0" & vbLf &
            "4A50 8996 1 0" & vbLf &
            "4A51 731B 1 0" & vbLf &
            "4A52 5DE8 1 0" & vbLf &
            "4A53 7DB2 1 0" & vbLf &
            "4A54 888B 1 0" & vbLf &
            "4A55 4EFB 1 0" & vbLf &
            "4A56 5BC6 1 0" & vbLf &
            "4A57 8896 1 0" & vbLf &
            "4A58 6CC1 1 0" & vbLf &
            "4A59 8457 1 0" & vbLf &
            "4A5A 8F03 1 0" & vbLf &
            "4A5B 6BC5 1 0" & vbLf &
            "4A5C 97FF 1 0" & vbLf &
            "4A5D 8CA9 1 0" & vbLf &
            "4A5E 5E45 1 0" & vbLf &
            "4A5F 82E6 1 0" & vbLf &
            "4A60 63AA 1 0" & vbLf &
            "4A61 5F81 1 0" & vbLf &
            "4A62 78C1 1 0" & vbLf &
            "4A63 821E 1 0" & vbLf &
            "4A64 52AA 1 0" & vbLf &
            "4A65 7AAA 1 0" & vbLf &
            "4A66 5999 1 0" & vbLf &
            "4A67 6297 1 0" & vbLf &
            "4A68 8F14 1 0" & vbLf &
            "4A69 7FD2 1 0" & vbLf &
            "4A6A 4FC3 1 0" & vbLf &
            "4A6B 54C9 1 0" & vbLf &
            "4A6C 967A 1 0" & vbLf &
            "4A6D 66F4 1 0" & vbLf &
            "4A6E 8B1B 1 0" & vbLf &
            "4A6F 5E72 1 0" & vbLf &
            "4A70 5FA9 1 0" & vbLf &
            "4A71 8A2A 1 0" & vbLf &
            "4A72 6D3E 1 0" & vbLf &
            "4A73 7763 1 0" & vbLf &
            "4A74 6483 1 0" & vbLf &
            "4A75 8B58 1 0" & vbLf &
            "4A76 614E 1 0" & vbLf &
            "4A77 5A5A 1 0" & vbLf &
            "4A78 8D85 1 0" & vbLf &
            "4A79 71D0 1 0" & vbLf &
            "4A7A 983C 1 0" & vbLf &
            "4A7B 72E9 1 0" & vbLf &
            "4A7C 583A 1 0" & vbLf &
            "4A7D 5DFE 1 0" & vbLf &
            "4A7E 8A8D 1 0" & vbLf &
            "4A7F 67C4 1 0" & vbLf &
            "4A80 7DE0 1 0" & vbLf &
            "4A81 4F11 1 0" & vbLf &
            "4A82 77ED 1 0" & vbLf &
            "4A83 4F0F 1 0" & vbLf &
            "4A84 5BC5 1 0" & vbLf &
            "4A85 629C 1 0" & vbLf &
            "4A86 5C3C 1 0" & vbLf &
            "4A87 533B 1 0" & vbLf &
            "4A88 6DC0 1 0" & vbLf &
            "4A89 81FC 1 0" & vbLf &
            "4A8A 96D1 1 0" & vbLf &
            "4A8B 904A 1 0" & vbLf &
            "4A8C 6D6E 1 0" & vbLf &
            "4A8D 93E1 1 0" & vbLf &
            "4A8E 5C64 1 0" & vbLf &
            "4A8F 98FC 1 0" & vbLf &
            "4A90 524A 1 0" & vbLf &
            "4A91 6DFB 1 0" & vbLf &
            "4A92 8584 1 0" & vbLf &
            "4A93 968A 1 0" & vbLf &
            "4A94 56FA 1 0" & vbLf &
            "4A95 5883 1 0" & vbLf &
            "4A96 7766 1 0" & vbLf &
            "4A97 9805 1 0" & vbLf &
            "4A98 4E73 1 0" & vbLf &
            "4A99 8C46 1 0" & vbLf &
            "4A9A 8A31 1 0" & vbLf &
            "4A9B 7DD2 1 0" & vbLf &
            "4A9C 8FF0 1 0" & vbLf &
            "4A9D 6D6A 1 0" & vbLf &
            "4A9E 4F9D 1 0" & vbLf &
            "4A9F 6B6F 1 0" & vbLf &
            "4AA0 6B27 1 0" & vbLf &
            "4AA1 62C5 1 0" & vbLf &
            "4AA2 511F 1 0" & vbLf &
            "4AA3 9769 1 0" & vbLf &
            "4AA4 5374 1 0" & vbLf &
            "4AA5 9AA8 1 0" & vbLf &
            "4AA6 6775 1 0" & vbLf &
            "4AA7 887F 1 0" & vbLf &
            "4AA8 5305 1 0" & vbLf &
            "4AA9 7570 1 0" & vbLf &
            "4AAA 8D70 1 0" & vbLf &
            "4AAB 864E 1 0" & vbLf &
            "4AAC 5CEF 1 0" & vbLf &
            "4AAD 8CDE 1 0" & vbLf &
            "4AAE 5FF5 1 0" & vbLf &
            "4AAF 725F 1 0" & vbLf &
            "4AB0 7686 1 0" & vbLf &
            "4AB1 609F 1 0" & vbLf,
            "4AB2 80CC 1 0" & vbLf &
            "4AB3 59EB 1 0" & vbLf &
            "4AB4 8131 1 0" & vbLf &
            "4AB5 5E0C 1 0" & vbLf &
            "4AB6 8A17 1 0" & vbLf &
            "4AB7 9676 1 0" & vbLf &
            "4AB8 82D7 1 0" & vbLf &
            "4AB9 74B0 1 0" & vbLf &
            "4ABA 84B8 1 0" & vbLf &
            "4ABB 50D5 1 0" & vbLf &
            "4ABC 96F2 1 0" & vbLf &
            "4ABD 7248 1 0" & vbLf &
            "4ABE 7834 1 0" & vbLf &
            "4ABF 6DD1 1 0" & vbLf &
            "4AC0 6E09 1 0" & vbLf &
            "4AC1 67FF 1 0" & vbLf &
            "4AC2 6F54 1 0" & vbLf &
            "4AC3 5915 1 0" & vbLf &
            "4AC4 500D 1 0" & vbLf &
            "4AC5 72AC 1 0" & vbLf &
            "4AC6 9EC4 1 0" & vbLf &
            "4AC7 7B46 1 0" & vbLf &
            "4AC8 9B3C 1 0" & vbLf &
            "4AC9 6563 1 0" & vbLf &
            "4ACA 53BB 1 0" & vbLf &
            "4ACB 8A98 1 0" & vbLf &
            "4ACC 91DC 1 0" & vbLf &
            "4ACD 9818 1 0" & vbLf &
            "4ACE 6FC3 1 0" & vbLf &
            "4ACF 65C5 1 0" & vbLf &
            "4AD0 501F 1 0" & vbLf &
            "4AD1 7F8A 1 0" & vbLf &
            "4AD2 6F64 1 0" & vbLf &
            "4AD3 9031 1 0" & vbLf &
            "4AD4 5F3E 1 0" & vbLf &
            "4AD5 63F4 1 0" & vbLf &
            "4AD6 9038 1 0" & vbLf &
            "4AD7 8B66 1 0" & vbLf &
            "4AD8 7BE4 1 0" & vbLf &
            "4AD9 7206 1 0" & vbLf &
            "4ADA 6843 1 0" & vbLf &
            "4ADB 72EC 1 0" & vbLf &
            "4ADC 65CF 1 0" & vbLf &
            "4ADD 82A6 1 0" & vbLf &
            "4ADE 5BA2 1 0" & vbLf &
            "4ADF 6960 1 0" & vbLf &
            "4AE0 9EA6 1 0" & vbLf &
            "4AE1 52DF 1 0" & vbLf &
            "4AE2 6790 1 0" & vbLf &
            "4AE3 639B 1 0" & vbLf &
            "4AE4 7D75 1 0" & vbLf &
            "4AE5 9855 1 0" & vbLf &
            "4AE6 5DF3 1 0" & vbLf &
            "4AE7 5805 1 0" & vbLf &
            "4AE8 8ACB 1 0" & vbLf &
            "4AE9 95A3 1 0" & vbLf &
            "4AEA 8863 1 0" & vbLf &
            "4AEB 8CA8 1 0" & vbLf &
            "4AEC 5B63 1 0" & vbLf &
            "4AED 5E8A 1 0" & vbLf &
            "4AEE 5449 1 0" & vbLf &
            "4AEF 786C 1 0" & vbLf &
            "4AF0 7D2B 1 0" & vbLf &
            "4AF1 8CA2 1 0" & vbLf &
            "4AF2 5352 1 0" & vbLf &
            "4AF3 7D76 1 0" & vbLf &
            "4AF4 8CB8 1 0" & vbLf &
            "4AF5 7070 1 0" & vbLf &
            "4AF6 547C 1 0" & vbLf &
            "4AF7 6545 1 0" & vbLf &
            "4AF8 6676 1 0" & vbLf &
            "4AF9 73B2 1 0" & vbLf &
            "4AFA 56F2 1 0" & vbLf &
            "4AFB 7BB1 1 0" & vbLf &
            "4AFC 58A8 1 0" & vbLf &
            "4AFD 7A81 1 0" & vbLf &
            "4AFE 66AE 1 0" & vbLf &
            "4B41 8087 1 0" & vbLf &
            "4B42 59FF 1 0" & vbLf &
            "4B43 8840 1 0" & vbLf &
            "4B44 56F0 1 0" & vbLf &
            "4B45 7B51 1 0" & vbLf &
            "4B46 6DF7 1 0" & vbLf &
            "4B47 5F01 1 0" & vbLf &
            "4B48 934B 1 0" & vbLf &
            "4B49 9000 1 0" & vbLf &
            "4B4A 4FE3 1 0" & vbLf &
            "4B4B 675F 1 0" & vbLf &
            "4B4C 4FBF 1 0" & vbLf &
            "4B4D 8CC3 1 0" & vbLf &
            "4B4E 526F 1 0" & vbLf &
            "4B4F 63A1 1 0" & vbLf &
            "4B50 5442 1 0" & vbLf &
            "4B51 8907 1 0" & vbLf &
            "4B52 698A 1 0" & vbLf &
            "4B53 5E2D 1 0" & vbLf &
            "4B54 5A18 1 0" & vbLf &
            "4B55 7518 1 0" & vbLf &
            "4B56 514D 1 0" & vbLf &
            "4B57 5E7E 1 0" & vbLf &
            "4B58 50B5 1 0" & vbLf &
            "4B59 5BDD 1 0" & vbLf &
            "4B5A 68D2 1 0" & vbLf &
            "4B5B 745E 1 0" & vbLf &
            "4B5C 69FB 1 0" & vbLf &
            "4B5D 5FAE 1 0" & vbLf &
            "4B5E 55E3 1 0" & vbLf &
            "4B5F 8A70 1 0" & vbLf &
            "4B60 5BF8 1 0" & vbLf &
            "4B61 5824 1 0" & vbLf &
            "4B62 8358 1 0" & vbLf &
            "4B63 5F13 1 0" & vbLf &
            "4B64 5E95 1 0" & vbLf &
            "4B65 706F 1 0" & vbLf &
            "4B66 751A 1 0" & vbLf &
            "4B67 7D05 1 0" & vbLf &
            "4B68 60E3 1 0" & vbLf &
            "4B69 7E70 1 0" & vbLf &
            "4B6A 5012 1 0" & vbLf &
            "4B6B 5238 1 0" & vbLf &
            "4B6C 83EF 1 0" & vbLf &
            "4B6D 5373 1 0" & vbLf &
            "4B6E 5F31 1 0" & vbLf &
            "4B6F 6A2B 1 0" & vbLf &
            "4B70 9CF4 1 0" & vbLf &
            "4B71 53CC 1 0" & vbLf &
            "4B72 6D32 1 0" & vbLf &
            "4B73 4EAB 1 0" & vbLf &
            "4B74 4E92 1 0" & vbLf &
            "4B75 842C 1 0" & vbLf &
            "4B76 8A8C 1 0" & vbLf &
            "4B77 65E2 1 0" & vbLf &
            "4B78 6F01 1 0" & vbLf &
            "4B79 80A9 1 0" & vbLf &
            "4B7A 9DF9 1 0" & vbLf &
            "4B7B 8B72 1 0" & vbLf &
            "4B7C 7B52 1 0" & vbLf &
            "4B7D 9589 1 0" & vbLf &
            "4B7E 6D74 1 0" & vbLf &
            "4B7F 63A2 1 0" & vbLf &
            "4B80 6590 1 0" & vbLf &
            "4B81 5BD2 1 0" & vbLf &
            "4B82 6319 1 0" & vbLf &
            "4B83 8AB0 1 0" & vbLf &
            "4B84 76DF 1 0" & vbLf &
            "4B85 99A8 1 0" & vbLf &
            "4B86 7A74 1 0" & vbLf &
            "4B87 8236 1 0" & vbLf &
            "4B88 8846 1 0" & vbLf &
            "4B89 8061 1 0" & vbLf &
            "4B8A 6557 1 0" & vbLf &
            "4B8B 5922 1 0" & vbLf &
            "4B8C 9644 1 0" & vbLf &
            "4B8D 88AB 1 0" & vbLf &
            "4B8E 9326 1 0" & vbLf &
            "4B8F 7B4B 1 0" & vbLf &
            "4B90 62B5 1 0" & vbLf &
            "4B91 5371 1 0" & vbLf &
            "4B92 5E81 1 0" & vbLf &
            "4B93 5BDF 1 0" & vbLf &
            "4B94 4F75 1 0" & vbLf &
            "4B95 58C1 1 0" & vbLf &
            "4B96 7058 1 0" & vbLf &
            "4B97 7DCA 1 0" & vbLf &
            "4B98 5438 1 0" & vbLf &
            "4B99 73E0 1 0" & vbLf &
            "4B9A 52D8 1 0" & vbLf &
            "4B9B 5208 1 0" & vbLf &
            "4B9C 78D0 1 0" & vbLf &
            "4B9D 6B23 1 0" & vbLf &
            "4B9E 6838 1 0" & vbLf &
            "4B9F 4E43 1 0" & vbLf &
            "4BA0 690E 1 0" & vbLf &
            "4BA1 8377 1 0" & vbLf &
            "4BA2 6ED1 1 0" & vbLf &
            "4BA3 98F2 1 0" & vbLf &
            "4BA4 8170 1 0" & vbLf &
            "4BA5 8857 1 0" & vbLf &
            "4BA6 8EF8 1 0" & vbLf &
            "4BA7 798E 1 0" & vbLf &
            "4BA8 83DC 1 0" & vbLf &
            "4BA9 8FCE 1 0" & vbLf &
            "4BAA 7E01 1 0" & vbLf &
            "4BAB 5510 1 0" & vbLf &
            "4BAC 4EA8 1 0" & vbLf &
            "4BAD 8A33 1 0" & vbLf &
            "4BAE 9162 1 0" & vbLf &
            "4BAF 5EFB 1 0" & vbLf &
            "4BB0 606F 1 0" & vbLf &
            "4BB1 4E86 1 0" & vbLf &
            "4BB2 664B 1 0" & vbLf &
            "4BB3 6368 1 0" & vbLf &
            "4BB4 5217 1 0" & vbLf &
            "4BB5 8056 1 0" & vbLf &
            "4BB6 51FD 1 0" & vbLf &
            "4BB7 7642 1 0" & vbLf &
            "4BB8 821F 1 0" & vbLf &
            "4BB9 9685 1 0" & vbLf &
            "4BBA 50CF 1 0" & vbLf &
            "4BBB 662F 1 0" & vbLf &
            "4BBC 4F3C 1 0" & vbLf &
            "4BBD 4E59 1 0" & vbLf &
            "4BBE 6A3D 1 0" & vbLf &
            "4BBF 4E71 1 0" & vbLf &
            "4BC0 523A 1 0" & vbLf &
            "4BC1 8ACF 1 0" & vbLf &
            "4BC2 6A58 1 0" & vbLf &
            "4BC3 66FF 1 0" & vbLf &
            "4BC4 670B 1 0" & vbLf &
            "4BC5 653B 1 0" & vbLf &
            "4BC6 9732 1 0" & vbLf &
            "4BC7 5EC3 1 0" & vbLf &
            "4BC8 8A13 1 0" & vbLf &
            "4BC9 5782 1 0" & vbLf &
            "4BCA 604B 1 0" & vbLf,
            "4BCB 866B 1 0" & vbLf &
            "4BCC 95D8 1 0" & vbLf &
            "4BCD 60A9 1 0" & vbLf &
            "4BCE 4E01 1 0" & vbLf &
            "4BCF 63CF 1 0" & vbLf &
            "4BD0 6FC0 1 0" & vbLf &
            "4BD1 659C 1 0" & vbLf &
            "4BD2 8CAC 1 0" & vbLf &
            "4BD3 8305 1 0" & vbLf &
            "4BD4 7CA7 1 0" & vbLf &
            "4BD5 6050 1 0" & vbLf &
            "4BD6 96F7 1 0" & vbLf &
            "4BD7 5FCD 1 0" & vbLf &
            "4BD8 640D 1 0" & vbLf &
            "4BD9 5B54 1 0" & vbLf &
            "4BDA 900F 1 0" & vbLf &
            "4BDB 62D3 1 0" & vbLf &
            "4BDC 59B9 1 0" & vbLf &
            "4BDD 7159 1 0" & vbLf &
            "4BDE 51AC 1 0" & vbLf &
            "4BDF 79F0 1 0" & vbLf &
            "4BE0 552F 1 0" & vbLf &
            "4BE1 5275 1 0" & vbLf &
            "4BE2 6697 1 0" & vbLf &
            "4BE3 80F8 1 0" & vbLf &
            "4BE4 4E98 1 0" & vbLf &
            "4BE5 4ECF 1 0" & vbLf &
            "4BE6 51CD 1 0" & vbLf &
            "4BE7 9D5C 1 0" & vbLf &
            "4BE8 5144 1 0" & vbLf &
            "4BE9 7A93 1 0" & vbLf &
            "4BEA 67F1 1 0" & vbLf &
            "4BEB 5841 1 0" & vbLf &
            "4BEC 7C21 1 0" & vbLf &
            "4BED 8861 1 0" & vbLf &
            "4BEE 5C31 1 0" & vbLf &
            "4BEF 68DA 1 0" & vbLf &
            "4BF0 91E7 1 0" & vbLf &
            "4BF1 9DF2 1 0" & vbLf &
            "4BF2 63EE 1 0" & vbLf &
            "4BF3 6575 1 0" & vbLf &
            "4BF4 84EE 1 0" & vbLf &
            "4BF5 523B 1 0" & vbLf &
            "4BF6 6B32 1 0" & vbLf &
            "4BF7 7C98 1 0" & vbLf &
            "4BF8 5982 1 0" & vbLf &
            "4BF9 969C 1 0" & vbLf &
            "4BFA 8987 1 0" & vbLf &
            "4BFB 7C9F 1 0" & vbLf &
            "4BFC 9006 1 0" & vbLf &
            "4BFD 62DB 1 0" & vbLf &
            "4BFE 66DC 1 0" & vbLf &
            "4C41 6355 1 0" & vbLf &
            "4C42 6982 1 0" & vbLf &
            "4C43 50AC 1 0" & vbLf &
            "4C44 623B 1 0" & vbLf &
            "4C45 5FD8 1 0" & vbLf &
            "4C46 63DA 1 0" & vbLf &
            "4C47 75DB 1 0" & vbLf &
            "4C48 627F 1 0" & vbLf &
            "4C49 616E 1 0" & vbLf &
            "4C4A 8266 1 0" & vbLf &
            "4C4B 7C95 1 0" & vbLf &
            "4C4C 716E 1 0" & vbLf &
            "4C4D 96C7 1 0" & vbLf &
            "4C4E 7F6A 1 0" & vbLf &
            "4C4F 5426 1 0" & vbLf &
            "4C50 5200 1 0" & vbLf &
            "4C51 83D3 1 0" & vbLf &
            "4C52 5211 1 0" & vbLf &
            "4C53 594F 1 0" & vbLf &
            "4C54 9D28 1 0" & vbLf &
            "4C55 574A 1 0" & vbLf &
            "4C56 66C7 1 0" & vbLf &
            "4C57 9858 1 0" & vbLf &
            "4C58 820E 1 0" & vbLf &
            "4C59 6614 1 0" & vbLf &
            "4C5A 733F 1 0" & vbLf &
            "4C5B 50B7 1 0" & vbLf &
            "4C5C 6551 1 0" & vbLf &
            "4C5D 5EB8 1 0" & vbLf &
            "4C5E 5B6B 1 0" & vbLf &
            "4C5F 55AC 1 0" & vbLf &
            "4C60 5FEB 1 0" & vbLf &
            "4C61 6388 1 0" & vbLf &
            "4C62 8CAF 1 0" & vbLf &
            "4C63 676F 1 0" & vbLf &
            "4C64 5951 1 0" & vbLf &
            "4C65 5A01 1 0" & vbLf &
            "4C66 71E5 1 0" & vbLf &
            "4C67 5DE3 1 0" & vbLf &
            "4C68 8C6A 1 0" & vbLf &
            "4C69 6271 1 0" & vbLf &
            "4C6A 81F4 1 0" & vbLf &
            "4C6B 5C3A 1 0" & vbLf &
            "4C6C 5F92 1 0" & vbLf &
            "4C6D 9045 1 0" & vbLf &
            "4C6E 7384 1 0" & vbLf &
            "4C6F 7149 1 0" & vbLf &
            "4C70 79D8 1 0" & vbLf &
            "4C71 796D 1 0" & vbLf &
            "4C72 9003 1 0" & vbLf &
            "4C73 83CC 1 0" & vbLf &
            "4C74 5FB4 1 0" & vbLf &
            "4C75 5B8D 1 0" & vbLf &
            "4C76 6279 1 0" & vbLf &
            "4C77 64AE 1 0" & vbLf &
            "4C78 7D18 1 0" & vbLf &
            "4C79 723E 1 0" & vbLf &
            "4C7A 5BEE 1 0" & vbLf &
            "4C7B 65E7 1 0" & vbLf &
            "4C7C 8D08 1 0" & vbLf &
            "4C7D 9E78 1 0" & vbLf &
            "4C7D 9E7C 1 1" & vbLf &
            "4C7E 52E7 1 0" & vbLf &
            "4C7F 5D07 1 0" & vbLf &
            "4C80 9F62 1 0" & vbLf &
            "4C81 6069 1 0" & vbLf &
            "4C82 536F 1 0" & vbLf &
            "4C83 6681 1 0" & vbLf &
            "4C84 9663 1 0" & vbLf &
            "4C85 5E3D 1 0" & vbLf &
            "4C86 62B1 1 0" & vbLf &
            "4C87 722A 1 0" & vbLf &
            "4C88 6E4A 1 0" & vbLf &
            "4C89 93AE 1 0" & vbLf &
            "4C8A 79E6 1 0" & vbLf &
            "4C8B 53E5 1 0" & vbLf &
            "4C8C 809D 1 0" & vbLf &
            "4C8D 88FE 1 0" & vbLf &
            "4C8E 53B3 1 0" & vbLf &
            "4C8F 6C88 1 0" & vbLf &
            "4C90 6E7F 1 0" & vbLf &
            "4C91 5141 1 0" & vbLf &
            "4C92 9091 1 0" & vbLf &
            "4C93 6F6E 1 0" & vbLf &
            "4C94 84C4 1 0" & vbLf &
            "4C95 85EA 1 0" & vbLf &
            "4C96 8129 1 0" & vbLf &
            "4C97 6BD2 1 0" & vbLf &
            "4C98 663C 1 0" & vbLf &
            "4C99 7F72 1 0" & vbLf &
            "4C9A 73C2 1 0" & vbLf &
            "4C9B 5F1F 1 0" & vbLf &
            "4C9C 790E 1 0" & vbLf &
            "4C9D 60B2 1 0" & vbLf &
            "4C9E 72ED 1 0" & vbLf &
            "4C9F 58EE 1 0" & vbLf &
            "4CA0 8179 1 0" & vbLf &
            "4CA1 8E8D 1 0" & vbLf &
            "4CA2 5C65 1 0" & vbLf &
            "4CA3 5DE7 1 0" & vbLf &
            "4CA4 6C37 1 0" & vbLf &
            "4CA5 6DE1 1 0" & vbLf &
            "4CA6 862D 1 0" & vbLf &
            "4CA7 72AF 1 0" & vbLf &
            "4CA8 8E0A 1 0" & vbLf &
            "4CA9 7C92 1 0" & vbLf &
            "4CAA 8218 1 0" & vbLf &
            "4CAB 8033 1 0" & vbLf &
            "4CAC 63A7 1 0" & vbLf &
            "4CAD 9291 1 0" & vbLf &
            "4CAE 5019 1 0" & vbLf &
            "4CAF 8155 1 0" & vbLf &
            "4CB0 8A69 1 0" & vbLf &
            "4CB1 8EDF 1 0" & vbLf &
            "4CB2 66B4 1 0" & vbLf &
            "4CB3 8133 1 0" & vbLf &
            "4CB4 7591 1 0" & vbLf &
            "4CB5 6B20 1 0" & vbLf &
            "4CB6 6669 1 0" & vbLf &
            "4CB7 90F5 1 0" & vbLf &
            "4CB8 4E32 1 0" & vbLf &
            "4CB9 73EA 1 0" & vbLf &
            "4CBA 693F 1 0" & vbLf &
            "4CBB 7687 1 0" & vbLf &
            "4CBC 707D 1 0" & vbLf &
            "4CBD 7D3A 1 0" & vbLf &
            "4CBE 6148 1 0" & vbLf &
            "4CBF 8607 1 0" & vbLf &
            "4CC0 99FF 1 0" & vbLf &
            "4CC1 59C9 1 0" & vbLf &
            "4CC2 7832 1 0" & vbLf &
            "4CC3 7815 1 0" & vbLf &
            "4CC4 907F 1 0" & vbLf &
            "4CC5 80A1 1 0" & vbLf &
            "4CC6 5C3F 1 0" & vbLf &
            "4CC7 66A2 1 0" & vbLf &
            "4CC8 9418 1 0" & vbLf &
            "4CC9 6D44 1 0" & vbLf &
            "4CCA 5E55 1 0" & vbLf &
            "4CCB 5854 1 0" & vbLf &
            "4CCC 7B95 1 0" & vbLf &
            "4CCD 8DE1 1 0" & vbLf &
            "4CCE 4EA1 1 0" & vbLf &
            "4CCF 8C5A 1 0" & vbLf &
            "4CD0 81E8 1 0" & vbLf &
            "4CD1 89E6 1 0" & vbLf &
            "4CD2 9670 1 0" & vbLf &
            "4CD3 5263 1 0" & vbLf &
            "4CD4 74F6 1 0" & vbLf &
            "4CD5 9A5A 1 0" & vbLf &
            "4CD6 6012 1 0" & vbLf &
            "4CD7 520A 1 0" & vbLf &
            "4CD8 7434 1 0" & vbLf &
            "4CD9 9801 1 0" & vbLf &
            "4CDA 907A 1 0" & vbLf &
            "4CDB 5504 1 0" & vbLf &
            "4CDC 7956 1 0" & vbLf &
            "4CDD 5230 1 0" & vbLf &
            "4CDE 54B2 1 0" & vbLf &
            "4CDF 8A34 1 0" & vbLf &
            "4CE0 96A3 1 0" & vbLf &
            "4CE1 4FF3 1 0" & vbLf &
            "4CE2 9283 1 0" & vbLf,
            "4CE3 91E3 1 0" & vbLf &
            "4CE4 7D39 1 0" & vbLf &
            "4CE5 9688 1 0" & vbLf &
            "4CE6 4F51 1 0" & vbLf &
            "4CE7 7D61 1 0" & vbLf &
            "4CE8 5DBA 1 0" & vbLf &
            "4CE9 9BAE 1 0" & vbLf &
            "4CEA 5F80 1 0" & vbLf &
            "4CEB 795D 1 0" & vbLf &
            "4CEC 8597 1 0" & vbLf &
            "4CED 8DA3 1 0" & vbLf &
            "4CEE 7C60 1 0" & vbLf &
            "4CEF 5C0A 1 0" & vbLf &
            "4CF0 7565 1 0" & vbLf &
            "4CF1 85A9 1 0" & vbLf &
            "4CF2 63D6 1 0" & vbLf &
            "4CF3 9E97 1 0" & vbLf &
            "4CF4 7D22 1 0" & vbLf &
            "4CF5 5375 1 0" & vbLf &
            "4CF6 9AEA 1 0" & vbLf &
            "4CF7 9042 1 0" & vbLf &
            "4CF8 6B3D 1 0" & vbLf &
            "4CF9 7D0B 1 0" & vbLf &
            "4CFA 6392 1 0" & vbLf &
            "4CFB 80AA 1 0" & vbLf &
            "4CFC 7DE9 1 0" & vbLf &
            "4CFD 9F3B 1 0" & vbLf &
            "4CFE 99C6 1 0" & vbLf &
            "4D41 6D78 1 0" & vbLf &
            "4D42 6731 1 0" & vbLf &
            "4D43 5531 1 0" & vbLf &
            "4D44 6398 1 0" & vbLf &
            "4D45 7825 1 0" & vbLf &
            "4D46 5CB3 1 0" & vbLf &
            "4D47 5DE1 1 0" & vbLf &
            "4D48 92AD 1 0" & vbLf &
            "4D49 98FD 1 0" & vbLf &
            "4D4A 9810 1 0" & vbLf &
            "4D4B 6CE3 1 0" & vbLf &
            "4D4C 6B64 1 0" & vbLf &
            "4D4D 5321 1 0" & vbLf &
            "4D4E 6B53 1 0" & vbLf &
            "4D4F 5E8F 1 0" & vbLf &
            "4D50 7AE5 1 0" & vbLf &
            "4D51 502B 1 0" & vbLf &
            "4D52 6E56 1 0" & vbLf &
            "4D53 62BD 1 0" & vbLf &
            "4D54 8276 1 0" & vbLf &
            "4D55 6A9C 1 0" & vbLf &
            "4D56 4E18 1 0" & vbLf &
            "4D57 57F7 1 0" & vbLf &
            "4D58 752B 1 0" & vbLf &
            "4D59 7C97 1 0" & vbLf &
            "4D5A 82EB 1 0" & vbLf &
            "4D5B 9802 1 0" & vbLf &
            "4D5C 811A 1 0" & vbLf &
            "4D5D 73CD 1 0" & vbLf &
            "4D5E 8F9B 1 0" & vbLf &
            "4D5F 5C0B 1 0" & vbLf &
            "4D60 63E1 1 0" & vbLf &
            "4D61 7372 1 0" & vbLf &
            "4D62 8150 1 0" & vbLf &
            "4D63 80E1 1 0" & vbLf &
            "4D64 5B99 1 0" & vbLf &
            "4D65 76D7 1 0" & vbLf &
            "4D66 6291 1 0" & vbLf &
            "4D67 65EC 1 0" & vbLf &
            "4D68 8A3A 1 0" & vbLf &
            "4D69 5947 1 0" & vbLf &
            "4D6A 65E8 1 0" & vbLf &
            "4D6B 6E7E 1 0" & vbLf &
            "4D6C 6696 1 0" & vbLf &
            "4D6D 55AB 1 0" & vbLf &
            "4D6E 8F09 1 0" & vbLf &
            "4D6F 92ED 1 0" & vbLf &
            "4D70 9396 1 0" & vbLf &
            "4D71 4EEE 1 0" & vbLf &
            "4D72 755C 1 0" & vbLf &
            "4D73 6F38 1 0" & vbLf &
            "4D74 8F9E 1 0" & vbLf &
            "4D75 7981 1 0" & vbLf &
            "4D76 5C01 1 0" & vbLf &
            "4D77 62E0 1 0" & vbLf &
            "4D78 9BE8 1 0" & vbLf &
            "4D79 91C8 1 0" & vbLf &
            "4D7A 6276 1 0" & vbLf &
            "4D7B 65CB 1 0" & vbLf &
            "4D7C 8E0F 1 0" & vbLf &
            "4D7D 8B21 1 0" & vbLf &
            "4D7E 699B 1 0" & vbLf &
            "4D7F 6216 1 0" & vbLf &
            "4D80 5A92 1 0" & vbLf &
            "4D81 90B8 1 0" & vbLf &
            "4D82 50DA 1 0" & vbLf &
            "4D83 79DF 1 0" & vbLf &
            "4D84 6C41 1 0" & vbLf &
            "4D85 5270 1 0" & vbLf &
            "4D86 9175 1 0" & vbLf &
            "4D87 8B39 1 0" & vbLf &
            "4D88 685D 1 0" & vbLf &
            "4D89 5875 1 0" & vbLf &
            "4D8A 819C 1 0" & vbLf &
            "4D8B 5B9C 1 0" & vbLf &
            "4D8C 8A89 1 0" & vbLf &
            "4D8D 8A72 1 0" & vbLf &
            "4D8E 9D8F 1 0" & vbLf &
            "4D8F 6377 1 0" & vbLf &
            "4D90 5974 1 0" & vbLf &
            "4D91 8AA4 1 0" & vbLf &
            "4D92 52B1 1 0" & vbLf &
            "4D93 6962 1 0" & vbLf &
            "4D94 5C48 1 0" & vbLf &
            "4D95 9CE9 1 0" & vbLf &
            "4D96 673A 1 0" & vbLf &
            "4D97 75B2 1 0" & vbLf &
            "4D98 6D1E 1 0" & vbLf &
            "4D99 4F0D 1 0" & vbLf &
            "4D9A 7E6D 1 0" & vbLf &
            "4D9B 7B48 1 0" & vbLf &
            "4D9C 7FCC 1 0" & vbLf &
            "4D9D 65E6 1 0" & vbLf &
            "4D9E 59A5 1 0" & vbLf &
            "4D9F 79E9 1 0" & vbLf &
            "4DA0 6212 1 0" & vbLf &
            "4DA1 6EDE 1 0" & vbLf &
            "4DA2 770B 1 0" & vbLf &
            "4DA3 8CA7 1 0" & vbLf &
            "4DA4 65BC 1 0" & vbLf &
            "4DA5 885D 1 0" & vbLf &
            "4DA6 6ADB 1 0" & vbLf &
            "4DA7 5C4A 1 0" & vbLf &
            "4DA8 8074 1 0" & vbLf &
            "4DA9 9084 1 0" & vbLf &
            "4DAA 8ECC 1 0" & vbLf &
            "4DAB 65D7 1 0" & vbLf &
            "4DAC 57F9 1 0" & vbLf &
            "4DAD 708E 1 0" & vbLf &
            "4DAE 6F06 1 0" & vbLf &
            "4DAF 5E7C 1 0" & vbLf &
            "4DB0 77AC 1 0" & vbLf &
            "4DB1 4FF5 1 0" & vbLf &
            "4DB2 5949 1 0" & vbLf &
            "4DB3 81ED 1 0" & vbLf &
            "4DB4 9B45 1 0" & vbLf &
            "4DB5 7FFC 1 0" & vbLf &
            "4DB6 8178 1 0" & vbLf &
            "4DB7 69FD 1 0" & vbLf &
            "4DB8 6CCA 1 0" & vbLf &
            "4DB9 69C7 1 0" & vbLf &
            "4DBA 79D2 1 0" & vbLf &
            "4DBB 8B1D 1 0" & vbLf &
            "4DBC 9ED9 1 0" & vbLf &
            "4DBD 81D3 1 0" & vbLf &
            "4DBE 7A3C 1 0" & vbLf &
            "4DBF 7968 1 0" & vbLf &
            "4DC0 6F5C 1 0" & vbLf &
            "4DC1 63B2 1 0" & vbLf &
            "4DC2 8DDD 1 0" & vbLf &
            "4DC3 6383 1 0" & vbLf &
            "4DC4 6E9C 1 0" & vbLf &
            "4DC5 5E33 1 0" & vbLf &
            "4DC6 61F8 1 0" & vbLf &
            "4DC7 76BF 1 0" & vbLf &
            "4DC8 642C 1 0" & vbLf &
            "4DC9 7DB4 1 0" & vbLf &
            "4DCA 6247 1 0" & vbLf &
            "4DCB 6458 1 0" & vbLf &
            "4DCC 6816 1 0" & vbLf &
            "4DCD 5F69 1 0" & vbLf &
            "4DCE 9022 1 0" & vbLf &
            "4DCF 7A1A 1 0" & vbLf &
            "4DD0 82B9 1 0" & vbLf &
            "4DD1 70C8 1 0" & vbLf &
            "4DD2 9A12 1 0" & vbLf &
            "4DD3 6163 1 0" & vbLf &
            "4DD4 6FEF 1 0" & vbLf &
            "4DD5 53EB 1 0" & vbLf &
            "4DD6 9D3B 1 0" & vbLf &
            "4DD7 62FE 1 0" & vbLf &
            "4DD8 60A0 1 0" & vbLf &
            "4DD9 9591 1 0" & vbLf &
            "4DDA 6D99 1 0" & vbLf &
            "4DDB 6162 1 0" & vbLf &
            "4DDC 9298 1 0" & vbLf &
            "4DDD 635C 1 0" & vbLf &
            "4DDE 9707 1 0" & vbLf &
            "4DDF 8972 1 0" & vbLf &
            "4DE0 683D 1 0" & vbLf &
            "4DE1 51E1 1 0" & vbLf &
            "4DE2 9B54 1 0" & vbLf &
            "4DE3 608C 1 0" & vbLf &
            "4DE4 5B22 1 0" & vbLf &
            "4DE5 99C4 1 0" & vbLf &
            "4DE6 7126 1 0" & vbLf &
            "4DE7 8A73 1 0" & vbLf &
            "4DE8 971C 1 0" & vbLf &
            "4DE9 7396 1 0" & vbLf &
            "4DEA 67D4 1 0" & vbLf &
            "4DEB 60A3 1 0" & vbLf &
            "4DEC 4E11 1 0" & vbLf &
            "4DED 4EF0 1 0" & vbLf &
            "4DEE 8CDB 1 0" & vbLf &
            "4DEF 8CB0 1 0" & vbLf &
            "4DF0 7912 1 0" & vbLf &
            "4DF1 9774 1 0" & vbLf &
            "4DF2 8986 1 0" & vbLf &
            "4DF3 5146 1 0" & vbLf &
            "4DF4 57DC 1 0" & vbLf &
            "4DF5 99D0 1 0" & vbLf &
            "4DF6 80C3 1 0" & vbLf &
            "4DF7 8338 1 0" & vbLf &
            "4DF8 78A7 1 0" & vbLf &
            "4DF9 86CD 1 0" & vbLf &
            "4DFA 7F85 1 0" & vbLf &
            "4DFB 5049 1 0" & vbLf,
            "4DFC 8247 1 0" & vbLf &
            "4DFD 690B 1 0" & vbLf &
            "4DFE 7C4D 1 0" & vbLf &
            "4E41 53EA 1 0" & vbLf &
            "4E42 5F26 1 0" & vbLf &
            "4E43 6E25 1 0" & vbLf &
            "4E44 6881 1 0" & vbLf &
            "4E45 9375 1 0" & vbLf &
            "4E46 5DFD 1 0" & vbLf &
            "4E47 5347 1 0" & vbLf &
            "4E48 9727 1 0" & vbLf &
            "4E49 643A 1 0" & vbLf &
            "4E4A 75C7 1 0" & vbLf &
            "4E4B 6FA4 1 0" & vbLf &
            "4E4C 73A9 1 0" & vbLf &
            "4E4D 77E9 1 0" & vbLf &
            "4E4E 9451 1 0" & vbLf &
            "4E4F 8B5C 1 0" & vbLf &
            "4E50 808C 1 0" & vbLf &
            "4E51 674E 1 0" & vbLf &
            "4E52 4EAD 1 0" & vbLf &
            "4E53 582F 1 0" & vbLf &
            "4E54 7573 1 0" & vbLf &
            "4E55 8ED2 1 0" & vbLf &
            "4E56 6CE5 1 0" & vbLf &
            "4E57 9320 1 0" & vbLf &
            "4E58 8FF7 1 0" & vbLf &
            "4E59 7D33 1 0" & vbLf &
            "4E5A 72C2 1 0" & vbLf &
            "4E5B 8217 1 0" & vbLf &
            "4E5C 7422 1 0" & vbLf &
            "4E5D 82C5 1 0" & vbLf &
            "4E5E 9A30 1 0" & vbLf &
            "4E5F 773A 1 0" & vbLf &
            "4E60 5F84 1 0" & vbLf &
            "4E61 9673 1 0" & vbLf &
            "4E62 64AD 1 0" & vbLf &
            "4E63 920D 1 0" & vbLf &
            "4E64 74DC 1 0" & vbLf &
            "4E65 60C7 1 0" & vbLf &
            "4E66 86ED 1 0" & vbLf &
            "4E67 4FFA 1 0" & vbLf &
            "4E68 52A3 1 0" & vbLf &
            "4E69 6A3A 1 0" & vbLf &
            "4E6A 7720 1 0" & vbLf &
            "4E6B 5320 1 0" & vbLf &
            "4E6C 61B6 1 0" & vbLf &
            "4E6D 5674 1 0" & vbLf &
            "4E6E 8776 1 0" & vbLf &
            "4E6F 6CBF 1 0" & vbLf &
            "4E70 505C 1 0" & vbLf &
            "4E71 602A 1 0" & vbLf &
            "4E72 8466 1 0" & vbLf &
            "4E73 6B96 1 0" & vbLf &
            "4E74 6DBC 1 0" & vbLf &
            "4E75 97D3 1 0" & vbLf &
            "4E76 968F 1 0" & vbLf &
            "4E77 6876 1 0" & vbLf &
            "4E78 60D1 1 0" & vbLf &
            "4E79 5378 1 0" & vbLf &
            "4E7A 64A4 1 0" & vbLf &
            "4E7B 51A0 1 0" & vbLf &
            "4E7C 9154 1 0" & vbLf &
            "4E7D 5DF4 1 0" & vbLf &
            "4E7E 629E 1 0" & vbLf &
            "4E7F 5E63 1 0" & vbLf &
            "4E80 929A 1 0" & vbLf &
            "4E81 7693 1 0" & vbLf &
            "4E82 6C5A 1 0" & vbLf &
            "4E83 6597 1 0" & vbLf &
            "4E84 50E7 1 0" & vbLf &
            "4E85 7C82 1 0" & vbLf &
            "4E86 5F6B 1 0" & vbLf &
            "4E87 6CE1 1 0" & vbLf &
            "4E88 5F6C 1 0" & vbLf &
            "4E89 5AC1 1 0" & vbLf &
            "4E8A 6F2C 1 0" & vbLf &
            "4E8B 852D 1 0" & vbLf &
            "4E8C 6442 1 0" & vbLf &
            "4E8D 5750 1 0" & vbLf &
            "4E8E 58C7 1 0" & vbLf &
            "4E8F 8CFC 1 0" & vbLf &
            "4E90 8A5E 1 0" & vbLf &
            "4E91 7A7F 1 0" & vbLf &
            "4E92 689D 1 0" & vbLf &
            "4E93 7E26 1 0" & vbLf &
            "4E94 7A40 1 0" & vbLf &
            "4E95 7344 1 0" & vbLf &
            "4E96 8AEB 1 0" & vbLf &
            "4E97 4FD7 1 0" & vbLf &
            "4E98 7A63 1 0" & vbLf &
            "4E99 8036 1 0" & vbLf &
            "4E9A 7DEF 1 0" & vbLf &
            "4E9B 80C6 1 0" & vbLf &
            "4E9C 8AED 1 0" & vbLf &
            "4E9D 731F 1 0" & vbLf &
            "4E9E 8FEA 1 0" & vbLf &
            "4E9F 4F0E 1 0" & vbLf &
            "4EA0 758B 1 0" & vbLf &
            "4EA1 518A 1 0" & vbLf &
            "4EA2 6734 1 0" & vbLf &
            "4EA3 5FD9 1 0" & vbLf &
            "4EA4 61C7 1 0" & vbLf &
            "4EA5 65AF 1 0" & vbLf &
            "4EA6 9CF3 1 0" & vbLf &
            "4EA7 5ECA 1 0" & vbLf &
            "4EA8 9262 1 0" & vbLf &
            "4EA9 68DF 1 0" & vbLf &
            "4EAA 6CB8 1 0" & vbLf &
            "4EAB 80F4 1 0" & vbLf &
            "4EAC 57CB 1 0" & vbLf &
            "4EAD 6C99 1 0" & vbLf &
            "4EAE 96A0 1 0" & vbLf &
            "4EAF 5B64 1 0" & vbLf &
            "4EB0 58F1 1 0" & vbLf &
            "4EB1 68C4 1 0" & vbLf &
            "4EB2 5410 1 0" & vbLf &
            "4EB3 982C 1 0" & vbLf &
            "4EB3 9830 1 1" & vbLf &
            "4EB4 8A87 1 0" & vbLf &
            "4EB5 4E5E 1 0" & vbLf &
            "4EB6 6167 1 0" & vbLf &
            "4EB7 9BAB 1 0" & vbLf &
            "4EB8 90AA 1 0" & vbLf &
            "4EB9 55B0 1 0" & vbLf &
            "4EBA 82BD 1 0" & vbLf &
            "4EBB 596A 1 0" & vbLf &
            "4EBC 66F3 1 0" & vbLf &
            "4EBD 8299 1 0" & vbLf &
            "4EBE 5893 1 0" & vbLf &
            "4EBF 719F 1 0" & vbLf &
            "4EC0 6284 1 0" & vbLf &
            "4EC1 67D1 1 0" & vbLf &
            "4EC2 9063 1 0" & vbLf &
            "4EC3 5ACC 1 0" & vbLf &
            "4EC4 6C57 1 0" & vbLf &
            "4EC5 7CE7 1 0" & vbLf &
            "4EC6 5851 1 0" & vbLf &
            "4EC7 64B2 1 0" & vbLf &
            "4EC8 58CA 1 0" & vbLf &
            "4EC9 830E 1 0" & vbLf &
            "4ECA 5968 1 0" & vbLf &
            "4ECB 5302 1 0" & vbLf &
            "4ECC 5A46 1 0" & vbLf &
            "4ECD 8702 1 0" & vbLf &
            "4ECE 6065 1 0" & vbLf &
            "4ECF 72D9 1 0" & vbLf &
            "4ED0 89A7 1 0" & vbLf &
            "4ED1 6689 1 0" & vbLf &
            "4ED2 66F9 1 0" & vbLf &
            "4ED3 5D6F 1 0" & vbLf &
            "4ED4 5BB0 1 0" & vbLf &
            "4ED5 96BC 1 0" & vbLf &
            "4ED6 636E 1 0" & vbLf &
            "4ED7 60DC 1 0" & vbLf &
            "4ED8 7948 1 0" & vbLf &
            "4ED9 51DD 1 0" & vbLf &
            "4EDA 8606 1 0" & vbLf &
            "4EDB 5EC9 1 0" & vbLf &
            "4EDC 7554 1 0" & vbLf &
            "4EDD 596E 1 0" & vbLf &
            "4EDE 6B04 1 0" & vbLf &
            "4EDF 4F43 1 0" & vbLf &
            "4EE0 7B94 1 0" & vbLf &
            "4EE1 67DA 1 0" & vbLf &
            "4EE2 62DD 1 0" & vbLf &
            "4EE3 628A 1 0" & vbLf &
            "4EE4 971E 1 0" & vbLf &
            "4EE5 62ED 1 0" & vbLf &
            "4EE6 6EC5 1 0" & vbLf &
            "4EE7 508D 1 0" & vbLf &
            "4EE8 67B6 1 0" & vbLf &
            "4EE9 80E4 1 0" & vbLf &
            "4EEA 9EBF 1 0" & vbLf &
            "4EEB 5EB5 1 0" & vbLf &
            "4EEC 638C 1 0" & vbLf &
            "4EED 85CD 1 0" & vbLf &
            "4EEE 9867 1 0" & vbLf &
            "4EEF 52C5 1 0" & vbLf &
            "4EF0 6016 1 0" & vbLf &
            "4EF1 68CB 1 0" & vbLf &
            "4EF2 61D0 1 0" & vbLf &
            "4EF3 5751 1 0" & vbLf &
            "4EF4 8F29 1 0" & vbLf &
            "4EF5 5FAA 1 0" & vbLf &
            "4EF6 81A8 1 0" & vbLf &
            "4EF7 7D62 1 0" & vbLf &
            "4EF8 71C8 1 0" & vbLf &
            "4EF9 54C0 1 0" & vbLf &
            "4EFA 69CC 1 0" & vbLf &
            "4EFB 6B3E 1 0" & vbLf &
            "4EFC 65AC 1 0" & vbLf &
            "4EFD 63C3 1 0" & vbLf &
            "4EFE 4F46 1 0" & vbLf &
            "4F41 7B1B 1 0" & vbLf &
            "4F42 6B86 1 0" & vbLf &
            "4F43 88F8 1 0" & vbLf &
            "4F44 5203 1 0" & vbLf &
            "4F45 732E 1 0" & vbLf &
            "4F46 6687 1 0" & vbLf &
            "4F47 7D17 1 0" & vbLf &
            "4F48 57F4 1 0" & vbLf &
            "4F49 570F 1 0" & vbLf &
            "4F4A 618E 1 0" & vbLf &
            "4F4B 970A 1 0" & vbLf &
            "4F4C 7C3F 1 0" & vbLf &
            "4F4D 8B00 1 0" & vbLf &
            "4F4E 7881 1 0" & vbLf &
            "4F4F 8CE0 1 0" & vbLf &
            "4F50 548B 1 0" & vbLf &
            "4F51 7B87 1 0" & vbLf &
            "4F52 745B 1 0" & vbLf &
            "4F53 7C11 1 0" & vbLf &
            "4F54 8870 1 0" & vbLf &
            "4F55 5398 1 0" & vbLf,
            "4F56 5448 1 0" & vbLf &
            "4F57 6CF3 1 0" & vbLf &
            "4F58 6F22 1 0" & vbLf &
            "4F59 53F6 1 0" & vbLf &
            "4F5A 88B4 1 0" & vbLf &
            "4F5B 5301 1 0" & vbLf &
            "4F5C 7A6B 1 0" & vbLf &
            "4F5D 8695 1 0" & vbLf &
            "4F5E 586B 1 0" & vbLf &
            "4F5E 5861 1 1" & vbLf &
            "4F5F 5D29 1 0" & vbLf &
            "4F60 88C2 1 0" & vbLf &
            "4F61 62D2 1 0" & vbLf &
            "4F62 4E1E 1 0" & vbLf &
            "4F63 5036 1 0" & vbLf &
            "4F64 96C0 1 0" & vbLf &
            "4F65 7363 1 0" & vbLf &
            "4F66 8A3B 1 0" & vbLf &
            "4F67 5176 1 0" & vbLf &
            "4F68 7199 1 0" & vbLf &
            "4F69 7FE0 1 0" & vbLf &
            "4F6A 8888 1 0" & vbLf &
            "4F6B 7E1E 1 0" & vbLf &
            "4F6C 4E4F 1 0" & vbLf &
            "4F6D 84CB 1 0" & vbLf &
            "4F6E 6F2B 1 0" & vbLf &
            "4F6F 5859 1 0" & vbLf &
            "4F70 936C 1 0" & vbLf &
            "4F71 53E9 1 0" & vbLf &
            "4F72 865A 1 0" & vbLf &
            "4F73 9149 1 0" & vbLf &
            "4F74 86EF 1 0" & vbLf &
            "4F75 5E06 1 0" & vbLf &
            "4F76 5507 1 0" & vbLf &
            "4F77 902E 1 0" & vbLf &
            "4F78 6795 1 0" & vbLf &
            "4F79 846C 1 0" & vbLf &
            "4F7A 5BA5 1 0" & vbLf &
            "4F7B 82A5 1 0" & vbLf &
            "4F7C 8431 1 0" & vbLf &
            "4F7D 6D8C 1 0" & vbLf &
            "4F7E 63FA 1 0" & vbLf &
            "4F7F 4EA5 1 0" & vbLf &
            "4F80 51C6 1 0" & vbLf &
            "4F81 6328 1 0" & vbLf &
            "4F82 7F70 1 0" & vbLf &
            "4F83 5B5F 1 0" & vbLf &
            "4F84 5DBD 1 0" & vbLf &
            "4F85 99C8 1 0" & vbLf &
            "4F86 53EC 1 0" & vbLf &
            "4F87 7985 1 0" & vbLf &
            "4F88 8A54 1 0" & vbLf &
            "4F89 7962 1 0" & vbLf &
            "4F8A 88DF 1 0" & vbLf &
            "4F8B 5B09 1 0" & vbLf &
            "4F8C 4FB5 1 0" & vbLf &
            "4F8D 4F91 1 0" & vbLf &
            "4F8E 9B8E 1 0" & vbLf &
            "4F8F 5192 1 0" & vbLf &
            "4F90 96F0 1 0" & vbLf &
            "4F91 6DAF 1 0" & vbLf &
            "4F92 622F 1 0" & vbLf &
            "4F93 8490 1 0" & vbLf &
            "4F94 8CDC 1 0" & vbLf &
            "4F95 5075 1 0" & vbLf &
            "4F96 5CE0 1 0" & vbLf &
            "4F97 4E14 1 0" & vbLf &
            "4F98 4F83 1 0" & vbLf &
            "4F99 7C54 1 0" & vbLf &
            "4F9A 84D1 1 0" & vbLf &
            "4F9B 77B3 1 0" & vbLf &
            "4F9C 8AEE 1 0" & vbLf &
            "4F9D 5CE8 1 0" & vbLf &
            "4F9E 62F6 1 0" & vbLf &
            "4F9F 663B 1 0" & vbLf &
            "4FA0 8A93 1 0" & vbLf &
            "4FA1 8526 1 0" & vbLf &
            "4FA2 8A95 1 0" & vbLf &
            "4FA3 65FA 1 0" & vbLf &
            "4FA4 6714 1 0" & vbLf &
            "4FA5 53D4 1 0" & vbLf &
            "4FA6 62AB 1 0" & vbLf &
            "4FA7 8CE6 1 0" & vbLf &
            "4FA8 88F3 1 0" & vbLf &
            "4FA9 5BE7 1 0" & vbLf &
            "4FAA 868A 1 0" & vbLf &
            "4FAB 668E 1 0" & vbLf &
            "4FAC 582A 1 0" & vbLf &
            "4FAD 6170 1 0" & vbLf &
            "4FAE 696F 1 0" & vbLf &
            "4FAF 9F13 1 0" & vbLf &
            "4FB0 7A92 1 0" & vbLf &
            "4FB1 7893 1 0" & vbLf &
            "4FB2 6A7F 1 0" & vbLf &
            "4FB3 9017 1 0" & vbLf &
            "4FB4 9266 1 0" & vbLf &
            "4FB5 7D10 1 0" & vbLf &
            "4FB6 7BC7 1 0" & vbLf &
            "4FB7 6EF4 1 0" & vbLf &
            "4FB8 821C 1 0" & vbLf &
            "4FB9 5C3D 1 0" & vbLf &
            "4FBA 62CD 1 0" & vbLf &
            "4FBB 85C1 1 0" & vbLf &
            "4FBC 6F02 1 0" & vbLf &
            "4FBD 6E67 1 0" & vbLf &
            "4FBE 6691 1 0" & vbLf &
            "4FBF 85A6 1 0" & vbLf &
            "4FC0 637A 1 0" & vbLf &
            "4FC1 821B 1 0" & vbLf &
            "4FC2 4F8D 1 0" & vbLf &
            "4FC3 5091 1 0" & vbLf &
            "4FC4 8A02 1 0" & vbLf &
            "4FC5 62EC 1 0" & vbLf &
            "4FC6 9BC9 1 0" & vbLf &
            "4FC7 7A3D 1 0" & vbLf &
            "4FC8 7C9B 1 0" & vbLf &
            "4FC9 50C5 1 0" & vbLf &
            "4FCA 9019 1 0" & vbLf &
            "4FCB 708A 1 0" & vbLf &
            "4FCC 7C8B 1 0" & vbLf &
            "4FCD 64EC 1 0" & vbLf &
            "4FCE 665F 1 0" & vbLf &
            "4FCF 6562 1 0" & vbLf &
            "4FD0 732B 1 0" & vbLf &
            "4FD1 5339 1 0" & vbLf &
            "4FD2 67A0 1 0" & vbLf &
            "4FD3 55A7 1 0" & vbLf &
            "4FD4 6D2A 1 0" & vbLf &
            "4FD5 7A3F 1 0" & vbLf &
            "4FD6 64E6 1 0" & vbLf &
            "4FD7 79A7 1 0" & vbLf &
            "4FD8 67D8 1 0" & vbLf &
            "4FD9 7B26 1 0" & vbLf &
            "4FDA 96BB 1 0" & vbLf &
            "4FDB 6311 1 0" & vbLf &
            "4FDC 72A0 1 0" & vbLf &
            "4FDD 5C6F 1 0" & vbLf &
            "4FDE 7026 1 0" & vbLf &
            "4FDF 97EE 1 0" & vbLf &
            "4FE0 60DF 1 0" & vbLf &
            "4FE1 8AFE 1 0" & vbLf &
            "4FE2 8B04 1 0" & vbLf &
            "4FE3 8494 1 0" & vbLf &
            "4FE4 9BD6 1 0" & vbLf &
            "4FE5 82AF 1 0" & vbLf &
            "4FE6 932C 1 0" & vbLf &
            "4FE7 6606 1 0" & vbLf &
            "4FE8 9640 1 0" & vbLf &
            "4FE9 5BC2 1 0" & vbLf &
            "4FEA 86C7 1 0" & vbLf &
            "4FEB 7949 1 0" & vbLf &
            "4FEC 8017 1 0" & vbLf &
            "4FED 6919 1 0" & vbLf &
            "4FEE 7092 1 0" & vbLf &
            "4FEF 963B 1 0" & vbLf &
            "4FF0 7C7E 1 0" & vbLf &
            "4FF1 59D3 1 0" & vbLf &
            "4FF2 5B5C 1 0" & vbLf &
            "4FF3 7D1B 1 0" & vbLf &
            "4FF4 91D8 1 0" & vbLf &
            "4FF5 6A80 1 0" & vbLf &
            "4FF6 85E9 1 0" & vbLf &
            "4FF7 6905 1 0" & vbLf &
            "4FF8 6C93 1 0" & vbLf &
            "4FF9 502D 1 0" & vbLf &
            "4FFA 4EA6 1 0" & vbLf &
            "4FFB 7FC1 1 0" & vbLf &
            "4FFC 61A4 1 0" & vbLf &
            "4FFD 8CCA 1 0" & vbLf &
            "4FFE 9665 1 0" & vbLf &
            "5041 93D1 1 0" & vbLf &
            "5042 53F1 1 0" & vbLf &
            "5043 598A 1 0" & vbLf &
            "5044 8EAC 1 0" & vbLf &
            "5045 62D8 1 0" & vbLf &
            "5046 6867 1 0" & vbLf &
            "5047 71D5 1 0" & vbLf &
            "5048 7B67 1 0" & vbLf &
            "5049 504F 1 0" & vbLf &
            "504A 67D0 1 0" & vbLf &
            "504B 82D1 1 0" & vbLf &
            "504C 978D 1 0" & vbLf &
            "504D 748B 1 0" & vbLf &
            "504E 80BA 1 0" & vbLf &
            "504F 7336 1 0" & vbLf &
            "5050 514E 1 0" & vbLf &
            "5051 8105 1 0" & vbLf &
            "5052 90CA 1 0" & vbLf &
            "5053 584A 1 0" & vbLf &
            "5054 67FE 1 0" & vbLf &
            "5055 6FF1 1 0" & vbLf &
            "5056 5FFD 1 0" & vbLf &
            "5057 76C6 1 0" & vbLf &
            "5058 9A0E 1 0" & vbLf &
            "5059 507D 1 0" & vbLf &
            "505A 9694 1 0" & vbLf &
            "505B 5EF7 1 0" & vbLf &
            "505C 7BB8 1 0" & vbLf &
            "505D 904D 1 0" & vbLf &
            "505E 6C4E 1 0" & vbLf &
            "505F 85FB 1 0" & vbLf &
            "5060 819D 1 0" & vbLf &
            "5061 67AF 1 0" & vbLf &
            "5062 564C 1 0" & vbLf &
            "5063 5606 1 0" & vbLf &
            "5064 8C8C 1 0" & vbLf &
            "5065 56DA 1 0" & vbLf &
            "5066 73ED 1 0" & vbLf &
            "5067 8CC4 1 0" & vbLf &
            "5068 8FC5 1 0" & vbLf &
            "5069 96F6 1 0" & vbLf &
            "506A 6C50 1 0" & vbLf &
            "506B 8944 1 0" & vbLf &
            "506C 8F3F 1 0" & vbLf &
            "506D 7D5E 1 0" & vbLf,
            "506E 60E8 1 0" & vbLf &
            "506F 72FC 1 0" & vbLf &
            "5070 7D9C 1 0" & vbLf &
            "5071 8463 1 0" & vbLf &
            "5072 5CFB 1 0" & vbLf &
            "5073 5446 1 0" & vbLf &
            "5074 5D16 1 0" & vbLf &
            "5075 6CA1 1 0" & vbLf &
            "5076 81B3 1 0" & vbLf &
            "5077 58FA 1 0" & vbLf &
            "5078 5BB4 1 0" & vbLf &
            "5079 8108 1 0" & vbLf &
            "507A 541F 1 0" & vbLf &
            "507B 8CBC 1 0" & vbLf &
            "507C 6182 1 0" & vbLf &
            "507D 78A9 1 0" & vbLf &
            "507E 6FE1 1 0" & vbLf &
            "507F 91A4 1 0" & vbLf &
            "507F 91AC 1 1" & vbLf &
            "5080 76F2 1 0" & vbLf &
            "5081 6020 1 0" & vbLf &
            "5082 76FE 1 0" & vbLf &
            "5083 84C9 1 0" & vbLf &
            "5084 7F36 1 0" & vbLf &
            "5085 4EC7 1 0" & vbLf &
            "5086 755D 1 0" & vbLf &
            "5087 7A17 1 0" & vbLf &
            "5088 84EC 1 0" & vbLf &
            "5089 75F4 1 0" & vbLf &
            "508A 4F3A 1 0" & vbLf &
            "508B 676D 1 0" & vbLf &
            "508C 7460 1 0" & vbLf &
            "508D 62F3 1 0" & vbLf &
            "508E 6F20 1 0" & vbLf &
            "508F 79E4 1 0" & vbLf &
            "5090 87F9 1 0" & vbLf &
            "5091 6094 1 0" & vbLf &
            "5092 6234 1 0" & vbLf &
            "5093 66AB 1 0" & vbLf &
            "5094 820C 1 0" & vbLf &
            "5095 8499 1 0" & vbLf &
            "5096 723A 1 0" & vbLf &
            "5097 5FCC 1 0" & vbLf &
            "5098 6109 1 0" & vbLf &
            "5099 70CF 1 0" & vbLf &
            "509A 7261 1 0" & vbLf &
            "509B 7A50 1 0" & vbLf &
            "509C 5098 1 0" & vbLf &
            "509D 9AED 1 0" & vbLf &
            "509E 5D69 1 0" & vbLf &
            "509F 601C 1 0" & vbLf &
            "50A0 6667 1 0" & vbLf &
            "50A1 99B4 1 0" & vbLf &
            "50A2 5E7B 1 0" & vbLf &
            "50A3 643E 1 0" & vbLf &
            "50A4 5830 1 0" & vbLf &
            "50A5 53C9 1 0" & vbLf &
            "50A6 7A9F 1 0" & vbLf &
            "50A7 990C 1 0" & vbLf &
            "50A8 9B42 1 0" & vbLf &
            "50A9 8F5F 1 0" & vbLf &
            "50AA 7AAE 1 0" & vbLf &
            "50AB 5B9B 1 0" & vbLf &
            "50AC 68A2 1 0" & vbLf &
            "50AD 6249 1 0" & vbLf &
            "50AE 7984 1 0" & vbLf &
            "50AF 9DFA 1 0" & vbLf &
            "50B0 5451 1 0" & vbLf &
            "50B1 932F 1 0" & vbLf &
            "50B2 8AC4 1 0" & vbLf &
            "50B3 5F90 1 0" & vbLf &
            "50B4 8DF3 1 0" & vbLf &
            "50B5 5A2F 1 0" & vbLf &
            "50B6 80DE 1 0" & vbLf &
            "50B7 6D29 1 0" & vbLf &
            "50B8 7A4F 1 0" & vbLf &
            "50B9 84BC 1 0" & vbLf &
            "50BA 9D2B 1 0" & vbLf &
            "50BB 9010 1 0" & vbLf &
            "50BC 6D38 1 0" & vbLf &
            "50BD 916A 1 0" & vbLf &
            "50BE 6FC1 1 0" & vbLf &
            "50BF 9905 1 0" & vbLf &
            "50C0 6BBB 1 0" & vbLf &
            "50C1 5EB6 1 0" & vbLf &
            "50C2 91B8 1 0" & vbLf &
            "50C3 5076 1 0" & vbLf &
            "50C4 6F0F 1 0" & vbLf &
            "50C5 4E19 1 0" & vbLf &
            "50C6 540F 1 0" & vbLf &
            "50C7 9675 1 0" & vbLf &
            "50C8 6C72 1 0" & vbLf &
            "50C9 51B4 1 0" & vbLf &
            "50CA 5631 1 0" & vbLf &
            "50CB 9F20 1 0" & vbLf &
            "50CC 66A6 1 0" & vbLf &
            "50CD 5F0A 1 0" & vbLf &
            "50CE 75AB 1 0" & vbLf &
            "50CF 51F8 1 0" & vbLf &
            "50D0 674F 1 0" & vbLf &
            "50D1 8DF5 1 0" & vbLf &
            "50D2 6C70 1 0" & vbLf &
            "50D3 8A6B 1 0" & vbLf &
            "50D4 757F 1 0" & vbLf &
            "50D5 5CAC 1 0" & vbLf &
            "50D6 6841 1 0" & vbLf &
            "50D7 8CD3 1 0" & vbLf &
            "50D8 9BDB 1 0" & vbLf &
            "50D9 8475 1 0" & vbLf &
            "50DA 6893 1 0" & vbLf &
            "50DB 840C 1 0" & vbLf &
            "50DC 72DB 1 0" & vbLf &
            "50DD 7577 1 0" & vbLf &
            "50DE 8568 1 0" & vbLf &
            "50DF 783A 1 0" & vbLf &
            "50E0 847A 1 0" & vbLf &
            "50E1 5F10 1 0" & vbLf &
            "50E2 831C 1 0" & vbLf &
            "50E3 6813 1 0" & vbLf &
            "50E4 6E1A 1 0" & vbLf &
            "50E5 9DAF 1 0" & vbLf &
            "50E6 51F9 1 0" & vbLf &
            "50E7 7980 1 0" & vbLf &
            "50E8 4E99 1 0" & vbLf &
            "50E9 5EE3 1 0" & vbLf &
            "50EA 908A 1 0" & vbLf &
            "50EB 80AF 1 0" & vbLf &
            "50EC 59A8 1 0" & vbLf &
            "50ED 77DB 1 0" & vbLf &
            "50EE 8D74 1 0" & vbLf &
            "50EF 8A1F 1 0" & vbLf &
            "50F0 673D 1 0" & vbLf &
            "50F1 533F 1 0" & vbLf &
            "50F2 8A0A 1 0" & vbLf &
            "50F3 5618 1 0" & vbLf &
            "50F4 6756 1 0" & vbLf &
            "50F5 53D9 1 0" & vbLf &
            "50F6 4F10 1 0" & vbLf &
            "50F7 7409 1 0" & vbLf &
            "50F8 5A41 1 0" & vbLf &
            "50F9 4FF8 1 0" & vbLf &
            "50FA 79B0 1 0" & vbLf &
            "50FB 9838 1 0" & vbLf &
            "50FC 8E2A 1 0" & vbLf &
            "50FD 9D60 1 0" & vbLf &
            "50FE 8F44 1 0" & vbLf &
            "5141 65A5 1 0" & vbLf &
            "5142 75BE 1 0" & vbLf &
            "5143 906D 1 0" & vbLf &
            "5144 867B 1 0" & vbLf &
            "5145 60BC 1 0" & vbLf &
            "5146 51B6 1 0" & vbLf &
            "5147 5937 1 0" & vbLf &
            "5148 7D2F 1 0" & vbLf &
            "5149 916C 1 0" & vbLf &
            "514A 69AE 1 0" & vbLf &
            "514B 7CE0 1 0" & vbLf &
            "514C 792A 1 0" & vbLf &
            "514D 5D14 1 0" & vbLf &
            "514E 64C1 1 0" & vbLf &
            "514F 58EC 1 0" & vbLf &
            "5150 589C 1 0" & vbLf &
            "5151 8D66 1 0" & vbLf &
            "5152 66D9 1 0" & vbLf &
            "5153 61F2 1 0" & vbLf &
            "5154 912D 1 0" & vbLf &
            "5155 6E58 1 0" & vbLf &
            "5156 9435 1 0" & vbLf &
            "5157 965B 1 0" & vbLf &
            "5158 7272 1 0" & vbLf &
            "5159 5F6A 1 0" & vbLf &
            "515A 5E9A 1 0" & vbLf &
            "515B 8F1B 1 0" & vbLf &
            "515C 5B95 1 0" & vbLf &
            "515D 5C39 1 0" & vbLf &
            "515E 9013 1 0" & vbLf &
            "515F 834F 1 0" & vbLf &
            "5160 7CCE 1 0" & vbLf &
            "5161 620A 1 0" & vbLf &
            "5162 90ED 1 0" & vbLf &
            "5163 691B 1 0" & vbLf &
            "5164 6E15 1 0" & vbLf &
            "5165 65DB 1 0" & vbLf &
            "5166 66FE 1 0" & vbLf &
            "5167 4E9F 1 0" & vbLf &
            "5168 55AA 1 0" & vbLf &
            "5169 7A83 1 0" & vbLf &
            "516A 83E9 1 0" & vbLf &
            "516B 8B83 1 0" & vbLf &
            "516C 846D 1 0" & vbLf &
            "516D 83F0 1 0" & vbLf &
            "516E 7F50 1 0" & vbLf &
            "516F 918D 1 0" & vbLf &
            "5170 9190 1 0" & vbLf &
            "5171 758E 1 0" & vbLf &
            "5172 95A5 1 0" & vbLf &
            "5173 81E7 1 0" & vbLf &
            "5174 75E2 1 0" & vbLf &
            "5175 61A9 1 0" & vbLf &
            "5176 8A50 1 0" & vbLf &
            "5177 95B2 1 0" & vbLf &
            "5178 53A8 1 0" & vbLf &
            "5179 59F6 1 0" & vbLf &
            "517A 9813 1 0" & vbLf &
            "517B 7891 1 0" & vbLf &
            "517C 7C17 1 0" & vbLf &
            "517D 6B3A 1 0" & vbLf &
            "517E 57E0 1 0" & vbLf &
            "517F 620E 1 0" & vbLf &
            "5180 83D6 1 0" & vbLf &
            "5181 8AD2 1 0" & vbLf &
            "5182 75D4 1 0" & vbLf &
            "5183 927E 1 0" & vbLf &
            "5184 59DC 1 0" & vbLf &
            "5185 5289 1 0" & vbLf,
            "5186 9087 1 0" & vbLf &
            "5187 6FFE 1 0" & vbLf &
            "5188 7473 1 0" & vbLf &
            "5189 5C09 1 0" & vbLf &
            "518A 9D6C 1 0" & vbLf &
            "518B 84FC 1 0" & vbLf &
            "518C 7CDF 1 0" & vbLf &
            "518D 7BAD 1 0" & vbLf &
            "518E 8A6E 1 0" & vbLf &
            "518F 594E 1 0" & vbLf &
            "5190 56A2 1 0" & vbLf &
            "5190 56CA 1 1" & vbLf &
            "5191 819A 1 0" & vbLf &
            "5192 7947 1 0" & vbLf &
            "5193 6636 1 0" & vbLf &
            "5194 53E1 1 0" & vbLf &
            "5195 7887 1 0" & vbLf &
            "5196 58CC 1 0" & vbLf &
            "5197 9397 1 0" & vbLf &
            "5198 6E13 1 0" & vbLf &
            "5199 5256 1 0" & vbLf &
            "519A 828B 1 0" & vbLf &
            "519B 9E9F 1 0" & vbLf &
            "519C 9583 1 0" & vbLf &
            "519D 658C 1 0" & vbLf &
            "519E 9E93 1 0" & vbLf &
            "519F 7345 1 0" & vbLf &
            "51A0 6E26 1 0" & vbLf &
            "51A1 9D07 1 0" & vbLf &
            "51A2 5983 1 0" & vbLf &
            "51A3 7DAC 1 0" & vbLf &
            "51A4 96C1 1 0" & vbLf &
            "51A5 61BE 1 0" & vbLf &
            "51A6 6762 1 0" & vbLf &
            "51A7 9ECE 1 0" & vbLf &
            "51A8 90A8 1 0" & vbLf &
            "51A9 9187 1 0" & vbLf &
            "51AA 9F0E 1 0" & vbLf &
            "51AB 7C38 1 0" & vbLf &
            "51AC 51F1 1 0" & vbLf &
            "51AD 8599 1 0" & vbLf &
            "51AE 524C 1 0" & vbLf &
            "51AF 540E 1 0" & vbLf &
            "51B0 7901 1 0" & vbLf &
            "51B1 655E 1 0" & vbLf &
            "51B2 6668 1 0" & vbLf &
            "51B3 5CE1 1 0" & vbLf &
            "51B4 7566 1 0" & vbLf &
            "51B5 76C8 1 0" & vbLf &
            "51B6 8679 1 0" & vbLf &
            "51B7 531D 1 0" & vbLf &
            "51B8 5506 1 0" & vbLf &
            "51B9 7926 1 0" & vbLf &
            "51BA 8912 1 0" & vbLf &
            "51BB 77EF 1 0" & vbLf &
            "51BC 7CC0 1 0" & vbLf &
            "51BD 570B 1 0" & vbLf &
            "51BE 515C 1 0" & vbLf &
            "51BF 7E8A 1 0" & vbLf &
            "51C0 535C 1 0" & vbLf &
            "51C1 8A60 1 0" & vbLf &
            "51C2 65A7 1 0" & vbLf &
            "51C3 8766 1 0" & vbLf &
            "51C4 5766 1 0" & vbLf &
            "51C5 6AE8 1 0" & vbLf &
            "51C6 87FB 1 0" & vbLf &
            "51C7 5E16 1 0" & vbLf &
            "51C8 7AEA 1 0" & vbLf &
            "51C9 8D73 1 0" & vbLf &
            "51CA 771E 1 0" & vbLf &
            "51CB 737A 1 0" & vbLf &
            "51CC 66E0 1 0" & vbLf &
            "51CD 9410 1 0" & vbLf &
            "51CE 816B 1 0" & vbLf &
            "51CF 7B08 1 0" & vbLf &
            "51D0 91FC 1 0" & vbLf &
            "51D1 5737 1 0" & vbLf &
            "51D2 6FE4 1 0" & vbLf &
            "51D3 856A 1 0" & vbLf &
            "51D4 7E55 1 0" & vbLf &
            "51D5 9957 1 0" & vbLf &
            "51D6 87BA 1 0" & vbLf &
            "51D7 694A 1 0" & vbLf &
            "51D8 818F 1 0" & vbLf &
            "51D9 5EFF 1 0" & vbLf &
            "51DA 891C 1 0" & vbLf &
            "51DB 72D0 1 0" & vbLf &
            "51DC 9846 1 0" & vbLf &
            "51DD 9EDB 1 0" & vbLf &
            "51DE 8D99 1 0" & vbLf &
            "51DF 5DD6 1 0" & vbLf &
            "51E0 62B9 1 0" & vbLf &
            "51E1 64AB 1 0" & vbLf &
            "51E2 4F76 1 0" & vbLf &
            "51E3 613F 1 0" & vbLf &
            "51E4 68AF 1 0" & vbLf &
            "51E5 5F14 1 0" & vbLf &
            "51E6 800C 1 0" & vbLf &
            "51E7 92F8 1 0" & vbLf &
            "51E8 7BC1 1 0" & vbLf &
            "51E9 52FE 1 0" & vbLf &
            "51EA 664F 1 0" & vbLf &
            "51EB 9177 1 0" & vbLf &
            "51EC 51F6 1 0" & vbLf &
            "51ED 97A0 1 0" & vbLf &
            "51EE 839E 1 0" & vbLf &
            "51EF 647A 1 0" & vbLf &
            "51F0 9C3A 1 0" & vbLf &
            "51F1 67F5 1 0" & vbLf &
            "51F1 6805 1 1" & vbLf &
            "51F2 7C4F 1 0" & vbLf &
            "51F3 685F 1 0" & vbLf &
            "51F4 9B6F 1 0" & vbLf &
            "51F5 9F4B 1 0" & vbLf &
            "51F6 7FFB 1 0" & vbLf &
            "51F7 9348 1 0" & vbLf &
            "51F8 4FF6 1 0" & vbLf &
            "51F9 9E92 1 0" & vbLf &
            "51FA 9197 1 0" & vbLf &
            "51FA 91B1 1 1" & vbLf &
            "51FB 96DB 1 0" & vbLf &
            "51FC 5BE6 1 0" & vbLf &
            "51FD 6CCC 1 0" & vbLf &
            "51FE 7CFE 1 0" & vbLf &
            "5241 9453 1 0" & vbLf &
            "5242 6822 1 0" & vbLf &
            "5243 66B9 1 0" & vbLf &
            "5244 5BD4 1 0" & vbLf &
            "5245 98F4 1 0" & vbLf &
            "5246 8AE6 1 0" & vbLf &
            "5247 8154 1 0" & vbLf &
            "5248 7827 1 0" & vbLf &
            "5249 74BD 1 0" & vbLf &
            "524A 6ED3 1 0" & vbLf &
            "524B 9288 1 0" & vbLf &
            "524C 5A20 1 0" & vbLf &
            "524D 5B8B 1 0" & vbLf &
            "524E 86F8 1 0" & vbLf &
            "524F 760D 1 0" & vbLf &
            "5250 865C 1 0" & vbLf &
            "5251 6641 1 0" & vbLf &
            "5252 91C9 1 0" & vbLf &
            "5253 5589 1 0" & vbLf &
            "5254 7A4E 1 0" & vbLf &
            "5255 59E5 1 0" & vbLf &
            "5256 6042 1 0" & vbLf &
            "5257 932B 1 0" & vbLf &
            "5258 5B5A 1 0" & vbLf &
            "5259 849C 1 0" & vbLf &
            "525A 5C91 1 0" & vbLf &
            "525B 96CD 1 0" & vbLf &
            "525C 62D9 1 0" & vbLf &
            "525D 675C 1 0" & vbLf &
            "525E 6787 1 0" & vbLf &
            "525F 5E7D 1 0" & vbLf &
            "5260 8650 1 0" & vbLf &
            "5261 9EB9 1 0" & vbLf &
            "5261 9EB4 1 1" & vbLf &
            "5262 5CB1 1 0" & vbLf &
            "5263 80CE 1 0" & vbLf &
            "5264 7A00 1 0" & vbLf &
            "5265 8ABC 1 0" & vbLf &
            "5266 5700 1 0" & vbLf &
            "5267 8096 1 0" & vbLf &
            "5268 7D72 1 0" & vbLf &
            "5269 9211 1 0" & vbLf &
            "526A 8098 1 0" & vbLf &
            "526B 907C 1 0" & vbLf &
            "526C 7761 1 0" & vbLf &
            "526D 8737 1 0" & vbLf &
            "526E 9075 1 0" & vbLf &
            "526F 817A 1 0" & vbLf &
            "5270 7C3E 1 0" & vbLf &
            "5271 6EA2 1 0" & vbLf &
            "5272 965E 1 0" & vbLf &
            "5273 7E90 1 0" & vbLf &
            "5274 72D7 1 0" & vbLf &
            "5275 58FD 1 0" & vbLf &
            "5276 60B3 1 0" & vbLf &
            "5277 9786 1 0" & vbLf &
            "5278 7E88 1 0" & vbLf &
            "5279 587E 1 0" & vbLf &
            "527A 6E20 1 0" & vbLf &
            "527B 84DC 1 0" & vbLf &
            "527C 6961 1 0" & vbLf &
            "527D 77AD 1 0" & vbLf &
            "527E 5197 1 0" & vbLf &
            "527F 652A 1 0" & vbLf &
            "5280 6777 1 0" & vbLf &
            "5281 5DCD 1 0" & vbLf &
            "5282 6101 1 0" & vbLf &
            "5283 932E 1 0" & vbLf &
            "5284 5954 1 0" & vbLf &
            "5285 6367 1 0" & vbLf &
            "5286 798D 1 0" & vbLf &
            "5287 7AFF 1 0" & vbLf &
            "5288 80D6 1 0" & vbLf &
            "5289 58B3 1 0" & vbLf &
            "528A 6168 1 0" & vbLf &
            "528B 6AC3 1 0" & vbLf &
            "528C 7483 1 0" & vbLf &
            "528D 9B92 1 0" & vbLf &
            "528E 660A 1 0" & vbLf &
            "528F 642D 1 0" & vbLf &
            "5290 5118 1 0" & vbLf &
            "5291 6763 1 0" & vbLf &
            "5292 809B 1 0" & vbLf &
            "5293 9C10 1 0" & vbLf &
            "5294 4FC9 1 0" & vbLf &
            "5295 6953 1 0" & vbLf &
            "5296 7A1C 1 0" & vbLf &
            "5297 52FF 1 0" & vbLf &
            "5298 6055 1 0" & vbLf &
            "5299 768E 1 0" & vbLf &
            "529A 817F 1 0" & vbLf,
            "529B 5642 1 0" & vbLf &
            "529C 5F6D 1 0" & vbLf &
            "529D 7194 1 0" & vbLf &
            "529E 70BB 1 0" & vbLf &
            "529F 7436 1 0" & vbLf &
            "52A0 8000 1 0" & vbLf &
            "52A1 874B 1 0" & vbLf &
            "52A1 881F 1 1" & vbLf &
            "52A2 55DA 1 0" & vbLf &
            "52A3 7435 1 0" & vbLf &
            "52A4 7690 1 0" & vbLf &
            "52A5 96EB 1 0" & vbLf &
            "52A6 66DD 1 0" & vbLf &
            "52A7 751C 1 0" & vbLf &
            "52A8 633D 1 0" & vbLf &
            "52A9 6EC9 1 0" & vbLf &
            "52AA 7C64 1 0" & vbLf &
            "52AB 7CA5 1 0" & vbLf &
            "52AC 6D35 1 0" & vbLf &
            "52AD 935C 1 0" & vbLf &
            "52AE 7027 1 0" & vbLf &
            "52AF 5E25 1 0" & vbLf &
            "52B0 701D 1 0" & vbLf &
            "52B1 54BD 1 0" & vbLf &
            "52B2 611A 1 0" & vbLf &
            "52B3 6973 1 0" & vbLf &
            "52B4 6C6A 1 0" & vbLf &
            "52B5 559A 1 0" & vbLf &
            "52B6 6D19 1 0" & vbLf &
            "52B7 96CC 1 0" & vbLf &
            "52B8 5BE1 1 0" & vbLf &
            "52B9 59FB 1 0" & vbLf &
            "52BA 697C 1 0" & vbLf &
            "52BB 914C 1 0" & vbLf &
            "52BC 7709 1 0" & vbLf &
            "52BD 8500 1 0" & vbLf &
            "52BE 7A46 1 0" & vbLf &
            "52BF 7872 1 0" & vbLf &
            "52C0 92E4 1 0" & vbLf &
            "52C1 8CED 1 0" & vbLf &
            "52C2 7CFA 1 0" & vbLf &
            "52C3 9D1B 1 0" & vbLf &
            "52C4 814E 1 0" & vbLf &
            "52C5 9AC4 1 0" & vbLf &
            "52C6 68A0 1 0" & vbLf &
            "52C7 6DCB 1 0" & vbLf &
            "52C8 5918 1 0" & vbLf &
            "52C9 83B1 1 0" & vbLf &
            "52C9 840A 1 1" & vbLf &
            "52CA 5629 1 0" & vbLf &
            "52CB 9B41 1 0" & vbLf &
            "52CC 6897 1 0" & vbLf &
            "52CD 70B3 1 0" & vbLf &
            "52CE 9771 1 0" & vbLf &
            "52CF 9419 1 0" & vbLf &
            "52D0 67A2 1 0" & vbLf &
            "52D1 6802 1 0" & vbLf &
            "52D2 7895 1 0" & vbLf &
            "52D3 68A7 1 0" & vbLf &
            "52D4 50D6 1 0" & vbLf &
            "52D5 80B1 1 0" & vbLf &
            "52D6 5EF8 1 0" & vbLf &
            "52D7 82D4 1 0" & vbLf &
            "52D8 797A 1 0" & vbLf &
            "52D9 67CA 1 0" & vbLf &
            "52DA 7E4D 1 0" & vbLf &
            "52DA 7E61 1 1" & vbLf &
            "52DB 69CD 1 0" & vbLf &
            "52DC 51C4 1 0" & vbLf &
            "52DD 723D 1 0" & vbLf &
            "52DE 6829 1 0" & vbLf &
            "52DF 99B3 1 0" & vbLf &
            "52E0 5F3C 1 0" & vbLf &
            "52E1 8F61 1 0" & vbLf &
            "52E2 682B 1 0" & vbLf &
            "52E3 6155 1 0" & vbLf &
            "52E4 6591 1 0" & vbLf &
            "52E5 8FB1 1 0" & vbLf &
            "52E6 7E1B 1 0" & vbLf &
            "52E7 9798 1 0" & vbLf &
            "52E8 9952 1 0" & vbLf &
            "52E9 8877 1 0" & vbLf &
            "52EA 5B2C 1 0" & vbLf &
            "52EB 6631 1 0" & vbLf &
            "52EC 4FA0 1 0" & vbLf &
            "52EC 4FE0 1 1" & vbLf &
            "52ED 6939 1 0" & vbLf &
            "52EE 6AFB 1 0" & vbLf &
            "52EF 5BB5 1 0" & vbLf &
            "52F0 7AC8 1 0" & vbLf &
            "52F1 5026 1 0" & vbLf &
            "52F2 5944 1 0" & vbLf &
            "52F3 9059 1 0" & vbLf &
            "52F4 7B25 1 0" & vbLf &
            "52F5 7B4F 1 0" & vbLf &
            "52F6 8E74 1 0" & vbLf &
            "52F7 8543 1 0" & vbLf &
            "52F8 5858 1 0" & vbLf &
            "52F9 8B0E 1 0" & vbLf &
            "52FA 5039 1 0" & vbLf &
            "52FB 8654 1 0" & vbLf &
            "52FC 97F6 1 0" & vbLf &
            "52FD 7569 1 0" & vbLf &
            "52FE 72F8 1 0" & vbLf &
            "5341 4EF7 1 0" & vbLf &
            "5342 9D89 1 0" & vbLf &
            "5343 5016 1 0" & vbLf &
            "5344 51CC 1 0" & vbLf &
            "5345 62CC 1 0" & vbLf &
            "5346 91C6 1 0" & vbLf &
            "5347 8755 1 0" & vbLf &
            "5348 649A 1 0" & vbLf &
            "5349 88F4 1 0" & vbLf &
            "534A 91E6 1 0" & vbLf &
            "534B 6854 1 0" & vbLf &
            "534C 695A 1 0" & vbLf &
            "534D 6C40 1 0" & vbLf &
            "534E 7B6C 1 0" & vbLf &
            "534F 6741 1 0" & vbLf &
            "5350 77D7 1 0" & vbLf &
            "5351 8823 1 0" & vbLf &
            "5352 5384 1 0" & vbLf &
            "5353 8EAF 1 0" & vbLf &
            "5353 8EC0 1 1" & vbLf &
            "5354 7280 1 0" & vbLf &
            "5355 8C6B 1 0" & vbLf &
            "5356 788D 1 0" & vbLf &
            "5357 7165 1 0" & vbLf &
            "5358 8207 1 0" & vbLf &
            "5359 68B1 1 0" & vbLf &
            "535A 8D04 1 0" & vbLf &
            "535B 9077 1 0" & vbLf &
            "535C 701E 1 0" & vbLf &
            "535D 8FE6 1 0" & vbLf &
            "535E 810A 1 0" & vbLf &
            "535F 81BF 1 0" & vbLf &
            "5360 89DC 1 0" & vbLf &
            "5361 68B3 1 0" & vbLf &
            "5362 6ADF 1 0" & vbLf &
            "5363 92EA 1 0" & vbLf &
            "5364 95C7 1 0" & vbLf &
            "5365 7957 1 0" & vbLf &
            "5366 7A20 1 0" & vbLf &
            "5367 53A9 1 0" & vbLf &
            "5368 8E5F 1 0" & vbLf &
            "5369 786F 1 0" & vbLf &
            "536A 79B9 1 0" & vbLf &
            "536B 5F27 1 0" & vbLf &
            "536C 5ED6 1 0" & vbLf &
            "536D 6853 1 0" & vbLf &
            "536E 93AC 1 0" & vbLf &
            "536F 919C 1 0" & vbLf &
            "5370 691A 1 0" & vbLf &
            "5371 5806 1 0" & vbLf &
            "5372 64B0 1 0" & vbLf &
            "5373 7E4B 1 0" & vbLf &
            "5373 7E6B 1 1" & vbLf &
            "5374 7D8F 1 0" & vbLf &
            "5375 68F2 1 0" & vbLf &
            "5376 6EA5 1 0" & vbLf &
            "5377 82DB 1 0" & vbLf &
            "5378 9192 1 0" & vbLf &
            "5379 5243 1 0" & vbLf &
            "537A 8EB0 1 0" & vbLf &
            "537B 9081 1 0" & vbLf &
            "537C 721B 1 0" & vbLf &
            "537D 7DCB 1 0" & vbLf &
            "537E 7656 1 0" & vbLf &
            "537F 59AC 1 0" & vbLf &
            "5380 6FE0 1 0" & vbLf &
            "5381 8B28 1 0" & vbLf &
            "5382 80A2 1 0" & vbLf &
            "5383 5544 1 0" & vbLf &
            "5384 6070 1 0" & vbLf &
            "5385 5F4A 1 0" & vbLf &
            "5386 68C8 1 0" & vbLf &
            "5387 633A 1 0" & vbLf &
            "5388 9438 1 0" & vbLf &
            "5389 9B4F 1 0" & vbLf &
            "538A 81E5 1 0" & vbLf &
            "538B 6A17 1 0" & vbLf &
            "538C 70DD 1 0" & vbLf &
            "538D 69A7 1 0" & vbLf &
            "538E 614C 1 0" & vbLf &
            "538F 920E 1 0" & vbLf &
            "5390 9310 1 0" & vbLf &
            "5391 9BAD 1 0" & vbLf &
            "5392 52D7 1 0" & vbLf &
            "5393 925E 1 0" & vbLf &
            "5394 92F9 1 0" & vbLf &
            "5395 5993 1 0" & vbLf &
            "5396 7696 1 0" & vbLf &
            "5397 66FB 1 0" & vbLf &
            "5398 5769 1 0" & vbLf &
            "5399 73CA 1 0" & vbLf &
            "539A 7678 1 0" & vbLf &
            "539B 6A1F 1 0" & vbLf &
            "539C 7E9C 1 0" & vbLf &
            "539D 9811 1 0" & vbLf &
            "539E 8CD1 1 0" & vbLf &
            "539F 5840 1 0" & vbLf &
            "53A0 6349 1 0" & vbLf &
            "53A1 871C 1 0" & vbLf &
            "53A2 62D0 1 0" & vbLf &
            "53A3 60B4 1 0" & vbLf &
            "53A4 6B89 1 0" & vbLf &
            "53A5 86EE 1 0" & vbLf &
            "53A6 5764 1 0" & vbLf &
            "53A7 581D 1 0" & vbLf &
            "53A8 8549 1 0" & vbLf &
            "53A9 7235 1 0" & vbLf &
            "53AA 7652 1 0" & vbLf &
            "53AB 983B 1 0" & vbLf &
            "53AC 8237 1 0" & vbLf &
            "53AD 5351 1 0" & vbLf,
            "53AE 5C24 1 0" & vbLf &
            "53AF 59BE 1 0" & vbLf &
            "53B0 5815 1 0" & vbLf &
            "53B1 901D 1 0" & vbLf &
            "53B2 69B4 1 0" & vbLf &
            "53B3 834A 1 0" & vbLf &
            "53B3 8346 1 1" & vbLf &
            "53B4 9EA9 1 0" & vbLf &
            "53B5 976B 1 0" & vbLf &
            "53B6 8086 1 0" & vbLf &
            "53B7 53AD 1 0" & vbLf &
            "53B8 6068 1 0" & vbLf &
            "53B9 4FAE 1 0" & vbLf &
            "53BA 76C3 1 0" & vbLf &
            "53BB 6A05 1 0" & vbLf &
            "53BC 689B 1 0" & vbLf &
            "53BD 937E 1 0" & vbLf &
            "53BE 99D5 1 0" & vbLf &
            "53BF 91C7 1 0" & vbLf &
            "53C0 5C16 1 0" & vbLf &
            "53C1 585E 1 0" & vbLf &
            "53C2 61A7 1 0" & vbLf &
            "53C3 9699 1 0" & vbLf &
            "53C4 4FDF 1 0" & vbLf &
            "53C5 8278 1 0" & vbLf &
            "53C6 9C52 1 0" & vbLf &
            "53C7 5F45 1 0" & vbLf &
            "53C8 6108 1 0" & vbLf &
            "53C9 7C8D 1 0" & vbLf &
            "53CA 806F 1 0" & vbLf &
            "53CB 5DF7 1 0" & vbLf &
            "53CC 8D6B 1 0" & vbLf &
            "53CD 57B0 1 0" & vbLf &
            "53CE 98E2 1 0" & vbLf &
            "53CF 5703 1 0" & vbLf &
            "53D0 79BF 1 0" & vbLf &
            "53D1 5996 1 0" & vbLf &
            "53D2 7941 1 0" & vbLf &
            "53D3 540A 1 0" & vbLf &
            "53D4 83DF 1 0" & vbLf &
            "53D5 9C39 1 0" & vbLf &
            "53D6 52D2 1 0" & vbLf &
            "53D7 6BD8 1 0" & vbLf &
            "53D8 86CB 1 0" & vbLf &
            "53D9 4EC0 1 0" & vbLf &
            "53DA 9A28 1 0" & vbLf &
            "53DA 9A52 1 1" & vbLf &
            "53DB 5366 1 0" & vbLf &
            "53DC 8006 1 0" & vbLf &
            "53DD 7337 1 0" & vbLf &
            "53DE 6492 1 0" & vbLf &
            "53DF 8FED 1 0" & vbLf &
            "53E0 5AC9 1 0" & vbLf &
            "53E1 5420 1 0" & vbLf &
            "53E2 537F 1 0" & vbLf &
            "53E3 4FAF 1 0" & vbLf &
            "53E4 807E 1 0" & vbLf &
            "53E5 543B 1 0" & vbLf &
            "53E6 7515 1 0" & vbLf &
            "53E7 7B18 1 0" & vbLf &
            "53E8 8749 1 0" & vbLf &
            "53E8 87EC 1 1" & vbLf &
            "53E9 54B3 1 0" & vbLf &
            "53EA 704C 1 0" & vbLf &
            "53EB 8997 1 0" & vbLf &
            "53EC 6CAB 1 0" & vbLf &
            "53ED 85FA 1 0" & vbLf &
            "53EE 7114 1 0" & vbLf &
            "53EE 7130 1 1" & vbLf &
            "53EF 696E 1 0" & vbLf &
            "53F0 9328 1 0" & vbLf &
            "53F1 745A 1 0" & vbLf &
            "53F2 59D1 1 0" & vbLf &
            "53F3 6E5B 1 0" & vbLf &
            "53F4 617E 1 0" & vbLf &
            "53F5 53E2 1 0" & vbLf &
            "53F6 8317 1 0" & vbLf &
            "53F7 76E7 1 0" & vbLf &
            "53F8 848B 1 0" & vbLf &
            "53F8 8523 1 1" & vbLf &
            "53F9 85AF 1 0" & vbLf &
            "53FA 6925 1 0" & vbLf &
            "53FB 5C60 1 0" & vbLf &
            "53FC 7259 1 0" & vbLf &
            "53FD 75D5 1 0" & vbLf &
            "53FE 8B90 1 0" & vbLf &
            "5441 6E07 1 0" & vbLf &
            "5442 82AD 1 0" & vbLf &
            "5443 5C4F 1 0" & vbLf &
            "5443 5C5B 1 1" & vbLf &
            "5444 7BED 1 0" & vbLf &
            "5445 9784 1 0" & vbLf &
            "5446 6F70 1 0" & vbLf &
            "5447 764C 1 0" & vbLf &
            "5448 88B7 1 0" & vbLf &
            "5449 92D2 1 0" & vbLf &
            "544A 4F36 1 0" & vbLf &
            "544B 5EFE 1 0" & vbLf &
            "544C 9061 1 0" & vbLf &
            "544D 88E1 1 0" & vbLf &
            "544E 8471 1 0" & vbLf &
            "544F 711A 1 0" & vbLf &
            "5450 6D1B 1 0" & vbLf &
            "5451 80B4 1 0" & vbLf &
            "5452 74E2 1 0" & vbLf &
            "5453 7433 1 0" & vbLf &
            "5454 5A7F 1 0" & vbLf &
            "5455 905C 1 0" & vbLf &
            "5456 980C 1 0" & vbLf &
            "5457 5319 1 0" & vbLf &
            "5458 906E 1 0" & vbLf &
            "5459 6BB4 1 0" & vbLf &
            "545A 85AA 1 0" & vbLf &
            "545B 7897 1 0" & vbLf &
            "545C 7AFA 1 0" & vbLf &
            "545D 6AAE 1 0" & vbLf &
            "545E 8910 1 0" & vbLf &
            "545F 958F 1 0" & vbLf &
            "5460 620C 1 0" & vbLf &
            "5461 4F3D 1 0" & vbLf &
            "5462 4F7C 1 0" & vbLf &
            "5463 79BE 1 0" & vbLf &
            "5464 9D0E 1 0" & vbLf &
            "5464 9DD7 1 1" & vbLf &
            "5465 4ED4 1 0" & vbLf &
            "5466 57A2 1 0" & vbLf &
            "5467 51A5 1 0" & vbLf &
            "5468 6900 1 0" & vbLf &
            "5469 6089 1 0" & vbLf &
            "546A 707C 1 0" & vbLf &
            "546B 7AE3 1 0" & vbLf &
            "546C 8956 1 0" & vbLf &
            "546D 93A7 1 0" & vbLf &
            "546E 9C2D 1 0" & vbLf &
            "546F 5112 1 0" & vbLf &
            "5470 52FA 1 0" & vbLf &
            "5471 7CCA 1 0" & vbLf &
            "5472 60F9 1 0" & vbLf &
            "5473 7078 1 0" & vbLf &
            "5474 81C6 1 0" & vbLf &
            "5475 559D 1 0" & vbLf &
            "5476 6991 1 0" & vbLf &
            "5477 96C9 1 0" & vbLf &
            "5478 553E 1 0" & vbLf &
            "5479 805A 1 0" & vbLf &
            "547A 8304 1 0" & vbLf &
            "547B 8332 1 0" & vbLf &
            "547C 54FA 1 0" & vbLf &
            "547D 565B 1 0" & vbLf &
            "547D 5699 1 1" & vbLf &
            "547E 8FBF 1 0" & vbLf &
            "547F 5634 1 0" & vbLf &
            "5480 6760 1 0" & vbLf &
            "5481 5265 1 0" & vbLf &
            "5481 525D 1 1" & vbLf &
            "5482 840E 1 0" & vbLf &
            "5483 5E5F 1 0" & vbLf &
            "5484 7B65 1 0" & vbLf &
            "5485 9035 1 0" & vbLf &
            "5486 8387 1 0" & vbLf &
            "5487 6B4E 1 0" & vbLf &
            "5488 58BE 1 0" & vbLf &
            "5489 6309 1 0" & vbLf &
            "548A 727D 1 0" & vbLf &
            "548B 97AD 1 0" & vbLf &
            "548C 69D0 1 0" & vbLf &
            "548D 546A 1 0" & vbLf &
            "548E 984E 1 0" & vbLf &
            "548F 632B 1 0" & vbLf &
            "5490 714E 1 0" & vbLf &
            "5491 8557 1 0" & vbLf &
            "5492 7CDE 1 0" & vbLf &
            "5493 6372 1 0" & vbLf &
            "5494 68F9 1 0" & vbLf &
            "5495 7511 1 0" & vbLf &
            "5496 8602 1 0" & vbLf &
            "5497 6EBA 1 0" & vbLf &
            "5498 5A3C 1 0" & vbLf &
            "5499 7A84 1 0" & vbLf &
            "549A 851A 1 0" & vbLf &
            "549B 95A4 1 0" & vbLf &
            "549C 59D0 1 0" & vbLf &
            "549D 60DA 1 0" & vbLf &
            "549E 51EA 1 0" & vbLf &
            "549F 5A29 1 0" & vbLf &
            "54A0 7169 1 0" & vbLf &
            "54A1 6F15 1 0" & vbLf &
            "54A2 696B 1 0" & vbLf &
            "54A3 63BB 1 0" & vbLf &
            "54A3 6414 1 1" & vbLf &
            "54A4 75E9 1 0" & vbLf &
            "54A4 7626 1 1" & vbLf &
            "54A5 4E4E 1 0" & vbLf &
            "54A6 7DBB 1 0" & vbLf &
            "54A7 6934 1 0" & vbLf &
            "54A8 8521 1 0" & vbLf &
            "54A9 8FFA 1 0" & vbLf &
            "54AA 9354 1 0" & vbLf &
            "54AB 9C3B 1 0" & vbLf &
            "54AC 5F17 1 0" & vbLf &
            "54AD 5ED3 1 0" & vbLf &
            "54AE 8258 1 0" & vbLf &
            "54AF 895F 1 0" & vbLf &
            "54B0 82E7 1 0" & vbLf &
            "54B1 52C3 1 0" & vbLf &
            "54B2 5C51 1 0" & vbLf &
            "54B3 83AB 1 0" & vbLf &
            "54B4 7826 1 0" & vbLf &
            "54B5 79E1 1 0" & vbLf &
            "54B6 7FF0 1 0" & vbLf &
            "54B7 626E 1 0" & vbLf &
            "54B8 60F0 1 0" & vbLf &
            "54B9 5CA8 1 0" & vbLf &
            "54BA 6F97 1 0" & vbLf &
            "54BB 71A8 1 0" & vbLf,
            "54BC 9909 1 0" & vbLf &
            "54BD 5132 1 0" & vbLf &
            "54BE 5E37 1 0" & vbLf &
            "54BF 5F04 1 0" & vbLf &
            "54C0 637B 1 0" & vbLf &
            "54C1 6753 1 0" & vbLf &
            "54C2 68D7 1 0" & vbLf &
            "54C3 6652 1 0" & vbLf &
            "54C4 9CF6 1 0" & vbLf &
            "54C5 88B0 1 0" & vbLf &
            "54C6 52AB 1 0" & vbLf &
            "54C7 4FC4 1 0" & vbLf &
            "54C8 4E3C 1 0" & vbLf &
            "54C9 67B3 1 0" & vbLf &
            "54CA 7BAA 1 0" & vbLf &
            "54CA 7C1E 1 1" & vbLf &
            "54CB 7F4D 1 0" & vbLf &
            "54CC 8A23 1 0" & vbLf &
            "54CD 63B4 1 0" & vbLf &
            "54CD 6451 1 1" & vbLf &
            "54CE 71E6 1 0" & vbLf &
            "54CF 65A4 1 0" & vbLf &
            "54D0 6F09 1 0" & vbLf &
            "54D1 853D 1 0" & vbLf &
            "54D2 5072 1 0" & vbLf &
            "54D3 7DBA 1 0" & vbLf &
            "54D4 5516 1 0" & vbLf &
            "54D4 555E 1 1" & vbLf &
            "54D5 7B04 1 0" & vbLf &
            "54D6 72FD 1 0" & vbLf &
            "54D7 6CD3 1 0" & vbLf &
            "54D8 8422 1 0" & vbLf &
            "54D9 621F 1 0" & vbLf &
            "54DA 50AD 1 0" & vbLf &
            "54DB 8235 1 0" & vbLf &
            "54DC 8718 1 0" & vbLf &
            "54DD 5919 1 0" & vbLf &
            "54DE 6028 1 0" & vbLf &
            "54DF 677C 1 0" & vbLf &
            "54E0 6F23 1 0" & vbLf &
            "54E1 75B9 1 0" & vbLf &
            "54E2 695C 1 0" & vbLf &
            "54E3 520E 1 0" & vbLf &
            "54E4 8018 1 0" & vbLf &
            "54E5 8B01 1 0" & vbLf &
            "54E6 71ED 1 0" & vbLf &
            "54E7 5713 1 0" & vbLf &
            "54E8 660F 1 0" & vbLf &
            "54E9 83EB 1 0" & vbLf &
            "54EA 7164 1 0" & vbLf &
            "54EB 7D9B 1 0" & vbLf &
            "54EC 5617 1 0" & vbLf &
            "54ED 7D7D 1 0" & vbLf &
            "54EE 8F4D 1 0" & vbLf &
            "54EF 9318 1 0" & vbLf &
            "54F0 8569 1 0" & vbLf &
            "54F1 5D17 1 0" & vbLf &
            "54F2 678C 1 0" & vbLf &
            "54F3 67DE 1 0" & vbLf &
            "54F4 87C7 1 0" & vbLf &
            "54F5 79AE 1 0" & vbLf &
            "54F6 5835 1 0" & vbLf &
            "54F7 8404 1 0" & vbLf &
            "54F8 9041 1 0" & vbLf &
            "54F9 7FD4 1 0" & vbLf &
            "54FA 6E8C 1 0" & vbLf &
            "54FA 6F51 1 1" & vbLf &
            "54FB 8A63 1 0" & vbLf &
            "54FC 9D08 1 0" & vbLf &
            "54FD 670F 1 0" & vbLf &
            "54FE 939A 1 0" & vbLf &
            "5541 63AC 1 0" & vbLf &
            "5542 602F 1 0" & vbLf &
            "5543 64E2 1 0" & vbLf &
            "5544 608D 1 0" & vbLf &
            "5545 96B7 1 0" & vbLf &
            "5546 6357 1 0" & vbLf &
            "5547 8461 1 0" & vbLf &
            "5548 914B 1 0" & vbLf &
            "5549 75D8 1 0" & vbLf &
            "554A 60E7 1 0" & vbLf &
            "554B 9913 1 0" & vbLf &
            "554C 9C57 1 0" & vbLf &
            "554D 5984 1 0" & vbLf &
            "554E 6DEB 1 0" & vbLf &
            "554F 5E96 1 0" & vbLf &
            "5550 6D9C 1 0" & vbLf &
            "5550 7006 1 1" & vbLf &
            "5551 9BF0 1 0" & vbLf &
            "5552 58BB 1 0" & vbLf &
            "5553 7977 1 0" & vbLf &
            "5553 79B1 1 1" & vbLf &
            "5554 60B6 1 0" & vbLf &
            "5555 633F 1 0" & vbLf &
            "5556 5BF5 1 0" & vbLf &
            "5557 9812 1 0" & vbLf &
            "5558 558B 1 0" & vbLf &
            "5559 82D3 1 0" & vbLf &
            "555A 5147 1 0" & vbLf &
            "555B 6190 1 0" & vbLf &
            "555C 7953 1 0" & vbLf &
            "555D 79BD 1 0" & vbLf &
            "555E 6C5D 1 0" & vbLf &
            "555F 9EBA 1 0" & vbLf &
            "555F 9EB5 1 1" & vbLf &
            "5560 9C48 1 0" & vbLf &
            "5561 8DA8 1 0" & vbLf &
            "5562 5EE0 1 0" & vbLf &
            "5563 7D43 1 0" & vbLf &
            "5564 5EFC 1 0" & vbLf &
            "5565 854E 1 0" & vbLf &
            "5566 8CE4 1 0" & vbLf &
            "5567 5AE1 1 0" & vbLf &
            "5568 54E8 1 0" & vbLf &
            "5569 5023 1 0" & vbLf &
            "556A 52BE 1 0" & vbLf &
            "556B 7DEC 1 0" & vbLf &
            "556C 8511 1 0" & vbLf &
            "556D 6666 1 0" & vbLf &
            "556E 6C3E 1 0" & vbLf &
            "556F 724C 1 0" & vbLf &
            "5570 8ADC 1 0" & vbLf &
            "5571 9C0D 1 0" & vbLf &
            "5572 77A5 1 0" & vbLf &
            "5573 8B02 1 0" & vbLf &
            "5574 8D05 1 0" & vbLf &
            "5575 6F11 1 0" & vbLf &
            "5576 9834 1 0" & vbLf &
            "5577 97FB 1 0" & vbLf &
            "5578 50FB 1 0" & vbLf &
            "5579 7F75 1 0" & vbLf &
            "557A 5A03 1 0" & vbLf &
            "557B 8513 1 0" & vbLf &
            "557C 4FB6 1 0" & vbLf &
            "557D 634C 1 0" & vbLf &
            "557E 9D61 1 0" & vbLf &
            "557F 808B 1 0" & vbLf &
            "5580 5294 1 0" & vbLf &
            "5581 65A1 1 0" & vbLf &
            "5582 567A 1 0" & vbLf &
            "5583 5957 1 0" & vbLf &
            "5584 8D0B 1 0" & vbLf &
            "5585 6A35 1 0" & vbLf &
            "5586 6AD3 1 0" & vbLf &
            "5587 70F9 1 0" & vbLf &
            "5588 865E 1 0" & vbLf &
            "5589 6FB1 1 0" & vbLf &
            "558A 51E7 1 0" & vbLf &
            "558B 7FEB 1 0" & vbLf &
            "558C 59EA 1 0" & vbLf &
            "558D 5E87 1 0" & vbLf &
            "558E 6B6A 1 0" & vbLf &
            "558F 754F 1 0" & vbLf &
            "5590 717D 1 0" & vbLf &
            "5591 914E 1 0" & vbLf &
            "5592 7D2C 1 0" & vbLf &
            "5593 8C79 1 0" & vbLf &
            "5594 6062 1 0" & vbLf &
            "5595 621A 1 0" & vbLf &
            "5596 7FA8 1 0" & vbLf &
            "5597 5F1B 1 0" & vbLf &
            "5598 6C8C 1 0" & vbLf &
            "5599 86FE 1 0" & vbLf &
            "559A 7562 1 0" & vbLf &
            "559B 7B86 1 0" & vbLf &
            "559C 9AB8 1 0" & vbLf &
            "559D 6627 1 0" & vbLf &
            "559E 7ABA 1 0" & vbLf &
            "559F 844E 1 0" & vbLf &
            "55A0 6F81 1 0" & vbLf &
            "55A1 8B2C 1 0" & vbLf &
            "55A2 86A4 1 0" & vbLf &
            "55A3 6FEB 1 0" & vbLf &
            "55A4 7B8B 1 0" & vbLf &
            "55A5 7F77 1 0" & vbLf &
            "55A6 8F2F 1 0" & vbLf &
            "55A7 8E44 1 0" & vbLf &
            "55A8 7E23 1 0" & vbLf &
            "55A9 4E4D 1 0" & vbLf &
            "55AA 79A6 1 0" & vbLf &
            "55AB 8AFA 1 0" & vbLf &
            "55AC 903C 1 0" & vbLf &
            "55AD 50D1 1 0" & vbLf &
            "55AE 9ECD 1 0" & vbLf &
            "55AF 5EDF 1 0" & vbLf &
            "55B0 758F 1 0" & vbLf &
            "55B1 631F 1 0" & vbLf &
            "55B2 53DB 1 0" & vbLf &
            "55B3 9910 1 0" & vbLf &
            "55B4 826E 1 0" & vbLf &
            "55B5 62F7 1 0" & vbLf &
            "55B6 68FA 1 0" & vbLf &
            "55B7 725D 1 0" & vbLf &
            "55B8 803D 1 0" & vbLf &
            "55B9 58D5 1 0" & vbLf &
            "55BA 5C4D 1 0" & vbLf &
            "55BB 86D9 1 0" & vbLf &
            "55BC 540B 1 0" & vbLf &
            "55BD 8805 1 0" & vbLf &
            "55BE 92F2 1 0" & vbLf &
            "55BF 9237 1 0" & vbLf &
            "55C0 5C61 1 0" & vbLf &
            "55C0 5C62 1 1" & vbLf &
            "55C1 985B 1 0" & vbLf &
            "55C1 985A 1 1" & vbLf &
            "55C2 86E4 1 0" & vbLf &
            "55C3 966A 1 0" & vbLf &
            "55C4 7262 1 0" & vbLf &
            "55C5 6955 1 0" & vbLf &
            "55C6 6CD7 1 0" & vbLf &
            "55C7 6994 1 0" & vbLf &
            "55C8 9C2F 1 0" & vbLf &
            "55C9 77E7 1 0" & vbLf &
            "55CA 68C9 1 0" & vbLf &
            "55CB 8DE8 1 0" & vbLf,
            "55CC 6D6C 1 0" & vbLf &
            "55CD 67C1 1 0" & vbLf &
            "55CE 9BAA 1 0" & vbLf &
            "55CF 619A 1 0" & vbLf &
            "55D0 63A9 1 0" & vbLf &
            "55D1 7015 1 0" & vbLf &
            "55D2 9306 1 0" & vbLf &
            "55D3 934D 1 0" & vbLf &
            "55D4 6A61 1 0" & vbLf &
            "55D5 6258 1 0" & vbLf &
            "55D6 5283 1 0" & vbLf &
            "55D7 7525 1 0" & vbLf &
            "55D8 5687 1 0" & vbLf &
            "55D9 6C83 1 0" & vbLf &
            "55DA 6834 1 0" & vbLf &
            "55DB 649E 1 0" & vbLf &
            "55DC 4E9B 1 0" & vbLf &
            "55DD 7252 1 0" & vbLf &
            "55DE 59E6 1 0" & vbLf &
            "55DF 8FC2 1 0" & vbLf &
            "55E0 5FBD 1 0" & vbLf &
            "55E1 6DD8 1 0" & vbLf &
            "55E2 85F7 1 0" & vbLf &
            "55E3 8A51 1 0" & vbLf &
            "55E4 9817 1 0" & vbLf &
            "55E5 99C1 1 0" & vbLf &
            "55E6 63A0 1 0" & vbLf &
            "55E7 7C81 1 0" & vbLf &
            "55E8 5B30 1 0" & vbLf &
            "55E9 8139 1 0" & vbLf &
            "55EA 5403 1 0" & vbLf &
            "55EB 7E82 1 0" & vbLf &
            "55EC 8106 1 0" & vbLf &
            "55ED 532A 1 0" & vbLf &
            "55EE 6A8E 1 0" & vbLf &
            "55EF 7F6B 1 0" & vbLf &
            "55F0 54E9 1 0" & vbLf &
            "55F1 5678 1 0" & vbLf &
            "55F2 8AB9 1 0" & vbLf &
            "55F3 6715 1 0" & vbLf &
            "55F4 5BD3 1 0" & vbLf &
            "55F5 6478 1 0" & vbLf &
            "55F6 64FE 1 0" & vbLf &
            "55F7 6B1D 1 0" & vbLf &
            "55F8 8CC2 1 0" & vbLf &
            "55F9 51CB 1 0" & vbLf &
            "55FA 7E8F 1 0" & vbLf &
            "5641 5F0C 1 0" & vbLf &
            "5642 4E10 1 0" & vbLf &
            "5643 4E15 1 0" & vbLf &
            "5644 4E28 1 0" & vbLf &
            "5645 4E2A 1 0" & vbLf &
            "5646 4E31 1 0" & vbLf &
            "5647 4E36 1 0" & vbLf &
            "5648 4E3F 1 0" & vbLf &
            "5649 4E42 1 0" & vbLf &
            "564A 4E56 1 0" & vbLf &
            "564B 4E58 1 0" & vbLf &
            "564C 4E62 1 0" & vbLf &
            "564D 4E82 1 0" & vbLf &
            "564E 4E85 1 0" & vbLf &
            "564F 4E8A 1 0" & vbLf &
            "5650 4E8E 1 0" & vbLf &
            "5651 5F0D 1 0" & vbLf &
            "5652 4E9E 1 0" & vbLf &
            "5653 4EA0 1 0" & vbLf &
            "5654 4EA2 1 0" & vbLf &
            "5655 4EB0 1 0" & vbLf &
            "5656 4EB3 1 0" & vbLf &
            "5657 4EB6 1 0" & vbLf &
            "5658 4ECE 1 0" & vbLf &
            "5659 4ECD 1 0" & vbLf &
            "565A 4EC4 1 0" & vbLf &
            "565B 4EC6 1 0" & vbLf &
            "565C 4EC2 1 0" & vbLf &
            "565D 4EE1 1 0" & vbLf &
            "565E 4ED7 1 0" & vbLf &
            "565F 4EDE 1 0" & vbLf &
            "5660 4EED 1 0" & vbLf &
            "5661 4EDF 1 0" & vbLf &
            "5662 4EFC 1 0" & vbLf &
            "5663 4F09 1 0" & vbLf &
            "5664 4F1C 1 0" & vbLf &
            "5665 4F00 1 0" & vbLf &
            "5666 4F03 1 0" & vbLf &
            "5667 4F5A 1 0" & vbLf &
            "5668 4F30 1 0" & vbLf &
            "5669 4F5D 1 0" & vbLf &
            "566A 4F39 1 0" & vbLf &
            "566B 4F57 1 0" & vbLf &
            "566C 4F47 1 0" & vbLf &
            "566D 4F5E 1 0" & vbLf &
            "566E 4F56 1 0" & vbLf &
            "566F 4F5B 1 0" & vbLf &
            "5670 4F92 1 0" & vbLf &
            "5671 4F8A 1 0" & vbLf &
            "5672 4F88 1 0" & vbLf &
            "5673 4F8F 1 0" & vbLf &
            "5674 4F9A 1 0" & vbLf &
            "5675 4FAD 1 0" & vbLf &
            "5676 4F98 1 0" & vbLf &
            "5677 4F7B 1 0" & vbLf &
            "5678 4FAB 1 0" & vbLf &
            "5679 4F69 1 0" & vbLf &
            "567A 4F70 1 0" & vbLf &
            "567B 4F94 1 0" & vbLf &
            "567C 4F6F 1 0" & vbLf &
            "567D 4F86 1 0" & vbLf &
            "567E 4F96 1 0" & vbLf &
            "567F 4FD4 1 0" & vbLf &
            "5680 4FCE 1 0" & vbLf &
            "5681 4FD8 1 0" & vbLf &
            "5682 4FDB 1 0" & vbLf &
            "5683 4FD1 1 0" & vbLf &
            "5684 4FDA 1 0" & vbLf &
            "5685 4FD0 1 0" & vbLf &
            "5686 4FCD 1 0" & vbLf &
            "5687 4FE4 2 0" & vbLf &
            "5689 501A 1 0" & vbLf &
            "568A 5040 1 0" & vbLf &
            "568B 5028 1 0" & vbLf &
            "568C 5014 1 0" & vbLf &
            "568D 502A 1 0" & vbLf &
            "568E 5025 1 0" & vbLf &
            "568F 5005 1 0" & vbLf &
            "5690 5021 2 0" & vbLf &
            "5692 5029 1 0" & vbLf &
            "5693 502C 1 0" & vbLf &
            "5694 4FFF 1 0" & vbLf &
            "5695 4FFE 1 0" & vbLf &
            "5696 4FEF 1 0" & vbLf &
            "5697 5011 1 0" & vbLf &
            "5698 501E 1 0" & vbLf &
            "5699 5006 1 0" & vbLf &
            "569A 5043 1 0" & vbLf &
            "569B 5047 1 0" & vbLf &
            "569C 5055 1 0" & vbLf &
            "569D 5050 1 0" & vbLf &
            "569E 5048 1 0" & vbLf &
            "569F 505A 1 0" & vbLf &
            "56A0 5056 1 0" & vbLf &
            "56A1 500F 1 0" & vbLf &
            "56A2 5046 1 0" & vbLf &
            "56A3 5070 1 0" & vbLf &
            "56A4 5042 1 0" & vbLf &
            "56A5 506C 1 0" & vbLf &
            "56A6 5078 1 0" & vbLf &
            "56A7 5080 1 0" & vbLf &
            "56A8 5094 1 0" & vbLf &
            "56A9 509A 1 0" & vbLf &
            "56AA 5085 1 0" & vbLf &
            "56AB 50B4 1 0" & vbLf &
            "56AC 6703 1 0" & vbLf &
            "56AD 50B2 1 0" & vbLf &
            "56AE 50C9 2 0" & vbLf &
            "56B0 50B3 1 0" & vbLf &
            "56B1 50C2 1 0" & vbLf &
            "56B2 50F4 1 0" & vbLf &
            "56B3 50DE 1 0" & vbLf &
            "56B4 50E5 1 0" & vbLf &
            "56B5 50D8 1 0" & vbLf &
            "56B6 50ED 1 0" & vbLf &
            "56B7 50E3 1 0" & vbLf &
            "56B8 50EE 1 0" & vbLf &
            "56B9 50F9 1 0" & vbLf &
            "56BA 50F5 1 0" & vbLf &
            "56BB 5109 1 0" & vbLf &
            "56BC 5101 2 0" & vbLf &
            "56BE 511A 1 0" & vbLf &
            "56BF 5115 1 0" & vbLf &
            "56C0 5114 1 0" & vbLf &
            "56C1 5116 1 0" & vbLf &
            "56C2 5121 1 0" & vbLf &
            "56C3 513A 1 0" & vbLf &
            "56C4 5137 1 0" & vbLf &
            "56C5 513C 1 0" & vbLf &
            "56C6 513B 1 0" & vbLf &
            "56C7 513F 2 0" & vbLf &
            "56C9 514A 1 0" & vbLf &
            "56CA 514C 1 0" & vbLf &
            "56CB 5152 1 0" & vbLf &
            "56CC 5154 1 0" & vbLf &
            "56CD 5162 1 0" & vbLf &
            "56CE 5164 1 0" & vbLf &
            "56CF 5169 2 0" & vbLf &
            "56D1 516E 1 0" & vbLf &
            "56D2 5180 1 0" & vbLf &
            "56D3 5182 1 0" & vbLf &
            "56D4 56D8 1 0" & vbLf &
            "56D5 518C 1 0" & vbLf &
            "56D6 5189 1 0" & vbLf &
            "56D7 518F 1 0" & vbLf &
            "56D8 5191 1 0" & vbLf &
            "56D9 5193 1 0" & vbLf &
            "56DA 5195 2 0" & vbLf &
            "56DC 519D 1 0" & vbLf &
            "56DD 51A4 1 0" & vbLf &
            "56DE 51A6 1 0" & vbLf &
            "56DF 51A2 1 0" & vbLf &
            "56E0 51A9 3 0" & vbLf &
            "56E3 51B3 1 0" & vbLf &
            "56E4 51B1 2 0" & vbLf &
            "56E6 51B0 1 0" & vbLf &
            "56E7 51B5 1 0" & vbLf &
            "56E8 51BE 1 0" & vbLf &
            "56E9 51BD 1 0" & vbLf &
            "56EA 51C5 1 0" & vbLf &
            "56EB 51C9 1 0" & vbLf &
            "56EC 51DB 1 0" & vbLf &
            "56ED 51E0 1 0" & vbLf &
            "56EE 51E9 1 0" & vbLf &
            "56EF 51EC 2 0" & vbLf &
            "56F1 51F0 1 0" & vbLf &
            "56F2 51F5 1 0" & vbLf &
            "56F3 51FE 1 0" & vbLf,
            "56F4 5204 1 0" & vbLf &
            "56F5 520B 1 0" & vbLf &
            "56F6 5214 2 0" & vbLf &
            "56F8 5227 1 0" & vbLf &
            "56F9 522A 1 0" & vbLf &
            "56FA 522E 1 0" & vbLf &
            "56FB 5233 1 0" & vbLf &
            "56FC 5239 1 0" & vbLf &
            "56FD 5244 1 0" & vbLf &
            "56FE 524B 1 0" & vbLf &
            "5741 524F 1 0" & vbLf &
            "5742 525E 1 0" & vbLf &
            "5743 5254 1 0" & vbLf &
            "5744 5271 1 0" & vbLf &
            "5745 526A 1 0" & vbLf &
            "5746 5273 2 0" & vbLf &
            "5748 5269 1 0" & vbLf &
            "5749 527F 1 0" & vbLf &
            "574A 527D 1 0" & vbLf &
            "574B 528D 1 0" & vbLf &
            "574C 5288 1 0" & vbLf &
            "574D 5292 1 0" & vbLf &
            "574E 5291 1 0" & vbLf &
            "574F 529C 1 0" & vbLf &
            "5750 52A6 1 0" & vbLf &
            "5751 52AC 2 0" & vbLf &
            "5753 52BC 1 0" & vbLf &
            "5754 52B5 1 0" & vbLf &
            "5755 52C1 1 0" & vbLf &
            "5756 52C0 1 0" & vbLf &
            "5757 52CD 1 0" & vbLf &
            "5758 52DB 1 0" & vbLf &
            "5759 52DE 1 0" & vbLf &
            "575A 52E3 1 0" & vbLf &
            "575B 52E6 1 0" & vbLf &
            "575C 52E0 1 0" & vbLf &
            "575D 52F3 1 0" & vbLf &
            "575E 52F5 1 0" & vbLf &
            "575F 52F8 2 0" & vbLf &
            "5761 5300 1 0" & vbLf &
            "5762 5306 3 0" & vbLf &
            "5765 7538 1 0" & vbLf &
            "5766 530D 1 0" & vbLf &
            "5767 5310 1 0" & vbLf &
            "5768 530F 1 0" & vbLf &
            "5769 5315 1 0" & vbLf &
            "576A 531A 1 0" & vbLf &
            "576B 5324 1 0" & vbLf &
            "576C 5323 1 0" & vbLf &
            "576D 532F 1 0" & vbLf &
            "576E 5331 1 0" & vbLf &
            "576F 5333 1 0" & vbLf &
            "5770 5338 1 0" & vbLf &
            "5771 5340 1 0" & vbLf &
            "5772 5345 2 0" & vbLf &
            "5774 5349 1 0" & vbLf &
            "5775 4E17 1 0" & vbLf &
            "5776 534D 1 0" & vbLf &
            "5777 51D6 1 0" & vbLf &
            "5778 8209 1 0" & vbLf &
            "5779 535E 1 0" & vbLf &
            "577A 5369 1 0" & vbLf &
            "577B 536E 1 0" & vbLf &
            "577C 5372 1 0" & vbLf &
            "577D 5377 1 0" & vbLf &
            "577E 537B 1 0" & vbLf &
            "577F 5382 1 0" & vbLf &
            "5780 5393 1 0" & vbLf &
            "5781 5396 1 0" & vbLf &
            "5782 53A0 1 0" & vbLf &
            "5783 53A6 1 0" & vbLf &
            "5784 53A5 1 0" & vbLf &
            "5785 53AE 1 0" & vbLf &
            "5786 53B0 1 0" & vbLf &
            "5787 53B2 1 0" & vbLf &
            "5788 53B6 1 0" & vbLf &
            "5789 53C3 1 0" & vbLf &
            "578A 7C12 1 0" & vbLf &
            "578B 53DD 1 0" & vbLf &
            "578C 53DF 1 0" & vbLf &
            "578D 66FC 1 0" & vbLf &
            "578E FA0E 1 0" & vbLf &
            "578F 71EE 1 0" & vbLf &
            "5790 53EE 1 0" & vbLf &
            "5791 53E8 1 0" & vbLf &
            "5792 53ED 1 0" & vbLf &
            "5793 53FA 1 0" & vbLf &
            "5794 5401 1 0" & vbLf &
            "5795 543D 1 0" & vbLf &
            "5796 5440 1 0" & vbLf &
            "5797 542C 2 0" & vbLf &
            "5799 543C 1 0" & vbLf &
            "579A 542E 1 0" & vbLf &
            "579B 5436 1 0" & vbLf &
            "579C 5429 1 0" & vbLf &
            "579D 541D 1 0" & vbLf &
            "579E 544E 1 0" & vbLf &
            "579F 548F 1 0" & vbLf &
            "57A0 5475 1 0" & vbLf &
            "57A1 548E 1 0" & vbLf &
            "57A2 545F 1 0" & vbLf &
            "57A3 5471 1 0" & vbLf &
            "57A4 5477 1 0" & vbLf &
            "57A5 5470 1 0" & vbLf &
            "57A6 5492 1 0" & vbLf &
            "57A7 547B 1 0" & vbLf &
            "57A8 5480 1 0" & vbLf &
            "57A9 549C 1 0" & vbLf &
            "57AA 5476 1 0" & vbLf &
            "57AB 5484 1 0" & vbLf &
            "57AC 5490 1 0" & vbLf &
            "57AD 5486 1 0" & vbLf &
            "57AE 548A 1 0" & vbLf &
            "57AF 54C7 1 0" & vbLf &
            "57B0 54BC 1 0" & vbLf &
            "57B1 54AF 1 0" & vbLf &
            "57B2 54A2 1 0" & vbLf &
            "57B3 54B8 1 0" & vbLf &
            "57B4 54A5 1 0" & vbLf &
            "57B5 54AC 1 0" & vbLf &
            "57B6 54C4 1 0" & vbLf &
            "57B7 54D8 1 0" & vbLf &
            "57B8 54C8 1 0" & vbLf &
            "57B9 54A8 1 0" & vbLf &
            "57BA 54AB 1 0" & vbLf &
            "57BB 54C2 1 0" & vbLf &
            "57BC 54A4 1 0" & vbLf &
            "57BD 54A9 1 0" & vbLf &
            "57BE 54BE 1 0" & vbLf &
            "57BF 54E5 1 0" & vbLf &
            "57C0 54FF 1 0" & vbLf &
            "57C1 54E6 1 0" & vbLf &
            "57C2 550F 1 0" & vbLf &
            "57C3 5514 1 0" & vbLf &
            "57C4 54FD 1 0" & vbLf &
            "57C5 54EE 1 0" & vbLf &
            "57C6 54ED 1 0" & vbLf &
            "57C7 54E2 1 0" & vbLf &
            "57C8 5539 1 0" & vbLf &
            "57C9 5540 1 0" & vbLf &
            "57CA 5563 1 0" & vbLf &
            "57CB 554C 1 0" & vbLf &
            "57CC 552E 1 0" & vbLf &
            "57CD 555C 1 0" & vbLf &
            "57CE 5545 1 0" & vbLf &
            "57CF 5556 2 0" & vbLf &
            "57D1 5538 1 0" & vbLf &
            "57D2 5533 1 0" & vbLf &
            "57D3 555D 1 0" & vbLf &
            "57D4 5599 1 0" & vbLf &
            "57D5 5580 1 0" & vbLf &
            "57D6 558A 1 0" & vbLf &
            "57D7 559F 1 0" & vbLf &
            "57D8 557B 1 0" & vbLf &
            "57D9 557E 1 0" & vbLf &
            "57DA 5598 1 0" & vbLf &
            "57DB 559E 1 0" & vbLf &
            "57DC 55AE 1 0" & vbLf &
            "57DD 557C 1 0" & vbLf &
            "57DE 5586 1 0" & vbLf &
            "57DF 5583 1 0" & vbLf &
            "57E0 55A9 1 0" & vbLf &
            "57E1 5587 1 0" & vbLf &
            "57E2 55A8 1 0" & vbLf &
            "57E3 55C5 1 0" & vbLf &
            "57E4 55DF 1 0" & vbLf &
            "57E5 55C4 1 0" & vbLf &
            "57E6 55DC 1 0" & vbLf &
            "57E7 55E4 1 0" & vbLf &
            "57E8 55D4 1 0" & vbLf &
            "57E9 55F9 1 0" & vbLf &
            "57EA 5614 1 0" & vbLf &
            "57EB 55F7 1 0" & vbLf &
            "57EC 5616 1 0" & vbLf &
            "57ED 55FE 1 0" & vbLf &
            "57EE 55FD 1 0" & vbLf &
            "57EF 561B 1 0" & vbLf &
            "57F0 564E 1 0" & vbLf &
            "57F1 5650 1 0" & vbLf &
            "57F2 5636 1 0" & vbLf &
            "57F3 5632 1 0" & vbLf &
            "57F4 5638 1 0" & vbLf &
            "57F5 566B 1 0" & vbLf &
            "57F6 5664 1 0" & vbLf &
            "57F7 5686 1 0" & vbLf &
            "57F8 562F 1 0" & vbLf &
            "57F9 566C 1 0" & vbLf &
            "57FA 566A 1 0" & vbLf &
            "57FB 71DF 1 0" & vbLf &
            "57FC 5694 1 0" & vbLf &
            "57FD 568F 1 0" & vbLf &
            "57FE 5680 1 0" & vbLf &
            "5841 568A 1 0" & vbLf &
            "5842 56A0 1 0" & vbLf &
            "5843 56A5 1 0" & vbLf &
            "5844 56AE 1 0" & vbLf &
            "5845 56B6 1 0" & vbLf &
            "5846 56B4 1 0" & vbLf &
            "5847 56C8 1 0" & vbLf &
            "5848 56C2 1 0" & vbLf &
            "5849 56BC 1 0" & vbLf &
            "584A 56C1 1 0" & vbLf &
            "584B 56C3 1 0" & vbLf &
            "584C 56C0 1 0" & vbLf &
            "584D 56CE 1 0" & vbLf &
            "584E 56D3 1 0" & vbLf &
            "584F 56D1 1 0" & vbLf &
            "5850 56D7 1 0" & vbLf &
            "5851 56EE 1 0" & vbLf &
            "5852 56F9 1 0" & vbLf &
            "5853 56FF 1 0" & vbLf &
            "5854 5704 1 0" & vbLf &
            "5855 5709 1 0" & vbLf &
            "5856 5708 1 0" & vbLf &
            "5857 570D 1 0" & vbLf,
            "5858 55C7 1 0" & vbLf &
            "5859 5718 1 0" & vbLf &
            "585A 5716 1 0" & vbLf &
            "585B 571C 1 0" & vbLf &
            "585C 5726 1 0" & vbLf &
            "585D 5738 1 0" & vbLf &
            "585E 574E 1 0" & vbLf &
            "585F 573B 1 0" & vbLf &
            "5860 5759 1 0" & vbLf &
            "5861 5740 1 0" & vbLf &
            "5862 574F 1 0" & vbLf &
            "5863 5765 1 0" & vbLf &
            "5864 5788 1 0" & vbLf &
            "5865 5761 1 0" & vbLf &
            "5866 577F 1 0" & vbLf &
            "5867 5789 1 0" & vbLf &
            "5868 5793 1 0" & vbLf &
            "5869 57A0 1 0" & vbLf &
            "586A 57A4 1 0" & vbLf &
            "586B 57B3 1 0" & vbLf &
            "586C 57AC 1 0" & vbLf &
            "586D 57AA 1 0" & vbLf &
            "586E 57C3 1 0" & vbLf &
            "586F 57C6 1 0" & vbLf &
            "5870 57C8 1 0" & vbLf &
            "5871 57C0 1 0" & vbLf &
            "5872 57D4 1 0" & vbLf &
            "5873 57C7 1 0" & vbLf &
            "5874 57D2 2 0" & vbLf &
            "5876 57D6 1 0" & vbLf &
            "5877 FA0F 1 0" & vbLf &
            "5878 580A 1 0" & vbLf &
            "5879 57E3 1 0" & vbLf &
            "587A 580B 1 0" & vbLf &
            "587B 5819 1 0" & vbLf &
            "587C 5821 1 0" & vbLf &
            "587D 584B 1 0" & vbLf &
            "587E 5862 1 0" & vbLf &
            "587F 6BC0 1 0" & vbLf &
            "5880 583D 1 0" & vbLf &
            "5881 5852 1 0" & vbLf &
            "5882 FA10 1 0" & vbLf &
            "5883 5870 1 0" & vbLf &
            "5884 5879 1 0" & vbLf &
            "5885 5885 1 0" & vbLf &
            "5886 5872 1 0" & vbLf &
            "5887 589F 1 0" & vbLf &
            "5888 58AB 1 0" & vbLf &
            "5889 58B8 1 0" & vbLf &
            "588A 589E 1 0" & vbLf &
            "588B 58AE 1 0" & vbLf &
            "588C 58B2 1 0" & vbLf &
            "588D 58B9 2 0" & vbLf &
            "588F 58C5 1 0" & vbLf &
            "5890 58D3 1 0" & vbLf &
            "5891 58D1 1 0" & vbLf &
            "5892 58D7 1 0" & vbLf &
            "5893 58D9 1 0" & vbLf &
            "5894 58D8 1 0" & vbLf &
            "5895 58DE 1 0" & vbLf &
            "5896 58DC 1 0" & vbLf &
            "5897 58DF 1 0" & vbLf &
            "5898 58E4 2 0" & vbLf &
            "589A 58EF 1 0" & vbLf &
            "589B 58F7 1 0" & vbLf &
            "589C 58F9 1 0" & vbLf &
            "589D 58FB 2 0" & vbLf &
            "589F 5902 1 0" & vbLf &
            "58A0 590A 2 0" & vbLf &
            "58A2 5910 1 0" & vbLf &
            "58A3 591B 1 0" & vbLf &
            "58A4 68A6 1 0" & vbLf &
            "58A5 5925 1 0" & vbLf &
            "58A6 592C 2 0" & vbLf &
            "58A8 5932 1 0" & vbLf &
            "58A9 5938 1 0" & vbLf &
            "58AA 593E 1 0" & vbLf &
            "58AB 5955 1 0" & vbLf &
            "58AC 5950 1 0" & vbLf &
            "58AD 5953 1 0" & vbLf &
            "58AE 595A 1 0" & vbLf &
            "58AF 5958 1 0" & vbLf &
            "58B0 595B 1 0" & vbLf &
            "58B1 595D 1 0" & vbLf &
            "58B2 5963 1 0" & vbLf &
            "58B3 5962 1 0" & vbLf &
            "58B4 5960 1 0" & vbLf &
            "58B5 5967 1 0" & vbLf &
            "58B6 596C 1 0" & vbLf &
            "58B7 5969 1 0" & vbLf &
            "58B8 5978 1 0" & vbLf &
            "58B9 5981 1 0" & vbLf &
            "58BA 598D 1 0" & vbLf &
            "58BB 599B 1 0" & vbLf &
            "58BC 599D 1 0" & vbLf &
            "58BD 59A3 2 0" & vbLf &
            "58BF 59B2 1 0" & vbLf &
            "58C0 59BA 1 0" & vbLf &
            "58C1 59C6 1 0" & vbLf &
            "58C2 59E8 1 0" & vbLf &
            "58C3 59D9 2 0" & vbLf &
            "58C5 5A25 1 0" & vbLf &
            "58C6 5A1F 1 0" & vbLf &
            "58C7 5A11 1 0" & vbLf &
            "58C8 5A1C 1 0" & vbLf &
            "58C9 5A1A 1 0" & vbLf &
            "58CA 5A09 1 0" & vbLf &
            "58CB 5A40 1 0" & vbLf &
            "58CC 5A6C 1 0" & vbLf &
            "58CD 5A49 1 0" & vbLf &
            "58CE 5A35 2 0" & vbLf &
            "58D0 5A62 1 0" & vbLf &
            "58D1 5A6A 1 0" & vbLf &
            "58D2 5A9A 1 0" & vbLf &
            "58D3 5ABC 1 0" & vbLf &
            "58D4 5ABE 1 0" & vbLf &
            "58D5 5AD0 1 0" & vbLf &
            "58D6 5ACB 1 0" & vbLf &
            "58D7 5AC2 1 0" & vbLf &
            "58D8 5ABD 1 0" & vbLf &
            "58D9 5AE3 1 0" & vbLf &
            "58DA 5AD7 1 0" & vbLf &
            "58DB 5AE6 1 0" & vbLf &
            "58DC 5AE9 1 0" & vbLf &
            "58DD 5AD6 1 0" & vbLf &
            "58DE 5AFA 2 0" & vbLf &
            "58E0 5B0C 1 0" & vbLf &
            "58E1 5B0B 1 0" & vbLf &
            "58E2 5B16 1 0" & vbLf &
            "58E3 5B32 1 0" & vbLf &
            "58E4 5B2A 1 0" & vbLf &
            "58E5 5B36 1 0" & vbLf &
            "58E6 5B3E 1 0" & vbLf &
            "58E7 5B43 1 0" & vbLf &
            "58E8 5B45 1 0" & vbLf &
            "58E9 5B40 1 0" & vbLf &
            "58EA 5B51 1 0" & vbLf &
            "58EB 5B55 2 0" & vbLf &
            "58ED 6588 1 0" & vbLf &
            "58EE 5B5B 1 0" & vbLf &
            "58EF 5B65 1 0" & vbLf &
            "58F0 5B69 1 0" & vbLf &
            "58F1 5B70 1 0" & vbLf &
            "58F2 5B73 1 0" & vbLf &
            "58F3 5B75 1 0" & vbLf &
            "58F4 5B78 1 0" & vbLf &
            "58F5 5B7A 1 0" & vbLf &
            "58F6 5B80 1 0" & vbLf &
            "58F7 5B83 1 0" & vbLf &
            "58F8 5BA6 1 0" & vbLf &
            "58F9 5BB8 1 0" & vbLf &
            "58FA 5BC3 1 0" & vbLf &
            "58FB 5BC7 1 0" & vbLf &
            "58FC 5BC0 1 0" & vbLf &
            "58FD 5BC9 1 0" & vbLf &
            "58FE 752F 1 0" & vbLf &
            "5941 5BD0 1 0" & vbLf &
            "5942 5BD8 1 0" & vbLf &
            "5943 5BDE 1 0" & vbLf &
            "5944 5BEC 1 0" & vbLf &
            "5945 5BE4 1 0" & vbLf &
            "5946 5BE2 1 0" & vbLf &
            "5947 5BE5 1 0" & vbLf &
            "5948 5BEB 1 0" & vbLf &
            "5949 5BF0 1 0" & vbLf &
            "594A 5BF3 1 0" & vbLf &
            "594B 5BF6 1 0" & vbLf &
            "594C 5C05 1 0" & vbLf &
            "594D 5C07 2 0" & vbLf &
            "594F 5C0D 1 0" & vbLf &
            "5950 5C13 1 0" & vbLf &
            "5951 5C1E 1 0" & vbLf &
            "5952 5C20 1 0" & vbLf &
            "5953 5C22 1 0" & vbLf &
            "5954 5C28 1 0" & vbLf &
            "5955 5C38 1 0" & vbLf &
            "5956 5C41 1 0" & vbLf &
            "5957 5C46 1 0" & vbLf &
            "5958 5C4E 1 0" & vbLf &
            "5959 5C53 1 0" & vbLf &
            "595A 5C50 1 0" & vbLf &
            "595B 5B71 1 0" & vbLf &
            "595C 5C6C 1 0" & vbLf &
            "595D 5C6E 1 0" & vbLf &
            "595E 5C76 1 0" & vbLf &
            "595F 5C79 1 0" & vbLf &
            "5960 5C8C 1 0" & vbLf &
            "5961 5C94 1 0" & vbLf &
            "5962 5CBE 1 0" & vbLf &
            "5963 5CAB 1 0" & vbLf &
            "5964 5CBB 1 0" & vbLf &
            "5965 5CB6 2 0" & vbLf &
            "5967 5CA6 1 0" & vbLf &
            "5968 5CBA 1 0" & vbLf &
            "5969 5CC5 1 0" & vbLf &
            "596A 5CBC 1 0" & vbLf &
            "596B 5CC7 1 0" & vbLf &
            "596C 5CD9 1 0" & vbLf &
            "596D 5CE9 1 0" & vbLf &
            "596E 5CFD 1 0" & vbLf &
            "596F 5CFA 1 0" & vbLf &
            "5970 5CF5 1 0" & vbLf &
            "5971 5CED 1 0" & vbLf &
            "5972 5CEA 1 0" & vbLf &
            "5973 5D0B 1 0" & vbLf &
            "5974 5D15 1 0" & vbLf &
            "5975 5D1F 1 0" & vbLf &
            "5976 5D1B 1 0" & vbLf &
            "5977 5D11 1 0" & vbLf &
            "5978 5D27 1 0" & vbLf &
            "5979 5D22 1 0" & vbLf &
            "597A 5D1A 1 0" & vbLf &
            "597B 5D19 1 0" & vbLf &
            "597C 5D18 1 0" & vbLf &
            "597D 5D4C 1 0" & vbLf,
            "597E 5D52 2 0" & vbLf &
            "5980 FA11 1 0" & vbLf &
            "5981 5D5C 1 0" & vbLf &
            "5982 5D4E 1 0" & vbLf &
            "5983 5D4B 1 0" & vbLf &
            "5984 5D42 1 0" & vbLf &
            "5985 5D6C 1 0" & vbLf &
            "5986 5D73 1 0" & vbLf &
            "5987 5D6D 1 0" & vbLf &
            "5988 5D76 1 0" & vbLf &
            "5989 5D87 1 0" & vbLf &
            "598A 5D84 1 0" & vbLf &
            "598B 5D82 1 0" & vbLf &
            "598C 5D8C 1 0" & vbLf &
            "598D 5DA2 1 0" & vbLf &
            "598E 5D9D 1 0" & vbLf &
            "598F 5D90 1 0" & vbLf &
            "5990 5DAC 1 0" & vbLf &
            "5991 5DAE 1 0" & vbLf &
            "5992 5DB7 2 0" & vbLf &
            "5994 5DBC 1 0" & vbLf &
            "5995 5DB9 1 0" & vbLf &
            "5996 5DC9 1 0" & vbLf &
            "5997 5DD0 1 0" & vbLf &
            "5998 5DD3 1 0" & vbLf &
            "5999 5DD2 1 0" & vbLf &
            "599A 5DDB 1 0" & vbLf &
            "599B 5DEB 1 0" & vbLf &
            "599C 5DF5 1 0" & vbLf &
            "599D 5E0B 1 0" & vbLf &
            "599E 5E1A 1 0" & vbLf &
            "599F 5E19 1 0" & vbLf &
            "59A0 5E11 1 0" & vbLf &
            "59A1 5E1B 1 0" & vbLf &
            "59A2 5E36 1 0" & vbLf &
            "59A3 5E44 1 0" & vbLf &
            "59A4 5E43 1 0" & vbLf &
            "59A5 5E40 1 0" & vbLf &
            "59A6 5E47 1 0" & vbLf &
            "59A7 5E4E 1 0" & vbLf &
            "59A8 5E57 1 0" & vbLf &
            "59A9 5E54 1 0" & vbLf &
            "59AA 5E62 1 0" & vbLf &
            "59AB 5E64 1 0" & vbLf &
            "59AC 5E75 2 0" & vbLf &
            "59AE 5E7A 1 0" & vbLf &
            "59AF 5E7F 1 0" & vbLf &
            "59B0 5EA0 1 0" & vbLf &
            "59B1 5EC1 2 0" & vbLf &
            "59B3 5EC8 1 0" & vbLf &
            "59B4 5ED0 1 0" & vbLf &
            "59B5 5ECF 1 0" & vbLf &
            "59B6 5EDD 1 0" & vbLf &
            "59B7 5EDA 2 0" & vbLf &
            "59B9 5EE2 1 0" & vbLf &
            "59BA 5EE1 1 0" & vbLf &
            "59BB 5EE8 2 0" & vbLf &
            "59BD 5EEC 1 0" & vbLf &
            "59BE 5EF0 2 0" & vbLf &
            "59C0 5EF3 2 0" & vbLf &
            "59C2 5F03 1 0" & vbLf &
            "59C3 5F09 1 0" & vbLf &
            "59C4 5F0B 1 0" & vbLf &
            "59C5 5F11 1 0" & vbLf &
            "59C6 5F16 1 0" & vbLf &
            "59C7 5F21 1 0" & vbLf &
            "59C8 5F29 1 0" & vbLf &
            "59C9 5F2D 1 0" & vbLf &
            "59CA 5F2F 1 0" & vbLf &
            "59CB 5F34 1 0" & vbLf &
            "59CC 5F38 1 0" & vbLf &
            "59CD 5F41 1 0" & vbLf &
            "59CE 5F48 1 0" & vbLf &
            "59CF 5F4C 1 0" & vbLf &
            "59D0 5F4E 1 0" & vbLf &
            "59D1 5F51 1 0" & vbLf &
            "59D2 5F56 2 0" & vbLf &
            "59D4 5F59 1 0" & vbLf &
            "59D5 5F5C 2 0" & vbLf &
            "59D7 5F61 1 0" & vbLf &
            "59D8 5F67 1 0" & vbLf &
            "59D9 5F73 1 0" & vbLf &
            "59DA 5F77 1 0" & vbLf &
            "59DB 5F83 1 0" & vbLf &
            "59DC 5F82 1 0" & vbLf &
            "59DD 5F7F 1 0" & vbLf &
            "59DE 5F8A 1 0" & vbLf &
            "59DF 5F88 1 0" & vbLf &
            "59E0 5F87 1 0" & vbLf &
            "59E1 5F91 1 0" & vbLf &
            "59E2 5F99 1 0" & vbLf &
            "59E3 5F9E 1 0" & vbLf &
            "59E4 5F98 1 0" & vbLf &
            "59E5 5FA0 1 0" & vbLf &
            "59E6 5FA8 1 0" & vbLf &
            "59E7 5FAD 1 0" & vbLf &
            "59E8 5FB7 1 0" & vbLf &
            "59E9 5FBC 1 0" & vbLf &
            "59EA 5FD6 1 0" & vbLf &
            "59EB 5FFB 1 0" & vbLf &
            "59EC 5FE4 1 0" & vbLf &
            "59ED 5FF8 1 0" & vbLf &
            "59EE 5FF1 1 0" & vbLf &
            "59EF 5FF0 1 0" & vbLf &
            "59F0 5FDD 2 0" & vbLf &
            "59F2 5FFF 1 0" & vbLf &
            "59F3 6021 1 0" & vbLf &
            "59F4 6019 1 0" & vbLf &
            "59F5 6010 1 0" & vbLf &
            "59F6 6029 1 0" & vbLf &
            "59F7 600E 1 0" & vbLf &
            "59F8 6031 1 0" & vbLf &
            "59F9 601B 1 0" & vbLf &
            "59FA 6015 1 0" & vbLf &
            "59FB 602B 1 0" & vbLf &
            "59FC 6026 1 0" & vbLf &
            "59FD 600F 1 0" & vbLf &
            "59FE 603A 1 0" & vbLf &
            "5A41 605A 1 0" & vbLf &
            "5A42 6041 1 0" & vbLf &
            "5A43 6060 1 0" & vbLf &
            "5A44 605D 1 0" & vbLf &
            "5A45 606A 1 0" & vbLf &
            "5A46 6077 1 0" & vbLf &
            "5A47 605F 1 0" & vbLf &
            "5A48 604A 1 0" & vbLf &
            "5A49 6046 1 0" & vbLf &
            "5A4A 604D 1 0" & vbLf &
            "5A4B 6063 1 0" & vbLf &
            "5A4C 6043 1 0" & vbLf &
            "5A4D 6064 1 0" & vbLf &
            "5A4E 606C 1 0" & vbLf &
            "5A4F 606B 1 0" & vbLf &
            "5A50 6059 1 0" & vbLf &
            "5A51 6085 1 0" & vbLf &
            "5A52 6081 1 0" & vbLf &
            "5A53 6083 1 0" & vbLf &
            "5A54 609A 1 0" & vbLf &
            "5A55 6084 1 0" & vbLf &
            "5A56 609B 1 0" & vbLf &
            "5A57 608A 1 0" & vbLf &
            "5A58 6096 2 0" & vbLf &
            "5A5A 6092 1 0" & vbLf &
            "5A5B 60A7 1 0" & vbLf &
            "5A5C 608B 1 0" & vbLf &
            "5A5D 60E1 1 0" & vbLf &
            "5A5E 60B8 1 0" & vbLf &
            "5A5F 60DE 1 0" & vbLf &
            "5A60 60E0 1 0" & vbLf &
            "5A61 60D3 1 0" & vbLf &
            "5A62 60BD 1 0" & vbLf &
            "5A63 60C6 1 0" & vbLf &
            "5A64 60B5 1 0" & vbLf &
            "5A65 60D5 1 0" & vbLf &
            "5A66 60D8 1 0" & vbLf &
            "5A67 6120 1 0" & vbLf &
            "5A68 60F2 1 0" & vbLf &
            "5A69 6115 1 0" & vbLf &
            "5A6A 6106 1 0" & vbLf &
            "5A6B 60F6 2 0" & vbLf &
            "5A6D 6100 1 0" & vbLf &
            "5A6E 60F4 1 0" & vbLf &
            "5A6F 60FA 1 0" & vbLf &
            "5A70 6103 1 0" & vbLf &
            "5A71 6121 1 0" & vbLf &
            "5A72 60FB 1 0" & vbLf &
            "5A73 60F1 1 0" & vbLf &
            "5A74 610D 2 0" & vbLf &
            "5A76 6111 1 0" & vbLf &
            "5A77 6147 1 0" & vbLf &
            "5A78 614D 1 0" & vbLf &
            "5A79 6137 1 0" & vbLf &
            "5A7A 6128 1 0" & vbLf &
            "5A7B 6127 1 0" & vbLf &
            "5A7C 613E 1 0" & vbLf &
            "5A7D 614A 1 0" & vbLf &
            "5A7E 6130 1 0" & vbLf &
            "5A7F 613C 1 0" & vbLf &
            "5A80 612C 1 0" & vbLf &
            "5A81 6134 1 0" & vbLf &
            "5A82 6165 1 0" & vbLf &
            "5A83 615D 1 0" & vbLf &
            "5A84 613D 1 0" & vbLf &
            "5A85 6142 1 0" & vbLf &
            "5A86 6144 1 0" & vbLf &
            "5A87 6173 1 0" & vbLf &
            "5A88 6187 1 0" & vbLf &
            "5A89 6177 1 0" & vbLf &
            "5A8A 6158 3 0" & vbLf &
            "5A8D 616B 1 0" & vbLf &
            "5A8E 6174 1 0" & vbLf &
            "5A8F 616F 1 0" & vbLf &
            "5A90 6171 1 0" & vbLf &
            "5A91 615F 1 0" & vbLf &
            "5A92 6153 1 0" & vbLf &
            "5A93 6175 1 0" & vbLf &
            "5A94 6198 2 0" & vbLf &
            "5A96 6196 1 0" & vbLf &
            "5A97 61AC 1 0" & vbLf &
            "5A98 6194 1 0" & vbLf &
            "5A99 618A 1 0" & vbLf &
            "5A9A 6191 1 0" & vbLf &
            "5A9B 61AB 1 0" & vbLf &
            "5A9C 61AE 1 0" & vbLf &
            "5A9D 61CC 1 0" & vbLf &
            "5A9E 61CA 1 0" & vbLf &
            "5A9F 61C9 1 0" & vbLf &
            "5AA0 61C8 1 0" & vbLf &
            "5AA1 61C3 1 0" & vbLf &
            "5AA2 61C6 1 0" & vbLf &
            "5AA3 61BA 1 0" & vbLf &
            "5AA4 61CB 1 0" & vbLf &
            "5AA5 7F79 1 0" & vbLf &
            "5AA6 61CD 1 0" & vbLf &
            "5AA7 61E6 1 0" & vbLf,
            "5AA8 61E3 1 0" & vbLf &
            "5AA9 61F4 1 0" & vbLf &
            "5AAA 61F7 1 0" & vbLf &
            "5AAB 61F6 1 0" & vbLf &
            "5AAC 61FD 1 0" & vbLf &
            "5AAD 61FA 1 0" & vbLf &
            "5AAE 61FF 1 0" & vbLf &
            "5AAF 61FC 1 0" & vbLf &
            "5AB0 61FE 1 0" & vbLf &
            "5AB1 6200 1 0" & vbLf &
            "5AB2 6208 2 0" & vbLf &
            "5AB4 620D 1 0" & vbLf &
            "5AB5 6213 2 0" & vbLf &
            "5AB7 621B 1 0" & vbLf &
            "5AB8 621E 1 0" & vbLf &
            "5AB9 6221 1 0" & vbLf &
            "5ABA 622A 1 0" & vbLf &
            "5ABB 622E 1 0" & vbLf &
            "5ABC 6230 1 0" & vbLf &
            "5ABD 6232 2 0" & vbLf &
            "5ABF 6241 1 0" & vbLf &
            "5AC0 624E 1 0" & vbLf &
            "5AC1 625E 1 0" & vbLf &
            "5AC2 6263 1 0" & vbLf &
            "5AC3 625B 1 0" & vbLf &
            "5AC4 6260 1 0" & vbLf &
            "5AC5 6268 1 0" & vbLf &
            "5AC6 627C 1 0" & vbLf &
            "5AC7 6282 1 0" & vbLf &
            "5AC8 6289 1 0" & vbLf &
            "5AC9 6292 1 0" & vbLf &
            "5ACA 627E 1 0" & vbLf &
            "5ACB 6293 1 0" & vbLf &
            "5ACC 6296 1 0" & vbLf &
            "5ACD 6283 1 0" & vbLf &
            "5ACE 6294 1 0" & vbLf &
            "5ACF 62D7 1 0" & vbLf &
            "5AD0 62D1 1 0" & vbLf &
            "5AD1 62BB 1 0" & vbLf &
            "5AD2 62CF 1 0" & vbLf &
            "5AD3 62AC 1 0" & vbLf &
            "5AD4 62C6 1 0" & vbLf &
            "5AD5 62C8 1 0" & vbLf &
            "5AD6 62DC 1 0" & vbLf &
            "5AD7 62D4 1 0" & vbLf &
            "5AD8 62CA 1 0" & vbLf &
            "5AD9 62C2 1 0" & vbLf &
            "5ADA 62A6 1 0" & vbLf &
            "5ADB 62C7 1 0" & vbLf &
            "5ADC 629B 1 0" & vbLf &
            "5ADD 62C9 1 0" & vbLf &
            "5ADE 630C 1 0" & vbLf &
            "5ADF 62EE 1 0" & vbLf &
            "5AE0 62F1 1 0" & vbLf &
            "5AE1 6327 1 0" & vbLf &
            "5AE2 6302 1 0" & vbLf &
            "5AE3 6308 1 0" & vbLf &
            "5AE4 62EF 1 0" & vbLf &
            "5AE5 62F5 1 0" & vbLf &
            "5AE6 62FF 1 0" & vbLf &
            "5AE7 6350 1 0" & vbLf &
            "5AE8 634D 1 0" & vbLf &
            "5AE9 633E 1 0" & vbLf &
            "5AEA 634F 1 0" & vbLf &
            "5AEB 6396 1 0" & vbLf &
            "5AEC 638E 1 0" & vbLf &
            "5AED 6380 1 0" & vbLf &
            "5AEE 63AB 1 0" & vbLf &
            "5AEF 6376 1 0" & vbLf &
            "5AF0 63A3 1 0" & vbLf &
            "5AF1 638F 1 0" & vbLf &
            "5AF2 6389 1 0" & vbLf &
            "5AF3 639F 1 0" & vbLf &
            "5AF4 636B 1 0" & vbLf &
            "5AF5 6369 1 0" & vbLf &
            "5AF6 63B5 1 0" & vbLf &
            "5AF7 63BE 1 0" & vbLf &
            "5AF8 63E9 1 0" & vbLf &
            "5AF9 63C0 1 0" & vbLf &
            "5AFA 63C6 1 0" & vbLf &
            "5AFB 63F5 1 0" & vbLf &
            "5AFC 63E3 1 0" & vbLf &
            "5AFD 63C9 1 0" & vbLf &
            "5AFE 63D2 1 0" & vbLf &
            "5B41 63F6 1 0" & vbLf &
            "5B42 63C4 1 0" & vbLf &
            "5B43 6434 1 0" & vbLf &
            "5B44 6406 1 0" & vbLf &
            "5B45 6413 1 0" & vbLf &
            "5B46 6426 1 0" & vbLf &
            "5B47 6436 1 0" & vbLf &
            "5B48 641C 1 0" & vbLf &
            "5B49 6417 1 0" & vbLf &
            "5B4A 6428 1 0" & vbLf &
            "5B4B 640F 1 0" & vbLf &
            "5B4C 6416 1 0" & vbLf &
            "5B4D 644E 1 0" & vbLf &
            "5B4E 6467 1 0" & vbLf &
            "5B4F 646F 1 0" & vbLf &
            "5B50 6460 1 0" & vbLf &
            "5B51 6476 1 0" & vbLf &
            "5B52 64B9 1 0" & vbLf &
            "5B53 649D 1 0" & vbLf &
            "5B54 64CE 1 0" & vbLf &
            "5B55 6495 1 0" & vbLf &
            "5B56 64BB 1 0" & vbLf &
            "5B57 6493 1 0" & vbLf &
            "5B58 64A5 1 0" & vbLf &
            "5B59 64A9 1 0" & vbLf &
            "5B5A 6488 1 0" & vbLf &
            "5B5B 64BC 1 0" & vbLf &
            "5B5C 64DA 1 0" & vbLf &
            "5B5D 64D2 1 0" & vbLf &
            "5B5E 64C5 1 0" & vbLf &
            "5B5F 64C7 1 0" & vbLf &
            "5B60 64D4 1 0" & vbLf &
            "5B61 64D8 1 0" & vbLf &
            "5B62 64C2 1 0" & vbLf &
            "5B63 64F1 1 0" & vbLf &
            "5B64 64E7 1 0" & vbLf &
            "5B65 64E0 2 0" & vbLf &
            "5B67 64E3 1 0" & vbLf &
            "5B68 64EF 1 0" & vbLf &
            "5B69 64F4 1 0" & vbLf &
            "5B6A 64F6 1 0" & vbLf &
            "5B6B 64F2 1 0" & vbLf &
            "5B6C 64FA 1 0" & vbLf &
            "5B6D 6500 1 0" & vbLf &
            "5B6E 64FD 1 0" & vbLf &
            "5B6F 6518 1 0" & vbLf &
            "5B70 651C 2 0" & vbLf &
            "5B72 6505 1 0" & vbLf &
            "5B72 6522 1 1" & vbLf &
            "5B73 6524 1 0" & vbLf &
            "5B74 6523 1 0" & vbLf &
            "5B75 652B 2 0" & vbLf &
            "5B77 6534 2 0" & vbLf &
            "5B79 6537 1 0" & vbLf &
            "5B7A 6536 1 0" & vbLf &
            "5B7B 6538 1 0" & vbLf &
            "5B7C 754B 1 0" & vbLf &
            "5B7D 6548 1 0" & vbLf &
            "5B7E 654E 1 0" & vbLf &
            "5B7F 6556 1 0" & vbLf &
            "5B80 654D 1 0" & vbLf &
            "5B81 6558 1 0" & vbLf &
            "5B82 6555 1 0" & vbLf &
            "5B83 655D 1 0" & vbLf &
            "5B84 6572 1 0" & vbLf &
            "5B85 6578 1 0" & vbLf &
            "5B86 6582 2 0" & vbLf &
            "5B88 8B8A 1 0" & vbLf &
            "5B89 659B 1 0" & vbLf &
            "5B8A 659F 1 0" & vbLf &
            "5B8B 65AB 1 0" & vbLf &
            "5B8C 65B7 1 0" & vbLf &
            "5B8D 65C3 1 0" & vbLf &
            "5B8E 65C6 1 0" & vbLf &
            "5B8F 65C1 1 0" & vbLf &
            "5B90 65C4 1 0" & vbLf &
            "5B91 65CC 1 0" & vbLf &
            "5B92 65D2 1 0" & vbLf &
            "5B93 65D9 1 0" & vbLf &
            "5B94 65E1 1 0" & vbLf &
            "5B95 65E0 1 0" & vbLf &
            "5B96 65F1 1 0" & vbLf &
            "5B97 6600 1 0" & vbLf &
            "5B98 6615 1 0" & vbLf &
            "5B99 6602 1 0" & vbLf &
            "5B9A 6772 1 0" & vbLf &
            "5B9B 6603 1 0" & vbLf &
            "5B9C 65FB 1 0" & vbLf &
            "5B9D 6609 1 0" & vbLf &
            "5B9E 663F 1 0" & vbLf &
            "5B9F 6635 1 0" & vbLf &
            "5BA0 662E 1 0" & vbLf &
            "5BA1 661E 1 0" & vbLf &
            "5BA2 6634 1 0" & vbLf &
            "5BA3 661C 1 0" & vbLf &
            "5BA4 6624 1 0" & vbLf &
            "5BA5 6644 1 0" & vbLf &
            "5BA6 6649 1 0" & vbLf &
            "5BA7 6665 1 0" & vbLf &
            "5BA8 6657 1 0" & vbLf &
            "5BA9 665E 1 0" & vbLf &
            "5BAA 6664 1 0" & vbLf &
            "5BAB 6659 1 0" & vbLf &
            "5BAC 6662 1 0" & vbLf &
            "5BAD 665D 1 0" & vbLf &
            "5BAE FA12 1 0" & vbLf &
            "5BAF 6673 1 0" & vbLf &
            "5BB0 6670 1 0" & vbLf &
            "5BB1 6683 1 0" & vbLf &
            "5BB2 6688 1 0" & vbLf &
            "5BB3 6684 1 0" & vbLf &
            "5BB4 6699 1 0" & vbLf &
            "5BB5 6698 1 0" & vbLf &
            "5BB6 66A0 1 0" & vbLf &
            "5BB7 669D 1 0" & vbLf &
            "5BB8 66B2 1 0" & vbLf &
            "5BB9 66C4 1 0" & vbLf &
            "5BBA 66C1 1 0" & vbLf &
            "5BBB 66BF 1 0" & vbLf &
            "5BBC 66C9 1 0" & vbLf &
            "5BBD 66BE 1 0" & vbLf &
            "5BBE 66BC 1 0" & vbLf &
            "5BBF 66B8 1 0" & vbLf &
            "5BC0 66D6 1 0" & vbLf &
            "5BC1 66DA 1 0" & vbLf &
            "5BC2 66E6 1 0" & vbLf &
            "5BC3 66E9 1 0" & vbLf &
            "5BC4 66F0 1 0" & vbLf &
            "5BC5 66F5 1 0" & vbLf &
            "5BC6 66F7 1 0" & vbLf &
            "5BC7 66FA 1 0" & vbLf,
            "5BC8 670E 1 0" & vbLf &
            "5BC9 F929 1 0" & vbLf &
            "5BCA 6716 1 0" & vbLf &
            "5BCB 671E 1 0" & vbLf &
            "5BCC 7E22 1 0" & vbLf &
            "5BCD 6726 2 0" & vbLf &
            "5BCF 9738 1 0" & vbLf &
            "5BD0 672E 1 0" & vbLf &
            "5BD1 673F 1 0" & vbLf &
            "5BD2 6736 3 0" & vbLf &
            "5BD5 6746 1 0" & vbLf &
            "5BD6 675E 1 0" & vbLf &
            "5BD7 6759 1 0" & vbLf &
            "5BD8 6766 1 0" & vbLf &
            "5BD9 6764 1 0" & vbLf &
            "5BDA 6789 1 0" & vbLf &
            "5BDB 6785 1 0" & vbLf &
            "5BDC 6770 1 0" & vbLf &
            "5BDD 67A9 1 0" & vbLf &
            "5BDE 676A 1 0" & vbLf &
            "5BDF 678B 1 0" & vbLf &
            "5BE0 6773 1 0" & vbLf &
            "5BE1 67A6 1 0" & vbLf &
            "5BE2 67A1 1 0" & vbLf &
            "5BE3 67BB 1 0" & vbLf &
            "5BE4 67B7 1 0" & vbLf &
            "5BE5 67EF 1 0" & vbLf &
            "5BE6 67B4 1 0" & vbLf &
            "5BE7 67EC 1 0" & vbLf &
            "5BE8 67E9 1 0" & vbLf &
            "5BE9 67B8 1 0" & vbLf &
            "5BEA 67E7 1 0" & vbLf &
            "5BEB 67E4 1 0" & vbLf &
            "5BEC 6852 1 0" & vbLf &
            "5BED 67DD 1 0" & vbLf &
            "5BEE 67E2 1 0" & vbLf &
            "5BEF 67EE 1 0" & vbLf &
            "5BF0 67C0 1 0" & vbLf &
            "5BF1 67CE 1 0" & vbLf &
            "5BF2 67B9 1 0" & vbLf &
            "5BF3 6801 1 0" & vbLf &
            "5BF4 67C6 1 0" & vbLf &
            "5BF5 681E 1 0" & vbLf &
            "5BF6 6846 1 0" & vbLf &
            "5BF7 684D 1 0" & vbLf &
            "5BF8 6840 1 0" & vbLf &
            "5BF9 6844 1 0" & vbLf &
            "5BFA 6832 1 0" & vbLf &
            "5BFB 684E 1 0" & vbLf &
            "5BFC 6863 1 0" & vbLf &
            "5BFD 6859 1 0" & vbLf &
            "5BFE 688D 1 0" & vbLf &
            "5BFE 688E 1 1" & vbLf &
            "5C41 6877 1 0" & vbLf &
            "5C42 687F 1 0" & vbLf &
            "5C43 689F 1 0" & vbLf &
            "5C44 687E 1 0" & vbLf &
            "5C45 688F 1 0" & vbLf &
            "5C46 68AD 1 0" & vbLf &
            "5C47 6894 1 0" & vbLf &
            "5C48 6883 1 0" & vbLf &
            "5C49 68BC 1 0" & vbLf &
            "5C4A 68B9 1 0" & vbLf &
            "5C4B 6874 1 0" & vbLf &
            "5C4C 68B5 1 0" & vbLf &
            "5C4D 68BA 1 0" & vbLf &
            "5C4E 690F 1 0" & vbLf &
            "5C4F 6901 1 0" & vbLf &
            "5C50 68CA 1 0" & vbLf &
            "5C51 6908 1 0" & vbLf &
            "5C52 68D8 1 0" & vbLf &
            "5C53 6926 1 0" & vbLf &
            "5C54 68E1 1 0" & vbLf &
            "5C55 690C 1 0" & vbLf &
            "5C56 68CD 1 0" & vbLf &
            "5C57 68D4 1 0" & vbLf &
            "5C58 68E7 1 0" & vbLf &
            "5C59 68D5 1 0" & vbLf &
            "5C5A 6912 1 0" & vbLf &
            "5C5B 68EF 1 0" & vbLf &
            "5C5C 6904 1 0" & vbLf &
            "5C5D 68E3 1 0" & vbLf &
            "5C5E 68E0 1 0" & vbLf &
            "5C5F 68CF 1 0" & vbLf &
            "5C60 68C6 1 0" & vbLf &
            "5C61 6922 1 0" & vbLf &
            "5C62 692A 1 0" & vbLf &
            "5C63 6921 1 0" & vbLf &
            "5C64 6923 1 0" & vbLf &
            "5C65 6928 1 0" & vbLf &
            "5C66 FA13 1 0" & vbLf &
            "5C67 6979 1 0" & vbLf &
            "5C68 6977 1 0" & vbLf &
            "5C69 6936 1 0" & vbLf &
            "5C6A 6978 1 0" & vbLf &
            "5C6B 6954 1 0" & vbLf &
            "5C6C 696A 1 0" & vbLf &
            "5C6D 6974 1 0" & vbLf &
            "5C6E 6968 1 0" & vbLf &
            "5C6F 693D 1 0" & vbLf &
            "5C70 6959 1 0" & vbLf &
            "5C71 6930 1 0" & vbLf &
            "5C72 695E 1 0" & vbLf &
            "5C73 695D 1 0" & vbLf &
            "5C74 697E 1 0" & vbLf &
            "5C75 6981 1 0" & vbLf &
            "5C76 69B2 1 0" & vbLf &
            "5C77 69BF 1 0" & vbLf &
            "5C78 FA14 1 0" & vbLf &
            "5C79 6998 1 0" & vbLf &
            "5C7A 69C1 1 0" & vbLf &
            "5C7B 69D3 1 0" & vbLf &
            "5C7C 69BE 1 0" & vbLf &
            "5C7D 69CE 1 0" & vbLf &
            "5C7E 5BE8 1 0" & vbLf &
            "5C7F 69CA 1 0" & vbLf &
            "5C80 69B1 1 0" & vbLf &
            "5C81 69DD 1 0" & vbLf &
            "5C82 69BB 1 0" & vbLf &
            "5C83 69C3 1 0" & vbLf &
            "5C84 69A0 1 0" & vbLf &
            "5C85 699C 1 0" & vbLf &
            "5C86 6995 1 0" & vbLf &
            "5C87 69DE 1 0" & vbLf &
            "5C88 6A2E 1 0" & vbLf &
            "5C89 69E8 1 0" & vbLf &
            "5C8A 6A02 1 0" & vbLf &
            "5C8B 6A1B 1 0" & vbLf &
            "5C8C 69FF 1 0" & vbLf &
            "5C8D 69F9 1 0" & vbLf &
            "5C8E 69F2 1 0" & vbLf &
            "5C8F 69E7 1 0" & vbLf &
            "5C90 69E2 1 0" & vbLf &
            "5C91 6A1E 1 0" & vbLf &
            "5C92 69ED 1 0" & vbLf &
            "5C93 6A14 1 0" & vbLf &
            "5C94 69EB 1 0" & vbLf &
            "5C95 6A0A 1 0" & vbLf &
            "5C96 6A22 1 0" & vbLf &
            "5C97 6A12 1 0" & vbLf &
            "5C98 6A23 1 0" & vbLf &
            "5C99 6A13 1 0" & vbLf &
            "5C9A 6A30 1 0" & vbLf &
            "5C9B 6A6B 1 0" & vbLf &
            "5C9C 6A44 1 0" & vbLf &
            "5C9D 6A0C 1 0" & vbLf &
            "5C9E 6AA0 1 0" & vbLf &
            "5C9F 6A36 1 0" & vbLf &
            "5CA0 6A78 1 0" & vbLf &
            "5CA1 6A47 1 0" & vbLf &
            "5CA2 6A62 1 0" & vbLf &
            "5CA3 6A59 1 0" & vbLf &
            "5CA4 6A66 1 0" & vbLf &
            "5CA5 6A48 1 0" & vbLf &
            "5CA6 6A46 1 0" & vbLf &
            "5CA7 6A38 1 0" & vbLf &
            "5CA8 6A72 2 0" & vbLf &
            "5CAA 6A90 1 0" & vbLf &
            "5CAB 6A8D 1 0" & vbLf &
            "5CAC 6A84 1 0" & vbLf &
            "5CAD 6AA2 2 0" & vbLf &
            "5CAF 6A7E 1 0" & vbLf &
            "5CB0 6A97 1 0" & vbLf &
            "5CB1 6AAC 1 0" & vbLf &
            "5CB2 6AAA 1 0" & vbLf &
            "5CB3 6ABB 1 0" & vbLf &
            "5CB4 6AC2 1 0" & vbLf &
            "5CB5 6AB8 1 0" & vbLf &
            "5CB6 6AB3 1 0" & vbLf &
            "5CB7 6AC1 1 0" & vbLf &
            "5CB8 6ADE 1 0" & vbLf &
            "5CB9 6AE2 1 0" & vbLf &
            "5CBA 6AD1 1 0" & vbLf &
            "5CBB 6ADA 1 0" & vbLf &
            "5CBC 6AE4 1 0" & vbLf &
            "5CBD 8616 2 0" & vbLf &
            "5CBF 6AEA 1 0" & vbLf &
            "5CC0 6B05 1 0" & vbLf &
            "5CC1 6B0A 1 0" & vbLf &
            "5CC2 6AFA 1 0" & vbLf &
            "5CC3 6B12 1 0" & vbLf &
            "5CC4 6B16 1 0" & vbLf &
            "5CC5 6B1F 1 0" & vbLf &
            "5CC6 6B38 1 0" & vbLf &
            "5CC7 6B37 1 0" & vbLf &
            "5CC8 6B39 1 0" & vbLf &
            "5CC9 76DC 1 0" & vbLf &
            "5CCA 98EE 1 0" & vbLf &
            "5CCB 6B47 1 0" & vbLf &
            "5CCC 6B43 1 0" & vbLf &
            "5CCD 6B49 1 0" & vbLf &
            "5CCE 6B50 1 0" & vbLf &
            "5CCF 6B59 1 0" & vbLf &
            "5CD0 6B54 1 0" & vbLf &
            "5CD1 6B5B 1 0" & vbLf &
            "5CD2 6B5F 1 0" & vbLf &
            "5CD3 6B61 1 0" & vbLf &
            "5CD4 6B78 2 0" & vbLf &
            "5CD6 6B7F 2 0" & vbLf &
            "5CD8 6B84 1 0" & vbLf &
            "5CD9 6B83 1 0" & vbLf &
            "5CDA 6B8D 1 0" & vbLf &
            "5CDB 6B98 1 0" & vbLf &
            "5CDC 6B95 1 0" & vbLf &
            "5CDD 6B9E 1 0" & vbLf &
            "5CDE 6BA4 1 0" & vbLf &
            "5CDF 6BAA 2 0" & vbLf &
            "5CE1 6BAF 1 0" & vbLf &
            "5CE2 6BB1 3 0" & vbLf &
            "5CE5 6BB7 1 0" & vbLf &
            "5CE6 6BBC 1 0" & vbLf &
            "5CE7 6BC6 1 0" & vbLf &
            "5CE8 6BCB 1 0" & vbLf &
            "5CE9 6BD3 1 0" & vbLf &
            "5CEA 6BD6 1 0" & vbLf,
            "5CEB 6BDF 1 0" & vbLf &
            "5CEC 6BEC 1 0" & vbLf &
            "5CED 6BEB 1 0" & vbLf &
            "5CEE 6BF3 1 0" & vbLf &
            "5CEF 6BEF 1 0" & vbLf &
            "5CF0 6C08 1 0" & vbLf &
            "5CF1 6C13 2 0" & vbLf &
            "5CF3 6C1B 1 0" & vbLf &
            "5CF4 6C24 1 0" & vbLf &
            "5CF5 6C23 1 0" & vbLf &
            "5CF6 6C3F 1 0" & vbLf &
            "5CF7 6C5E 1 0" & vbLf &
            "5CF8 6C55 1 0" & vbLf &
            "5CF9 6C5C 1 0" & vbLf &
            "5CFA 6C62 1 0" & vbLf &
            "5CFB 6C82 1 0" & vbLf &
            "5CFC 6C8D 1 0" & vbLf &
            "5CFD 6C86 1 0" & vbLf &
            "5CFE 6C6F 1 0" & vbLf &
            "5D41 6C9A 1 0" & vbLf &
            "5D42 6C81 1 0" & vbLf &
            "5D43 6C9B 1 0" & vbLf &
            "5D44 6C7E 1 0" & vbLf &
            "5D45 6C68 1 0" & vbLf &
            "5D46 6C73 1 0" & vbLf &
            "5D47 6C92 1 0" & vbLf &
            "5D48 6C90 1 0" & vbLf &
            "5D49 6CC4 1 0" & vbLf &
            "5D4A 6CF1 1 0" & vbLf &
            "5D4B 6CBD 1 0" & vbLf &
            "5D4C 6CC5 1 0" & vbLf &
            "5D4D 6CAE 1 0" & vbLf &
            "5D4E 6CDA 1 0" & vbLf &
            "5D4F 6CDD 1 0" & vbLf &
            "5D50 6CB1 1 0" & vbLf &
            "5D51 6CBE 1 0" & vbLf &
            "5D52 6CBA 1 0" & vbLf &
            "5D53 6CDB 1 0" & vbLf &
            "5D54 6CEF 1 0" & vbLf &
            "5D55 6CD9 1 0" & vbLf &
            "5D56 6CEA 1 0" & vbLf &
            "5D57 6D1F 1 0" & vbLf &
            "5D58 6D04 1 0" & vbLf &
            "5D59 6D36 1 0" & vbLf &
            "5D5A 6D2B 1 0" & vbLf &
            "5D5B 6D3D 1 0" & vbLf &
            "5D5C 6D33 1 0" & vbLf &
            "5D5D 6D12 1 0" & vbLf &
            "5D5E 6D0C 1 0" & vbLf &
            "5D5F 6D63 1 0" & vbLf &
            "5D60 6D87 1 0" & vbLf &
            "5D61 6D93 1 0" & vbLf &
            "5D62 6D6F 1 0" & vbLf &
            "5D63 6D64 1 0" & vbLf &
            "5D64 6D5A 1 0" & vbLf &
            "5D65 6D79 1 0" & vbLf &
            "5D66 6D59 1 0" & vbLf &
            "5D67 6D8E 1 0" & vbLf &
            "5D68 6D95 1 0" & vbLf &
            "5D69 6D9B 1 0" & vbLf &
            "5D6A 6D85 1 0" & vbLf &
            "5D6B 6D96 1 0" & vbLf &
            "5D6C 6DF9 1 0" & vbLf &
            "5D6D 6E0A 1 0" & vbLf &
            "5D6E 6E2E 1 0" & vbLf &
            "5D6F 6DB5 1 0" & vbLf &
            "5D70 6DE6 1 0" & vbLf &
            "5D71 6DC7 1 0" & vbLf &
            "5D72 6DAC 1 0" & vbLf &
            "5D73 6DB8 1 0" & vbLf &
            "5D74 6DCF 1 0" & vbLf &
            "5D75 6DC6 1 0" & vbLf &
            "5D76 6DEC 1 0" & vbLf &
            "5D77 6DDE 1 0" & vbLf &
            "5D78 6DCC 1 0" & vbLf &
            "5D79 6DE8 1 0" & vbLf &
            "5D7A 6DF8 1 0" & vbLf &
            "5D7B 6DD2 1 0" & vbLf &
            "5D7C 6DC5 1 0" & vbLf &
            "5D7D 6DFA 1 0" & vbLf &
            "5D7E 6DD9 1 0" & vbLf &
            "5D7F 6DF2 1 0" & vbLf &
            "5D80 6DFC 1 0" & vbLf &
            "5D81 6DE4 1 0" & vbLf &
            "5D82 6DD5 1 0" & vbLf &
            "5D83 6DEA 1 0" & vbLf &
            "5D84 6DEE 1 0" & vbLf &
            "5D85 6E2D 1 0" & vbLf &
            "5D86 6E6E 1 0" & vbLf &
            "5D87 6E19 1 0" & vbLf &
            "5D88 6E72 1 0" & vbLf &
            "5D89 6E5F 1 0" & vbLf &
            "5D8A 6E39 1 0" & vbLf &
            "5D8B 6E3E 1 0" & vbLf &
            "5D8C 6E23 1 0" & vbLf &
            "5D8D 6E6B 1 0" & vbLf &
            "5D8E 6E5C 1 0" & vbLf &
            "5D8F 6E2B 1 0" & vbLf &
            "5D90 6E76 1 0" & vbLf &
            "5D91 6E4D 1 0" & vbLf &
            "5D92 6E1F 1 0" & vbLf &
            "5D93 6E27 1 0" & vbLf &
            "5D94 6E43 1 0" & vbLf &
            "5D95 6E3C 1 0" & vbLf &
            "5D96 6E3A 1 0" & vbLf &
            "5D97 6E4E 1 0" & vbLf &
            "5D98 6E24 1 0" & vbLf &
            "5D99 6E1D 1 0" & vbLf &
            "5D9A 6E38 1 0" & vbLf &
            "5D9B 6E82 1 0" & vbLf &
            "5D9C 6EAA 1 0" & vbLf &
            "5D9D 6E98 1 0" & vbLf &
            "5D9E 6EB7 1 0" & vbLf &
            "5D9F 6EBD 1 0" & vbLf &
            "5DA0 6EAF 1 0" & vbLf &
            "5DA1 6EC4 1 0" & vbLf &
            "5DA2 6EB2 1 0" & vbLf &
            "5DA3 6ED4 2 0" & vbLf &
            "5DA5 6E8F 1 0" & vbLf &
            "5DA6 6EBF 1 0" & vbLf &
            "5DA7 6EC2 1 0" & vbLf &
            "5DA8 6E9F 1 0" & vbLf &
            "5DA9 6F41 1 0" & vbLf &
            "5DAA 6F45 1 0" & vbLf &
            "5DAB 6EEC 1 0" & vbLf &
            "5DAC 6EF8 1 0" & vbLf &
            "5DAD 6EFE 1 0" & vbLf &
            "5DAE 6F3F 1 0" & vbLf &
            "5DAF 6EF2 1 0" & vbLf &
            "5DB0 6F31 1 0" & vbLf &
            "5DB1 6EEF 1 0" & vbLf &
            "5DB2 6F32 1 0" & vbLf &
            "5DB3 6ECC 1 0" & vbLf &
            "5DB4 6EFF 1 0" & vbLf &
            "5DB5 6F3E 1 0" & vbLf &
            "5DB6 6F13 1 0" & vbLf &
            "5DB7 6EF7 1 0" & vbLf &
            "5DB8 6F86 1 0" & vbLf &
            "5DB9 6F7A 1 0" & vbLf &
            "5DBA 6F78 1 0" & vbLf &
            "5DBB 6F80 1 0" & vbLf &
            "5DBC 6F6F 1 0" & vbLf &
            "5DBD 6F5B 1 0" & vbLf &
            "5DBE 6F6D 1 0" & vbLf &
            "5DBF 6F74 1 0" & vbLf &
            "5DC0 6F82 1 0" & vbLf &
            "5DC1 6F88 1 0" & vbLf &
            "5DC2 6F7C 1 0" & vbLf &
            "5DC3 6F58 1 0" & vbLf &
            "5DC4 6FC6 1 0" & vbLf &
            "5DC5 6F8E 1 0" & vbLf &
            "5DC6 6F91 1 0" & vbLf &
            "5DC7 6F66 1 0" & vbLf &
            "5DC8 6FB3 1 0" & vbLf &
            "5DC9 6FA3 1 0" & vbLf &
            "5DCA 6FB5 1 0" & vbLf &
            "5DCB 6FA1 1 0" & vbLf &
            "5DCC 6FB9 1 0" & vbLf &
            "5DCD 6FDB 1 0" & vbLf &
            "5DCE 6FAA 1 0" & vbLf &
            "5DCF 6FC2 1 0" & vbLf &
            "5DD0 6FDF 1 0" & vbLf &
            "5DD1 6FD5 1 0" & vbLf &
            "5DD2 6FEC 1 0" & vbLf &
            "5DD3 6FD8 1 0" & vbLf &
            "5DD4 6FD4 1 0" & vbLf &
            "5DD5 6FF5 1 0" & vbLf &
            "5DD6 6FEE 1 0" & vbLf &
            "5DD7 7005 1 0" & vbLf &
            "5DD8 7007 1 0" & vbLf &
            "5DD9 7009 1 0" & vbLf &
            "5DDA 700B 1 0" & vbLf &
            "5DDB 6FFA 1 0" & vbLf &
            "5DDC 7011 1 0" & vbLf &
            "5DDD 7001 1 0" & vbLf &
            "5DDE 700F 1 0" & vbLf &
            "5DDF 701B 1 0" & vbLf &
            "5DE0 701A 1 0" & vbLf &
            "5DE1 701F 1 0" & vbLf &
            "5DE2 6FF3 1 0" & vbLf &
            "5DE3 7028 1 0" & vbLf &
            "5DE4 7018 1 0" & vbLf &
            "5DE5 7030 1 0" & vbLf &
            "5DE6 703E 1 0" & vbLf &
            "5DE7 7032 1 0" & vbLf &
            "5DE8 7051 1 0" & vbLf &
            "5DE9 7063 1 0" & vbLf &
            "5DEA 7085 1 0" & vbLf &
            "5DEB 7099 1 0" & vbLf &
            "5DEC 70AF 1 0" & vbLf &
            "5DED 70AB 2 0" & vbLf &
            "5DEF 70B8 1 0" & vbLf &
            "5DF0 70AE 1 0" & vbLf &
            "5DF1 70DF 1 0" & vbLf &
            "5DF2 70CB 1 0" & vbLf &
            "5DF3 70D9 1 0" & vbLf &
            "5DF4 7109 1 0" & vbLf &
            "5DF5 710F 1 0" & vbLf &
            "5DF6 7104 1 0" & vbLf &
            "5DF7 70F1 1 0" & vbLf &
            "5DF8 70FD 1 0" & vbLf &
            "5DF9 711C 1 0" & vbLf &
            "5DFA 7119 1 0" & vbLf &
            "5DFB 715C 1 0" & vbLf &
            "5DFC 7146 2 0" & vbLf &
            "5DFE 7166 1 0" & vbLf &
            "5E41 7162 1 0" & vbLf &
            "5E42 714C 1 0" & vbLf &
            "5E43 7156 1 0" & vbLf &
            "5E44 716C 1 0" & vbLf &
            "5E45 7188 1 0" & vbLf &
            "5E46 718F 1 0" & vbLf &
            "5E47 7184 1 0" & vbLf &
            "5E48 7195 1 0" & vbLf &
            "5E49 FA15 1 0" & vbLf,
            "5E4A 71AC 1 0" & vbLf &
            "5E4B 71C1 1 0" & vbLf &
            "5E4C 71B9 1 0" & vbLf &
            "5E4D 71BE 1 0" & vbLf &
            "5E4E 71D2 1 0" & vbLf &
            "5E4F 71E7 1 0" & vbLf &
            "5E50 71C9 1 0" & vbLf &
            "5E51 71D4 1 0" & vbLf &
            "5E52 71D7 1 0" & vbLf &
            "5E53 71CE 1 0" & vbLf &
            "5E54 71F5 1 0" & vbLf &
            "5E55 71E0 1 0" & vbLf &
            "5E56 71EC 1 0" & vbLf &
            "5E57 71FB 2 0" & vbLf &
            "5E59 71F9 1 0" & vbLf &
            "5E5A 71FE 2 0" & vbLf &
            "5E5C 720D 1 0" & vbLf &
            "5E5D 7210 1 0" & vbLf &
            "5E5E 7228 1 0" & vbLf &
            "5E5F 722D 1 0" & vbLf &
            "5E60 722C 1 0" & vbLf &
            "5E61 7230 1 0" & vbLf &
            "5E62 7232 1 0" & vbLf &
            "5E63 723B 2 0" & vbLf &
            "5E65 723F 2 0" & vbLf &
            "5E67 7246 1 0" & vbLf &
            "5E68 724B 1 0" & vbLf &
            "5E69 7258 1 0" & vbLf &
            "5E6A 7274 1 0" & vbLf &
            "5E6B 727E 1 0" & vbLf &
            "5E6C 7281 1 0" & vbLf &
            "5E6D 7287 1 0" & vbLf &
            "5E6E 7282 1 0" & vbLf &
            "5E6F 7292 1 0" & vbLf &
            "5E70 7296 1 0" & vbLf &
            "5E71 72A2 1 0" & vbLf &
            "5E72 72A7 1 0" & vbLf &
            "5E73 72B1 2 0" & vbLf &
            "5E75 72BE 1 0" & vbLf &
            "5E76 72C3 1 0" & vbLf &
            "5E77 72C6 1 0" & vbLf &
            "5E78 72C4 1 0" & vbLf &
            "5E79 72B9 1 0" & vbLf &
            "5E7A 72CE 1 0" & vbLf &
            "5E7B 72D2 1 0" & vbLf &
            "5E7C 72E2 1 0" & vbLf &
            "5E7D 72E0 2 0" & vbLf &
            "5E7F 72F9 1 0" & vbLf &
            "5E80 72F7 1 0" & vbLf &
            "5E81 7317 1 0" & vbLf &
            "5E82 730A 1 0" & vbLf &
            "5E83 731C 1 0" & vbLf &
            "5E84 7316 1 0" & vbLf &
            "5E85 731D 1 0" & vbLf &
            "5E86 7324 1 0" & vbLf &
            "5E87 7334 1 0" & vbLf &
            "5E88 7329 1 0" & vbLf &
            "5E89 732F 1 0" & vbLf &
            "5E8A FA16 1 0" & vbLf &
            "5E8B 7325 1 0" & vbLf &
            "5E8C 733E 1 0" & vbLf &
            "5E8D 734F 1 0" & vbLf &
            "5E8E 734E 1 0" & vbLf &
            "5E8F 7357 1 0" & vbLf &
            "5E90 9ED8 1 0" & vbLf &
            "5E91 736A 1 0" & vbLf &
            "5E92 7368 1 0" & vbLf &
            "5E93 7370 1 0" & vbLf &
            "5E94 7377 2 0" & vbLf &
            "5E96 7375 1 0" & vbLf &
            "5E97 737B 1 0" & vbLf &
            "5E98 73C8 1 0" & vbLf &
            "5E99 73BD 1 0" & vbLf &
            "5E9A 73B3 1 0" & vbLf &
            "5E9B 73CE 1 0" & vbLf &
            "5E9C 73BB 1 0" & vbLf &
            "5E9D 73C0 1 0" & vbLf &
            "5E9E 73C9 1 0" & vbLf &
            "5E9F 73D6 1 0" & vbLf &
            "5EA0 73E5 1 0" & vbLf &
            "5EA1 73E3 1 0" & vbLf &
            "5EA2 73D2 1 0" & vbLf &
            "5EA3 73EE 1 0" & vbLf &
            "5EA4 73F1 1 0" & vbLf &
            "5EA5 73DE 1 0" & vbLf &
            "5EA6 73F8 1 0" & vbLf &
            "5EA7 7407 1 0" & vbLf &
            "5EA8 73F5 1 0" & vbLf &
            "5EA9 7405 1 0" & vbLf &
            "5EAA 7426 1 0" & vbLf &
            "5EAB 742A 1 0" & vbLf &
            "5EAC 7425 1 0" & vbLf &
            "5EAD 7429 1 0" & vbLf &
            "5EAE 742E 1 0" & vbLf &
            "5EAF 7432 1 0" & vbLf &
            "5EB0 743A 1 0" & vbLf &
            "5EB1 7455 1 0" & vbLf &
            "5EB2 743F 1 0" & vbLf &
            "5EB3 745F 1 0" & vbLf &
            "5EB4 7459 1 0" & vbLf &
            "5EB5 7441 1 0" & vbLf &
            "5EB6 745C 1 0" & vbLf &
            "5EB7 7469 1 0" & vbLf &
            "5EB8 7470 1 0" & vbLf &
            "5EB9 7463 1 0" & vbLf &
            "5EBA 746A 1 0" & vbLf &
            "5EBB 7464 1 0" & vbLf &
            "5EBC 7462 1 0" & vbLf &
            "5EBD 7489 1 0" & vbLf &
            "5EBE 746F 1 0" & vbLf &
            "5EBF 747E 1 0" & vbLf &
            "5EC0 749F 1 0" & vbLf &
            "5EC1 749E 1 0" & vbLf &
            "5EC2 74A2 1 0" & vbLf &
            "5EC3 74A7 1 0" & vbLf &
            "5EC4 74CA 1 0" & vbLf &
            "5EC5 74CF 1 0" & vbLf &
            "5EC6 74D4 1 0" & vbLf &
            "5EC7 74E0 1 0" & vbLf &
            "5EC8 74E3 1 0" & vbLf &
            "5EC9 74E7 1 0" & vbLf &
            "5ECA 74E9 1 0" & vbLf &
            "5ECB 74EE 1 0" & vbLf &
            "5ECC 74F0 1 0" & vbLf &
            "5ECD 74F2 1 0" & vbLf &
            "5ECE 74F1 1 0" & vbLf &
            "5ECF 74F7 2 0" & vbLf &
            "5ED1 7501 1 0" & vbLf &
            "5ED2 7504 1 0" & vbLf &
            "5ED3 7503 1 0" & vbLf &
            "5ED4 7505 1 0" & vbLf &
            "5ED5 750D 1 0" & vbLf &
            "5ED6 750C 1 0" & vbLf &
            "5ED7 750E 1 0" & vbLf &
            "5ED8 7513 1 0" & vbLf &
            "5ED9 751E 1 0" & vbLf &
            "5EDA 7526 1 0" & vbLf &
            "5EDB 752C 1 0" & vbLf &
            "5EDC 753C 1 0" & vbLf &
            "5EDD 7544 1 0" & vbLf &
            "5EDE 754D 1 0" & vbLf &
            "5EDF 754A 1 0" & vbLf &
            "5EE0 7549 1 0" & vbLf &
            "5EE1 7546 1 0" & vbLf &
            "5EE2 755B 1 0" & vbLf &
            "5EE3 755A 1 0" & vbLf &
            "5EE4 7564 1 0" & vbLf &
            "5EE5 7567 1 0" & vbLf &
            "5EE6 756B 1 0" & vbLf &
            "5EE7 756F 1 0" & vbLf &
            "5EE8 7574 1 0" & vbLf &
            "5EE9 756D 1 0" & vbLf &
            "5EEA 7578 1 0" & vbLf &
            "5EEB 7576 1 0" & vbLf &
            "5EEC 7582 1 0" & vbLf &
            "5EED 7586 2 0" & vbLf &
            "5EEF 758A 1 0" & vbLf &
            "5EF0 7589 1 0" & vbLf &
            "5EF1 7594 1 0" & vbLf &
            "5EF2 759A 1 0" & vbLf &
            "5EF3 759D 1 0" & vbLf &
            "5EF4 75A5 1 0" & vbLf &
            "5EF5 75A3 1 0" & vbLf &
            "5EF6 75C2 1 0" & vbLf &
            "5EF7 75B3 1 0" & vbLf &
            "5EF8 75C3 1 0" & vbLf &
            "5EF9 75B5 1 0" & vbLf &
            "5EFA 75BD 1 0" & vbLf &
            "5EFB 75B8 1 0" & vbLf &
            "5EFC 75BC 1 0" & vbLf &
            "5EFD 75B1 1 0" & vbLf &
            "5EFE 75CD 1 0" & vbLf &
            "5F41 75CA 1 0" & vbLf &
            "5F42 75D2 1 0" & vbLf &
            "5F43 75D9 1 0" & vbLf &
            "5F44 75E3 1 0" & vbLf &
            "5F45 75DE 1 0" & vbLf &
            "5F46 75FE 2 0" & vbLf &
            "5F48 75FC 1 0" & vbLf &
            "5F49 7601 1 0" & vbLf &
            "5F4A 75F0 1 0" & vbLf &
            "5F4B 75FA 1 0" & vbLf &
            "5F4C 75F2 2 0" & vbLf &
            "5F4E 760B 1 0" & vbLf &
            "5F4F 7609 1 0" & vbLf &
            "5F50 761F 1 0" & vbLf &
            "5F51 7627 1 0" & vbLf &
            "5F52 7620 3 0" & vbLf &
            "5F55 7624 1 0" & vbLf &
            "5F56 7634 1 0" & vbLf &
            "5F57 7630 1 0" & vbLf &
            "5F58 763B 1 0" & vbLf &
            "5F59 7647 2 0" & vbLf &
            "5F5B 7658 1 0" & vbLf &
            "5F5C 7646 1 0" & vbLf &
            "5F5D 765C 1 0" & vbLf &
            "5F5E 7661 2 0" & vbLf &
            "5F60 7668 2 0" & vbLf &
            "5F62 7667 1 0" & vbLf &
            "5F63 766A 1 0" & vbLf &
            "5F64 766C 1 0" & vbLf &
            "5F65 7670 1 0" & vbLf &
            "5F66 7672 1 0" & vbLf &
            "5F67 7676 1 0" & vbLf &
            "5F68 767C 1 0" & vbLf &
            "5F69 7682 1 0" & vbLf &
            "5F6A 7680 1 0" & vbLf &
            "5F6B 7683 1 0" & vbLf &
            "5F6C 7688 1 0" & vbLf &
            "5F6D 768B 1 0" & vbLf &
            "5F6E 7699 2 0" & vbLf &
            "5F70 769C 1 0" & vbLf &
            "5F71 769E 1 0" & vbLf &
            "5F72 769B 1 0" & vbLf &
            "5F73 76A6 1 0" & vbLf,
            "5F74 76B0 1 0" & vbLf &
            "5F75 76B4 1 0" & vbLf &
            "5F76 76B8 3 0" & vbLf &
            "5F79 76C2 1 0" & vbLf &
            "5F7A FA17 1 0" & vbLf &
            "5F7B 76CD 1 0" & vbLf &
            "5F7C 76D6 1 0" & vbLf &
            "5F7D 76D2 1 0" & vbLf &
            "5F7E 76DE 1 0" & vbLf &
            "5F7F 76E1 1 0" & vbLf &
            "5F80 76E5 1 0" & vbLf &
            "5F81 76EA 1 0" & vbLf &
            "5F82 862F 1 0" & vbLf &
            "5F83 76FB 1 0" & vbLf &
            "5F84 7708 1 0" & vbLf &
            "5F85 7707 1 0" & vbLf &
            "5F86 7704 1 0" & vbLf &
            "5F87 7724 1 0" & vbLf &
            "5F88 7729 1 0" & vbLf &
            "5F89 7725 2 0" & vbLf &
            "5F8B 771B 1 0" & vbLf &
            "5F8C 7737 2 0" & vbLf &
            "5F8E 7746 2 0" & vbLf &
            "5F90 775A 1 0" & vbLf &
            "5F91 7768 1 0" & vbLf &
            "5F92 776B 1 0" & vbLf &
            "5F93 775B 1 0" & vbLf &
            "5F94 7765 1 0" & vbLf &
            "5F95 777F 1 0" & vbLf &
            "5F96 777E 1 0" & vbLf &
            "5F97 7779 1 0" & vbLf &
            "5F98 778E 1 0" & vbLf &
            "5F99 778B 1 0" & vbLf &
            "5F9A 7791 1 0" & vbLf &
            "5F9B 77A0 1 0" & vbLf &
            "5F9C 779E 1 0" & vbLf &
            "5F9D 77B0 1 0" & vbLf &
            "5F9E 77B6 1 0" & vbLf &
            "5F9F 77B9 1 0" & vbLf &
            "5FA0 77BF 1 0" & vbLf &
            "5FA1 77BC 2 0" & vbLf &
            "5FA3 77BB 1 0" & vbLf &
            "5FA4 77C7 1 0" & vbLf &
            "5FA5 77CD 1 0" & vbLf &
            "5FA6 77DA 1 0" & vbLf &
            "5FA7 77DC 1 0" & vbLf &
            "5FA8 77E3 1 0" & vbLf &
            "5FA9 77EE 1 0" & vbLf &
            "5FAA 52AF 1 0" & vbLf &
            "5FAB 77FC 1 0" & vbLf &
            "5FAC 780C 1 0" & vbLf &
            "5FAD 7812 1 0" & vbLf &
            "5FAE 7821 1 0" & vbLf &
            "5FAF 783F 1 0" & vbLf &
            "5FB0 7820 1 0" & vbLf &
            "5FB1 7845 1 0" & vbLf &
            "5FB2 784E 1 0" & vbLf &
            "5FB3 7864 1 0" & vbLf &
            "5FB4 7874 1 0" & vbLf &
            "5FB5 788E 1 0" & vbLf &
            "5FB6 787A 1 0" & vbLf &
            "5FB7 7886 1 0" & vbLf &
            "5FB8 789A 1 0" & vbLf &
            "5FB9 787C 1 0" & vbLf &
            "5FBA 788C 1 0" & vbLf &
            "5FBB 78A3 1 0" & vbLf &
            "5FBC 78B5 1 0" & vbLf &
            "5FBD 78AA 1 0" & vbLf &
            "5FBE 78AF 1 0" & vbLf &
            "5FBF 78D1 1 0" & vbLf &
            "5FC0 78C6 1 0" & vbLf &
            "5FC1 78CB 1 0" & vbLf &
            "5FC2 78D4 1 0" & vbLf &
            "5FC3 78BE 1 0" & vbLf &
            "5FC4 78BC 1 0" & vbLf &
            "5FC5 78C5 1 0" & vbLf &
            "5FC6 78CA 1 0" & vbLf &
            "5FC7 78EC 1 0" & vbLf &
            "5FC8 78E7 1 0" & vbLf &
            "5FC9 78DA 1 0" & vbLf &
            "5FCA 78FD 1 0" & vbLf &
            "5FCB 78F4 1 0" & vbLf &
            "5FCC 7907 1 0" & vbLf &
            "5FCD 7911 1 0" & vbLf &
            "5FCE 7919 1 0" & vbLf &
            "5FCF 792C 1 0" & vbLf &
            "5FD0 792B 1 0" & vbLf &
            "5FD1 7930 1 0" & vbLf &
            "5FD2 FA18 1 0" & vbLf &
            "5FD3 7940 1 0" & vbLf &
            "5FD4 7960 1 0" & vbLf &
            "5FD5 FA19 1 0" & vbLf &
            "5FD6 795F 1 0" & vbLf &
            "5FD7 795A 1 0" & vbLf &
            "5FD8 7955 1 0" & vbLf &
            "5FD9 FA1A 1 0" & vbLf &
            "5FDA 797F 1 0" & vbLf &
            "5FDB 798A 1 0" & vbLf &
            "5FDC 7994 1 0" & vbLf &
            "5FDD FA1B 1 0" & vbLf &
            "5FDE 799D 1 0" & vbLf &
            "5FDF 799B 1 0" & vbLf &
            "5FE0 79AA 1 0" & vbLf &
            "5FE1 79B3 1 0" & vbLf &
            "5FE2 79BA 1 0" & vbLf &
            "5FE3 79C9 1 0" & vbLf &
            "5FE4 79D5 1 0" & vbLf &
            "5FE5 79E7 1 0" & vbLf &
            "5FE6 79EC 1 0" & vbLf &
            "5FE7 79E3 1 0" & vbLf &
            "5FE8 7A08 1 0" & vbLf &
            "5FE9 7A0D 1 0" & vbLf &
            "5FEA 7A18 2 0" & vbLf &
            "5FEC 7A1F 1 0" & vbLf &
            "5FED 7A31 1 0" & vbLf &
            "5FEE 7A3E 1 0" & vbLf &
            "5FEF 7A37 1 0" & vbLf &
            "5FF0 7A3B 1 0" & vbLf &
            "5FF1 7A43 1 0" & vbLf &
            "5FF2 7A57 1 0" & vbLf &
            "5FF3 7A49 1 0" & vbLf &
            "5FF4 7A62 1 0" & vbLf &
            "5FF5 7A61 1 0" & vbLf &
            "5FF6 7A69 1 0" & vbLf &
            "5FF7 9F9D 1 0" & vbLf &
            "5FF8 7A70 1 0" & vbLf &
            "5FF9 7A79 1 0" & vbLf &
            "5FFA 7A7D 1 0" & vbLf &
            "5FFB 7A88 1 0" & vbLf &
            "5FFC 7A95 1 0" & vbLf &
            "5FFD 7A98 1 0" & vbLf &
            "5FFE 7A96 1 0" & vbLf &
            "6041 7A97 1 0" & vbLf &
            "6042 7AA9 1 0" & vbLf &
            "6043 7AB0 1 0" & vbLf &
            "6044 7AB6 1 0" & vbLf &
            "6045 9083 1 0" & vbLf &
            "6046 7AC3 1 0" & vbLf &
            "6047 7ABF 1 0" & vbLf &
            "6048 7AC5 1 0" & vbLf &
            "6049 7AC4 1 0" & vbLf &
            "604A 7AC7 1 0" & vbLf &
            "604B 7ACA 1 0" & vbLf &
            "604C 7ACD 1 0" & vbLf &
            "604D 7ACF 1 0" & vbLf &
            "604E 7AD2 1 0" & vbLf &
            "604F 7AD1 1 0" & vbLf &
            "6050 7AD5 1 0" & vbLf &
            "6051 7AD3 1 0" & vbLf &
            "6052 7AD9 2 0" & vbLf &
            "6054 7ADD 1 0" & vbLf &
            "6055 7AE1 2 0" & vbLf &
            "6057 7AE6 2 0" & vbLf &
            "6059 FA1C 1 0" & vbLf &
            "605A 7AEB 1 0" & vbLf &
            "605B 7AED 1 0" & vbLf &
            "605C 7AF0 1 0" & vbLf &
            "605D 7AF8 1 0" & vbLf &
            "605E 7B02 1 0" & vbLf &
            "605F 7B0F 1 0" & vbLf &
            "6060 7B0B 1 0" & vbLf &
            "6061 7B0A 1 0" & vbLf &
            "6062 7B06 1 0" & vbLf &
            "6063 7B33 1 0" & vbLf &
            "6064 7B36 1 0" & vbLf &
            "6065 7B19 1 0" & vbLf &
            "6066 7B1E 1 0" & vbLf &
            "6067 7B35 1 0" & vbLf &
            "6068 7B28 1 0" & vbLf &
            "6069 7B50 1 0" & vbLf &
            "606A 7B4D 1 0" & vbLf &
            "606B 7B4C 1 0" & vbLf &
            "606C 7B45 1 0" & vbLf &
            "606D 7B5D 1 0" & vbLf &
            "606E 7B75 1 0" & vbLf &
            "606F 7B7A 1 0" & vbLf &
            "6070 7B74 1 0" & vbLf &
            "6071 7B70 2 0" & vbLf &
            "6073 7B6E 1 0" & vbLf &
            "6074 7B9D 1 0" & vbLf &
            "6075 7B98 1 0" & vbLf &
            "6076 7B9F 1 0" & vbLf &
            "6077 7B8D 1 0" & vbLf &
            "6078 7B9C 1 0" & vbLf &
            "6079 7B9A 1 0" & vbLf &
            "607A 7B92 1 0" & vbLf &
            "607B 7B8F 1 0" & vbLf &
            "607C 7B99 1 0" & vbLf &
            "607D 7BCF 1 0" & vbLf &
            "607E 7BCB 2 0" & vbLf &
            "6080 7BB4 1 0" & vbLf &
            "6081 7BC6 1 0" & vbLf &
            "6082 7B9E 1 0" & vbLf &
            "6083 7BDD 1 0" & vbLf &
            "6084 7BE9 1 0" & vbLf &
            "6085 7BE6 1 0" & vbLf &
            "6086 7BF7 1 0" & vbLf &
            "6087 7BE5 1 0" & vbLf &
            "6088 7C14 1 0" & vbLf &
            "6089 7C00 1 0" & vbLf &
            "608A 7C13 1 0" & vbLf &
            "608B 7C07 1 0" & vbLf &
            "608C 7BF3 1 0" & vbLf &
            "608D 7C0D 1 0" & vbLf &
            "608E 7BF6 1 0" & vbLf &
            "608F 7C23 1 0" & vbLf &
            "6090 7C27 1 0" & vbLf &
            "6091 7C2A 1 0" & vbLf &
            "6092 7C1F 1 0" & vbLf &
            "6093 7C37 1 0" & vbLf &
            "6094 7C2B 1 0" & vbLf &
            "6095 7C3D 1 0" & vbLf &
            "6096 7C40 1 0" & vbLf &
            "6097 7C4C 1 0" & vbLf &
            "6098 7C43 1 0" & vbLf,
            "6099 7C56 1 0" & vbLf &
            "609A 7C50 1 0" & vbLf &
            "609B 7C58 1 0" & vbLf &
            "609C 7C5F 1 0" & vbLf &
            "609D 7C65 1 0" & vbLf &
            "609E 7C6C 1 0" & vbLf &
            "609F 7C75 1 0" & vbLf &
            "60A0 7C83 1 0" & vbLf &
            "60A1 7C90 1 0" & vbLf &
            "60A2 7CA4 1 0" & vbLf &
            "60A3 7CA2 1 0" & vbLf &
            "60A4 7CAB 1 0" & vbLf &
            "60A5 7CA1 1 0" & vbLf &
            "60A6 7CAD 1 0" & vbLf &
            "60A7 7CA8 1 0" & vbLf &
            "60A8 7CB3 1 0" & vbLf &
            "60A9 7CB2 1 0" & vbLf &
            "60AA 7CB1 1 0" & vbLf &
            "60AB 7CAE 1 0" & vbLf &
            "60AC 7CB9 1 0" & vbLf &
            "60AD FA1D 1 0" & vbLf &
            "60AE 7CBD 1 0" & vbLf &
            "60AF 7CC5 1 0" & vbLf &
            "60B0 7CC2 1 0" & vbLf &
            "60B1 7CD2 1 0" & vbLf &
            "60B2 7CE2 1 0" & vbLf &
            "60B3 7CD8 1 0" & vbLf &
            "60B4 7CDC 1 0" & vbLf &
            "60B5 7CEF 1 0" & vbLf &
            "60B6 7CF2 1 0" & vbLf &
            "60B7 7CF4 1 0" & vbLf &
            "60B8 7CF6 1 0" & vbLf &
            "60B9 7D06 1 0" & vbLf &
            "60BA 7D02 1 0" & vbLf &
            "60BB 7D1C 1 0" & vbLf &
            "60BC 7D15 1 0" & vbLf &
            "60BD 7D0A 1 0" & vbLf &
            "60BE 7D45 1 0" & vbLf &
            "60BF 7D4B 1 0" & vbLf &
            "60C0 7D2E 1 0" & vbLf &
            "60C1 7D32 1 0" & vbLf &
            "60C2 7D3F 1 0" & vbLf &
            "60C3 7D35 1 0" & vbLf &
            "60C4 7D48 1 0" & vbLf &
            "60C5 7D46 1 0" & vbLf &
            "60C6 7D5C 1 0" & vbLf &
            "60C7 7D73 1 0" & vbLf &
            "60C8 7D56 1 0" & vbLf &
            "60C9 7D4E 1 0" & vbLf &
            "60CA 7D68 1 0" & vbLf &
            "60CB 7D6E 1 0" & vbLf &
            "60CC 7D4F 1 0" & vbLf &
            "60CD 7D63 1 0" & vbLf &
            "60CE 7D93 1 0" & vbLf &
            "60CF 7D89 1 0" & vbLf &
            "60D0 7D5B 1 0" & vbLf &
            "60D1 7DAE 1 0" & vbLf &
            "60D2 7DA3 1 0" & vbLf &
            "60D3 7DB5 1 0" & vbLf &
            "60D4 7DB7 1 0" & vbLf &
            "60D5 7DC7 1 0" & vbLf &
            "60D6 7DBD 1 0" & vbLf &
            "60D7 7DAB 1 0" & vbLf &
            "60D8 7DA2 1 0" & vbLf &
            "60D9 7DAF 1 0" & vbLf &
            "60DA 7DA0 1 0" & vbLf &
            "60DB 7DB8 1 0" & vbLf &
            "60DC 7D9F 1 0" & vbLf &
            "60DD 7DB0 1 0" & vbLf &
            "60DE 7DD5 1 0" & vbLf &
            "60DF 7DD8 1 0" & vbLf &
            "60E0 7DDD 1 0" & vbLf &
            "60E1 7DD6 1 0" & vbLf &
            "60E2 7DE4 1 0" & vbLf &
            "60E3 7DDE 1 0" & vbLf &
            "60E4 7DFB 1 0" & vbLf &
            "60E5 7E0B 1 0" & vbLf &
            "60E6 7DF2 1 0" & vbLf &
            "60E7 7DE1 1 0" & vbLf &
            "60E8 7DDC 1 0" & vbLf &
            "60E9 7E05 1 0" & vbLf &
            "60EA 7E0A 1 0" & vbLf &
            "60EB 7E21 1 0" & vbLf &
            "60EC 7E12 1 0" & vbLf &
            "60ED 7E1F 1 0" & vbLf &
            "60EE 7E09 1 0" & vbLf &
            "60EF 7E3A 1 0" & vbLf &
            "60F0 7E46 1 0" & vbLf &
            "60F1 7E66 1 0" & vbLf &
            "60F1 7E48 1 1" & vbLf &
            "60F2 7E31 1 0" & vbLf &
            "60F3 7E3D 1 0" & vbLf &
            "60F4 7E35 1 0" & vbLf &
            "60F5 7E3B 1 0" & vbLf &
            "60F6 7E39 1 0" & vbLf &
            "60F7 7E43 1 0" & vbLf &
            "60F8 7E37 1 0" & vbLf &
            "60F9 7E32 1 0" & vbLf &
            "60FA 7E5D 1 0" & vbLf &
            "60FB 7E56 1 0" & vbLf &
            "60FC 7E5E 1 0" & vbLf &
            "60FD 7E52 1 0" & vbLf &
            "60FE 7E59 1 0" & vbLf &
            "6141 7E5A 1 0" & vbLf &
            "6142 7E67 1 0" & vbLf &
            "6143 7E79 1 0" & vbLf &
            "6144 7E6A 1 0" & vbLf &
            "6145 7E69 1 0" & vbLf &
            "6146 7E7C 1 0" & vbLf &
            "6147 7E7B 1 0" & vbLf &
            "6148 7E7D 1 0" & vbLf &
            "6149 8FAE 1 0" & vbLf &
            "614A 7E7F 1 0" & vbLf &
            "614B 7E83 1 0" & vbLf &
            "614C 7E89 1 0" & vbLf &
            "614D 7E8E 1 0" & vbLf &
            "614E 7E8C 1 0" & vbLf &
            "614F 7E92 3 0" & vbLf &
            "6152 7E96 1 0" & vbLf &
            "6153 7E9B 1 0" & vbLf &
            "6154 7F38 1 0" & vbLf &
            "6155 7F3A 1 0" & vbLf &
            "6156 7F45 1 0" & vbLf &
            "6157 7F47 1 0" & vbLf &
            "6158 7F4C 1 0" & vbLf &
            "6159 7F4E 1 0" & vbLf &
            "615A 7F51 1 0" & vbLf &
            "615B 7F55 1 0" & vbLf &
            "615C 7F54 1 0" & vbLf &
            "615D 7F58 1 0" & vbLf &
            "615E 7F5F 2 0" & vbLf &
            "6160 7F68 1 0" & vbLf &
            "6161 7F67 1 0" & vbLf &
            "6162 7F69 1 0" & vbLf &
            "6163 7F78 1 0" & vbLf &
            "6164 7F82 1 0" & vbLf &
            "6165 7F86 1 0" & vbLf &
            "6166 7F83 1 0" & vbLf &
            "6167 7F87 2 0" & vbLf &
            "6169 7F8C 1 0" & vbLf &
            "616A 7F94 1 0" & vbLf &
            "616B 7F9E 1 0" & vbLf &
            "616C 7F9D 1 0" & vbLf &
            "616D 7F9A 1 0" & vbLf &
            "616E 7FA1 1 0" & vbLf &
            "616F 7FA3 1 0" & vbLf &
            "6170 7FAF 1 0" & vbLf &
            "6171 7FAE 1 0" & vbLf &
            "6172 7FB2 1 0" & vbLf &
            "6173 7FB9 1 0" & vbLf &
            "6174 7FB6 1 0" & vbLf &
            "6175 7FB8 1 0" & vbLf &
            "6176 8B71 1 0" & vbLf &
            "6177 FA1E 1 0" & vbLf &
            "6178 7FC5 2 0" & vbLf &
            "617A 7FCA 1 0" & vbLf &
            "617B 7FD5 1 0" & vbLf &
            "617C 7FE1 1 0" & vbLf &
            "617D 7FE6 1 0" & vbLf &
            "617E 7FE9 1 0" & vbLf &
            "617F 7FF3 1 0" & vbLf &
            "6180 7FF9 1 0" & vbLf &
            "6181 8004 1 0" & vbLf &
            "6182 800B 1 0" & vbLf &
            "6183 8012 1 0" & vbLf &
            "6184 8019 1 0" & vbLf &
            "6185 801C 1 0" & vbLf &
            "6186 8021 1 0" & vbLf &
            "6187 8028 1 0" & vbLf &
            "6188 803F 1 0" & vbLf &
            "6189 803B 1 0" & vbLf &
            "618A 804A 1 0" & vbLf &
            "618B 8046 1 0" & vbLf &
            "618C 8052 1 0" & vbLf &
            "618D 8058 1 0" & vbLf &
            "618E 805F 1 0" & vbLf &
            "618F 8062 1 0" & vbLf &
            "6190 8068 1 0" & vbLf &
            "6191 8073 1 0" & vbLf &
            "6192 8072 1 0" & vbLf &
            "6193 8070 1 0" & vbLf &
            "6194 8076 1 0" & vbLf &
            "6195 8079 1 0" & vbLf &
            "6196 807D 1 0" & vbLf &
            "6197 807F 1 0" & vbLf &
            "6198 8084 2 0" & vbLf &
            "619A 8093 1 0" & vbLf &
            "619B 809A 1 0" & vbLf &
            "619C 80AD 1 0" & vbLf &
            "619D 5190 1 0" & vbLf &
            "619E 80AC 1 0" & vbLf &
            "619F 80DB 1 0" & vbLf &
            "61A0 80E5 1 0" & vbLf &
            "61A1 80D9 1 0" & vbLf &
            "61A2 80DD 1 0" & vbLf &
            "61A3 80C4 1 0" & vbLf &
            "61A4 80DA 1 0" & vbLf &
            "61A5 8109 1 0" & vbLf &
            "61A6 80EF 1 0" & vbLf &
            "61A7 80F1 1 0" & vbLf &
            "61A8 811B 1 0" & vbLf &
            "61A9 8123 1 0" & vbLf &
            "61AA 812F 1 0" & vbLf &
            "61AB 814B 1 0" & vbLf &
            "61AC 8146 1 0" & vbLf &
            "61AD 813E 1 0" & vbLf &
            "61AE 8153 1 0" & vbLf &
            "61AF 8151 1 0" & vbLf &
            "61B0 80FC 1 0" & vbLf &
            "61B0 8141 1 1" & vbLf &
            "61B1 8171 1 0" & vbLf &
            "61B2 816E 1 0" & vbLf &
            "61B3 8165 1 0" & vbLf &
            "61B4 815F 1 0" & vbLf &
            "61B5 8166 1 0" & vbLf,
            "61B6 8174 1 0" & vbLf &
            "61B7 8183 1 0" & vbLf &
            "61B8 8188 1 0" & vbLf &
            "61B9 818A 1 0" & vbLf &
            "61BA 8180 1 0" & vbLf &
            "61BB 8182 1 0" & vbLf &
            "61BC 81A0 1 0" & vbLf &
            "61BD 8195 1 0" & vbLf &
            "61BE 81A3 1 0" & vbLf &
            "61BF 8193 1 0" & vbLf &
            "61C0 81B5 1 0" & vbLf &
            "61C1 81A4 1 0" & vbLf &
            "61C2 81A9 1 0" & vbLf &
            "61C3 81B8 1 0" & vbLf &
            "61C4 81B0 1 0" & vbLf &
            "61C5 81C8 1 0" & vbLf &
            "61C6 81BE 1 0" & vbLf &
            "61C7 81BD 1 0" & vbLf &
            "61C8 81C0 1 0" & vbLf &
            "61C9 81C2 1 0" & vbLf &
            "61CA 81BA 1 0" & vbLf &
            "61CB 81C9 1 0" & vbLf &
            "61CC 81CD 1 0" & vbLf &
            "61CD 81D1 1 0" & vbLf &
            "61CE 81D8 3 0" & vbLf &
            "61D1 81DF 2 0" & vbLf &
            "61D3 81FA 2 0" & vbLf &
            "61D5 81FE 1 0" & vbLf &
            "61D6 8201 2 0" & vbLf &
            "61D8 8205 1 0" & vbLf &
            "61D9 820D 1 0" & vbLf &
            "61DA 8210 1 0" & vbLf &
            "61DB 8212 1 0" & vbLf &
            "61DC 8216 1 0" & vbLf &
            "61DD 8229 1 0" & vbLf &
            "61DE 822B 1 0" & vbLf &
            "61DF 822E 1 0" & vbLf &
            "61E0 8238 1 0" & vbLf &
            "61E1 8233 1 0" & vbLf &
            "61E2 8240 1 0" & vbLf &
            "61E3 8259 2 0" & vbLf &
            "61E5 825D 1 0" & vbLf &
            "61E6 825F 1 0" & vbLf &
            "61E7 8264 1 0" & vbLf &
            "61E8 8262 1 0" & vbLf &
            "61E9 8268 1 0" & vbLf &
            "61EA 826A 2 0" & vbLf &
            "61EC 8271 1 0" & vbLf &
            "61ED 8277 1 0" & vbLf &
            "61EE 827E 1 0" & vbLf &
            "61EF 828D 1 0" & vbLf &
            "61F0 8292 1 0" & vbLf &
            "61F1 82AB 1 0" & vbLf &
            "61F2 829F 1 0" & vbLf &
            "61F3 82BB 1 0" & vbLf &
            "61F4 82AC 1 0" & vbLf &
            "61F5 82E1 1 0" & vbLf &
            "61F6 82E3 1 0" & vbLf &
            "61F7 82DF 1 0" & vbLf &
            "61F8 8301 1 0" & vbLf &
            "61F9 82D2 1 0" & vbLf &
            "61FA 82F4 1 0" & vbLf &
            "61FB 82F3 1 0" & vbLf &
            "61FC 8303 1 0" & vbLf &
            "61FD 82FB 1 0" & vbLf &
            "61FE 82F9 1 0" & vbLf &
            "6241 82DE 1 0" & vbLf &
            "6242 8306 1 0" & vbLf &
            "6243 82DC 1 0" & vbLf &
            "6244 82FA 1 0" & vbLf &
            "6245 8309 1 0" & vbLf &
            "6246 82D9 1 0" & vbLf &
            "6247 8335 1 0" & vbLf &
            "6248 8362 1 0" & vbLf &
            "6249 8334 1 0" & vbLf &
            "624A 8316 1 0" & vbLf &
            "624B 8331 1 0" & vbLf &
            "624C 8340 1 0" & vbLf &
            "624D 8339 1 0" & vbLf &
            "624E 8350 1 0" & vbLf &
            "624F 8345 1 0" & vbLf &
            "6250 832F 1 0" & vbLf &
            "6251 832B 1 0" & vbLf &
            "6252 8318 1 0" & vbLf &
            "6253 839A 1 0" & vbLf &
            "6254 83AA 1 0" & vbLf &
            "6255 839F 1 0" & vbLf &
            "6256 83A2 1 0" & vbLf &
            "6257 8396 1 0" & vbLf &
            "6258 8323 1 0" & vbLf &
            "6259 838E 1 0" & vbLf &
            "625A 8375 1 0" & vbLf &
            "625B 837F 1 0" & vbLf &
            "625C 838A 1 0" & vbLf &
            "625D 837C 1 0" & vbLf &
            "625E 83B5 1 0" & vbLf &
            "625F 8373 1 0" & vbLf &
            "6260 8393 1 0" & vbLf &
            "6261 83A0 1 0" & vbLf &
            "6262 8385 1 0" & vbLf &
            "6263 8389 1 0" & vbLf &
            "6264 83A8 1 0" & vbLf &
            "6265 83F4 1 0" & vbLf &
            "6266 8413 1 0" & vbLf &
            "6267 83C7 1 0" & vbLf &
            "6268 83CE 1 0" & vbLf &
            "6269 83F7 1 0" & vbLf &
            "626A 83FD 1 0" & vbLf &
            "626B 8403 1 0" & vbLf &
            "626C 83D8 1 0" & vbLf &
            "626D 840B 1 0" & vbLf &
            "626E 83C1 1 0" & vbLf &
            "626F 8407 1 0" & vbLf &
            "6270 83E0 1 0" & vbLf &
            "6271 83F2 1 0" & vbLf &
            "6272 840D 1 0" & vbLf &
            "6273 8420 1 0" & vbLf &
            "6274 83F6 1 0" & vbLf &
            "6275 83BD 1 0" & vbLf &
            "6276 83FB 1 0" & vbLf &
            "6277 842A 1 0" & vbLf &
            "6278 8462 1 0" & vbLf &
            "6279 843C 1 0" & vbLf &
            "627A 8484 1 0" & vbLf &
            "627B 8477 1 0" & vbLf &
            "627C 846B 1 0" & vbLf &
            "627D 8479 1 0" & vbLf &
            "627E 8448 1 0" & vbLf &
            "627F 846E 1 0" & vbLf &
            "6280 8482 1 0" & vbLf &
            "6281 8469 1 0" & vbLf &
            "6282 8446 1 0" & vbLf &
            "6283 846F 1 0" & vbLf &
            "6284 8438 1 0" & vbLf &
            "6285 8435 1 0" & vbLf &
            "6286 84CA 1 0" & vbLf &
            "6287 84B9 1 0" & vbLf &
            "6288 84BF 1 0" & vbLf &
            "6289 849F 1 0" & vbLf &
            "628A 84B4 1 0" & vbLf &
            "628B 84CD 1 0" & vbLf &
            "628C 84BB 1 0" & vbLf &
            "628D 84DA 1 0" & vbLf &
            "628E 84D0 1 0" & vbLf &
            "628F 84C1 1 0" & vbLf &
            "6290 84AD 1 0" & vbLf &
            "6291 84C6 1 0" & vbLf &
            "6292 84D6 1 0" & vbLf &
            "6293 84A1 1 0" & vbLf &
            "6294 84D9 1 0" & vbLf &
            "6295 84FF 1 0" & vbLf &
            "6296 84F4 1 0" & vbLf &
            "6297 8517 2 0" & vbLf &
            "6299 852C 1 0" & vbLf &
            "629A 851F 1 0" & vbLf &
            "629B 8515 1 0" & vbLf &
            "629C 8514 1 0" & vbLf &
            "629D 8506 1 0" & vbLf &
            "629E 8553 1 0" & vbLf &
            "629F 855A 1 0" & vbLf &
            "62A0 8540 1 0" & vbLf &
            "62A1 8559 1 0" & vbLf &
            "62A2 8563 1 0" & vbLf &
            "62A3 8558 1 0" & vbLf &
            "62A4 8548 1 0" & vbLf &
            "62A5 8541 1 0" & vbLf &
            "62A6 854A 2 0" & vbLf &
            "62A8 856B 1 0" & vbLf &
            "62A9 8555 1 0" & vbLf &
            "62AA 8580 1 0" & vbLf &
            "62AB 85A4 1 0" & vbLf &
            "62AC 8588 1 0" & vbLf &
            "62AD 8591 1 0" & vbLf &
            "62AE 858A 1 0" & vbLf &
            "62AF 85A8 1 0" & vbLf &
            "62B0 856D 1 0" & vbLf &
            "62B1 8594 1 0" & vbLf &
            "62B2 859B 1 0" & vbLf &
            "62B3 85AE 1 0" & vbLf &
            "62B4 8587 1 0" & vbLf &
            "62B5 859C 1 0" & vbLf &
            "62B6 8577 1 0" & vbLf &
            "62B7 857E 1 0" & vbLf &
            "62B8 8590 1 0" & vbLf &
            "62B9 FA1F 1 0" & vbLf &
            "62BA 820A 1 0" & vbLf &
            "62BB 85B0 1 0" & vbLf &
            "62BC 85C9 1 0" & vbLf &
            "62BD 85BA 1 0" & vbLf &
            "62BE 85CF 1 0" & vbLf &
            "62BF 85B9 1 0" & vbLf &
            "62C0 85D0 1 0" & vbLf &
            "62C1 85D5 1 0" & vbLf &
            "62C2 85DD 1 0" & vbLf &
            "62C3 85E5 1 0" & vbLf &
            "62C4 85DC 1 0" & vbLf &
            "62C5 85F9 1 0" & vbLf &
            "62C6 860A 1 0" & vbLf &
            "62C7 8613 1 0" & vbLf &
            "62C8 860B 1 0" & vbLf &
            "62C9 85FE 1 0" & vbLf &
            "62CA 8622 1 0" & vbLf &
            "62CB 861A 1 0" & vbLf &
            "62CC 8630 1 0" & vbLf &
            "62CD 863F 1 0" & vbLf &
            "62CE FA20 1 0" & vbLf &
            "62CF 864D 1 0" & vbLf &
            "62D0 4E55 1 0" & vbLf &
            "62D1 8655 1 0" & vbLf &
            "62D2 865F 1 0" & vbLf &
            "62D3 8667 1 0" & vbLf &
            "62D4 8671 1 0" & vbLf &
            "62D5 8693 1 0" & vbLf &
            "62D6 86A3 1 0" & vbLf &
            "62D7 86A9 1 0" & vbLf,
            "62D8 868B 1 0" & vbLf &
            "62D9 86AA 1 0" & vbLf &
            "62DA 868C 1 0" & vbLf &
            "62DB 86B6 1 0" & vbLf &
            "62DC 86AF 1 0" & vbLf &
            "62DD 86C4 1 0" & vbLf &
            "62DE 86C6 1 0" & vbLf &
            "62DF 86B0 1 0" & vbLf &
            "62E0 86C9 1 0" & vbLf &
            "62E1 86CE 1 0" & vbLf &
            "62E2 FA21 1 0" & vbLf &
            "62E3 86AB 1 0" & vbLf &
            "62E4 86D4 1 0" & vbLf &
            "62E5 86DE 1 0" & vbLf &
            "62E6 86E9 1 0" & vbLf &
            "62E7 86EC 1 0" & vbLf &
            "62E8 86DF 1 0" & vbLf &
            "62E9 86DB 1 0" & vbLf &
            "62EA 8712 1 0" & vbLf &
            "62EB 8706 1 0" & vbLf &
            "62EC 8708 1 0" & vbLf &
            "62ED 8700 1 0" & vbLf &
            "62EE 8703 1 0" & vbLf &
            "62EF 86FB 1 0" & vbLf &
            "62F0 8711 1 0" & vbLf &
            "62F1 8709 1 0" & vbLf &
            "62F2 870D 1 0" & vbLf &
            "62F3 86F9 1 0" & vbLf &
            "62F4 870A 1 0" & vbLf &
            "62F5 8734 1 0" & vbLf &
            "62F6 873F 1 0" & vbLf &
            "62F7 873B 1 0" & vbLf &
            "62F8 8725 1 0" & vbLf &
            "62F9 8729 1 0" & vbLf &
            "62FA 871A 1 0" & vbLf &
            "62FB 875F 1 0" & vbLf &
            "62FC 8778 1 0" & vbLf &
            "62FD 874C 1 0" & vbLf &
            "62FE 874E 1 0" & vbLf &
            "6341 8774 1 0" & vbLf &
            "6342 8757 1 0" & vbLf &
            "6343 8768 1 0" & vbLf &
            "6344 8782 1 0" & vbLf &
            "6345 876A 1 0" & vbLf &
            "6346 8760 1 0" & vbLf &
            "6347 876E 1 0" & vbLf &
            "6348 8759 1 0" & vbLf &
            "6349 8753 1 0" & vbLf &
            "634A 8763 1 0" & vbLf &
            "634B 877F 1 0" & vbLf &
            "634C 87A2 1 0" & vbLf &
            "634D 87C6 1 0" & vbLf &
            "634E 879F 1 0" & vbLf &
            "634F 87AF 1 0" & vbLf &
            "6350 87CB 1 0" & vbLf &
            "6351 87BD 1 0" & vbLf &
            "6352 87C0 1 0" & vbLf &
            "6353 87D0 1 0" & vbLf &
            "6354 96D6 1 0" & vbLf &
            "6355 87AB 1 0" & vbLf &
            "6356 87C4 1 0" & vbLf &
            "6357 87B3 1 0" & vbLf &
            "6358 87D2 1 0" & vbLf &
            "6359 87BB 1 0" & vbLf &
            "635A 87EF 1 0" & vbLf &
            "635B 87F2 1 0" & vbLf &
            "635C 87E0 1 0" & vbLf &
            "635D 880E 1 0" & vbLf &
            "635E 8807 1 0" & vbLf &
            "635F 880F 1 0" & vbLf &
            "6360 8816 1 0" & vbLf &
            "6361 880D 1 0" & vbLf &
            "6362 87FE 1 0" & vbLf &
            "6363 87F6 2 0" & vbLf &
            "6365 8811 1 0" & vbLf &
            "6366 8815 1 0" & vbLf &
            "6367 8822 1 0" & vbLf &
            "6368 8821 1 0" & vbLf &
            "6369 8827 1 0" & vbLf &
            "636A 8831 1 0" & vbLf &
            "636B 8836 1 0" & vbLf &
            "636C 8839 1 0" & vbLf &
            "636D 883B 1 0" & vbLf &
            "636E 8842 1 0" & vbLf &
            "636F 8844 1 0" & vbLf &
            "6370 884D 1 0" & vbLf &
            "6371 8852 1 0" & vbLf &
            "6372 8859 1 0" & vbLf &
            "6373 885E 1 0" & vbLf &
            "6374 8862 1 0" & vbLf &
            "6375 886B 1 0" & vbLf &
            "6376 8881 1 0" & vbLf &
            "6377 887E 1 0" & vbLf &
            "6378 8875 1 0" & vbLf &
            "6379 887D 1 0" & vbLf &
            "637A 8872 1 0" & vbLf &
            "637B 8882 1 0" & vbLf &
            "637C 889E 1 0" & vbLf &
            "637D 8897 1 0" & vbLf &
            "637E 8892 1 0" & vbLf &
            "637F 88AE 1 0" & vbLf &
            "6380 8899 1 0" & vbLf &
            "6381 88A2 1 0" & vbLf &
            "6382 888D 1 0" & vbLf &
            "6383 88A4 1 0" & vbLf &
            "6384 88BF 1 0" & vbLf &
            "6385 88B5 1 0" & vbLf &
            "6386 88B1 1 0" & vbLf &
            "6387 88C3 2 0" & vbLf &
            "6389 88D4 1 0" & vbLf &
            "638A 88D8 2 0" & vbLf &
            "638C 88DD 1 0" & vbLf &
            "638D 88F9 1 0" & vbLf &
            "638E 8902 1 0" & vbLf &
            "638F 88FC 1 0" & vbLf &
            "6390 88F5 1 0" & vbLf &
            "6391 88E8 1 0" & vbLf &
            "6392 88F2 1 0" & vbLf &
            "6393 8904 1 0" & vbLf &
            "6394 890C 1 0" & vbLf &
            "6395 892A 1 0" & vbLf &
            "6396 891D 1 0" & vbLf &
            "6397 890A 1 0" & vbLf &
            "6398 8913 1 0" & vbLf &
            "6399 891E 1 0" & vbLf &
            "639A 8925 1 0" & vbLf &
            "639B 892B 1 0" & vbLf &
            "639C 8941 1 0" & vbLf &
            "639D 893B 1 0" & vbLf &
            "639E 8936 1 0" & vbLf &
            "639F 8943 1 0" & vbLf &
            "63A0 8938 1 0" & vbLf &
            "63A1 894D 1 0" & vbLf &
            "63A2 894C 1 0" & vbLf &
            "63A3 8960 1 0" & vbLf &
            "63A4 895E 1 0" & vbLf &
            "63A5 8966 1 0" & vbLf &
            "63A6 896A 1 0" & vbLf &
            "63A7 8964 1 0" & vbLf &
            "63A8 896D 1 0" & vbLf &
            "63A9 896F 1 0" & vbLf &
            "63AA 8974 1 0" & vbLf &
            "63AB 8977 1 0" & vbLf &
            "63AC 897E 1 0" & vbLf &
            "63AD 8983 1 0" & vbLf &
            "63AE 8988 1 0" & vbLf &
            "63AF 898A 1 0" & vbLf &
            "63B0 8993 1 0" & vbLf &
            "63B1 8998 1 0" & vbLf &
            "63B2 89A1 1 0" & vbLf &
            "63B3 89A9 1 0" & vbLf &
            "63B4 89A6 1 0" & vbLf &
            "63B5 89AC 1 0" & vbLf &
            "63B6 89AF 1 0" & vbLf &
            "63B7 89B2 1 0" & vbLf &
            "63B8 89BA 1 0" & vbLf &
            "63B9 89BF 1 0" & vbLf &
            "63BA 89BD 1 0" & vbLf &
            "63BB 89C0 1 0" & vbLf &
            "63BC 89DA 1 0" & vbLf &
            "63BD 89DD 1 0" & vbLf &
            "63BE 89E7 1 0" & vbLf &
            "63BF 89F4 1 0" & vbLf &
            "63C0 89F8 1 0" & vbLf &
            "63C1 8A03 1 0" & vbLf &
            "63C2 8A16 1 0" & vbLf &
            "63C3 8A10 1 0" & vbLf &
            "63C4 8A0C 1 0" & vbLf &
            "63C5 8A12 1 0" & vbLf &
            "63C6 8A1B 1 0" & vbLf &
            "63C7 8A1D 1 0" & vbLf &
            "63C8 8A25 1 0" & vbLf &
            "63C9 8A36 1 0" & vbLf &
            "63CA 8A41 1 0" & vbLf &
            "63CB 8A37 1 0" & vbLf &
            "63CC 8A5B 1 0" & vbLf &
            "63CD 8A52 1 0" & vbLf &
            "63CE 8A46 1 0" & vbLf &
            "63CF 8A48 1 0" & vbLf &
            "63D0 8A7C 1 0" & vbLf &
            "63D1 8A6D 1 0" & vbLf &
            "63D2 8A6C 1 0" & vbLf &
            "63D3 8A62 1 0" & vbLf &
            "63D4 8A79 1 0" & vbLf &
            "63D5 8A85 1 0" & vbLf &
            "63D6 8A82 1 0" & vbLf &
            "63D7 8A84 1 0" & vbLf &
            "63D8 8AA8 1 0" & vbLf &
            "63D9 8AA1 1 0" & vbLf &
            "63DA 8A91 1 0" & vbLf &
            "63DB 8AA5 2 0" & vbLf &
            "63DD 8A9A 1 0" & vbLf &
            "63DE 8AA3 1 0" & vbLf &
            "63DF 8AA7 1 0" & vbLf &
            "63E0 8ACC 1 0" & vbLf &
            "63E1 8ABE 1 0" & vbLf &
            "63E2 8ACD 1 0" & vbLf &
            "63E3 8AC2 1 0" & vbLf &
            "63E4 8ADA 1 0" & vbLf &
            "63E5 8AF3 1 0" & vbLf &
            "63E6 8AE7 1 0" & vbLf &
            "63E7 8AE4 1 0" & vbLf &
            "63E8 8AF1 1 0" & vbLf &
            "63E9 8B14 1 0" & vbLf &
            "63EA 8AE0 1 0" & vbLf &
            "63EB 8AE2 1 0" & vbLf &
            "63EC 8AE1 1 0" & vbLf &
            "63ED 8ADF 1 0" & vbLf &
            "63EE FA22 1 0" & vbLf &
            "63EF 8AF6 2 0" & vbLf &
            "63F1 8ADE 1 0" & vbLf &
            "63F2 8ADB 1 0" & vbLf &
            "63F3 8B0C 1 0" & vbLf &
            "63F4 8B07 1 0" & vbLf &
            "63F5 8B1A 1 0" & vbLf,
            "63F6 8B16 1 0" & vbLf &
            "63F7 8B10 1 0" & vbLf &
            "63F8 8B17 1 0" & vbLf &
            "63F9 8B20 1 0" & vbLf &
            "63FA 8B33 1 0" & vbLf &
            "63FB 8B41 1 0" & vbLf &
            "63FC 97AB 1 0" & vbLf &
            "63FD 8B26 1 0" & vbLf &
            "63FE 8B2B 1 0" & vbLf &
            "6441 8B3E 1 0" & vbLf &
            "6442 8B4C 1 0" & vbLf &
            "6443 8B4F 1 0" & vbLf &
            "6444 8B4E 1 0" & vbLf &
            "6445 8B53 1 0" & vbLf &
            "6446 8B49 1 0" & vbLf &
            "6447 8B56 1 0" & vbLf &
            "6448 8B5B 1 0" & vbLf &
            "6449 8B5A 1 0" & vbLf &
            "644A 8B74 1 0" & vbLf &
            "644B 8B6B 1 0" & vbLf &
            "644C 8B5F 1 0" & vbLf &
            "644D 8B6C 1 0" & vbLf &
            "644E 8B6F 1 0" & vbLf &
            "644F 8B7D 1 0" & vbLf &
            "6450 8B7F 2 0" & vbLf &
            "6452 8B8C 1 0" & vbLf &
            "6453 8B8E 1 0" & vbLf &
            "6454 8B99 1 0" & vbLf &
            "6455 8B92 2 0" & vbLf &
            "6457 8B96 1 0" & vbLf &
            "6458 8B9A 1 0" & vbLf &
            "6459 8C3A 1 0" & vbLf &
            "645A 8C41 1 0" & vbLf &
            "645B 8C3F 1 0" & vbLf &
            "645C 8C48 1 0" & vbLf &
            "645D 8C4C 1 0" & vbLf &
            "645E 8C4E 1 0" & vbLf &
            "645F 8C50 1 0" & vbLf &
            "6460 8C55 1 0" & vbLf &
            "6461 8C62 1 0" & vbLf &
            "6462 8C6C 1 0" & vbLf &
            "6463 8C78 1 0" & vbLf &
            "6464 8C7A 1 0" & vbLf &
            "6465 8C7C 1 0" & vbLf &
            "6466 8C82 1 0" & vbLf &
            "6467 8C89 1 0" & vbLf &
            "6468 8C85 1 0" & vbLf &
            "6469 8C8A 1 0" & vbLf &
            "646A 8C8D 2 0" & vbLf &
            "646C 8C98 1 0" & vbLf &
            "646D 8C94 1 0" & vbLf &
            "646E 621D 1 0" & vbLf &
            "646F 8CAD 1 0" & vbLf &
            "6470 8CAA 1 0" & vbLf &
            "6471 8CAE 1 0" & vbLf &
            "6472 8CBD 1 0" & vbLf &
            "6473 8CB2 2 0" & vbLf &
            "6475 8CC1 1 0" & vbLf &
            "6476 8CB6 1 0" & vbLf &
            "6477 8CC8 1 0" & vbLf &
            "6478 8CCE 1 0" & vbLf &
            "6479 8CCD 1 0" & vbLf &
            "647A 8CE3 1 0" & vbLf &
            "647B 8CDA 1 0" & vbLf &
            "647C 8CF0 1 0" & vbLf &
            "647D 8CF4 1 0" & vbLf &
            "647E 8CFD 1 0" & vbLf &
            "647F 8CFA 2 0" & vbLf &
            "6481 8D07 1 0" & vbLf &
            "6482 8D0A 1 0" & vbLf &
            "6483 8D0F 1 0" & vbLf &
            "6484 8D0D 1 0" & vbLf &
            "6485 8D12 1 0" & vbLf &
            "6486 8D10 1 0" & vbLf &
            "6487 8D13 2 0" & vbLf &
            "6489 8D16 1 0" & vbLf &
            "648A 8D67 1 0" & vbLf &
            "648B 8D6D 1 0" & vbLf &
            "648C 8D71 1 0" & vbLf &
            "648D 8D76 1 0" & vbLf &
            "648E FA23 1 0" & vbLf &
            "648F 8D81 1 0" & vbLf &
            "6490 8DC2 1 0" & vbLf &
            "6491 8DBE 1 0" & vbLf &
            "6492 8DBA 1 0" & vbLf &
            "6493 8DCF 1 0" & vbLf &
            "6494 8DDA 1 0" & vbLf &
            "6495 8DD6 1 0" & vbLf &
            "6496 8DCC 1 0" & vbLf &
            "6497 8DDB 1 0" & vbLf &
            "6498 8DCB 1 0" & vbLf &
            "6499 8DEA 2 0" & vbLf &
            "649B 8DDF 1 0" & vbLf &
            "649C 8DE3 1 0" & vbLf &
            "649D 8DFC 1 0" & vbLf &
            "649E 8E08 1 0" & vbLf &
            "649F 8DFF 1 0" & vbLf &
            "64A0 8E09 1 0" & vbLf &
            "64A1 8E1D 2 0" & vbLf &
            "64A3 8E10 1 0" & vbLf &
            "64A4 8E1F 1 0" & vbLf &
            "64A5 8E42 1 0" & vbLf &
            "64A6 8E35 1 0" & vbLf &
            "64A7 8E30 1 0" & vbLf &
            "64A8 8E34 1 0" & vbLf &
            "64A9 8E4A 1 0" & vbLf &
            "64AA 8E47 1 0" & vbLf &
            "64AB 8E49 1 0" & vbLf &
            "64AC 8E4C 1 0" & vbLf &
            "64AD 8E50 1 0" & vbLf &
            "64AE 8E48 1 0" & vbLf &
            "64AF 8E59 1 0" & vbLf &
            "64B0 8E64 1 0" & vbLf &
            "64B1 8E60 1 0" & vbLf &
            "64B2 8E55 1 0" & vbLf &
            "64B3 8E63 1 0" & vbLf &
            "64B4 8E76 1 0" & vbLf &
            "64B5 8E72 1 0" & vbLf &
            "64B6 8E87 1 0" & vbLf &
            "64B7 8E7C 1 0" & vbLf &
            "64B8 8E81 1 0" & vbLf &
            "64B9 8E85 1 0" & vbLf &
            "64BA 8E84 1 0" & vbLf &
            "64BB 8E8B 1 0" & vbLf &
            "64BC 8E8A 1 0" & vbLf &
            "64BD 8E93 1 0" & vbLf &
            "64BE 8E91 1 0" & vbLf &
            "64BF 8E94 1 0" & vbLf &
            "64C0 8E99 1 0" & vbLf &
            "64C1 8EA1 1 0" & vbLf &
            "64C2 8EAA 1 0" & vbLf &
            "64C3 8EB1 1 0" & vbLf &
            "64C4 8EBE 1 0" & vbLf &
            "64C5 8EC6 1 0" & vbLf &
            "64C6 8EC5 1 0" & vbLf &
            "64C7 8EC8 1 0" & vbLf &
            "64C8 8ECB 1 0" & vbLf &
            "64C9 8ECF 1 0" & vbLf &
            "64CA 8EDB 1 0" & vbLf &
            "64CB 8EE3 1 0" & vbLf &
            "64CC 8EFC 1 0" & vbLf &
            "64CD 8EFB 1 0" & vbLf &
            "64CE 8EEB 1 0" & vbLf &
            "64CF 8EFE 1 0" & vbLf &
            "64D0 8F0A 1 0" & vbLf &
            "64D1 8F0C 1 0" & vbLf &
            "64D2 8F05 1 0" & vbLf &
            "64D3 8F15 1 0" & vbLf &
            "64D4 8F12 2 0" & vbLf &
            "64D6 8F1C 1 0" & vbLf &
            "64D7 8F19 1 0" & vbLf &
            "64D8 8F1F 1 0" & vbLf &
            "64D9 8F26 1 0" & vbLf &
            "64DA 8F33 1 0" & vbLf &
            "64DB 8F3B 1 0" & vbLf &
            "64DC 8F39 1 0" & vbLf &
            "64DD 8F45 1 0" & vbLf &
            "64DE 8F42 1 0" & vbLf &
            "64DF 8F3E 1 0" & vbLf &
            "64E0 8F49 1 0" & vbLf &
            "64E1 8F46 1 0" & vbLf &
            "64E2 8F4C 1 0" & vbLf &
            "64E3 8F4E 1 0" & vbLf &
            "64E4 8F57 1 0" & vbLf &
            "64E5 8F5C 1 0" & vbLf &
            "64E6 8F62 3 0" & vbLf &
            "64E9 8F9C 1 0" & vbLf &
            "64EA 8F9F 1 0" & vbLf &
            "64EB 8FA3 1 0" & vbLf &
            "64EC 8FA8 1 0" & vbLf &
            "64ED 8FA7 1 0" & vbLf &
            "64EE 8FAD 1 0" & vbLf &
            "64EF 8FAF 1 0" & vbLf &
            "64F0 8FB7 1 0" & vbLf &
            "64F1 FA24 1 0" & vbLf &
            "64F2 8FDA 1 0" & vbLf &
            "64F3 8FE5 1 0" & vbLf &
            "64F4 8FE2 1 0" & vbLf &
            "64F5 8FEF 1 0" & vbLf &
            "64F6 8FE9 1 0" & vbLf &
            "64F7 8FF4 1 0" & vbLf &
            "64F8 9005 1 0" & vbLf &
            "64F9 8FF9 1 0" & vbLf &
            "64FA 8FF8 1 0" & vbLf &
            "64FB 9011 1 0" & vbLf &
            "64FC 9015 1 0" & vbLf &
            "64FD 900E 1 0" & vbLf &
            "64FE 9021 1 0" & vbLf &
            "6541 900D 1 0" & vbLf &
            "6542 901E 1 0" & vbLf &
            "6543 9016 1 0" & vbLf &
            "6544 900B 1 0" & vbLf &
            "6545 9027 1 0" & vbLf &
            "6546 9036 1 0" & vbLf &
            "6547 9039 1 0" & vbLf &
            "6548 904F 1 0" & vbLf &
            "6549 FA25 1 0" & vbLf &
            "654A 9050 3 0" & vbLf &
            "654D 9049 1 0" & vbLf &
            "654E 903E 1 0" & vbLf &
            "654F 9056 1 0" & vbLf &
            "6550 9058 1 0" & vbLf &
            "6551 905E 1 0" & vbLf &
            "6552 9068 1 0" & vbLf &
            "6553 9067 1 0" & vbLf &
            "6554 906F 1 0" & vbLf &
            "6555 9076 1 0" & vbLf &
            "6556 96A8 1 0" & vbLf &
            "6557 9072 1 0" & vbLf &
            "6558 9082 1 0" & vbLf &
            "6559 907D 1 0" & vbLf &
            "655A 9089 1 0" & vbLf &
            "655B 9080 1 0" & vbLf &
            "655C 908F 1 0" & vbLf &
            "655D 6248 1 0" & vbLf,
            "655E 90AF 1 0" & vbLf &
            "655F 90B1 1 0" & vbLf &
            "6560 90B5 1 0" & vbLf &
            "6561 90E2 1 0" & vbLf &
            "6562 90E4 1 0" & vbLf &
            "6563 90DB 1 0" & vbLf &
            "6564 90DE 1 0" & vbLf &
            "6565 9102 1 0" & vbLf &
            "6566 FA26 1 0" & vbLf &
            "6567 9115 1 0" & vbLf &
            "6568 9112 1 0" & vbLf &
            "6569 9119 1 0" & vbLf &
            "656A 9132 1 0" & vbLf &
            "656B 9127 1 0" & vbLf &
            "656C 9130 1 0" & vbLf &
            "656D 914A 1 0" & vbLf &
            "656E 9156 1 0" & vbLf &
            "656F 9158 1 0" & vbLf &
            "6570 9163 1 0" & vbLf &
            "6571 9165 1 0" & vbLf &
            "6572 9169 1 0" & vbLf &
            "6573 9173 1 0" & vbLf &
            "6574 9172 1 0" & vbLf &
            "6575 918B 1 0" & vbLf &
            "6576 9189 1 0" & vbLf &
            "6577 9182 1 0" & vbLf &
            "6578 91A2 1 0" & vbLf &
            "6579 91AB 1 0" & vbLf &
            "657A 91AF 1 0" & vbLf &
            "657B 91AA 1 0" & vbLf &
            "657C 91B5 1 0" & vbLf &
            "657D 91B4 1 0" & vbLf &
            "657E 91BA 1 0" & vbLf &
            "657F 91C0 2 0" & vbLf &
            "6581 91CB 1 0" & vbLf &
            "6582 91D0 1 0" & vbLf &
            "6583 91DA 2 0" & vbLf &
            "6585 91D7 1 0" & vbLf &
            "6586 91DE 1 0" & vbLf &
            "6587 91D6 1 0" & vbLf &
            "6588 91DF 1 0" & vbLf &
            "6589 91E1 1 0" & vbLf &
            "658A 91ED 1 0" & vbLf &
            "658B 91F5 1 0" & vbLf &
            "658C 91EE 1 0" & vbLf &
            "658D 91E4 1 0" & vbLf &
            "658E 91F6 1 0" & vbLf &
            "658F 91E5 1 0" & vbLf &
            "6590 9206 1 0" & vbLf &
            "6591 921E 1 0" & vbLf &
            "6592 91FF 1 0" & vbLf &
            "6593 9210 1 0" & vbLf &
            "6594 9214 1 0" & vbLf &
            "6595 920A 1 0" & vbLf &
            "6596 922C 1 0" & vbLf &
            "6597 9215 1 0" & vbLf &
            "6598 9229 1 0" & vbLf &
            "6599 9257 1 0" & vbLf &
            "659A 9245 1 0" & vbLf &
            "659B 923A 1 0" & vbLf &
            "659C 9249 1 0" & vbLf &
            "659D 9264 1 0" & vbLf &
            "659E 9240 1 0" & vbLf &
            "659F 923C 1 0" & vbLf &
            "65A0 9248 1 0" & vbLf &
            "65A1 924E 1 0" & vbLf &
            "65A2 9250 1 0" & vbLf &
            "65A3 9259 1 0" & vbLf &
            "65A4 923F 1 0" & vbLf &
            "65A5 9251 1 0" & vbLf &
            "65A6 9239 1 0" & vbLf &
            "65A7 924B 1 0" & vbLf &
            "65A8 9267 1 0" & vbLf &
            "65A9 925A 1 0" & vbLf &
            "65AA 929C 1 0" & vbLf &
            "65AB 92A7 1 0" & vbLf &
            "65AC 9277 2 0" & vbLf &
            "65AE 9296 1 0" & vbLf &
            "65AF 9293 1 0" & vbLf &
            "65B0 929B 1 0" & vbLf &
            "65B1 9295 1 0" & vbLf &
            "65B2 92E9 1 0" & vbLf &
            "65B3 92CF 1 0" & vbLf &
            "65B4 92E7 1 0" & vbLf &
            "65B5 92D7 1 0" & vbLf &
            "65B6 92D9 1 0" & vbLf &
            "65B7 92D0 1 0" & vbLf &
            "65B8 FA27 1 0" & vbLf &
            "65B9 92D5 1 0" & vbLf &
            "65BA 92B9 1 0" & vbLf &
            "65BB 92B7 1 0" & vbLf &
            "65BC 92E0 1 0" & vbLf &
            "65BD 92D3 1 0" & vbLf &
            "65BE 933A 1 0" & vbLf &
            "65BF 9335 1 0" & vbLf &
            "65C0 930F 1 0" & vbLf &
            "65C1 9325 1 0" & vbLf &
            "65C2 92FA 1 0" & vbLf &
            "65C3 9321 1 0" & vbLf &
            "65C4 9344 1 0" & vbLf &
            "65C5 92FB 1 0" & vbLf &
            "65C6 FA28 1 0" & vbLf &
            "65C7 9319 1 0" & vbLf &
            "65C8 931E 1 0" & vbLf &
            "65C9 92FF 1 0" & vbLf &
            "65CA 9322 1 0" & vbLf &
            "65CB 931A 1 0" & vbLf &
            "65CC 931D 1 0" & vbLf &
            "65CD 9323 1 0" & vbLf &
            "65CE 9302 1 0" & vbLf &
            "65CF 933B 1 0" & vbLf &
            "65D0 9370 1 0" & vbLf &
            "65D1 9360 1 0" & vbLf &
            "65D2 937C 1 0" & vbLf &
            "65D3 936E 1 0" & vbLf &
            "65D4 9356 2 0" & vbLf &
            "65D6 93B9 1 0" & vbLf &
            "65D7 93B0 1 0" & vbLf &
            "65D8 93A4 1 0" & vbLf &
            "65D9 93AD 1 0" & vbLf &
            "65DA 9394 1 0" & vbLf &
            "65DB 93C8 1 0" & vbLf &
            "65DC 93D6 1 0" & vbLf &
            "65DD 93C6 1 0" & vbLf &
            "65DE 93D7 1 0" & vbLf &
            "65DF 93E8 1 0" & vbLf &
            "65E0 93E5 1 0" & vbLf &
            "65E1 93D8 1 0" & vbLf &
            "65E2 93C3 1 0" & vbLf &
            "65E3 93DD 2 0" & vbLf &
            "65E5 93D0 1 0" & vbLf &
            "65E6 93E4 1 0" & vbLf &
            "65E7 941A 1 0" & vbLf &
            "65E8 93F8 1 0" & vbLf &
            "65E9 9414 1 0" & vbLf &
            "65EA 9413 1 0" & vbLf &
            "65EB 9421 1 0" & vbLf &
            "65EC 9403 1 0" & vbLf &
            "65ED 9407 1 0" & vbLf &
            "65EE 9436 1 0" & vbLf &
            "65EF 942B 1 0" & vbLf &
            "65F0 9431 1 0" & vbLf &
            "65F1 943A 1 0" & vbLf &
            "65F2 9441 1 0" & vbLf &
            "65F3 9452 1 0" & vbLf &
            "65F4 9445 1 0" & vbLf &
            "65F5 9444 1 0" & vbLf &
            "65F6 9448 1 0" & vbLf &
            "65F7 945B 1 0" & vbLf &
            "65F8 945A 1 0" & vbLf &
            "65F9 9460 1 0" & vbLf &
            "65FA 9462 1 0" & vbLf &
            "65FB 945E 1 0" & vbLf &
            "65FC 946A 1 0" & vbLf &
            "65FD 9475 1 0" & vbLf &
            "65FE 9470 1 0" & vbLf &
            "6641 9477 1 0" & vbLf &
            "6642 947F 1 0" & vbLf &
            "6643 947D 1 0" & vbLf &
            "6644 947C 1 0" & vbLf &
            "6645 947E 1 0" & vbLf &
            "6646 9481 1 0" & vbLf &
            "6647 9582 1 0" & vbLf &
            "6648 9587 1 0" & vbLf &
            "6649 958A 1 0" & vbLf &
            "664A 9592 1 0" & vbLf &
            "664B 9594 1 0" & vbLf &
            "664C 9596 1 0" & vbLf &
            "664D 9598 2 0" & vbLf &
            "664F 95A0 1 0" & vbLf &
            "6650 95A8 1 0" & vbLf &
            "6651 95A7 1 0" & vbLf &
            "6652 95AD 1 0" & vbLf &
            "6653 95BC 1 0" & vbLf &
            "6654 95BB 1 0" & vbLf &
            "6655 95B9 1 0" & vbLf &
            "6656 95BE 1 0" & vbLf &
            "6657 95CA 1 0" & vbLf &
            "6658 6FF6 1 0" & vbLf &
            "6659 95C3 1 0" & vbLf &
            "665A 95CD 1 0" & vbLf &
            "665B 95CC 1 0" & vbLf &
            "665C 95D5 1 0" & vbLf &
            "665D 95D4 1 0" & vbLf &
            "665E 95D6 1 0" & vbLf &
            "665F 95DC 1 0" & vbLf &
            "6660 95E1 1 0" & vbLf &
            "6661 95E5 1 0" & vbLf &
            "6662 95E2 1 0" & vbLf &
            "6663 9621 1 0" & vbLf &
            "6664 9628 1 0" & vbLf &
            "6665 962E 2 0" & vbLf &
            "6667 9642 1 0" & vbLf &
            "6668 964F 1 0" & vbLf &
            "6669 964C 1 0" & vbLf &
            "666A 964B 1 0" & vbLf &
            "666B 965C 2 0" & vbLf &
            "666D 965F 1 0" & vbLf &
            "666E 9666 1 0" & vbLf &
            "666F 9677 1 0" & vbLf &
            "6670 9672 1 0" & vbLf &
            "6671 966C 1 0" & vbLf &
            "6672 968D 1 0" & vbLf &
            "6673 968B 1 0" & vbLf &
            "6674 F9DC 1 0" & vbLf &
            "6675 9698 1 0" & vbLf &
            "6676 9695 1 0" & vbLf &
            "6677 9697 1 0" & vbLf &
            "6678 FA29 1 0" & vbLf &
            "6679 969D 1 0" & vbLf &
            "667A 96A7 1 0" & vbLf &
            "667B 96AA 1 0" & vbLf &
            "667C 96B1 2 0" & vbLf &
            "667E 96B0 1 0" & vbLf &
            "667F 96AF 1 0" & vbLf,
            "6680 96B4 1 0" & vbLf &
            "6681 96B6 1 0" & vbLf &
            "6682 96B8 2 0" & vbLf &
            "6684 96CE 1 0" & vbLf &
            "6685 96CB 1 0" & vbLf &
            "6686 96D5 1 0" & vbLf &
            "6687 96DC 1 0" & vbLf &
            "6688 96D9 1 0" & vbLf &
            "6689 96F9 1 0" & vbLf &
            "668A 9704 1 0" & vbLf &
            "668B 9706 1 0" & vbLf &
            "668C 9708 1 0" & vbLf &
            "668D 9719 1 0" & vbLf &
            "668E 970D 1 0" & vbLf &
            "668F 9713 1 0" & vbLf &
            "6690 970E 1 0" & vbLf &
            "6691 9711 1 0" & vbLf &
            "6692 970F 1 0" & vbLf &
            "6693 9716 1 0" & vbLf &
            "6694 9724 1 0" & vbLf &
            "6695 972A 1 0" & vbLf &
            "6696 9730 1 0" & vbLf &
            "6697 9733 1 0" & vbLf &
            "6698 9739 1 0" & vbLf &
            "6699 973B 1 0" & vbLf &
            "669A 973D 2 0" & vbLf &
            "669C 9746 1 0" & vbLf &
            "669D 9744 1 0" & vbLf &
            "669E 9743 1 0" & vbLf &
            "669F 9748 1 0" & vbLf &
            "66A0 9742 1 0" & vbLf &
            "66A1 9749 1 0" & vbLf &
            "66A2 974D 1 0" & vbLf &
            "66A3 974F 1 0" & vbLf &
            "66A4 9751 1 0" & vbLf &
            "66A5 9755 1 0" & vbLf &
            "66A6 975C 1 0" & vbLf &
            "66A7 9760 1 0" & vbLf &
            "66A8 9764 1 0" & vbLf &
            "66A9 9766 1 0" & vbLf &
            "66AA 9768 1 0" & vbLf &
            "66AB 976D 1 0" & vbLf &
            "66AC 9779 1 0" & vbLf &
            "66AD 9785 1 0" & vbLf &
            "66AE 977C 1 0" & vbLf &
            "66AF 9781 1 0" & vbLf &
            "66B0 977A 1 0" & vbLf &
            "66B1 978B 1 0" & vbLf &
            "66B2 978F 2 0" & vbLf &
            "66B4 979C 1 0" & vbLf &
            "66B5 97A8 1 0" & vbLf &
            "66B6 97A6 1 0" & vbLf &
            "66B7 97A3 1 0" & vbLf &
            "66B8 97B3 2 0" & vbLf &
            "66BA 97C3 1 0" & vbLf &
            "66BB 97C6 1 0" & vbLf &
            "66BC 97C8 1 0" & vbLf &
            "66BD 97CB 1 0" & vbLf &
            "66BE 97DC 1 0" & vbLf &
            "66BF 97ED 1 0" & vbLf &
            "66C0 97F2 1 0" & vbLf &
            "66C1 7ADF 1 0" & vbLf &
            "66C2 97F5 1 0" & vbLf &
            "66C3 980F 1 0" & vbLf &
            "66C4 981A 1 0" & vbLf &
            "66C5 9824 1 0" & vbLf &
            "66C6 9821 1 0" & vbLf &
            "66C7 9837 1 0" & vbLf &
            "66C8 983D 1 0" & vbLf &
            "66C8 9839 1 1" & vbLf &
            "66C9 984F 1 0" & vbLf &
            "66CA 984B 1 0" & vbLf &
            "66CB 9857 1 0" & vbLf &
            "66CC 9865 1 0" & vbLf &
            "66CD 986B 1 0" & vbLf &
            "66CE 986F 3 0" & vbLf &
            "66D1 9874 1 0" & vbLf &
            "66D2 9873 1 0" & vbLf &
            "66D3 98AA 1 0" & vbLf &
            "66D4 98AF 1 0" & vbLf &
            "66D5 98B1 1 0" & vbLf &
            "66D6 98B6 1 0" & vbLf &
            "66D7 98C4 1 0" & vbLf &
            "66D8 98C3 1 0" & vbLf &
            "66D9 98C6 1 0" & vbLf &
            "66DA 98DC 1 0" & vbLf &
            "66DB 98ED 1 0" & vbLf &
            "66DC 98E9 1 0" & vbLf &
            "66DD FA2A 1 0" & vbLf &
            "66DE 98EB 1 0" & vbLf &
            "66DF FA2B 1 0" & vbLf &
            "66E0 9903 1 0" & vbLf &
            "66E1 991D 1 0" & vbLf &
            "66E2 9912 1 0" & vbLf &
            "66E3 9914 1 0" & vbLf &
            "66E4 9918 1 0" & vbLf &
            "66E5 9927 1 0" & vbLf &
            "66E6 FA2C 1 0" & vbLf &
            "66E7 9921 1 0" & vbLf &
            "66E8 991E 1 0" & vbLf &
            "66E9 9924 1 0" & vbLf &
            "66EA 9920 1 0" & vbLf &
            "66EB 992C 1 0" & vbLf &
            "66EC 992E 1 0" & vbLf &
            "66ED 993D 2 0" & vbLf &
            "66EF 9942 1 0" & vbLf &
            "66F0 9949 1 0" & vbLf &
            "66F1 9945 1 0" & vbLf &
            "66F2 9950 1 0" & vbLf &
            "66F3 994B 1 0" & vbLf &
            "66F4 9951 1 0" & vbLf &
            "66F5 994C 1 0" & vbLf &
            "66F6 9955 1 0" & vbLf &
            "66F7 9997 2 0" & vbLf &
            "66F9 999E 1 0" & vbLf &
            "66FA 99A5 1 0" & vbLf &
            "66FB 99AD 2 0" & vbLf &
            "66FD 99BC 1 0" & vbLf &
            "66FE 99DF 1 0" & vbLf &
            "6741 99DB 1 0" & vbLf &
            "6742 99DD 1 0" & vbLf &
            "6743 99D8 1 0" & vbLf &
            "6744 99D1 1 0" & vbLf &
            "6745 99ED 2 0" & vbLf &
            "6747 99E2 1 0" & vbLf &
            "6748 99F1 2 0" & vbLf &
            "674A 99FB 1 0" & vbLf &
            "674B 99F8 1 0" & vbLf &
            "674C 9A01 1 0" & vbLf &
            "674D 9A0F 1 0" & vbLf &
            "674E 9A05 1 0" & vbLf &
            "674F 9A19 1 0" & vbLf &
            "6750 9A2B 1 0" & vbLf &
            "6751 9A37 1 0" & vbLf &
            "6752 9A40 1 0" & vbLf &
            "6753 9A45 1 0" & vbLf &
            "6754 9A42 2 0" & vbLf &
            "6756 9A3E 1 0" & vbLf &
            "6757 9A55 1 0" & vbLf &
            "6758 9A4D 2 0" & vbLf &
            "675A 9A5B 1 0" & vbLf &
            "675B 9A57 1 0" & vbLf &
            "675C 9A5F 1 0" & vbLf &
            "675D 9A62 1 0" & vbLf &
            "675E 9A69 1 0" & vbLf &
            "675F 9A65 1 0" & vbLf &
            "6760 9A64 1 0" & vbLf &
            "6761 9A6A 2 0" & vbLf &
            "6763 9AAD 1 0" & vbLf &
            "6764 9AB0 1 0" & vbLf &
            "6765 9ABC 1 0" & vbLf &
            "6766 9AC0 1 0" & vbLf &
            "6767 9ACF 1 0" & vbLf &
            "6768 9AD3 2 0" & vbLf &
            "676A 9AD1 1 0" & vbLf &
            "676B 9AD9 1 0" & vbLf &
            "676C 9ADC 1 0" & vbLf &
            "676D 9ADE 2 0" & vbLf &
            "676F 9AE2 2 0" & vbLf &
            "6771 9AE6 1 0" & vbLf &
            "6772 9AEF 1 0" & vbLf &
            "6773 9AEB 1 0" & vbLf &
            "6774 9AEE 1 0" & vbLf &
            "6775 9AF4 1 0" & vbLf &
            "6776 9AF1 1 0" & vbLf &
            "6777 9AF7 1 0" & vbLf &
            "6778 9AFB 1 0" & vbLf &
            "6779 9B06 1 0" & vbLf &
            "677A 9B18 1 0" & vbLf &
            "677B 9B1A 1 0" & vbLf &
            "677C 9B1F 1 0" & vbLf &
            "677D 9B22 2 0" & vbLf &
            "677F 9B25 1 0" & vbLf &
            "6780 9B27 4 0" & vbLf &
            "6784 9B2E 2 0" & vbLf &
            "6786 9B31 2 0" & vbLf &
            "6788 9B3B 1 0" & vbLf &
            "6789 9B44 1 0" & vbLf &
            "678A 9B43 1 0" & vbLf &
            "678B 9B4D 2 0" & vbLf &
            "678D 9B51 1 0" & vbLf &
            "678E 9B58 1 0" & vbLf &
            "678F 9B75 1 0" & vbLf &
            "6790 9B74 1 0" & vbLf &
            "6791 9B72 1 0" & vbLf &
            "6792 9B93 1 0" & vbLf &
            "6793 9B8F 1 0" & vbLf &
            "6794 9B83 1 0" & vbLf &
            "6795 9B91 1 0" & vbLf &
            "6796 9B96 2 0" & vbLf &
            "6798 9B9F 2 0" & vbLf &
            "679A 9BA8 1 0" & vbLf &
            "679B 9BB1 1 0" & vbLf &
            "679C 9BB4 1 0" & vbLf &
            "679D 9BC0 1 0" & vbLf &
            "679E 9BCA 1 0" & vbLf &
            "679F 9BBB 1 0" & vbLf &
            "67A0 9BB9 1 0" & vbLf &
            "67A1 9BC6 1 0" & vbLf &
            "67A2 9BCF 1 0" & vbLf &
            "67A3 9BD1 2 0" & vbLf &
            "67A5 9BE3 1 0" & vbLf &
            "67A6 9BE2 1 0" & vbLf &
            "67A7 9BE4 1 0" & vbLf &
            "67A8 9BD4 1 0" & vbLf &
            "67A9 9BE1 1 0" & vbLf &
            "67AA 9BF5 1 0" & vbLf &
            "67AB 9BF1 2 0" & vbLf &
            "67AD 9C04 1 0" & vbLf &
            "67AE 9C1B 1 0" & vbLf &
            "67AF 9C15 1 0" & vbLf &
            "67B0 9C14 1 0" & vbLf &
            "67B1 9C00 1 0" & vbLf &
            "67B2 9C09 1 0" & vbLf &
            "67B3 9C13 1 0" & vbLf,
            "67B4 9C0C 1 0" & vbLf &
            "67B5 9C06 1 0" & vbLf &
            "67B6 9C08 1 0" & vbLf &
            "67B7 9C12 1 0" & vbLf &
            "67B8 9C0A 1 0" & vbLf &
            "67B9 9C2E 1 0" & vbLf &
            "67BA 9C25 1 0" & vbLf &
            "67BB 9C24 1 0" & vbLf &
            "67BC 9C21 1 0" & vbLf &
            "67BD 9C30 1 0" & vbLf &
            "67BE 9C47 1 0" & vbLf &
            "67BF 9C32 1 0" & vbLf &
            "67C0 9C46 1 0" & vbLf &
            "67C1 9C3E 1 0" & vbLf &
            "67C2 9C5A 1 0" & vbLf &
            "67C3 9C60 1 0" & vbLf &
            "67C4 9C67 1 0" & vbLf &
            "67C5 9C76 1 0" & vbLf &
            "67C6 9C78 1 0" & vbLf &
            "67C7 9CEB 1 0" & vbLf &
            "67C8 9CE7 1 0" & vbLf &
            "67C9 9CEC 1 0" & vbLf &
            "67CA 9CF0 1 0" & vbLf &
            "67CB 9D09 1 0" & vbLf &
            "67CC 9D03 1 0" & vbLf &
            "67CD 9D06 1 0" & vbLf &
            "67CE 9D2A 1 0" & vbLf &
            "67CF 9D26 1 0" & vbLf &
            "67D0 9D2C 1 0" & vbLf &
            "67D1 9D23 1 0" & vbLf &
            "67D2 9D1F 1 0" & vbLf &
            "67D3 9D15 1 0" & vbLf &
            "67D4 9D12 1 0" & vbLf &
            "67D5 9D41 1 0" & vbLf &
            "67D6 9D3F 1 0" & vbLf &
            "67D7 9D44 1 0" & vbLf &
            "67D8 9D3E 1 0" & vbLf &
            "67D9 9D46 1 0" & vbLf &
            "67DA 9D48 1 0" & vbLf &
            "67DB 9D5D 2 0" & vbLf &
            "67DD 9D59 1 0" & vbLf &
            "67DE 9D51 1 0" & vbLf &
            "67DF 9D50 1 0" & vbLf &
            "67E0 9D64 1 0" & vbLf &
            "67E1 9D72 1 0" & vbLf &
            "67E2 9D70 1 0" & vbLf &
            "67E3 9D87 1 0" & vbLf &
            "67E4 9D6B 1 0" & vbLf &
            "67E5 9D6F 1 0" & vbLf &
            "67E6 9D7A 1 0" & vbLf &
            "67E7 9D9A 1 0" & vbLf &
            "67E8 9DA4 1 0" & vbLf &
            "67E9 9DA9 1 0" & vbLf &
            "67EA 9DAB 1 0" & vbLf &
            "67EB 9DB2 1 0" & vbLf &
            "67EC 9DC4 1 0" & vbLf &
            "67ED 9DC1 1 0" & vbLf &
            "67EE 9DBB 1 0" & vbLf &
            "67EF 9DB8 1 0" & vbLf &
            "67F0 9DBA 1 0" & vbLf &
            "67F1 9DC6 1 0" & vbLf &
            "67F2 9DCF 1 0" & vbLf &
            "67F3 9DC2 1 0" & vbLf &
            "67F4 FA2D 1 0" & vbLf &
            "67F5 9DD9 1 0" & vbLf &
            "67F6 9DD3 1 0" & vbLf &
            "67F7 9DF8 1 0" & vbLf &
            "67F8 9DE6 1 0" & vbLf &
            "67F9 9DED 1 0" & vbLf &
            "67FA 9DEF 1 0" & vbLf &
            "67FB 9DFD 1 0" & vbLf &
            "67FC 9E1A 2 0" & vbLf &
            "67FE 9E19 1 0" & vbLf &
            "6841 9E1E 1 0" & vbLf &
            "6842 9E75 1 0" & vbLf &
            "6843 9E79 1 0" & vbLf &
            "6844 9E7D 1 0" & vbLf &
            "6845 9E81 1 0" & vbLf &
            "6846 9E88 1 0" & vbLf &
            "6847 9E8B 2 0" & vbLf &
            "6849 9E95 1 0" & vbLf &
            "684A 9E91 1 0" & vbLf &
            "684B 9E9D 1 0" & vbLf &
            "684C 9EA5 1 0" & vbLf &
            "684D 9EB8 1 0" & vbLf &
            "684E 9EAA 1 0" & vbLf &
            "684F 9EAD 1 0" & vbLf &
            "6850 9EBC 1 0" & vbLf &
            "6851 9EBE 1 0" & vbLf &
            "6852 9761 1 0" & vbLf &
            "6853 9ECC 1 0" & vbLf &
            "6854 9ECF 3 0" & vbLf &
            "6857 9ED4 1 0" & vbLf &
            "6858 9EDC 1 0" & vbLf &
            "6859 9EDE 1 0" & vbLf &
            "685A 9EDD 1 0" & vbLf &
            "685B 9EE0 1 0" & vbLf &
            "685C 9EE5 1 0" & vbLf &
            "685D 9EE8 1 0" & vbLf &
            "685E 9EEF 1 0" & vbLf &
            "685F 9EF4 1 0" & vbLf &
            "6860 9EF6 2 0" & vbLf &
            "6862 9EF9 1 0" & vbLf &
            "6863 9EFB 3 0" & vbLf &
            "6866 9F07 2 0" & vbLf &
            "6868 76B7 1 0" & vbLf &
            "6869 9F15 1 0" & vbLf &
            "686A 9F21 1 0" & vbLf &
            "686B 9F2C 1 0" & vbLf &
            "686C 9F3E 1 0" & vbLf &
            "686D 9F4A 1 0" & vbLf &
            "686E 9F4E 2 0" & vbLf &
            "6870 9F52 1 0" & vbLf &
            "6871 9F54 1 0" & vbLf &
            "6872 9F63 1 0" & vbLf &
            "6873 9F5F 3 0" & vbLf &
            "6876 9F66 2 0" & vbLf &
            "6878 9F6C 1 0" & vbLf &
            "6879 9F6A 1 0" & vbLf &
            "687A 9F77 1 0" & vbLf &
            "687B 9F72 1 0" & vbLf &
            "687C 9F76 1 0" & vbLf &
            "687D 9F95 1 0" & vbLf &
            "687E 9F9C 1 0" & vbLf &
            "687F 9FA0 1 0" & vbLf &
            "6880 5C2D 1 0" & vbLf &
            "6881 69D9 1 0" & vbLf &
            "6882 9065 1 0" & vbLf &
            "6883 7476 1 0" & vbLf &
            "6884 51DC 1 0" & vbLf &
            "6885 7155 1 0" & vbLf &
            "6941 E000 190 0" & vbLf &
            "6A41 E0BE 190 0" & vbLf &
            "6B41 E17C 190 0" & vbLf &
            "6C41 E23A 190 0" & vbLf &
            "6D41 E2F8 190 0" & vbLf &
            "6E41 E3B6 190 0" & vbLf &
            "6F41 E474 190 0" & vbLf &
            "7041 E532 190 0" & vbLf &
            "7141 E5F0 190 0" & vbLf &
            "7241 E6AE 190 0" & vbLf &
            "7341 E76C 190 0" & vbLf &
            "7441 E82A 190 0" & vbLf &
            "7541 E8E8 190 0" & vbLf &
            "7641 E9A6 190 0" & vbLf &
            "7741 EA64 190 0" & vbLf &
            "7841 EB22 190 0" & vbLf &
            "7941 EBE0 190 0" & vbLf &
            "7A41 EC9E 190 0" & vbLf &
            "7B41 ED5C 190 0" & vbLf &
            "7C41 EE1A 190 0" & vbLf &
            "7D41 EED8 190 0" & vbLf &
            "7E41 EF96 190 0" & vbLf &
            "7F41 F054 190 0" & vbLf &
            "[dbcs 1390]" & vbLf &
            "4260 2212 1 0" & vbLf &
            "426A 00A6 1 0" & vbLf &
            "42E1 20AC 1 3" & vbLf &
            "43A1 301C 1 0" & vbLf &
            "444A 2014 1 0" & vbLf &
            "447C 2016 1 0" & vbLf &
            "4C7D 9E78 1 0" & vbLf &
            "4EB3 982C 1 0" & vbLf &
            "4F5E 586B 1 0" & vbLf &
            "507F 91A4 1 0" & vbLf &
            "5190 56A2 1 0" & vbLf &
            "51FA 9197 1 0" & vbLf &
            "5261 9EB9 1 0" & vbLf &
            "52A1 874B 1 0" & vbLf &
            "52C9 83B1 1 0" & vbLf &
            "52DA 7E4D 1 0" & vbLf &
            "52EC 4FA0 1 0" & vbLf &
            "5353 8EAF 1 0" & vbLf &
            "5373 7E4B 1 0" & vbLf &
            "53DA 9A28 1 0" & vbLf &
            "53E8 8749 1 0" & vbLf &
            "53EE 7114 1 0" & vbLf &
            "53F8 848B 1 0" & vbLf &
            "5443 5C4F 1 0" & vbLf &
            "5464 9D0E 1 0" & vbLf &
            "547D 565B 1 0" & vbLf &
            "5481 5265 1 0" & vbLf &
            "54A3 63BB 1 0" & vbLf &
            "54A4 75E9 1 0" & vbLf &
            "54CA 7BAA 1 0" & vbLf &
            "54CD 63B4 1 0" & vbLf &
            "54D4 5516 1 0" & vbLf &
            "54FA 6E8C 1 0" & vbLf &
            "5550 6D9C 1 0" & vbLf &
            "5553 7977 1 0" & vbLf &
            "555F 9EBA 1 0" & vbLf &
            "55C0 5C61 1 0" & vbLf &
            "55C1 985B 1 0" & vbLf &
            "5B72 6505 1 0" & vbLf &
            "8041 F112 1 0" & vbLf &
            "8042 F113 1 0" & vbLf &
            "8043 F114 1 0" & vbLf &
            "8044 F115 1 0" & vbLf &
            "8045 F116 1 0" & vbLf &
            "8046 F117 1 0" & vbLf &
            "8047 F118 1 0" & vbLf &
            "8048 F119 1 0" & vbLf &
            "8049 F11A 1 0" & vbLf &
            "804A F11B 1 0" & vbLf &
            "804B F11C 1 0" & vbLf &
            "804C F11D 1 0" & vbLf &
            "804D F11E 1 0" & vbLf &
            "804E F11F 1 0" & vbLf &
            "804F F120 1 0" & vbLf &
            "8050 F121 1 0" & vbLf &
            "8051 F122 1 0" & vbLf &
            "8052 F123 1 0" & vbLf,
            "8053 F124 1 0" & vbLf &
            "8054 F125 1 0" & vbLf &
            "8055 F126 1 0" & vbLf &
            "8056 F127 1 0" & vbLf &
            "8057 F128 1 0" & vbLf &
            "8058 F129 1 0" & vbLf &
            "8059 F12A 1 0" & vbLf &
            "805A F12B 1 0" & vbLf &
            "805B F12C 1 0" & vbLf &
            "805C F12D 1 0" & vbLf &
            "805D F12E 1 0" & vbLf &
            "805E F12F 1 0" & vbLf &
            "805F F130 1 0" & vbLf &
            "8060 F131 1 0" & vbLf &
            "8061 F132 1 0" & vbLf &
            "8062 F133 1 0" & vbLf &
            "8063 F134 1 0" & vbLf &
            "8064 F135 1 0" & vbLf &
            "8065 F136 1 0" & vbLf &
            "8066 F137 1 0" & vbLf &
            "8067 F138 1 0" & vbLf &
            "8068 F139 1 0" & vbLf &
            "8069 F13A 1 0" & vbLf &
            "806A F13B 1 0" & vbLf &
            "806B F13C 1 0" & vbLf &
            "806C F13D 1 0" & vbLf &
            "806D F13E 1 0" & vbLf &
            "806E F13F 1 0" & vbLf &
            "806F F140 1 0" & vbLf &
            "8070 F141 1 0" & vbLf &
            "8071 F142 1 0" & vbLf &
            "8072 F143 1 0" & vbLf &
            "8073 F144 1 0" & vbLf &
            "8074 F145 1 0" & vbLf &
            "8075 F146 1 0" & vbLf &
            "8076 F147 1 0" & vbLf &
            "8077 F148 1 0" & vbLf &
            "8078 F149 1 0" & vbLf &
            "8079 F14A 1 0" & vbLf &
            "807A F14B 1 0" & vbLf &
            "807B F14C 1 0" & vbLf &
            "807C F14D 1 0" & vbLf &
            "807D F14E 1 0" & vbLf &
            "807E F14F 1 0" & vbLf &
            "807F F150 1 0" & vbLf &
            "8080 F151 1 0" & vbLf &
            "8081 F152 1 0" & vbLf &
            "8082 F153 1 0" & vbLf &
            "8083 F154 1 0" & vbLf &
            "8084 F155 1 0" & vbLf &
            "8085 F156 1 0" & vbLf &
            "8086 F157 1 0" & vbLf &
            "8087 F158 1 0" & vbLf &
            "8088 F159 1 0" & vbLf &
            "8089 F15A 1 0" & vbLf &
            "808A F15B 1 0" & vbLf &
            "808B F15C 1 0" & vbLf &
            "808C F15D 1 0" & vbLf &
            "808D F15E 1 0" & vbLf &
            "808E F15F 1 0" & vbLf &
            "808F F160 1 0" & vbLf &
            "8090 F161 1 0" & vbLf &
            "8091 F162 1 0" & vbLf &
            "8092 F163 1 0" & vbLf &
            "8093 F164 1 0" & vbLf &
            "8094 F165 1 0" & vbLf &
            "8095 F166 1 0" & vbLf &
            "8096 F167 1 0" & vbLf &
            "8097 F168 1 0" & vbLf &
            "8098 F169 1 0" & vbLf &
            "8099 F16A 1 0" & vbLf &
            "809A F16B 1 0" & vbLf &
            "809B F16C 1 0" & vbLf &
            "809C F16D 1 0" & vbLf &
            "809D F16E 1 0" & vbLf &
            "809E F16F 1 0" & vbLf &
            "809F F170 1 0" & vbLf &
            "80A0 F171 1 0" & vbLf &
            "80A1 F172 1 0" & vbLf &
            "80A2 F173 1 0" & vbLf &
            "80A3 F174 1 0" & vbLf &
            "80A4 F175 1 0" & vbLf &
            "80A5 F176 1 0" & vbLf &
            "80A6 F177 1 0" & vbLf &
            "80A7 F178 1 0" & vbLf &
            "80A8 F179 1 0" & vbLf &
            "80A9 F17A 1 0" & vbLf &
            "80AA F17B 1 0" & vbLf &
            "80AB F17C 1 0" & vbLf &
            "80AC F17D 1 0" & vbLf &
            "80AD F17E 1 0" & vbLf &
            "80AE F17F 1 0" & vbLf &
            "80AF F180 1 0" & vbLf &
            "80B0 F181 1 0" & vbLf &
            "80B1 F182 1 0" & vbLf &
            "80B2 F183 1 0" & vbLf &
            "80B3 F184 1 0" & vbLf &
            "80B4 F185 1 0" & vbLf &
            "80B5 F186 1 0" & vbLf &
            "80B6 F187 1 0" & vbLf &
            "80B7 F188 1 0" & vbLf &
            "80B8 F189 1 0" & vbLf &
            "80B9 F18A 1 0" & vbLf &
            "80BA F18B 1 0" & vbLf &
            "80BB F18C 1 0" & vbLf &
            "80BC F18D 1 0" & vbLf &
            "80BD F18E 1 0" & vbLf &
            "80BE F18F 1 0" & vbLf &
            "80BF F190 1 0" & vbLf &
            "80C0 F191 1 0" & vbLf &
            "80C1 F192 1 0" & vbLf &
            "80C2 F193 1 0" & vbLf &
            "80C3 F194 1 0" & vbLf &
            "80C4 F195 1 0" & vbLf &
            "80C5 F196 1 0" & vbLf &
            "80C6 F197 1 0" & vbLf &
            "80C7 F198 1 0" & vbLf &
            "80C8 F199 1 0" & vbLf &
            "80C9 F19A 1 0" & vbLf &
            "80CA F19B 1 0" & vbLf &
            "80CB F19C 1 0" & vbLf &
            "80CC F19D 1 0" & vbLf &
            "80CD F19E 1 0" & vbLf &
            "80CE F19F 1 0" & vbLf &
            "80CF F1A0 1 0" & vbLf &
            "80D0 F1A1 1 0" & vbLf &
            "80D1 F1A2 1 0" & vbLf &
            "80D2 F1A3 1 0" & vbLf &
            "80D3 F1A4 1 0" & vbLf &
            "80D4 F1A5 1 0" & vbLf &
            "80D5 F1A6 1 0" & vbLf &
            "80D6 F1A7 1 0" & vbLf &
            "80D7 F1A8 1 0" & vbLf &
            "80D8 F1A9 1 0" & vbLf &
            "80D9 F1AA 1 0" & vbLf &
            "80DA F1AB 1 0" & vbLf &
            "80DB F1AC 1 0" & vbLf &
            "80DC F1AD 1 0" & vbLf &
            "80DD F1AE 1 0" & vbLf &
            "80DE F1AF 1 0" & vbLf &
            "80DF F1B0 1 0" & vbLf &
            "80E0 F1B1 1 0" & vbLf &
            "80E1 F1B2 1 0" & vbLf &
            "80E2 F1B3 1 0" & vbLf &
            "80E3 F1B4 1 0" & vbLf &
            "80E4 F1B5 1 0" & vbLf &
            "80E5 F1B6 1 0" & vbLf &
            "80E6 F1B7 1 0" & vbLf &
            "80E7 F1B8 1 0" & vbLf &
            "80E8 F1B9 1 0" & vbLf &
            "80E9 F1BA 1 0" & vbLf &
            "80EA F1BB 1 0" & vbLf &
            "80EB F1BC 1 0" & vbLf &
            "80EC F1BD 1 0" & vbLf &
            "80ED F1BE 1 0" & vbLf &
            "80EE F1BF 1 0" & vbLf &
            "80EF F1C0 1 0" & vbLf &
            "80F0 F1C1 1 0" & vbLf &
            "80F1 F1C2 1 0" & vbLf &
            "80F2 F1C3 1 0" & vbLf &
            "80F3 F1C4 1 0" & vbLf &
            "80F4 F1C5 1 0" & vbLf &
            "80F5 F1C6 1 0" & vbLf &
            "80F6 F1C7 1 0" & vbLf &
            "80F7 F1C8 1 0" & vbLf &
            "80F8 F1C9 1 0" & vbLf &
            "80F9 F1CA 1 0" & vbLf &
            "80FA F1CB 1 0" & vbLf &
            "80FB F1CC 1 0" & vbLf &
            "80FC F1CD 1 0" & vbLf &
            "80FD F1CE 1 0" & vbLf &
            "80FE F1CF 1 0" & vbLf &
            "8141 F1D0 1 0" & vbLf &
            "8142 F1D1 1 0" & vbLf &
            "8143 F1D2 1 0" & vbLf &
            "8144 F1D3 1 0" & vbLf &
            "8145 F1D4 1 0" & vbLf &
            "8146 F1D5 1 0" & vbLf &
            "8147 F1D6 1 0" & vbLf &
            "8148 F1D7 1 0" & vbLf &
            "8149 F1D8 1 0" & vbLf &
            "814A F1D9 1 0" & vbLf &
            "814B F1DA 1 0" & vbLf &
            "814C F1DB 1 0" & vbLf &
            "814D F1DC 1 0" & vbLf &
            "814E F1DD 1 0" & vbLf &
            "814F F1DE 1 0" & vbLf &
            "8150 F1DF 1 0" & vbLf &
            "8151 F1E0 1 0" & vbLf &
            "8152 F1E1 1 0" & vbLf &
            "8153 F1E2 1 0" & vbLf &
            "8154 F1E3 1 0" & vbLf &
            "8155 F1E4 1 0" & vbLf &
            "8156 F1E5 1 0" & vbLf &
            "8157 F1E6 1 0" & vbLf &
            "8158 F1E7 1 0" & vbLf &
            "8159 F1E8 1 0" & vbLf &
            "815A F1E9 1 0" & vbLf &
            "815B F1EA 1 0" & vbLf &
            "815C F1EB 1 0" & vbLf &
            "815D F1EC 1 0" & vbLf &
            "815E F1ED 1 0" & vbLf &
            "815F F1EE 1 0" & vbLf &
            "8160 F1EF 1 0" & vbLf &
            "8161 F1F0 1 0" & vbLf &
            "8162 F1F1 1 0" & vbLf &
            "8163 F1F2 1 0" & vbLf &
            "8164 F1F3 1 0" & vbLf &
            "8165 F1F4 1 0" & vbLf &
            "8166 F1F5 1 0" & vbLf &
            "8167 F1F6 1 0" & vbLf &
            "8168 F1F7 1 0" & vbLf &
            "8169 F1F8 1 0" & vbLf &
            "816A F1F9 1 0" & vbLf &
            "816B F1FA 1 0" & vbLf,
            "816C F1FB 1 0" & vbLf &
            "816D F1FC 1 0" & vbLf &
            "816E F1FD 1 0" & vbLf &
            "816F F1FE 1 0" & vbLf &
            "8170 F1FF 1 0" & vbLf &
            "8171 F200 1 0" & vbLf &
            "8172 F201 1 0" & vbLf &
            "8173 F202 1 0" & vbLf &
            "8174 F203 1 0" & vbLf &
            "8175 F204 1 0" & vbLf &
            "8176 F205 1 0" & vbLf &
            "8177 F206 1 0" & vbLf &
            "8178 F207 1 0" & vbLf &
            "8179 F208 1 0" & vbLf &
            "817A F209 1 0" & vbLf &
            "817B F20A 1 0" & vbLf &
            "817C F20B 1 0" & vbLf &
            "817D F20C 1 0" & vbLf &
            "817E F20D 1 0" & vbLf &
            "817F F20E 1 0" & vbLf &
            "8180 F20F 1 0" & vbLf &
            "8181 F210 1 0" & vbLf &
            "8182 F211 1 0" & vbLf &
            "8183 F212 1 0" & vbLf &
            "8184 F213 1 0" & vbLf &
            "8185 F214 1 0" & vbLf &
            "8186 F215 1 0" & vbLf &
            "8187 F216 1 0" & vbLf &
            "8188 F217 1 0" & vbLf &
            "8189 F218 1 0" & vbLf &
            "818A F219 1 0" & vbLf &
            "818B F21A 1 0" & vbLf &
            "818C F21B 1 0" & vbLf &
            "818D F21C 1 0" & vbLf &
            "818E F21D 1 0" & vbLf &
            "818F F21E 1 0" & vbLf &
            "8190 F21F 1 0" & vbLf &
            "8191 F220 1 0" & vbLf &
            "8192 F221 1 0" & vbLf &
            "8193 F222 1 0" & vbLf &
            "8194 F223 1 0" & vbLf &
            "8195 F224 1 0" & vbLf &
            "8196 F225 1 0" & vbLf &
            "8197 F226 1 0" & vbLf &
            "8198 F227 1 0" & vbLf &
            "8199 F228 1 0" & vbLf &
            "819A F229 1 0" & vbLf &
            "819B F22A 1 0" & vbLf &
            "819C F22B 1 0" & vbLf &
            "819D F22C 1 0" & vbLf &
            "819E F22D 1 0" & vbLf &
            "819F F22E 1 0" & vbLf &
            "81A0 F22F 1 0" & vbLf &
            "81A1 F230 1 0" & vbLf &
            "81A2 F231 1 0" & vbLf &
            "81A3 F232 1 0" & vbLf &
            "81A4 F233 1 0" & vbLf &
            "81A5 F234 1 0" & vbLf &
            "81A6 F235 1 0" & vbLf &
            "81A7 F236 1 0" & vbLf &
            "81A8 F237 1 0" & vbLf &
            "81A9 F238 1 0" & vbLf &
            "81AA F239 1 0" & vbLf &
            "81AB F23A 1 0" & vbLf &
            "81AC F23B 1 0" & vbLf &
            "81AD F23C 1 0" & vbLf &
            "81AE F23D 1 0" & vbLf &
            "81AF F23E 1 0" & vbLf &
            "81B0 F23F 1 0" & vbLf &
            "81B1 F240 1 0" & vbLf &
            "81B2 F241 1 0" & vbLf &
            "81B3 F242 1 0" & vbLf &
            "81B4 F243 1 0" & vbLf &
            "81B5 F244 1 0" & vbLf &
            "81B6 F245 1 0" & vbLf &
            "81B7 F246 1 0" & vbLf &
            "81B8 F247 1 0" & vbLf &
            "81B9 F248 1 0" & vbLf &
            "81BA F249 1 0" & vbLf &
            "81BB F24A 1 0" & vbLf &
            "81BC F24B 1 0" & vbLf &
            "81BD F24C 1 0" & vbLf &
            "81BE F24D 1 0" & vbLf &
            "81BF F24E 1 0" & vbLf &
            "81C0 F24F 1 0" & vbLf &
            "81C1 F250 1 0" & vbLf &
            "81C2 F251 1 0" & vbLf &
            "81C3 F252 1 0" & vbLf &
            "81C4 F253 1 0" & vbLf &
            "81C5 F254 1 0" & vbLf &
            "81C6 F255 1 0" & vbLf &
            "81C7 F256 1 0" & vbLf &
            "81C8 F257 1 0" & vbLf &
            "81C9 F258 1 0" & vbLf &
            "81CA F259 1 0" & vbLf &
            "81CB F25A 1 0" & vbLf &
            "81CC F25B 1 0" & vbLf &
            "81CD F25C 1 0" & vbLf &
            "81CE F25D 1 0" & vbLf &
            "81CF F25E 1 0" & vbLf &
            "81D0 F25F 1 0" & vbLf &
            "81D1 F260 1 0" & vbLf &
            "81D2 F261 1 0" & vbLf &
            "81D3 F262 1 0" & vbLf &
            "81D4 F263 1 0" & vbLf &
            "81D5 F264 1 0" & vbLf &
            "81D6 F265 1 0" & vbLf &
            "81D7 F266 1 0" & vbLf &
            "81D8 F267 1 0" & vbLf &
            "81D9 F268 1 0" & vbLf &
            "81DA F269 1 0" & vbLf &
            "81DB F26A 1 0" & vbLf &
            "81DC F26B 1 0" & vbLf &
            "81DD F26C 1 0" & vbLf &
            "81DE F26D 1 0" & vbLf &
            "81DF F26E 1 0" & vbLf &
            "81E0 F26F 1 0" & vbLf &
            "81E1 F270 1 0" & vbLf &
            "81E2 F271 1 0" & vbLf &
            "81E3 F272 1 0" & vbLf &
            "81E4 F273 1 0" & vbLf &
            "81E5 F274 1 0" & vbLf &
            "81E6 F275 1 0" & vbLf &
            "81E7 F276 1 0" & vbLf &
            "81E8 F277 1 0" & vbLf &
            "81E9 F278 1 0" & vbLf &
            "81EA F279 1 0" & vbLf &
            "81EB F27A 1 0" & vbLf &
            "81EC F27B 1 0" & vbLf &
            "81ED F27C 1 0" & vbLf &
            "81EE F27D 1 0" & vbLf &
            "81EF F27E 1 0" & vbLf &
            "81F0 F27F 1 0" & vbLf &
            "81F1 F280 1 0" & vbLf &
            "81F2 F281 1 0" & vbLf &
            "81F3 F282 1 0" & vbLf &
            "81F4 F283 1 0" & vbLf &
            "81F5 F284 1 0" & vbLf &
            "81F6 F285 1 0" & vbLf &
            "81F7 F286 1 0" & vbLf &
            "81F8 F287 1 0" & vbLf &
            "81F9 F288 1 0" & vbLf &
            "81FA F289 1 0" & vbLf &
            "81FB F28A 1 0" & vbLf &
            "81FC F28B 1 0" & vbLf &
            "81FD F28C 1 0" & vbLf &
            "81FE F28D 1 0" & vbLf &
            "8241 F28E 1 0" & vbLf &
            "8242 F28F 1 0" & vbLf &
            "8243 F290 1 0" & vbLf &
            "8244 F291 1 0" & vbLf &
            "8245 F292 1 0" & vbLf &
            "8246 F293 1 0" & vbLf &
            "8247 F294 1 0" & vbLf &
            "8248 F295 1 0" & vbLf &
            "8249 F296 1 0" & vbLf &
            "824A F297 1 0" & vbLf &
            "824B F298 1 0" & vbLf &
            "824C F299 1 0" & vbLf &
            "824D F29A 1 0" & vbLf &
            "824E F29B 1 0" & vbLf &
            "824F F29C 1 0" & vbLf &
            "8250 F29D 1 0" & vbLf &
            "8251 F29E 1 0" & vbLf &
            "8252 F29F 1 0" & vbLf &
            "8253 F2A0 1 0" & vbLf &
            "8254 F2A1 1 0" & vbLf &
            "8255 F2A2 1 0" & vbLf &
            "8256 F2A3 1 0" & vbLf &
            "8257 F2A4 1 0" & vbLf &
            "8258 F2A5 1 0" & vbLf &
            "8259 F2A6 1 0" & vbLf &
            "825A F2A7 1 0" & vbLf &
            "825B F2A8 1 0" & vbLf &
            "825C F2A9 1 0" & vbLf &
            "825D F2AA 1 0" & vbLf &
            "825E F2AB 1 0" & vbLf &
            "825F F2AC 1 0" & vbLf &
            "8260 F2AD 1 0" & vbLf &
            "8261 F2AE 1 0" & vbLf &
            "8262 F2AF 1 0" & vbLf &
            "8263 F2B0 1 0" & vbLf &
            "8264 F2B1 1 0" & vbLf &
            "8265 F2B2 1 0" & vbLf &
            "8266 F2B3 1 0" & vbLf &
            "8267 F2B4 1 0" & vbLf &
            "8268 F2B5 1 0" & vbLf &
            "8269 F2B6 1 0" & vbLf &
            "826A F2B7 1 0" & vbLf &
            "826B F2B8 1 0" & vbLf &
            "826C F2B9 1 0" & vbLf &
            "826D F2BA 1 0" & vbLf &
            "826E F2BB 1 0" & vbLf &
            "826F F2BC 1 0" & vbLf &
            "8270 F2BD 1 0" & vbLf &
            "8271 F2BE 1 0" & vbLf &
            "8272 F2BF 1 0" & vbLf &
            "8273 F2C0 1 0" & vbLf &
            "8274 F2C1 1 0" & vbLf &
            "8275 F2C2 1 0" & vbLf &
            "8276 F2C3 1 0" & vbLf &
            "8277 F2C4 1 0" & vbLf &
            "8278 F2C5 1 0" & vbLf &
            "8279 F2C6 1 0" & vbLf &
            "827A F2C7 1 0" & vbLf &
            "827B F2C8 1 0" & vbLf &
            "827C F2C9 1 0" & vbLf &
            "827D F2CA 1 0" & vbLf &
            "827E F2CB 1 0" & vbLf &
            "827F F2CC 1 0" & vbLf &
            "8280 F2CD 1 0" & vbLf &
            "8281 F2CE 1 0" & vbLf &
            "8282 F2CF 1 0" & vbLf &
            "8283 F2D0 1 0" & vbLf &
            "8284 F2D1 1 0" & vbLf,
            "8285 F2D2 1 0" & vbLf &
            "8286 F2D3 1 0" & vbLf &
            "8287 F2D4 1 0" & vbLf &
            "8288 F2D5 1 0" & vbLf &
            "8289 F2D6 1 0" & vbLf &
            "828A F2D7 1 0" & vbLf &
            "828B F2D8 1 0" & vbLf &
            "828C F2D9 1 0" & vbLf &
            "828D F2DA 1 0" & vbLf &
            "828E F2DB 1 0" & vbLf &
            "828F F2DC 1 0" & vbLf &
            "8290 F2DD 1 0" & vbLf &
            "8291 F2DE 1 0" & vbLf &
            "8292 F2DF 1 0" & vbLf &
            "8293 F2E0 1 0" & vbLf &
            "8294 F2E1 1 0" & vbLf &
            "8295 F2E2 1 0" & vbLf &
            "8296 F2E3 1 0" & vbLf &
            "8297 F2E4 1 0" & vbLf &
            "8298 F2E5 1 0" & vbLf &
            "8299 F2E6 1 0" & vbLf &
            "829A F2E7 1 0" & vbLf &
            "829B F2E8 1 0" & vbLf &
            "829C F2E9 1 0" & vbLf &
            "829D F2EA 1 0" & vbLf &
            "829E F2EB 1 0" & vbLf &
            "829F F2EC 1 0" & vbLf &
            "82A0 F2ED 1 0" & vbLf &
            "82A1 F2EE 1 0" & vbLf &
            "82A2 F2EF 1 0" & vbLf &
            "82A3 F2F0 1 0" & vbLf &
            "82A4 F2F1 1 0" & vbLf &
            "82A5 F2F2 1 0" & vbLf &
            "82A6 F2F3 1 0" & vbLf &
            "82A7 F2F4 1 0" & vbLf &
            "82A8 F2F5 1 0" & vbLf &
            "82A9 F2F6 1 0" & vbLf &
            "82AA F2F7 1 0" & vbLf &
            "82AB F2F8 1 0" & vbLf &
            "82AC F2F9 1 0" & vbLf &
            "82AD F2FA 1 0" & vbLf &
            "82AE F2FB 1 0" & vbLf &
            "82AF F2FC 1 0" & vbLf &
            "82B0 F2FD 1 0" & vbLf &
            "82B1 F2FE 1 0" & vbLf &
            "82B2 F2FF 1 0" & vbLf &
            "82B3 F300 1 0" & vbLf &
            "82B4 F301 1 0" & vbLf &
            "82B5 F302 1 0" & vbLf &
            "82B6 F303 1 0" & vbLf &
            "82B7 F304 1 0" & vbLf &
            "82B8 F305 1 0" & vbLf &
            "82B9 F306 1 0" & vbLf &
            "82BA F307 1 0" & vbLf &
            "82BB F308 1 0" & vbLf &
            "82BC F309 1 0" & vbLf &
            "82BD F30A 1 0" & vbLf &
            "82BE F30B 1 0" & vbLf &
            "82BF F30C 1 0" & vbLf &
            "82C0 F30D 1 0" & vbLf &
            "82C1 F30E 1 0" & vbLf &
            "82C2 F30F 1 0" & vbLf &
            "82C3 F310 1 0" & vbLf &
            "82C4 F311 1 0" & vbLf &
            "82C5 F312 1 0" & vbLf &
            "82C6 F313 1 0" & vbLf &
            "82C7 F314 1 0" & vbLf &
            "82C8 F315 1 0" & vbLf &
            "82C9 F316 1 0" & vbLf &
            "82CA F317 1 0" & vbLf &
            "82CB F318 1 0" & vbLf &
            "82CC F319 1 0" & vbLf &
            "82CD F31A 1 0" & vbLf &
            "82CE F31B 1 0" & vbLf &
            "82CF F31C 1 0" & vbLf &
            "82D0 F31D 1 0" & vbLf &
            "82D1 F31E 1 0" & vbLf &
            "82D2 F31F 1 0" & vbLf &
            "82D3 F320 1 0" & vbLf &
            "82D4 F321 1 0" & vbLf &
            "82D5 F322 1 0" & vbLf &
            "82D6 F323 1 0" & vbLf &
            "82D7 F324 1 0" & vbLf &
            "82D8 F325 1 0" & vbLf &
            "82D9 F326 1 0" & vbLf &
            "82DA F327 1 0" & vbLf &
            "82DB F328 1 0" & vbLf &
            "82DC F329 1 0" & vbLf &
            "82DD F32A 1 0" & vbLf &
            "82DE F32B 1 0" & vbLf &
            "82DF F32C 1 0" & vbLf &
            "82E0 F32D 1 0" & vbLf &
            "82E1 F32E 1 0" & vbLf &
            "82E2 F32F 1 0" & vbLf &
            "82E3 F330 1 0" & vbLf &
            "82E4 F331 1 0" & vbLf &
            "82E5 F332 1 0" & vbLf &
            "82E6 F333 1 0" & vbLf &
            "82E7 F334 1 0" & vbLf &
            "82E8 F335 1 0" & vbLf &
            "82E9 F336 1 0" & vbLf &
            "82EA F337 1 0" & vbLf &
            "82EB F338 1 0" & vbLf &
            "82EC F339 1 0" & vbLf &
            "82ED F33A 1 0" & vbLf &
            "82EE F33B 1 0" & vbLf &
            "82EF F33C 1 0" & vbLf &
            "82F0 F33D 1 0" & vbLf &
            "82F1 F33E 1 0" & vbLf &
            "82F2 F33F 1 0" & vbLf &
            "82F3 F340 1 0" & vbLf &
            "82F4 F341 1 0" & vbLf &
            "82F5 F342 1 0" & vbLf &
            "82F6 F343 1 0" & vbLf &
            "82F7 F344 1 0" & vbLf &
            "82F8 F345 1 0" & vbLf &
            "82F9 F346 1 0" & vbLf &
            "82FA F347 1 0" & vbLf &
            "82FB F348 1 0" & vbLf &
            "82FC F349 1 0" & vbLf &
            "82FD F34A 1 0" & vbLf &
            "82FE F34B 1 0" & vbLf &
            "8341 F34C 1 0" & vbLf &
            "8342 F34D 1 0" & vbLf &
            "8343 F34E 1 0" & vbLf &
            "8344 F34F 1 0" & vbLf &
            "8345 F350 1 0" & vbLf &
            "8346 F351 1 0" & vbLf &
            "8347 F352 1 0" & vbLf &
            "8348 F353 1 0" & vbLf &
            "8349 F354 1 0" & vbLf &
            "834A F355 1 0" & vbLf &
            "834B F356 1 0" & vbLf &
            "834C F357 1 0" & vbLf &
            "834D F358 1 0" & vbLf &
            "834E F359 1 0" & vbLf &
            "834F F35A 1 0" & vbLf &
            "8350 F35B 1 0" & vbLf &
            "8351 F35C 1 0" & vbLf &
            "8352 F35D 1 0" & vbLf &
            "8353 F35E 1 0" & vbLf &
            "8354 F35F 1 0" & vbLf &
            "8355 F360 1 0" & vbLf &
            "8356 F361 1 0" & vbLf &
            "8357 F362 1 0" & vbLf &
            "8358 F363 1 0" & vbLf &
            "8359 F364 1 0" & vbLf &
            "835A F365 1 0" & vbLf &
            "835B F366 1 0" & vbLf &
            "835C F367 1 0" & vbLf &
            "835D F368 1 0" & vbLf &
            "835E F369 1 0" & vbLf &
            "835F F36A 1 0" & vbLf &
            "8360 F36B 1 0" & vbLf &
            "8361 F36C 1 0" & vbLf &
            "8362 F36D 1 0" & vbLf &
            "8363 F36E 1 0" & vbLf &
            "8364 F36F 1 0" & vbLf &
            "8365 F370 1 0" & vbLf &
            "8366 F371 1 0" & vbLf &
            "8367 F372 1 0" & vbLf &
            "8368 F373 1 0" & vbLf &
            "8369 F374 1 0" & vbLf &
            "836A F375 1 0" & vbLf &
            "836B F376 1 0" & vbLf &
            "836C F377 1 0" & vbLf &
            "836D F378 1 0" & vbLf &
            "836E F379 1 0" & vbLf &
            "836F F37A 1 0" & vbLf &
            "8370 F37B 1 0" & vbLf &
            "8371 F37C 1 0" & vbLf &
            "8372 F37D 1 0" & vbLf &
            "8373 F37E 1 0" & vbLf &
            "8374 F37F 1 0" & vbLf &
            "8375 F380 1 0" & vbLf &
            "8376 F381 1 0" & vbLf &
            "8377 F382 1 0" & vbLf &
            "8378 F383 1 0" & vbLf &
            "8379 F384 1 0" & vbLf &
            "837A F385 1 0" & vbLf &
            "837B F386 1 0" & vbLf &
            "837C F387 1 0" & vbLf &
            "837D F388 1 0" & vbLf &
            "837E F389 1 0" & vbLf &
            "837F F38A 1 0" & vbLf &
            "8380 F38B 1 0" & vbLf &
            "8381 F38C 1 0" & vbLf &
            "8382 F38D 1 0" & vbLf &
            "8383 F38E 1 0" & vbLf &
            "8384 F38F 1 0" & vbLf &
            "8385 F390 1 0" & vbLf &
            "8386 F391 1 0" & vbLf &
            "8387 F392 1 0" & vbLf &
            "8388 F393 1 0" & vbLf &
            "8389 F394 1 0" & vbLf &
            "838A F395 1 0" & vbLf &
            "838B F396 1 0" & vbLf &
            "838C F397 1 0" & vbLf &
            "838D F398 1 0" & vbLf &
            "838E F399 1 0" & vbLf &
            "838F F39A 1 0" & vbLf &
            "8390 F39B 1 0" & vbLf &
            "8391 F39C 1 0" & vbLf &
            "8392 F39D 1 0" & vbLf &
            "8393 F39E 1 0" & vbLf &
            "8394 F39F 1 0" & vbLf &
            "8395 F3A0 1 0" & vbLf &
            "8396 F3A1 1 0" & vbLf &
            "8397 F3A2 1 0" & vbLf &
            "8398 F3A3 1 0" & vbLf &
            "8399 F3A4 1 0" & vbLf &
            "839A F3A5 1 0" & vbLf &
            "839B F3A6 1 0" & vbLf &
            "839C F3A7 1 0" & vbLf &
            "839D F3A8 1 0" & vbLf,
            "839E F3A9 1 0" & vbLf &
            "839F F3AA 1 0" & vbLf &
            "83A0 F3AB 1 0" & vbLf &
            "83A1 F3AC 1 0" & vbLf &
            "83A2 F3AD 1 0" & vbLf &
            "83A3 F3AE 1 0" & vbLf &
            "83A4 F3AF 1 0" & vbLf &
            "83A5 F3B0 1 0" & vbLf &
            "83A6 F3B1 1 0" & vbLf &
            "83A7 F3B2 1 0" & vbLf &
            "83A8 F3B3 1 0" & vbLf &
            "83A9 F3B4 1 0" & vbLf &
            "83AA F3B5 1 0" & vbLf &
            "83AB F3B6 1 0" & vbLf &
            "83AC F3B7 1 0" & vbLf &
            "83AD F3B8 1 0" & vbLf &
            "83AE F3B9 1 0" & vbLf &
            "83AF F3BA 1 0" & vbLf &
            "83B0 F3BB 1 0" & vbLf &
            "83B1 F3BC 1 0" & vbLf &
            "83B2 F3BD 1 0" & vbLf &
            "83B3 F3BE 1 0" & vbLf &
            "83B4 F3BF 1 0" & vbLf &
            "83B5 F3C0 1 0" & vbLf &
            "83B6 F3C1 1 0" & vbLf &
            "83B7 F3C2 1 0" & vbLf &
            "83B8 F3C3 1 0" & vbLf &
            "83B9 F3C4 1 0" & vbLf &
            "83BA F3C5 1 0" & vbLf &
            "83BB F3C6 1 0" & vbLf &
            "83BC F3C7 1 0" & vbLf &
            "83BD F3C8 1 0" & vbLf &
            "83BE F3C9 1 0" & vbLf &
            "83BF F3CA 1 0" & vbLf &
            "83C0 F3CB 1 0" & vbLf &
            "83C1 F3CC 1 0" & vbLf &
            "83C2 F3CD 1 0" & vbLf &
            "83C3 F3CE 1 0" & vbLf &
            "83C4 F3CF 1 0" & vbLf &
            "83C5 F3D0 1 0" & vbLf &
            "83C6 F3D1 1 0" & vbLf &
            "83C7 F3D2 1 0" & vbLf &
            "83C8 F3D3 1 0" & vbLf &
            "83C9 F3D4 1 0" & vbLf &
            "83CA F3D5 1 0" & vbLf &
            "83CB F3D6 1 0" & vbLf &
            "83CC F3D7 1 0" & vbLf &
            "83CD F3D8 1 0" & vbLf &
            "83CE F3D9 1 0" & vbLf &
            "83CF F3DA 1 0" & vbLf &
            "83D0 F3DB 1 0" & vbLf &
            "83D1 F3DC 1 0" & vbLf &
            "83D2 F3DD 1 0" & vbLf &
            "83D3 F3DE 1 0" & vbLf &
            "83D4 F3DF 1 0" & vbLf &
            "83D5 F3E0 1 0" & vbLf &
            "83D6 F3E1 1 0" & vbLf &
            "83D7 F3E2 1 0" & vbLf &
            "83D8 F3E3 1 0" & vbLf &
            "83D9 F3E4 1 0" & vbLf &
            "83DA F3E5 1 0" & vbLf &
            "83DB F3E6 1 0" & vbLf &
            "83DC F3E7 1 0" & vbLf &
            "83DD F3E8 1 0" & vbLf &
            "83DE F3E9 1 0" & vbLf &
            "83DF F3EA 1 0" & vbLf &
            "83E0 F3EB 1 0" & vbLf &
            "83E1 F3EC 1 0" & vbLf &
            "83E2 F3ED 1 0" & vbLf &
            "83E3 F3EE 1 0" & vbLf &
            "83E4 F3EF 1 0" & vbLf &
            "83E5 F3F0 1 0" & vbLf &
            "83E6 F3F1 1 0" & vbLf &
            "83E7 F3F2 1 0" & vbLf &
            "83E8 F3F3 1 0" & vbLf &
            "83E9 F3F4 1 0" & vbLf &
            "83EA F3F5 1 0" & vbLf &
            "83EB F3F6 1 0" & vbLf &
            "83EC F3F7 1 0" & vbLf &
            "83ED F3F8 1 0" & vbLf &
            "83EE F3F9 1 0" & vbLf &
            "83EF F3FA 1 0" & vbLf &
            "83F0 F3FB 1 0" & vbLf &
            "83F1 F3FC 1 0" & vbLf &
            "83F2 F3FD 1 0" & vbLf &
            "83F3 F3FE 1 0" & vbLf &
            "83F4 F3FF 1 0" & vbLf &
            "83F5 F400 1 0" & vbLf &
            "83F6 F401 1 0" & vbLf &
            "83F7 F402 1 0" & vbLf &
            "83F8 F403 1 0" & vbLf &
            "83F9 F404 1 0" & vbLf &
            "83FA F405 1 0" & vbLf &
            "83FB F406 1 0" & vbLf &
            "83FC F407 1 0" & vbLf &
            "83FD F408 1 0" & vbLf &
            "83FE F409 1 0" & vbLf &
            "8441 F40A 1 0" & vbLf &
            "8442 F40B 1 0" & vbLf &
            "8443 F40C 1 0" & vbLf &
            "8444 F40D 1 0" & vbLf &
            "8445 F40E 1 0" & vbLf &
            "8446 F40F 1 0" & vbLf &
            "8447 F410 1 0" & vbLf &
            "8448 F411 1 0" & vbLf &
            "8449 F412 1 0" & vbLf &
            "844A F413 1 0" & vbLf &
            "844B F414 1 0" & vbLf &
            "844C F415 1 0" & vbLf &
            "844D F416 1 0" & vbLf &
            "844E F417 1 0" & vbLf &
            "844F F418 1 0" & vbLf &
            "8450 F419 1 0" & vbLf &
            "8451 F41A 1 0" & vbLf &
            "8452 F41B 1 0" & vbLf &
            "8453 F41C 1 0" & vbLf &
            "8454 F41D 1 0" & vbLf &
            "8455 F41E 1 0" & vbLf &
            "8456 F41F 1 0" & vbLf &
            "8457 F420 1 0" & vbLf &
            "8458 F421 1 0" & vbLf &
            "8459 F422 1 0" & vbLf &
            "845A F423 1 0" & vbLf &
            "845B F424 1 0" & vbLf &
            "845C F425 1 0" & vbLf &
            "845D F426 1 0" & vbLf &
            "845E F427 1 0" & vbLf &
            "845F F428 1 0" & vbLf &
            "8460 F429 1 0" & vbLf &
            "8461 F42A 1 0" & vbLf &
            "8462 F42B 1 0" & vbLf &
            "8463 F42C 1 0" & vbLf &
            "8464 F42D 1 0" & vbLf &
            "8465 F42E 1 0" & vbLf &
            "8466 F42F 1 0" & vbLf &
            "8467 F430 1 0" & vbLf &
            "8468 F431 1 0" & vbLf &
            "8469 F432 1 0" & vbLf &
            "846A F433 1 0" & vbLf &
            "846B F434 1 0" & vbLf &
            "846C F435 1 0" & vbLf &
            "846D F436 1 0" & vbLf &
            "846E F437 1 0" & vbLf &
            "846F F438 1 0" & vbLf &
            "8470 F439 1 0" & vbLf &
            "8471 F43A 1 0" & vbLf &
            "8472 F43B 1 0" & vbLf &
            "8473 F43C 1 0" & vbLf &
            "8474 F43D 1 0" & vbLf &
            "8475 F43E 1 0" & vbLf &
            "8476 F43F 1 0" & vbLf &
            "8477 F440 1 0" & vbLf &
            "8478 F441 1 0" & vbLf &
            "8479 F442 1 0" & vbLf &
            "847A F443 1 0" & vbLf &
            "847B F444 1 0" & vbLf &
            "847C F445 1 0" & vbLf &
            "847D F446 1 0" & vbLf &
            "847E F447 1 0" & vbLf &
            "847F F448 1 0" & vbLf &
            "8480 F449 1 0" & vbLf &
            "8481 F44A 1 0" & vbLf &
            "8482 F44B 1 0" & vbLf &
            "8483 F44C 1 0" & vbLf &
            "8484 F44D 1 0" & vbLf &
            "8485 F44E 1 0" & vbLf &
            "8486 F44F 1 0" & vbLf &
            "8487 F450 1 0" & vbLf &
            "8488 F451 1 0" & vbLf &
            "8489 F452 1 0" & vbLf &
            "848A F453 1 0" & vbLf &
            "848B F454 1 0" & vbLf &
            "848C F455 1 0" & vbLf &
            "848D F456 1 0" & vbLf &
            "848E F457 1 0" & vbLf &
            "848F F458 1 0" & vbLf &
            "8490 F459 1 0" & vbLf &
            "8491 F45A 1 0" & vbLf &
            "8492 F45B 1 0" & vbLf &
            "8493 F45C 1 0" & vbLf &
            "8494 F45D 1 0" & vbLf &
            "8495 F45E 1 0" & vbLf &
            "8496 F45F 1 0" & vbLf &
            "8497 F460 1 0" & vbLf &
            "8498 F461 1 0" & vbLf &
            "8499 F462 1 0" & vbLf &
            "849A F463 1 0" & vbLf &
            "849B F464 1 0" & vbLf &
            "849C F465 1 0" & vbLf &
            "849D F466 1 0" & vbLf &
            "849E F467 1 0" & vbLf &
            "849F F468 1 0" & vbLf &
            "84A0 F469 1 0" & vbLf &
            "84A1 F46A 1 0" & vbLf &
            "84A2 F46B 1 0" & vbLf &
            "84A3 F46C 1 0" & vbLf &
            "84A4 F46D 1 0" & vbLf &
            "84A5 F46E 1 0" & vbLf &
            "84A6 F46F 1 0" & vbLf &
            "84A7 F470 1 0" & vbLf &
            "84A8 F471 1 0" & vbLf &
            "84A9 F472 1 0" & vbLf &
            "84AA F473 1 0" & vbLf &
            "84AB F474 1 0" & vbLf &
            "84AC F475 1 0" & vbLf &
            "84AD F476 1 0" & vbLf &
            "84AE F477 1 0" & vbLf &
            "84AF F478 1 0" & vbLf &
            "84B0 F479 1 0" & vbLf &
            "84B1 F47A 1 0" & vbLf &
            "84B2 F47B 1 0" & vbLf &
            "84B3 F47C 1 0" & vbLf &
            "84B4 F47D 1 0" & vbLf &
            "84B5 F47E 1 0" & vbLf &
            "84B6 F47F 1 0" & vbLf,
            "84B7 F480 1 0" & vbLf &
            "84B8 F481 1 0" & vbLf &
            "84B9 F482 1 0" & vbLf &
            "84BA F483 1 0" & vbLf &
            "84BB F484 1 0" & vbLf &
            "84BC F485 1 0" & vbLf &
            "84BD F486 1 0" & vbLf &
            "84BE F487 1 0" & vbLf &
            "84BF F488 1 0" & vbLf &
            "84C0 F489 1 0" & vbLf &
            "84C1 F48A 1 0" & vbLf &
            "84C2 F48B 1 0" & vbLf &
            "84C3 F48C 1 0" & vbLf &
            "84C4 F48D 1 0" & vbLf &
            "84C5 F48E 1 0" & vbLf &
            "84C6 F48F 1 0" & vbLf &
            "84C7 F490 1 0" & vbLf &
            "84C8 F491 1 0" & vbLf &
            "84C9 F492 1 0" & vbLf &
            "84CA F493 1 0" & vbLf &
            "84CB F494 1 0" & vbLf &
            "84CC F495 1 0" & vbLf &
            "84CD F496 1 0" & vbLf &
            "84CE F497 1 0" & vbLf &
            "84CF F498 1 0" & vbLf &
            "84D0 F499 1 0" & vbLf &
            "84D1 F49A 1 0" & vbLf &
            "84D2 F49B 1 0" & vbLf &
            "84D3 F49C 1 0" & vbLf &
            "84D4 F49D 1 0" & vbLf &
            "84D5 F49E 1 0" & vbLf &
            "84D6 F49F 1 0" & vbLf &
            "84D7 F4A0 1 0" & vbLf &
            "84D8 F4A1 1 0" & vbLf &
            "84D9 F4A2 1 0" & vbLf &
            "84DA F4A3 1 0" & vbLf &
            "84DB F4A4 1 0" & vbLf &
            "84DC F4A5 1 0" & vbLf &
            "84DD F4A6 1 0" & vbLf &
            "84DE F4A7 1 0" & vbLf &
            "84DF F4A8 1 0" & vbLf &
            "84E0 F4A9 1 0" & vbLf &
            "84E1 F4AA 1 0" & vbLf &
            "84E2 F4AB 1 0" & vbLf &
            "84E3 F4AC 1 0" & vbLf &
            "84E4 F4AD 1 0" & vbLf &
            "84E5 F4AE 1 0" & vbLf &
            "84E6 F4AF 1 0" & vbLf &
            "84E7 F4B0 1 0" & vbLf &
            "84E8 F4B1 1 0" & vbLf &
            "84E9 F4B2 1 0" & vbLf &
            "84EA F4B3 1 0" & vbLf &
            "84EB F4B4 1 0" & vbLf &
            "84EC F4B5 1 0" & vbLf &
            "84ED F4B6 1 0" & vbLf &
            "84EE F4B7 1 0" & vbLf &
            "84EF F4B8 1 0" & vbLf &
            "84F0 F4B9 1 0" & vbLf &
            "84F1 F4BA 1 0" & vbLf &
            "84F2 F4BB 1 0" & vbLf &
            "84F3 F4BC 1 0" & vbLf &
            "84F4 F4BD 1 0" & vbLf &
            "84F5 F4BE 1 0" & vbLf &
            "84F6 F4BF 1 0" & vbLf &
            "84F7 F4C0 1 0" & vbLf &
            "84F8 F4C1 1 0" & vbLf &
            "84F9 F4C2 1 0" & vbLf &
            "84FA F4C3 1 0" & vbLf &
            "84FB F4C4 1 0" & vbLf &
            "84FC F4C5 1 0" & vbLf &
            "84FD F4C6 1 0" & vbLf &
            "84FE F4C7 1 0" & vbLf &
            "8541 F4C8 1 0" & vbLf &
            "8542 F4C9 1 0" & vbLf &
            "8543 F4CA 1 0" & vbLf &
            "8544 F4CB 1 0" & vbLf &
            "8545 F4CC 1 0" & vbLf &
            "8546 F4CD 1 0" & vbLf &
            "8547 F4CE 1 0" & vbLf &
            "8548 F4CF 1 0" & vbLf &
            "8549 F4D0 1 0" & vbLf &
            "854A F4D1 1 0" & vbLf &
            "854B F4D2 1 0" & vbLf &
            "854C F4D3 1 0" & vbLf &
            "854D F4D4 1 0" & vbLf &
            "854E F4D5 1 0" & vbLf &
            "854F F4D6 1 0" & vbLf &
            "8550 F4D7 1 0" & vbLf &
            "8551 F4D8 1 0" & vbLf &
            "8552 F4D9 1 0" & vbLf &
            "8553 F4DA 1 0" & vbLf &
            "8554 F4DB 1 0" & vbLf &
            "8555 F4DC 1 0" & vbLf &
            "8556 F4DD 1 0" & vbLf &
            "8557 F4DE 1 0" & vbLf &
            "8558 F4DF 1 0" & vbLf &
            "8559 F4E0 1 0" & vbLf &
            "855A F4E1 1 0" & vbLf &
            "855B F4E2 1 0" & vbLf &
            "855C F4E3 1 0" & vbLf &
            "855D F4E4 1 0" & vbLf &
            "855E F4E5 1 0" & vbLf &
            "855F F4E6 1 0" & vbLf &
            "8560 F4E7 1 0" & vbLf &
            "8561 F4E8 1 0" & vbLf &
            "8562 F4E9 1 0" & vbLf &
            "8563 F4EA 1 0" & vbLf &
            "8564 F4EB 1 0" & vbLf &
            "8565 F4EC 1 0" & vbLf &
            "8566 F4ED 1 0" & vbLf &
            "8567 F4EE 1 0" & vbLf &
            "8568 F4EF 1 0" & vbLf &
            "8569 F4F0 1 0" & vbLf &
            "856A F4F1 1 0" & vbLf &
            "856B F4F2 1 0" & vbLf &
            "856C F4F3 1 0" & vbLf &
            "856D F4F4 1 0" & vbLf &
            "856E F4F5 1 0" & vbLf &
            "856F F4F6 1 0" & vbLf &
            "8570 F4F7 1 0" & vbLf &
            "8571 F4F8 1 0" & vbLf &
            "8572 F4F9 1 0" & vbLf &
            "8573 F4FA 1 0" & vbLf &
            "8574 F4FB 1 0" & vbLf &
            "8575 F4FC 1 0" & vbLf &
            "8576 F4FD 1 0" & vbLf &
            "8577 F4FE 1 0" & vbLf &
            "8578 F4FF 1 0" & vbLf &
            "8579 F500 1 0" & vbLf &
            "857A F501 1 0" & vbLf &
            "857B F502 1 0" & vbLf &
            "857C F503 1 0" & vbLf &
            "857D F504 1 0" & vbLf &
            "857E F505 1 0" & vbLf &
            "857F F506 1 0" & vbLf &
            "8580 F507 1 0" & vbLf &
            "8581 F508 1 0" & vbLf &
            "8582 F509 1 0" & vbLf &
            "8583 F50A 1 0" & vbLf &
            "8584 F50B 1 0" & vbLf &
            "8585 F50C 1 0" & vbLf &
            "8586 F50D 1 0" & vbLf &
            "8587 F50E 1 0" & vbLf &
            "8588 F50F 1 0" & vbLf &
            "8589 F510 1 0" & vbLf &
            "858A F511 1 0" & vbLf &
            "858B F512 1 0" & vbLf &
            "858C F513 1 0" & vbLf &
            "858D F514 1 0" & vbLf &
            "858E F515 1 0" & vbLf &
            "858F F516 1 0" & vbLf &
            "8590 F517 1 0" & vbLf &
            "8591 F518 1 0" & vbLf &
            "8592 F519 1 0" & vbLf &
            "8593 F51A 1 0" & vbLf &
            "8594 F51B 1 0" & vbLf &
            "8595 F51C 1 0" & vbLf &
            "8596 F51D 1 0" & vbLf &
            "8597 F51E 1 0" & vbLf &
            "8598 F51F 1 0" & vbLf &
            "8599 F520 1 0" & vbLf &
            "859A F521 1 0" & vbLf &
            "859B F522 1 0" & vbLf &
            "859C F523 1 0" & vbLf &
            "859D F524 1 0" & vbLf &
            "859E F525 1 0" & vbLf &
            "859F F526 1 0" & vbLf &
            "85A0 F527 1 0" & vbLf &
            "85A1 F528 1 0" & vbLf &
            "85A2 F529 1 0" & vbLf &
            "85A3 F52A 1 0" & vbLf &
            "85A4 F52B 1 0" & vbLf &
            "85A5 F52C 1 0" & vbLf &
            "85A6 F52D 1 0" & vbLf &
            "85A7 F52E 1 0" & vbLf &
            "85A8 F52F 1 0" & vbLf &
            "85A9 F530 1 0" & vbLf &
            "85AA F531 1 0" & vbLf &
            "85AB F532 1 0" & vbLf &
            "85AC F533 1 0" & vbLf &
            "85AD F534 1 0" & vbLf &
            "85AE F535 1 0" & vbLf &
            "85AF F536 1 0" & vbLf &
            "85B0 F537 1 0" & vbLf &
            "85B1 F538 1 0" & vbLf &
            "85B2 F539 1 0" & vbLf &
            "85B3 F53A 1 0" & vbLf &
            "85B4 F53B 1 0" & vbLf &
            "85B5 F53C 1 0" & vbLf &
            "85B6 F53D 1 0" & vbLf &
            "85B7 F53E 1 0" & vbLf &
            "85B8 F53F 1 0" & vbLf &
            "85B9 F540 1 0" & vbLf &
            "85BA F541 1 0" & vbLf &
            "85BB F542 1 0" & vbLf &
            "85BC F543 1 0" & vbLf &
            "85BD F544 1 0" & vbLf &
            "85BE F545 1 0" & vbLf &
            "85BF F546 1 0" & vbLf &
            "85C0 F547 1 0" & vbLf &
            "85C1 F548 1 0" & vbLf &
            "85C2 F549 1 0" & vbLf &
            "85C3 F54A 1 0" & vbLf &
            "85C4 F54B 1 0" & vbLf &
            "85C5 F54C 1 0" & vbLf &
            "85C6 F54D 1 0" & vbLf &
            "85C7 F54E 1 0" & vbLf &
            "85C8 F54F 1 0" & vbLf &
            "85C9 F550 1 0" & vbLf &
            "85CA F551 1 0" & vbLf &
            "85CB F552 1 0" & vbLf &
            "85CC F553 1 0" & vbLf &
            "85CD F554 1 0" & vbLf &
            "85CE F555 1 0" & vbLf &
            "85CF F556 1 0" & vbLf,
            "85D0 F557 1 0" & vbLf &
            "85D1 F558 1 0" & vbLf &
            "85D2 F559 1 0" & vbLf &
            "85D3 F55A 1 0" & vbLf &
            "85D4 F55B 1 0" & vbLf &
            "85D5 F55C 1 0" & vbLf &
            "85D6 F55D 1 0" & vbLf &
            "85D7 F55E 1 0" & vbLf &
            "85D8 F55F 1 0" & vbLf &
            "85D9 F560 1 0" & vbLf &
            "85DA F561 1 0" & vbLf &
            "85DB F562 1 0" & vbLf &
            "85DC F563 1 0" & vbLf &
            "85DD F564 1 0" & vbLf &
            "85DE F565 1 0" & vbLf &
            "85DF F566 1 0" & vbLf &
            "85E0 F567 1 0" & vbLf &
            "85E1 F568 1 0" & vbLf &
            "85E2 F569 1 0" & vbLf &
            "85E3 F56A 1 0" & vbLf &
            "85E4 F56B 1 0" & vbLf &
            "85E5 F56C 1 0" & vbLf &
            "85E6 F56D 1 0" & vbLf &
            "85E7 F56E 1 0" & vbLf &
            "85E8 F56F 1 0" & vbLf &
            "85E9 F570 1 0" & vbLf &
            "85EA F571 1 0" & vbLf &
            "85EB F572 1 0" & vbLf &
            "85EC F573 1 0" & vbLf &
            "85ED F574 1 0" & vbLf &
            "85EE F575 1 0" & vbLf &
            "85EF F576 1 0" & vbLf &
            "85F0 F577 1 0" & vbLf &
            "85F1 F578 1 0" & vbLf &
            "85F2 F579 1 0" & vbLf &
            "85F3 F57A 1 0" & vbLf &
            "85F4 F57B 1 0" & vbLf &
            "85F5 F57C 1 0" & vbLf &
            "85F6 F57D 1 0" & vbLf &
            "85F7 F57E 1 0" & vbLf &
            "85F8 F57F 1 0" & vbLf &
            "85F9 F580 1 0" & vbLf &
            "85FA F581 1 0" & vbLf &
            "85FB F582 1 0" & vbLf &
            "85FC F583 1 0" & vbLf &
            "85FD F584 1 0" & vbLf &
            "85FE F585 1 0" & vbLf &
            "8641 F586 1 0" & vbLf &
            "8642 F587 1 0" & vbLf &
            "8643 F588 1 0" & vbLf &
            "8644 F589 1 0" & vbLf &
            "8645 F58A 1 0" & vbLf &
            "8646 F58B 1 0" & vbLf &
            "8647 F58C 1 0" & vbLf &
            "8648 F58D 1 0" & vbLf &
            "8649 F58E 1 0" & vbLf &
            "864A F58F 1 0" & vbLf &
            "864B F590 1 0" & vbLf &
            "864C F591 1 0" & vbLf &
            "864D F592 1 0" & vbLf &
            "864E F593 1 0" & vbLf &
            "864F F594 1 0" & vbLf &
            "8650 F595 1 0" & vbLf &
            "8651 F596 1 0" & vbLf &
            "8652 F597 1 0" & vbLf &
            "8653 F598 1 0" & vbLf &
            "8654 F599 1 0" & vbLf &
            "8655 F59A 1 0" & vbLf &
            "8656 F59B 1 0" & vbLf &
            "8657 F59C 1 0" & vbLf &
            "8658 F59D 1 0" & vbLf &
            "8659 F59E 1 0" & vbLf &
            "865A F59F 1 0" & vbLf &
            "865B F5A0 1 0" & vbLf &
            "865C F5A1 1 0" & vbLf &
            "865D F5A2 1 0" & vbLf &
            "865E F5A3 1 0" & vbLf &
            "865F F5A4 1 0" & vbLf &
            "8660 F5A5 1 0" & vbLf &
            "8661 F5A6 1 0" & vbLf &
            "8662 F5A7 1 0" & vbLf &
            "8663 F5A8 1 0" & vbLf &
            "8664 F5A9 1 0" & vbLf &
            "8665 F5AA 1 0" & vbLf &
            "8666 F5AB 1 0" & vbLf &
            "8667 F5AC 1 0" & vbLf &
            "8668 F5AD 1 0" & vbLf &
            "8669 F5AE 1 0" & vbLf &
            "866A F5AF 1 0" & vbLf &
            "866B F5B0 1 0" & vbLf &
            "866C F5B1 1 0" & vbLf &
            "866D F5B2 1 0" & vbLf &
            "866E F5B3 1 0" & vbLf &
            "866F F5B4 1 0" & vbLf &
            "8670 F5B5 1 0" & vbLf &
            "8671 F5B6 1 0" & vbLf &
            "8672 F5B7 1 0" & vbLf &
            "8673 F5B8 1 0" & vbLf &
            "8674 F5B9 1 0" & vbLf &
            "8675 F5BA 1 0" & vbLf &
            "8676 F5BB 1 0" & vbLf &
            "8677 F5BC 1 0" & vbLf &
            "8678 F5BD 1 0" & vbLf &
            "8679 F5BE 1 0" & vbLf &
            "867A F5BF 1 0" & vbLf &
            "867B F5C0 1 0" & vbLf &
            "867C F5C1 1 0" & vbLf &
            "867D F5C2 1 0" & vbLf &
            "867E F5C3 1 0" & vbLf &
            "867F F5C4 1 0" & vbLf &
            "8680 F5C5 1 0" & vbLf &
            "8681 F5C6 1 0" & vbLf &
            "8682 F5C7 1 0" & vbLf &
            "8683 F5C8 1 0" & vbLf &
            "8684 F5C9 1 0" & vbLf &
            "8685 F5CA 1 0" & vbLf &
            "8686 F5CB 1 0" & vbLf &
            "8687 F5CC 1 0" & vbLf &
            "8688 F5CD 1 0" & vbLf &
            "8689 F5CE 1 0" & vbLf &
            "868A F5CF 1 0" & vbLf &
            "868B F5D0 1 0" & vbLf &
            "868C F5D1 1 0" & vbLf &
            "868D F5D2 1 0" & vbLf &
            "868E F5D3 1 0" & vbLf &
            "868F F5D4 1 0" & vbLf &
            "8690 F5D5 1 0" & vbLf &
            "8691 F5D6 1 0" & vbLf &
            "8692 F5D7 1 0" & vbLf &
            "8693 F5D8 1 0" & vbLf &
            "8694 F5D9 1 0" & vbLf &
            "8695 F5DA 1 0" & vbLf &
            "8696 F5DB 1 0" & vbLf &
            "8697 F5DC 1 0" & vbLf &
            "8698 F5DD 1 0" & vbLf &
            "8699 F5DE 1 0" & vbLf &
            "869A F5DF 1 0" & vbLf &
            "869B F5E0 1 0" & vbLf &
            "869C F5E1 1 0" & vbLf &
            "869D F5E2 1 0" & vbLf &
            "869E F5E3 1 0" & vbLf &
            "869F F5E4 1 0" & vbLf &
            "86A0 F5E5 1 0" & vbLf &
            "86A1 F5E6 1 0" & vbLf &
            "86A2 F5E7 1 0" & vbLf &
            "86A3 F5E8 1 0" & vbLf &
            "86A4 F5E9 1 0" & vbLf &
            "86A5 F5EA 1 0" & vbLf &
            "86A6 F5EB 1 0" & vbLf &
            "86A7 F5EC 1 0" & vbLf &
            "86A8 F5ED 1 0" & vbLf &
            "86A9 F5EE 1 0" & vbLf &
            "86AA F5EF 1 0" & vbLf &
            "86AB F5F0 1 0" & vbLf &
            "86AC F5F1 1 0" & vbLf &
            "86AD F5F2 1 0" & vbLf &
            "86AE F5F3 1 0" & vbLf &
            "86AF F5F4 1 0" & vbLf &
            "86B0 F5F5 1 0" & vbLf &
            "86B1 F5F6 1 0" & vbLf &
            "86B2 F5F7 1 0" & vbLf &
            "86B3 F5F8 1 0" & vbLf &
            "86B4 F5F9 1 0" & vbLf &
            "86B5 F5FA 1 0" & vbLf &
            "86B6 F5FB 1 0" & vbLf &
            "86B7 F5FC 1 0" & vbLf &
            "86B8 F5FD 1 0" & vbLf &
            "86B9 F5FE 1 0" & vbLf &
            "86BA F5FF 1 0" & vbLf &
            "86BB F600 1 0" & vbLf &
            "86BC F601 1 0" & vbLf &
            "86BD F602 1 0" & vbLf &
            "86BE F603 1 0" & vbLf &
            "86BF F604 1 0" & vbLf &
            "86C0 F605 1 0" & vbLf &
            "86C1 F606 1 0" & vbLf &
            "86C2 F607 1 0" & vbLf &
            "86C3 F608 1 0" & vbLf &
            "86C4 F609 1 0" & vbLf &
            "86C5 F60A 1 0" & vbLf &
            "86C6 F60B 1 0" & vbLf &
            "86C7 F60C 1 0" & vbLf &
            "86C8 F60D 1 0" & vbLf &
            "86C9 F60E 1 0" & vbLf &
            "86CA F60F 1 0" & vbLf &
            "86CB F610 1 0" & vbLf &
            "86CC F611 1 0" & vbLf &
            "86CD F612 1 0" & vbLf &
            "86CE F613 1 0" & vbLf &
            "86CF F614 1 0" & vbLf &
            "86D0 F615 1 0" & vbLf &
            "86D1 F616 1 0" & vbLf &
            "86D2 F617 1 0" & vbLf &
            "86D3 F618 1 0" & vbLf &
            "86D4 F619 1 0" & vbLf &
            "86D5 F61A 1 0" & vbLf &
            "86D6 F61B 1 0" & vbLf &
            "86D7 F61C 1 0" & vbLf &
            "86D8 F61D 1 0" & vbLf &
            "86D9 F61E 1 0" & vbLf &
            "86DA F61F 1 0" & vbLf &
            "86DB F620 1 0" & vbLf &
            "86DC F621 1 0" & vbLf &
            "86DD F622 1 0" & vbLf &
            "86DE F623 1 0" & vbLf &
            "86DF F624 1 0" & vbLf &
            "86E0 F625 1 0" & vbLf &
            "86E1 F626 1 0" & vbLf &
            "86E2 F627 1 0" & vbLf &
            "86E3 F628 1 0" & vbLf &
            "86E4 F629 1 0" & vbLf &
            "86E5 F62A 1 0" & vbLf &
            "86E6 F62B 1 0" & vbLf &
            "86E7 F62C 1 0" & vbLf &
            "86E8 F62D 1 0" & vbLf,
            "86E9 F62E 1 0" & vbLf &
            "86EA F62F 1 0" & vbLf &
            "86EB F630 1 0" & vbLf &
            "86EC F631 1 0" & vbLf &
            "86ED F632 1 0" & vbLf &
            "86EE F633 1 0" & vbLf &
            "86EF F634 1 0" & vbLf &
            "86F0 F635 1 0" & vbLf &
            "86F1 F636 1 0" & vbLf &
            "86F2 F637 1 0" & vbLf &
            "86F3 F638 1 0" & vbLf &
            "86F4 F639 1 0" & vbLf &
            "86F5 F63A 1 0" & vbLf &
            "86F6 F63B 1 0" & vbLf &
            "86F7 F63C 1 0" & vbLf &
            "86F8 F63D 1 0" & vbLf &
            "86F9 F63E 1 0" & vbLf &
            "86FA F63F 1 0" & vbLf &
            "86FB F640 1 0" & vbLf &
            "86FC F641 1 0" & vbLf &
            "86FD F642 1 0" & vbLf &
            "86FE F643 1 0" & vbLf &
            "8741 F644 1 0" & vbLf &
            "8742 F645 1 0" & vbLf &
            "8743 F646 1 0" & vbLf &
            "8744 F647 1 0" & vbLf &
            "8745 F648 1 0" & vbLf &
            "8746 F649 1 0" & vbLf &
            "8747 F64A 1 0" & vbLf &
            "8748 F64B 1 0" & vbLf &
            "8749 F64C 1 0" & vbLf &
            "874A F64D 1 0" & vbLf &
            "874B F64E 1 0" & vbLf &
            "874C F64F 1 0" & vbLf &
            "874D F650 1 0" & vbLf &
            "874E F651 1 0" & vbLf &
            "874F F652 1 0" & vbLf &
            "8750 F653 1 0" & vbLf &
            "8751 F654 1 0" & vbLf &
            "8752 F655 1 0" & vbLf &
            "8753 F656 1 0" & vbLf &
            "8754 F657 1 0" & vbLf &
            "8755 F658 1 0" & vbLf &
            "8756 F659 1 0" & vbLf &
            "8757 F65A 1 0" & vbLf &
            "8758 F65B 1 0" & vbLf &
            "8759 F65C 1 0" & vbLf &
            "875A F65D 1 0" & vbLf &
            "875B F65E 1 0" & vbLf &
            "875C F65F 1 0" & vbLf &
            "875D F660 1 0" & vbLf &
            "875E F661 1 0" & vbLf &
            "875F F662 1 0" & vbLf &
            "8760 F663 1 0" & vbLf &
            "8761 F664 1 0" & vbLf &
            "8762 F665 1 0" & vbLf &
            "8763 F666 1 0" & vbLf &
            "8764 F667 1 0" & vbLf &
            "8765 F668 1 0" & vbLf &
            "8766 F669 1 0" & vbLf &
            "8767 F66A 1 0" & vbLf &
            "8768 F66B 1 0" & vbLf &
            "8769 F66C 1 0" & vbLf &
            "876A F66D 1 0" & vbLf &
            "876B F66E 1 0" & vbLf &
            "876C F66F 1 0" & vbLf &
            "876D F670 1 0" & vbLf &
            "876E F671 1 0" & vbLf &
            "876F F672 1 0" & vbLf &
            "8770 F673 1 0" & vbLf &
            "8771 F674 1 0" & vbLf &
            "8772 F675 1 0" & vbLf &
            "8773 F676 1 0" & vbLf &
            "8774 F677 1 0" & vbLf &
            "8775 F678 1 0" & vbLf &
            "8776 F679 1 0" & vbLf &
            "8777 F67A 1 0" & vbLf &
            "8778 F67B 1 0" & vbLf &
            "8779 F67C 1 0" & vbLf &
            "877A F67D 1 0" & vbLf &
            "877B F67E 1 0" & vbLf &
            "877C F67F 1 0" & vbLf &
            "877D F680 1 0" & vbLf &
            "877E F681 1 0" & vbLf &
            "877F F682 1 0" & vbLf &
            "8780 F683 1 0" & vbLf &
            "8781 F684 1 0" & vbLf &
            "8782 F685 1 0" & vbLf &
            "8783 F686 1 0" & vbLf &
            "8784 F687 1 0" & vbLf &
            "8785 F688 1 0" & vbLf &
            "8786 F689 1 0" & vbLf &
            "8787 F68A 1 0" & vbLf &
            "8788 F68B 1 0" & vbLf &
            "8789 F68C 1 0" & vbLf &
            "878A F68D 1 0" & vbLf &
            "878B F68E 1 0" & vbLf &
            "878C F68F 1 0" & vbLf &
            "878D F690 1 0" & vbLf &
            "878E F691 1 0" & vbLf &
            "878F F692 1 0" & vbLf &
            "8790 F693 1 0" & vbLf &
            "8791 F694 1 0" & vbLf &
            "8792 F695 1 0" & vbLf &
            "8793 F696 1 0" & vbLf &
            "8794 F697 1 0" & vbLf &
            "8795 F698 1 0" & vbLf &
            "8796 F699 1 0" & vbLf &
            "8797 F69A 1 0" & vbLf &
            "8798 F69B 1 0" & vbLf &
            "8799 F69C 1 0" & vbLf &
            "879A F69D 1 0" & vbLf &
            "879B F69E 1 0" & vbLf &
            "879C F69F 1 0" & vbLf &
            "879D F6A0 1 0" & vbLf &
            "879E F6A1 1 0" & vbLf &
            "879F F6A2 1 0" & vbLf &
            "87A0 F6A3 1 0" & vbLf &
            "87A1 F6A4 1 0" & vbLf &
            "87A2 F6A5 1 0" & vbLf &
            "87A3 F6A6 1 0" & vbLf &
            "87A4 F6A7 1 0" & vbLf &
            "87A5 F6A8 1 0" & vbLf &
            "87A6 F6A9 1 0" & vbLf &
            "87A7 F6AA 1 0" & vbLf &
            "87A8 F6AB 1 0" & vbLf &
            "87A9 F6AC 1 0" & vbLf &
            "87AA F6AD 1 0" & vbLf &
            "87AB F6AE 1 0" & vbLf &
            "87AC F6AF 1 0" & vbLf &
            "87AD F6B0 1 0" & vbLf &
            "87AE F6B1 1 0" & vbLf &
            "87AF F6B2 1 0" & vbLf &
            "87B0 F6B3 1 0" & vbLf &
            "87B1 F6B4 1 0" & vbLf &
            "87B2 F6B5 1 0" & vbLf &
            "87B3 F6B6 1 0" & vbLf &
            "87B4 F6B7 1 0" & vbLf &
            "87B5 F6B8 1 0" & vbLf &
            "87B6 F6B9 1 0" & vbLf &
            "87B7 F6BA 1 0" & vbLf &
            "87B8 F6BB 1 0" & vbLf &
            "87B9 F6BC 1 0" & vbLf &
            "87BA F6BD 1 0" & vbLf &
            "87BB F6BE 1 0" & vbLf &
            "87BC F6BF 1 0" & vbLf &
            "87BD F6C0 1 0" & vbLf &
            "87BE F6C1 1 0" & vbLf &
            "87BF F6C2 1 0" & vbLf &
            "87C0 F6C3 1 0" & vbLf &
            "87C1 F6C4 1 0" & vbLf &
            "87C2 F6C5 1 0" & vbLf &
            "87C3 F6C6 1 0" & vbLf &
            "87C4 F6C7 1 0" & vbLf &
            "87C5 F6C8 1 0" & vbLf &
            "87C6 F6C9 1 0" & vbLf &
            "87C7 F6CA 1 0" & vbLf &
            "87C8 F6CB 1 0" & vbLf &
            "87C9 F6CC 1 0" & vbLf &
            "87CA F6CD 1 0" & vbLf &
            "87CB F6CE 1 0" & vbLf &
            "87CC F6CF 1 0" & vbLf &
            "87CD F6D0 1 0" & vbLf &
            "87CE F6D1 1 0" & vbLf &
            "87CF F6D2 1 0" & vbLf &
            "87D0 F6D3 1 0" & vbLf &
            "87D1 F6D4 1 0" & vbLf &
            "87D2 F6D5 1 0" & vbLf &
            "87D3 F6D6 1 0" & vbLf &
            "87D4 F6D7 1 0" & vbLf &
            "87D5 F6D8 1 0" & vbLf &
            "87D6 F6D9 1 0" & vbLf &
            "87D7 F6DA 1 0" & vbLf &
            "87D8 F6DB 1 0" & vbLf &
            "87D9 F6DC 1 0" & vbLf &
            "87DA F6DD 1 0" & vbLf &
            "87DB F6DE 1 0" & vbLf &
            "87DC F6DF 1 0" & vbLf &
            "87DD F6E0 1 0" & vbLf &
            "87DE F6E1 1 0" & vbLf &
            "87DF F6E2 1 0" & vbLf &
            "87E0 F6E3 1 0" & vbLf &
            "87E1 F6E4 1 0" & vbLf &
            "87E2 F6E5 1 0" & vbLf &
            "87E3 F6E6 1 0" & vbLf &
            "87E4 F6E7 1 0" & vbLf &
            "87E5 F6E8 1 0" & vbLf &
            "87E6 F6E9 1 0" & vbLf &
            "87E7 F6EA 1 0" & vbLf &
            "87E8 F6EB 1 0" & vbLf &
            "87E9 F6EC 1 0" & vbLf &
            "87EA F6ED 1 0" & vbLf &
            "87EB F6EE 1 0" & vbLf &
            "87EC F6EF 1 0" & vbLf &
            "87ED F6F0 1 0" & vbLf &
            "87EE F6F1 1 0" & vbLf &
            "87EF F6F2 1 0" & vbLf &
            "87F0 F6F3 1 0" & vbLf &
            "87F1 F6F4 1 0" & vbLf &
            "87F2 F6F5 1 0" & vbLf &
            "87F3 F6F6 1 0" & vbLf &
            "87F4 F6F7 1 0" & vbLf &
            "87F5 F6F8 1 0" & vbLf &
            "87F6 F6F9 1 0" & vbLf &
            "87F7 F6FA 1 0" & vbLf &
            "87F8 F6FB 1 0" & vbLf &
            "87F9 F6FC 1 0" & vbLf &
            "87FA F6FD 1 0" & vbLf &
            "87FB F6FE 1 0" & vbLf &
            "87FC F6FF 1 0" & vbLf &
            "87FD F700 1 0" & vbLf &
            "87FE F701 1 0" & vbLf &
            "8841 F702 1 0" & vbLf &
            "8842 F703 1 0" & vbLf &
            "8843 F704 1 0" & vbLf,
            "8844 F705 1 0" & vbLf &
            "8845 F706 1 0" & vbLf &
            "8846 F707 1 0" & vbLf &
            "8847 F708 1 0" & vbLf &
            "8848 F709 1 0" & vbLf &
            "8849 F70A 1 0" & vbLf &
            "884A F70B 1 0" & vbLf &
            "884B F70C 1 0" & vbLf &
            "884C F70D 1 0" & vbLf &
            "884D F70E 1 0" & vbLf &
            "884E F70F 1 0" & vbLf &
            "884F F710 1 0" & vbLf &
            "8850 F711 1 0" & vbLf &
            "8851 F712 1 0" & vbLf &
            "8852 F713 1 0" & vbLf &
            "8853 F714 1 0" & vbLf &
            "8854 F715 1 0" & vbLf &
            "8855 F716 1 0" & vbLf &
            "8856 F717 1 0" & vbLf &
            "8857 F718 1 0" & vbLf &
            "8858 F719 1 0" & vbLf &
            "8859 F71A 1 0" & vbLf &
            "885A F71B 1 0" & vbLf &
            "885B F71C 1 0" & vbLf &
            "885C F71D 1 0" & vbLf &
            "885D F71E 1 0" & vbLf &
            "885E F71F 1 0" & vbLf &
            "885F F720 1 0" & vbLf &
            "8860 F721 1 0" & vbLf &
            "8861 F722 1 0" & vbLf &
            "8862 F723 1 0" & vbLf &
            "8863 F724 1 0" & vbLf &
            "8864 F725 1 0" & vbLf &
            "8865 F726 1 0" & vbLf &
            "8866 F727 1 0" & vbLf &
            "8867 F728 1 0" & vbLf &
            "8868 F729 1 0" & vbLf &
            "8869 F72A 1 0" & vbLf &
            "886A F72B 1 0" & vbLf &
            "886B F72C 1 0" & vbLf &
            "886C F72D 1 0" & vbLf &
            "886D F72E 1 0" & vbLf &
            "886E F72F 1 0" & vbLf &
            "886F F730 1 0" & vbLf &
            "8870 F731 1 0" & vbLf &
            "8871 F732 1 0" & vbLf &
            "8872 F733 1 0" & vbLf &
            "8873 F734 1 0" & vbLf &
            "8874 F735 1 0" & vbLf &
            "8875 F736 1 0" & vbLf &
            "8876 F737 1 0" & vbLf &
            "8877 F738 1 0" & vbLf &
            "8878 F739 1 0" & vbLf &
            "8879 F73A 1 0" & vbLf &
            "887A F73B 1 0" & vbLf &
            "887B F73C 1 0" & vbLf &
            "887C F73D 1 0" & vbLf &
            "887D F73E 1 0" & vbLf &
            "887E F73F 1 0" & vbLf &
            "887F F740 1 0" & vbLf &
            "8880 F741 1 0" & vbLf &
            "8881 F742 1 0" & vbLf &
            "8882 F743 1 0" & vbLf &
            "8883 F744 1 0" & vbLf &
            "8884 F745 1 0" & vbLf &
            "8885 F746 1 0" & vbLf &
            "8886 F747 1 0" & vbLf &
            "8887 F748 1 0" & vbLf &
            "8888 F749 1 0" & vbLf &
            "8889 F74A 1 0" & vbLf &
            "888A F74B 1 0" & vbLf &
            "888B F74C 1 0" & vbLf &
            "888C F74D 1 0" & vbLf &
            "888D F74E 1 0" & vbLf &
            "888E F74F 1 0" & vbLf &
            "888F F750 1 0" & vbLf &
            "8890 F751 1 0" & vbLf &
            "8891 F752 1 0" & vbLf &
            "8892 F753 1 0" & vbLf &
            "8893 F754 1 0" & vbLf &
            "8894 F755 1 0" & vbLf &
            "8895 F756 1 0" & vbLf &
            "8896 F757 1 0" & vbLf &
            "8897 F758 1 0" & vbLf &
            "8898 F759 1 0" & vbLf &
            "8899 F75A 1 0" & vbLf &
            "889A F75B 1 0" & vbLf &
            "889B F75C 1 0" & vbLf &
            "889C F75D 1 0" & vbLf &
            "889D F75E 1 0" & vbLf &
            "889E F75F 1 0" & vbLf &
            "889F F760 1 0" & vbLf &
            "88A0 F761 1 0" & vbLf &
            "88A1 F762 1 0" & vbLf &
            "88A2 F763 1 0" & vbLf &
            "88A3 F764 1 0" & vbLf &
            "88A4 F765 1 0" & vbLf &
            "88A5 F766 1 0" & vbLf &
            "88A6 F767 1 0" & vbLf &
            "88A7 F768 1 0" & vbLf &
            "88A8 F769 1 0" & vbLf &
            "88A9 F76A 1 0" & vbLf &
            "88AA F76B 1 0" & vbLf &
            "88AB F76C 1 0" & vbLf &
            "88AC F76D 1 0" & vbLf &
            "88AD F76E 1 0" & vbLf &
            "88AE F76F 1 0" & vbLf &
            "88AF F770 1 0" & vbLf &
            "88B0 F771 1 0" & vbLf &
            "88B1 F772 1 0" & vbLf &
            "88B2 F773 1 0" & vbLf &
            "88B3 F774 1 0" & vbLf &
            "88B4 F775 1 0" & vbLf &
            "88B5 F776 1 0" & vbLf &
            "88B6 F777 1 0" & vbLf &
            "88B7 F778 1 0" & vbLf &
            "88B8 F779 1 0" & vbLf &
            "88B9 F77A 1 0" & vbLf &
            "88BA F77B 1 0" & vbLf &
            "88BB F77C 1 0" & vbLf &
            "88BC F77D 1 0" & vbLf &
            "88BD F77E 1 0" & vbLf &
            "88BE F77F 1 0" & vbLf &
            "88BF F780 1 0" & vbLf &
            "88C0 F781 1 0" & vbLf &
            "88C1 F782 1 0" & vbLf &
            "88C2 F783 1 0" & vbLf &
            "88C3 F784 1 0" & vbLf &
            "88C4 F785 1 0" & vbLf &
            "88C5 F786 1 0" & vbLf &
            "88C6 F787 1 0" & vbLf &
            "88C7 F788 1 0" & vbLf &
            "88C8 F789 1 0" & vbLf &
            "88C9 F78A 1 0" & vbLf &
            "88CA F78B 1 0" & vbLf &
            "88CB F78C 1 0" & vbLf &
            "88CC F78D 1 0" & vbLf &
            "88CD F78E 1 0" & vbLf &
            "88CE F78F 1 0" & vbLf &
            "88CF F790 1 0" & vbLf &
            "88D0 F791 1 0" & vbLf &
            "88D1 F792 1 0" & vbLf &
            "88D2 F793 1 0" & vbLf &
            "88D3 F794 1 0" & vbLf &
            "88D4 F795 1 0" & vbLf &
            "88D5 F796 1 0" & vbLf &
            "88D6 F797 1 0" & vbLf &
            "88D7 F798 1 0" & vbLf &
            "88D8 F799 1 0" & vbLf &
            "88D9 F79A 1 0" & vbLf &
            "88DA F79B 1 0" & vbLf &
            "88DB F79C 1 0" & vbLf &
            "88DC F79D 1 0" & vbLf &
            "88DD F79E 1 0" & vbLf &
            "88DE F79F 1 0" & vbLf &
            "88DF F7A0 1 0" & vbLf &
            "88E0 F7A1 1 0" & vbLf &
            "88E1 F7A2 1 0" & vbLf &
            "88E2 F7A3 1 0" & vbLf &
            "88E3 F7A4 1 0" & vbLf &
            "88E4 F7A5 1 0" & vbLf &
            "88E5 F7A6 1 0" & vbLf &
            "88E6 F7A7 1 0" & vbLf &
            "88E7 F7A8 1 0" & vbLf &
            "88E8 F7A9 1 0" & vbLf &
            "88E9 F7AA 1 0" & vbLf &
            "88EA F7AB 1 0" & vbLf &
            "88EB F7AC 1 0" & vbLf &
            "88EC F7AD 1 0" & vbLf &
            "88ED F7AE 1 0" & vbLf &
            "88EE F7AF 1 0" & vbLf &
            "88EF F7B0 1 0" & vbLf &
            "88F0 F7B1 1 0" & vbLf &
            "88F1 F7B2 1 0" & vbLf &
            "88F2 F7B3 1 0" & vbLf &
            "88F3 F7B4 1 0" & vbLf &
            "88F4 F7B5 1 0" & vbLf &
            "88F5 F7B6 1 0" & vbLf &
            "88F6 F7B7 1 0" & vbLf &
            "88F7 F7B8 1 0" & vbLf &
            "88F8 F7B9 1 0" & vbLf &
            "88F9 F7BA 1 0" & vbLf &
            "88FA F7BB 1 0" & vbLf &
            "88FB F7BC 1 0" & vbLf &
            "88FC F7BD 1 0" & vbLf &
            "88FD F7BE 1 0" & vbLf &
            "88FE F7BF 1 0" & vbLf &
            "8941 F7C0 1 0" & vbLf &
            "8942 F7C1 1 0" & vbLf &
            "8943 F7C2 1 0" & vbLf &
            "8944 F7C3 1 0" & vbLf &
            "8945 F7C4 1 0" & vbLf &
            "8946 F7C5 1 0" & vbLf &
            "8947 F7C6 1 0" & vbLf &
            "8948 F7C7 1 0" & vbLf &
            "8949 F7C8 1 0" & vbLf &
            "894A F7C9 1 0" & vbLf &
            "894B F7CA 1 0" & vbLf &
            "894C F7CB 1 0" & vbLf &
            "894D F7CC 1 0" & vbLf &
            "894E F7CD 1 0" & vbLf &
            "894F F7CE 1 0" & vbLf &
            "8950 F7CF 1 0" & vbLf &
            "8951 F7D0 1 0" & vbLf &
            "8952 F7D1 1 0" & vbLf &
            "8953 F7D2 1 0" & vbLf &
            "8954 F7D3 1 0" & vbLf &
            "8955 F7D4 1 0" & vbLf &
            "8956 F7D5 1 0" & vbLf &
            "8957 F7D6 1 0" & vbLf &
            "8958 F7D7 1 0" & vbLf &
            "8959 F7D8 1 0" & vbLf &
            "895A F7D9 1 0" & vbLf &
            "895B F7DA 1 0" & vbLf &
            "895C F7DB 1 0" & vbLf,
            "895D F7DC 1 0" & vbLf &
            "895E F7DD 1 0" & vbLf &
            "895F F7DE 1 0" & vbLf &
            "8960 F7DF 1 0" & vbLf &
            "8961 F7E0 1 0" & vbLf &
            "8962 F7E1 1 0" & vbLf &
            "8963 F7E2 1 0" & vbLf &
            "8964 F7E3 1 0" & vbLf &
            "8965 F7E4 1 0" & vbLf &
            "8966 F7E5 1 0" & vbLf &
            "8967 F7E6 1 0" & vbLf &
            "8968 F7E7 1 0" & vbLf &
            "8969 F7E8 1 0" & vbLf &
            "896A F7E9 1 0" & vbLf &
            "896B F7EA 1 0" & vbLf &
            "896C F7EB 1 0" & vbLf &
            "896D F7EC 1 0" & vbLf &
            "896E F7ED 1 0" & vbLf &
            "896F F7EE 1 0" & vbLf &
            "8970 F7EF 1 0" & vbLf &
            "8971 F7F0 1 0" & vbLf &
            "8972 F7F1 1 0" & vbLf &
            "8973 F7F2 1 0" & vbLf &
            "8974 F7F3 1 0" & vbLf &
            "8975 F7F4 1 0" & vbLf &
            "8976 F7F5 1 0" & vbLf &
            "8977 F7F6 1 0" & vbLf &
            "8978 F7F7 1 0" & vbLf &
            "8979 F7F8 1 0" & vbLf &
            "897A F7F9 1 0" & vbLf &
            "897B F7FA 1 0" & vbLf &
            "897C F7FB 1 0" & vbLf &
            "897D F7FC 1 0" & vbLf &
            "897E F7FD 1 0" & vbLf &
            "897F F7FE 1 0" & vbLf &
            "8980 F7FF 1 0" & vbLf &
            "8981 F800 1 0" & vbLf &
            "8982 F801 1 0" & vbLf &
            "8983 F802 1 0" & vbLf &
            "8984 F803 1 0" & vbLf &
            "8985 F804 1 0" & vbLf &
            "8986 F805 1 0" & vbLf &
            "8987 F806 1 0" & vbLf &
            "8988 F807 1 0" & vbLf &
            "8989 F808 1 0" & vbLf &
            "898A F809 1 0" & vbLf &
            "898B F80A 1 0" & vbLf &
            "898C F80B 1 0" & vbLf &
            "898D F80C 1 0" & vbLf &
            "898E F80D 1 0" & vbLf &
            "898F F80E 1 0" & vbLf &
            "8990 F80F 1 0" & vbLf &
            "8991 F810 1 0" & vbLf &
            "8992 F811 1 0" & vbLf &
            "8993 F812 1 0" & vbLf &
            "8994 F813 1 0" & vbLf &
            "8995 F814 1 0" & vbLf &
            "8996 F815 1 0" & vbLf &
            "8997 F816 1 0" & vbLf &
            "8998 F817 1 0" & vbLf &
            "8999 F818 1 0" & vbLf &
            "899A F819 1 0" & vbLf &
            "899B F81A 1 0" & vbLf &
            "899C F81B 1 0" & vbLf &
            "899D F81C 1 0" & vbLf &
            "899E F81D 1 0" & vbLf &
            "899F F81E 1 0" & vbLf &
            "89A0 F81F 1 0" & vbLf &
            "89A1 F820 1 0" & vbLf &
            "89A2 F821 1 0" & vbLf &
            "89A3 F822 1 0" & vbLf &
            "89A4 F823 1 0" & vbLf &
            "89A5 F824 1 0" & vbLf &
            "89A6 F825 1 0" & vbLf &
            "89A7 F826 1 0" & vbLf &
            "89A8 F827 1 0" & vbLf &
            "89A9 F828 1 0" & vbLf &
            "89AA F829 1 0" & vbLf &
            "89AB F82A 1 0" & vbLf &
            "89AC F82B 1 0" & vbLf &
            "89AD F82C 1 0" & vbLf &
            "89AE F82D 1 0" & vbLf &
            "89AF F82E 1 0" & vbLf &
            "89B0 F82F 1 0" & vbLf &
            "89B1 F830 1 0" & vbLf &
            "89B2 F831 1 0" & vbLf &
            "89B3 F832 1 0" & vbLf &
            "89B4 F833 1 0" & vbLf &
            "89B5 F834 1 0" & vbLf &
            "89B6 F835 1 0" & vbLf &
            "89B7 F836 1 0" & vbLf &
            "89B8 F837 1 0" & vbLf &
            "89B9 F838 1 0" & vbLf &
            "89BA F839 1 0" & vbLf &
            "89BB F83A 1 0" & vbLf &
            "89BC F83B 1 0" & vbLf &
            "89BD F83C 1 0" & vbLf &
            "B341 4E0F 1 0" & vbLf &
            "B342 2000B 1 0" & vbLf &
            "B343 3402 1 0" & vbLf &
            "B344 4E29 1 0" & vbLf &
            "B345 4E2C 1 0" & vbLf &
            "B346 20089 1 0" & vbLf &
            "B347 4E48 1 0" & vbLf &
            "B348 200A2 1 0" & vbLf &
            "B349 200A4 1 0" & vbLf &
            "B34A 3406 1 0" & vbLf &
            "B34B 342C 1 0" & vbLf &
            "B34C 342E 1 0" & vbLf &
            "B34D 4EBB 1 0" & vbLf &
            "B34E 201A2 1 0" & vbLf &
            "B34F 4EBC 1 0" & vbLf &
            "B350 4EC8 1 0" & vbLf &
            "B351 4EEB 1 0" & vbLf &
            "B352 4F64 1 0" & vbLf &
            "B353 20213 1 0" & vbLf &
            "B354 FA30 1 0" & vbLf &
            "B355 4FE6 1 0" & vbLf &
            "B356 4FF1 1 0" & vbLf &
            "B357 5002 1 0" & vbLf &
            "B358 3468 1 0" & vbLf &
            "B359 346A 1 0" & vbLf &
            "B35A 5088 1 0" & vbLf &
            "B35B 5095 1 0" & vbLf &
            "B35C 50A3 1 0" & vbLf &
            "B35D 2032B 1 0" & vbLf &
            "B35E 50B1 1 0" & vbLf &
            "B35F 50BB 1 0" & vbLf &
            "B360 20371 1 0" & vbLf &
            "B361 50D9 1 0" & vbLf &
            "B362 50E1 1 0" & vbLf &
            "B363 FA31 1 0" & vbLf &
            "B364 20381 1 0" & vbLf &
            "B365 50F3 1 0" & vbLf &
            "B366 3492 1 0" & vbLf &
            "B367 203F9 1 0" & vbLf &
            "B368 2044A 1 0" & vbLf &
            "B369 FA32 1 0" & vbLf &
            "B36A 5160 1 0" & vbLf &
            "B36B 20509 1 0" & vbLf &
            "B36C 34B5 1 0" & vbLf &
            "B36D 34BC 1 0" & vbLf &
            "B36E 34C1 1 0" & vbLf &
            "B36F 34C7 1 0" & vbLf &
            "B370 205D6 1 0" & vbLf &
            "B371 51C3 1 0" & vbLf &
            "B372 51CA 1 0" & vbLf &
            "B373 20628 1 0" & vbLf &
            "B374 34DB 1 0" & vbLf &
            "B375 525D 1 0" & vbLf &
            "B376 2074F 1 0" & vbLf &
            "B377 526C 1 0" & vbLf &
            "B378 5284 1 0" & vbLf &
            "B379 20807 1 0" & vbLf &
            "B37A 2083A 1 0" & vbLf &
            "B37B FA33 1 0" & vbLf &
            "B37C 52CA 1 0" & vbLf &
            "B37D 351F 1 0" & vbLf &
            "B37E 52D0 1 0" & vbLf &
            "B37F FA34 1 0" & vbLf &
            "B380 208B9 1 0" & vbLf &
            "B381 52FB 1 0" & vbLf &
            "B382 2097C 1 0" & vbLf &
            "B383 FA35 1 0" & vbLf &
            "B384 2099D 1 0" & vbLf &
            "B385 5367 1 0" & vbLf &
            "B386 537A 1 0" & vbLf &
            "B387 537D 1 0" & vbLf &
            "B388 20AD3 1 0" & vbLf &
            "B389 20B1D 1 0" & vbLf &
            "B38A 355D 1 0" & vbLf &
            "B38B 355E 1 0" & vbLf &
            "B38C 3563 1 0" & vbLf &
            "B38D 20B9F 1 0" & vbLf &
            "B38E 53F4 1 0" & vbLf &
            "B38F 5412 1 0" & vbLf &
            "B390 541E 1 0" & vbLf &
            "B391 5424 1 0" & vbLf &
            "B392 356E 1 0" & vbLf &
            "B393 5455 1 0" & vbLf &
            "B394 546C 1 0" & vbLf &
            "B395 54A0 1 0" & vbLf &
            "B396 54C3 1 0" & vbLf &
            "B397 54F1 1 0" & vbLf &
            "B398 54F3 1 0" & vbLf &
            "B399 35A6 1 0" & vbLf &
            "B39A 35A8 1 0" & vbLf &
            "B39B 20D45 1 0" & vbLf &
            "B39C 557D 1 0" & vbLf &
            "B39D 35C5 1 0" & vbLf &
            "B39E FA36 1 0" & vbLf &
            "B39F 20DE1 1 0" & vbLf &
            "B3A0 55DD 1 0" & vbLf &
            "B3A1 35DA 1 0" & vbLf &
            "B3A2 20E64 1 0" & vbLf &
            "B3A3 20E6D 1 0" & vbLf &
            "B3A4 20E95 1 0" & vbLf &
            "B3A5 FA37 1 0" & vbLf &
            "B3A6 5607 1 0" & vbLf &
            "B3A7 5628 1 0" & vbLf &
            "B3A8 20F5F 1 0" & vbLf &
            "B3A9 35F4 1 0" & vbLf &
            "B3AA 5647 1 0" & vbLf &
            "B3AB 5653 1 0" & vbLf &
            "B3AC FA38 1 0" & vbLf &
            "B3AD 5676 1 0" & vbLf &
            "B3AE 3605 1 0" & vbLf &
            "B3AF 56B2 1 0" & vbLf &
            "B3B0 21201 1 0" & vbLf &
            "B3B1 2123D 1 0" & vbLf &
            "B3B2 5721 1 0" & vbLf &
            "B3B3 21255 1 0" & vbLf,
            "B3B4 21274 1 0" & vbLf &
            "B3B5 2127B 1 0" & vbLf &
            "B3B6 212D7 1 0" & vbLf &
            "B3B7 212E4 1 0" & vbLf &
            "B3B8 212FD 1 0" & vbLf &
            "B3B9 57D7 1 0" & vbLf &
            "B3BA 2131B 1 0" & vbLf &
            "B3BB 364A 1 0" & vbLf &
            "B3BC 57FB 1 0" & vbLf &
            "B3BD 21336 1 0" & vbLf &
            "B3BE 21344 1 0" & vbLf &
            "B3BF FA39 1 0" & vbLf &
            "B3C0 213C4 1 0" & vbLf &
            "B3C1 588B 1 0" & vbLf &
            "B3C2 FA3A 1 0" & vbLf &
            "B3C3 58AA 1 0" & vbLf &
            "B3C4 58C3 1 0" & vbLf &
            "B3C5 2146D 1 0" & vbLf &
            "B3C6 2146E 1 0" & vbLf &
            "B3C7 58E0 1 0" & vbLf &
            "B3C8 58F4 1 0" & vbLf &
            "B3C9 590D 1 0" & vbLf &
            "B3CA 215D7 1 0" & vbLf &
            "B3CB 3691 1 0" & vbLf &
            "B3CC 5173 1 0" & vbLf &
            "B3CD 593D 1 0" & vbLf &
            "B3CE 3696 1 0" & vbLf &
            "B3CF 3699 1 0" & vbLf &
            "B3D0 21647 1 0" & vbLf &
            "B3D1 216B4 1 0" & vbLf &
            "B3D2 21706 1 0" & vbLf &
            "B3D3 59F8 1 0" & vbLf &
            "B3D4 36CF 1 0" & vbLf &
            "B3D5 5A17 1 0" & vbLf &
            "B3D6 21742 1 0" & vbLf &
            "B3D7 5A84 1 0" & vbLf &
            "B3D8 5AF0 1 0" & vbLf &
            "B3D9 218BD 1 0" & vbLf &
            "B3DA 219C3 1 0" & vbLf &
            "B3DB 3761 1 0" & vbLf &
            "B3DC 5BCE 1 0" & vbLf &
            "B3DD 3762 1 0" & vbLf &
            "B3DE 376B 1 0" & vbLf &
            "B3DF 376C 1 0" & vbLf &
            "B3E0 3775 1 0" & vbLf &
            "B3E1 5C03 1 0" & vbLf &
            "B3E2 5C12 1 0" & vbLf &
            "B3E3 378D 1 0" & vbLf &
            "B3E4 21C56 1 0" & vbLf &
            "B3E5 5C5B 1 0" & vbLf &
            "B3E6 5C5F 1 0" & vbLf &
            "B3E7 FA3B 1 0" & vbLf &
            "B3E8 FA3C 1 0" & vbLf &
            "B3E9 21D2D 1 0" & vbLf &
            "B3EA 21D45 1 0" & vbLf &
            "B3EB 21D62 1 0" & vbLf &
            "B3EC 21D78 1 0" & vbLf &
            "B3ED 5CA7 1 0" & vbLf &
            "B3EE 5CAD 1 0" & vbLf &
            "B3EF 21D92 1 0" & vbLf &
            "B3F0 21D9C 1 0" & vbLf &
            "B3F1 37C1 1 0" & vbLf &
            "B3F2 21DA1 1 0" & vbLf &
            "B3F3 5CD0 1 0" & vbLf &
            "B3F4 21DB7 1 0" & vbLf &
            "B3F5 21DE0 1 0" & vbLf &
            "B3F6 5D10 1 0" & vbLf &
            "B3F7 5D1D 1 0" & vbLf &
            "B3F8 5D20 1 0" & vbLf &
            "B3F9 21E33 1 0" & vbLf &
            "B3FA 21E34 1 0" & vbLf &
            "B3FB 37E2 1 0" & vbLf &
            "B3FC 5D47 1 0" & vbLf &
            "B3FD 37E8 1 0" & vbLf &
            "B3FE 37F4 1 0" & vbLf &
            "B441 37FD 1 0" & vbLf &
            "B442 3800 1 0" & vbLf &
            "B443 5D97 1 0" & vbLf &
            "B444 21F1E 1 0" & vbLf &
            "B445 5DA4 1 0" & vbLf &
            "B446 21F76 1 0" & vbLf &
            "B447 5DD1 1 0" & vbLf &
            "B448 5DD7 1 0" & vbLf &
            "B449 21FFA 1 0" & vbLf &
            "B44A 5DE2 1 0" & vbLf &
            "B44B 382F 1 0" & vbLf &
            "B44C 3836 1 0" & vbLf &
            "B44D 3840 1 0" & vbLf &
            "B44E 385C 1 0" & vbLf &
            "B44F 3861 1 0" & vbLf &
            "B450 2217B 1 0" & vbLf &
            "B451 5E77 1 0" & vbLf &
            "B452 22218 1 0" & vbLf &
            "B453 5EB9 1 0" & vbLf &
            "B454 F928 1 0" & vbLf &
            "B455 5ED9 1 0" & vbLf &
            "B456 2231E 1 0" & vbLf &
            "B457 5EF9 1 0" & vbLf &
            "B458 5EFD 1 0" & vbLf &
            "B459 5F00 1 0" & vbLf &
            "B45A 223AD 1 0" & vbLf &
            "B45B 5F1E 1 0" & vbLf &
            "B45C 5FB5 1 0" & vbLf &
            "B45D 38FA 1 0" & vbLf &
            "B45E 6022 1 0" & vbLf &
            "B45F 3917 1 0" & vbLf &
            "B460 391A 1 0" & vbLf &
            "B461 FA3D 1 0" & vbLf &
            "B462 226F3 1 0" & vbLf &
            "B463 60EE 1 0" & vbLf &
            "B464 396F 1 0" & vbLf &
            "B465 613A 1 0" & vbLf &
            "B466 FA3E 1 0" & vbLf &
            "B467 FA3F 1 0" & vbLf &
            "B468 2285B 1 0" & vbLf &
            "B469 228AB 1 0" & vbLf &
            "B46A FA40 1 0" & vbLf &
            "B46B 61F5 1 0" & vbLf &
            "B46C 2298F 1 0" & vbLf &
            "B46D 623E 1 0" & vbLf &
            "B46E 6261 1 0" & vbLf &
            "B46F 627B 1 0" & vbLf &
            "B470 6285 1 0" & vbLf &
            "B471 6299 1 0" & vbLf &
            "B472 22AB8 1 0" & vbLf &
            "B473 6332 1 0" & vbLf &
            "B474 633B 1 0" & vbLf &
            "B475 22B46 1 0" & vbLf &
            "B476 6359 1 0" & vbLf &
            "B477 22B4F 1 0" & vbLf &
            "B478 22B50 1 0" & vbLf &
            "B479 22BA6 1 0" & vbLf &
            "B47A 63EB 1 0" & vbLf &
            "B47B 63ED 1 0" & vbLf &
            "B47C 22C1D 1 0" & vbLf &
            "B47D 22C24 1 0" & vbLf &
            "B47E 63F7 1 0" & vbLf &
            "B47F 6479 1 0" & vbLf &
            "B480 22DE1 1 0" & vbLf &
            "B481 3A6E 1 0" & vbLf &
            "B482 3A73 1 0" & vbLf &
            "B483 6532 1 0" & vbLf &
            "B484 6544 1 0" & vbLf &
            "B485 FA41 1 0" & vbLf &
            "B486 6584 1 0" & vbLf &
            "B487 65B5 1 0" & vbLf &
            "B488 65B8 1 0" & vbLf &
            "B489 FA42 1 0" & vbLf &
            "B48A 3AD6 1 0" & vbLf &
            "B48B 3AD7 1 0" & vbLf &
            "B48C 65FC 1 0" & vbLf &
            "B48D 663A 1 0" & vbLf &
            "B48E 6648 1 0" & vbLf &
            "B48F 3AEA 1 0" & vbLf &
            "B490 665A 1 0" & vbLf &
            "B491 231B6 1 0" & vbLf &
            "B492 6663 1 0" & vbLf &
            "B493 231C3 1 0" & vbLf &
            "B494 231C4 1 0" & vbLf &
            "B495 666D 1 0" & vbLf &
            "B496 231F5 1 0" & vbLf &
            "B497 FA43 1 0" & vbLf &
            "B498 3B0E 1 0" & vbLf &
            "B499 3B1A 1 0" & vbLf &
            "B49A 3B1C 1 0" & vbLf &
            "B49B 66C6 1 0" & vbLf &
            "B49C 3B22 1 0" & vbLf &
            "B49D 6701 1 0" & vbLf &
            "B49E 6712 1 0" & vbLf &
            "B49F 23372 1 0" & vbLf &
            "B4A0 674D 1 0" & vbLf &
            "B4A1 233D0 1 0" & vbLf &
            "B4A2 233D2 1 0" & vbLf &
            "B4A3 233D3 1 0" & vbLf &
            "B4A4 233D5 1 0" & vbLf &
            "B4A5 233DA 1 0" & vbLf &
            "B4A6 6792 1 0" & vbLf &
            "B4A7 233DF 1 0" & vbLf &
            "B4A8 233E4 1 0" & vbLf &
            "B4A9 67DB 1 0" & vbLf &
            "B4AA 6810 1 0" & vbLf &
            "B4AB 67FC 1 0" & vbLf &
            "B4AC 6818 1 0" & vbLf &
            "B4AD 683E 1 0" & vbLf &
            "B4AE 6849 1 0" & vbLf &
            "B4AF 2344A 1 0" & vbLf &
            "B4B0 2344B 1 0" & vbLf &
            "B4B1 23451 1 0" & vbLf &
            "B4B2 23465 1 0" & vbLf &
            "B4B3 FA44 1 0" & vbLf &
            "B4B4 6890 1 0" & vbLf &
            "B4B5 3B6D 1 0" & vbLf &
            "B4B6 6899 1 0" & vbLf &
            "B4B7 68AB 1 0" & vbLf &
            "B4B8 68B4 1 0" & vbLf &
            "B4B9 3B77 1 0" & vbLf &
            "B4BA 68C3 1 0" & vbLf &
            "B4BB 68E4 1 0" & vbLf &
            "B4BC 68F7 1 0" & vbLf &
            "B4BD 6903 1 0" & vbLf &
            "B4BE 6907 1 0" & vbLf &
            "B4BF 234E4 1 0" & vbLf &
            "B4C0 3B88 1 0" & vbLf &
            "B4C1 3B87 1 0" & vbLf &
            "B4C2 3B8D 1 0" & vbLf &
            "B4C3 6946 1 0" & vbLf &
            "B4C4 2355A 1 0" & vbLf &
            "B4C5 23594 1 0" & vbLf &
            "B4C6 3BA4 1 0" & vbLf &
            "B4C7 69B0 1 0" & vbLf,
            "B4C8 69C0 1 0" & vbLf &
            "B4C9 69CF 1 0" & vbLf &
            "B4CA 3BB6 1 0" & vbLf &
            "B4CB 235C4 1 0" & vbLf &
            "B4CC 69E3 1 0" & vbLf &
            "B4CD 69E9 1 0" & vbLf &
            "B4CE 69EA 1 0" & vbLf &
            "B4CF 69F4 1 0" & vbLf &
            "B4D0 69F6 1 0" & vbLf &
            "B4D1 3BC3 1 0" & vbLf &
            "B4D2 23638 1 0" & vbLf &
            "B4D3 23639 1 0" & vbLf &
            "B4D4 2363A 1 0" & vbLf &
            "B4D5 23647 1 0" & vbLf &
            "B4D6 3BCD 1 0" & vbLf &
            "B4D7 6A33 1 0" & vbLf &
            "B4D8 6A7A 1 0" & vbLf &
            "B4D9 3BF0 1 0" & vbLf &
            "B4DA 6A94 1 0" & vbLf &
            "B4DB 6AA1 1 0" & vbLf &
            "B4DC 2370C 1 0" & vbLf &
            "B4DD 2371C 1 0" & vbLf &
            "B4DE 2373F 1 0" & vbLf &
            "B4DF 23763 1 0" & vbLf &
            "B4E0 23764 1 0" & vbLf &
            "B4E1 6AF3 1 0" & vbLf &
            "B4E2 3C0F 1 0" & vbLf &
            "B4E3 237E7 1 0" & vbLf &
            "B4E4 F91D 1 0" & vbLf &
            "B4E5 237FF 1 0" & vbLf &
            "B4E6 6B0B 1 0" & vbLf &
            "B4E7 23824 1 0" & vbLf &
            "B4E8 2383D 1 0" & vbLf &
            "B4E9 3C26 1 0" & vbLf &
            "B4EA 6B65 1 0" & vbLf &
            "B4EB 6B6C 1 0" & vbLf &
            "B4EC 6B77 1 0" & vbLf &
            "B4ED 6B7A 1 0" & vbLf &
            "B4EE 6B81 1 0" & vbLf &
            "B4EF F970 1 0" & vbLf &
            "B4F0 23A98 1 0" & vbLf &
            "B4F1 6BC7 1 0" & vbLf &
            "B4F2 6BC8 1 0" & vbLf &
            "B4F3 6BCF 1 0" & vbLf &
            "B4F4 6BD7 1 0" & vbLf &
            "B4F5 6C0A 1 0" & vbLf &
            "B4F6 23C7F 1 0" & vbLf &
            "B4F7 6C84 1 0" & vbLf &
            "B4F8 3CC3 1 0" & vbLf &
            "B4F9 6CAA 1 0" & vbLf &
            "B4FA 6CAD 1 0" & vbLf &
            "B4FB 6CED 1 0" & vbLf &
            "B4FC 3CD2 1 0" & vbLf &
            "B4FD 6CFB 1 0" & vbLf &
            "B4FE 6D00 1 0" & vbLf &
            "B541 6D24 1 0" & vbLf &
            "B542 6D34 1 0" & vbLf &
            "B543 23CFE 1 0" & vbLf &
            "B544 23D00 1 0" & vbLf &
            "B545 23D0E 1 0" & vbLf &
            "B546 6D58 1 0" & vbLf &
            "B547 6D5B 1 0" & vbLf &
            "B548 6D60 1 0" & vbLf &
            "B549 FA45 1 0" & vbLf &
            "B54A 6D80 1 0" & vbLf &
            "B54B 6D81 1 0" & vbLf &
            "B54C 6D89 1 0" & vbLf &
            "B54D 6D8A 1 0" & vbLf &
            "B54E 6D8D 1 0" & vbLf &
            "B54F 23D40 1 0" & vbLf &
            "B550 6DAB 1 0" & vbLf &
            "B551 6DAE 1 0" & vbLf &
            "B552 6DC2 1 0" & vbLf &
            "B553 6DD0 1 0" & vbLf &
            "B554 6DDA 1 0" & vbLf &
            "B555 23DD3 1 0" & vbLf &
            "B556 6E17 1 0" & vbLf &
            "B557 23DF9 1 0" & vbLf &
            "B558 23DFA 1 0" & vbLf &
            "B559 FA46 1 0" & vbLf &
            "B55A 3D11 1 0" & vbLf &
            "B55B 6E34 1 0" & vbLf &
            "B55C 6E4C 1 0" & vbLf &
            "B55D 3D1E 1 0" & vbLf &
            "B55E 6EAB 1 0" & vbLf &
            "B55F 6EB4 1 0" & vbLf &
            "B560 6ED9 1 0" & vbLf &
            "B561 6F10 1 0" & vbLf &
            "B562 FA47 1 0" & vbLf &
            "B563 6F25 1 0" & vbLf &
            "B564 6F35 1 0" & vbLf &
            "B565 6F60 1 0" & vbLf &
            "B566 23F7E 1 0" & vbLf &
            "B567 6F98 1 0" & vbLf &
            "B568 3D64 1 0" & vbLf &
            "B569 6FBE 1 0" & vbLf &
            "B56A 6FC9 1 0" & vbLf &
            "B56B 700A 1 0" & vbLf &
            "B56C 24096 1 0" & vbLf &
            "B56D 703A 1 0" & vbLf &
            "B56E 24103 1 0" & vbLf &
            "B56F 7047 1 0" & vbLf &
            "B570 3D9A 1 0" & vbLf &
            "B571 7069 1 0" & vbLf &
            "B572 709F 1 0" & vbLf &
            "B573 241C6 1 0" & vbLf &
            "B574 241FE 1 0" & vbLf &
            "B575 70EC 1 0" & vbLf &
            "B576 7108 1 0" & vbLf &
            "B577 3DC0 1 0" & vbLf &
            "B578 712E 1 0" & vbLf &
            "B579 7151 1 0" & vbLf &
            "B57A 7153 1 0" & vbLf &
            "B57B 3DD4 1 0" & vbLf &
            "B57C FA48 1 0" & vbLf &
            "B57D 7196 1 0" & vbLf &
            "B57E 71AE 1 0" & vbLf &
            "B57F 243BC 1 0" & vbLf &
            "B580 3E05 1 0" & vbLf &
            "B581 7215 1 0" & vbLf &
            "B582 FA49 1 0" & vbLf &
            "B583 7257 1 0" & vbLf &
            "B584 24629 1 0" & vbLf &
            "B585 3E3F 1 0" & vbLf &
            "B586 246A5 1 0" & vbLf &
            "B587 72B0 1 0" & vbLf &
            "B588 72C0 1 0" & vbLf &
            "B589 3E60 1 0" & vbLf &
            "B58A 3E66 1 0" & vbLf &
            "B58B 3E68 1 0" & vbLf &
            "B58C 3E83 1 0" & vbLf &
            "B58D 7333 1 0" & vbLf &
            "B58E 247F1 1 0" & vbLf &
            "B58F 7339 1 0" & vbLf &
            "B590 3E94 1 0" & vbLf &
            "B591 24896 1 0" & vbLf &
            "B592 738A 1 0" & vbLf &
            "B593 7394 1 0" & vbLf &
            "B594 73A8 1 0" & vbLf &
            "B595 7413 1 0" & vbLf &
            "B596 FA4A 1 0" & vbLf &
            "B597 7453 1 0" & vbLf &
            "B598 7488 1 0" & vbLf &
            "B599 7497 1 0" & vbLf &
            "B59A 24A4D 1 0" & vbLf &
            "B59B 74A5 1 0" & vbLf &
            "B59C 74BA 1 0" & vbLf &
            "B59D 74D6 1 0" & vbLf &
            "B59E 24B56 1 0" & vbLf &
            "B59F 24B6F 1 0" & vbLf &
            "B5A0 24C16 1 0" & vbLf &
            "B5A1 3F57 1 0" & vbLf &
            "B5A2 756C 1 0" & vbLf &
            "B5A3 7572 1 0" & vbLf &
            "B5A4 24D14 1 0" & vbLf &
            "B5A5 758C 1 0" & vbLf &
            "B5A6 3F72 1 0" & vbLf &
            "B5A7 3F75 1 0" & vbLf &
            "B5A8 3F77 1 0" & vbLf &
            "B5A9 75B0 1 0" & vbLf &
            "B5AA 75B7 1 0" & vbLf &
            "B5AB 75D3 1 0" & vbLf &
            "B5AC 75DD 1 0" & vbLf &
            "B5AD 3FAE 1 0" & vbLf &
            "B5AE 24E0E 1 0" & vbLf &
            "B5AF 7618 1 0" & vbLf &
            "B5B0 24E37 1 0" & vbLf &
            "B5B1 7628 1 0" & vbLf &
            "B5B2 24E6A 1 0" & vbLf &
            "B5B3 3FC9 1 0" & vbLf &
            "B5B4 24E8B 1 0" & vbLf &
            "B5B5 3FD7 1 0" & vbLf &
            "B5B6 76A1 1 0" & vbLf &
            "B5B7 76AF 1 0" & vbLf &
            "B5B8 76B6 1 0" & vbLf &
            "B5B9 2504A 1 0" & vbLf &
            "B5BA 25055 1 0" & vbLf &
            "B5BB 25122 1 0" & vbLf &
            "B5BC 4039 1 0" & vbLf &
            "B5BD 251A9 1 0" & vbLf &
            "B5BE 251CD 1 0" & vbLf &
            "B5BF 7758 1 0" & vbLf &
            "B5C0 251E5 1 0" & vbLf &
            "B5C1 777C 1 0" & vbLf &
            "B5C2 2521E 1 0" & vbLf &
            "B5C3 4058 1 0" & vbLf &
            "B5C4 2524C 1 0" & vbLf &
            "B5C5 77A4 1 0" & vbLf &
            "B5C6 77A9 1 0" & vbLf &
            "B5C7 4093 1 0" & vbLf &
            "B5C8 2542E 1 0" & vbLf &
            "B5C9 782C 1 0" & vbLf &
            "B5CA 7819 1 0" & vbLf &
            "B5CB 784F 1 0" & vbLf &
            "B5CC 7851 1 0" & vbLf &
            "B5CD 2548E 1 0" & vbLf &
            "B5CE FA4B 1 0" & vbLf &
            "B5CF 254D9 1 0" & vbLf &
            "B5D0 2550E 1 0" & vbLf &
            "B5D1 78F9 1 0" & vbLf &
            "B5D2 78FE 1 0" & vbLf &
            "B5D3 255A7 1 0" & vbLf &
            "B5D4 791B 1 0" & vbLf &
            "B5D5 792E 1 0" & vbLf &
            "B5D6 FA4C 1 0" & vbLf &
            "B5D7 FA4E 1 0" & vbLf &
            "B5D8 FA4D 1 0" & vbLf &
            "B5D9 FA4F 1 0" & vbLf &
            "B5DA FA50 1 0" & vbLf &
            "B5DB FA51 1 0" & vbLf &
            "B5DC 4105 1 0" & vbLf,
            "B5DD FA52 1 0" & vbLf &
            "B5DE FA53 1 0" & vbLf &
            "B5DF 79CC 1 0" & vbLf &
            "B5E0 79CD 1 0" & vbLf &
            "B5E1 25771 1 0" & vbLf &
            "B5E2 4148 1 0" & vbLf &
            "B5E3 257A9 1 0" & vbLf &
            "B5E4 257B4 1 0" & vbLf &
            "B5E5 414F 1 0" & vbLf &
            "B5E6 4163 1 0" & vbLf &
            "B5E7 FA54 1 0" & vbLf &
            "B5E8 FA55 1 0" & vbLf &
            "B5E9 259C4 1 0" & vbLf &
            "B5EA 259D4 1 0" & vbLf &
            "B5EB 41B4 1 0" & vbLf &
            "B5EC 7ABE 1 0" & vbLf &
            "B5ED 41BF 1 0" & vbLf &
            "B5EE 25AE3 1 0" & vbLf &
            "B5EF 25AE4 1 0" & vbLf &
            "B5F0 25AF1 1 0" & vbLf &
            "B5F1 7B12 1 0" & vbLf &
            "B5F2 41E6 1 0" & vbLf &
            "B5F3 7B3B 1 0" & vbLf &
            "B5F4 41EE 1 0" & vbLf &
            "B5F5 41F3 1 0" & vbLf &
            "B5F6 7B79 1 0" & vbLf &
            "B5F7 7B7F 1 0" & vbLf &
            "B5F8 4207 1 0" & vbLf &
            "B5F9 25BB2 1 0" & vbLf &
            "B5FA 420E 1 0" & vbLf &
            "B5FB FA56 1 0" & vbLf &
            "B5FC 25C4B 1 0" & vbLf &
            "B5FD 25C64 1 0" & vbLf &
            "B5FE 7BF0 1 0" & vbLf &
            "B641 7C1E 1 0" & vbLf &
            "B642 4264 1 0" & vbLf &
            "B643 7C45 1 0" & vbLf &
            "B644 25DA1 1 0" & vbLf &
            "B645 7C57 1 0" & vbLf &
            "B646 7C6F 1 0" & vbLf &
            "B647 25E2E 1 0" & vbLf &
            "B648 25E56 1 0" & vbLf &
            "B649 25E62 1 0" & vbLf &
            "B64A 25E65 1 0" & vbLf &
            "B64B 25EC2 1 0" & vbLf &
            "B64C 25ED8 1 0" & vbLf &
            "B64D 25EE8 1 0" & vbLf &
            "B64E 25F23 1 0" & vbLf &
            "B64F 25F5C 1 0" & vbLf &
            "B650 42C6 1 0" & vbLf &
            "B651 25FD4 1 0" & vbLf &
            "B652 25FE0 1 0" & vbLf &
            "B653 42D6 1 0" & vbLf &
            "B654 25FFB 1 0" & vbLf &
            "B655 42DD 1 0" & vbLf &
            "B656 2600C 1 0" & vbLf &
            "B657 26017 1 0" & vbLf &
            "B658 7DC0 1 0" & vbLf &
            "B659 26060 1 0" & vbLf &
            "B65A 7DE3 1 0" & vbLf &
            "B65B FA57 1 0" & vbLf &
            "B65C 4302 1 0" & vbLf &
            "B65D FA58 1 0" & vbLf &
            "B65E 260ED 1 0" & vbLf &
            "B65F FA59 1 0" & vbLf &
            "B660 7E75 1 0" & vbLf &
            "B661 432B 1 0" & vbLf &
            "B662 4343 1 0" & vbLf &
            "B663 26270 1 0" & vbLf &
            "B664 26286 1 0" & vbLf &
            "B665 FA5A 1 0" & vbLf &
            "B666 2634C 1 0" & vbLf &
            "B667 517B 1 0" & vbLf &
            "B668 26402 1 0" & vbLf &
            "B669 8002 1 0" & vbLf &
            "B66A FA5B 1 0" & vbLf &
            "B66B 8043 1 0" & vbLf &
            "B66C 807B 1 0" & vbLf &
            "B66D 8099 1 0" & vbLf &
            "B66E 80A4 1 0" & vbLf &
            "B66F 80C5 1 0" & vbLf &
            "B670 80CA 1 0" & vbLf &
            "B671 80E6 1 0" & vbLf &
            "B672 2667E 1 0" & vbLf &
            "B673 80F5 1 0" & vbLf &
            "B674 80FB 1 0" & vbLf &
            "B675 266B0 1 0" & vbLf &
            "B676 43EE 1 0" & vbLf &
            "B677 810D 1 0" & vbLf &
            "B678 43F0 1 0" & vbLf &
            "B679 813D 1 0" & vbLf &
            "B67A 4408 1 0" & vbLf &
            "B67B 2671D 1 0" & vbLf &
            "B67C 4417 1 0" & vbLf &
            "B67D 441C 1 0" & vbLf &
            "B67E 4422 1 0" & vbLf &
            "B67F 81C1 1 0" & vbLf &
            "B680 81D6 1 0" & vbLf &
            "B681 268DD 1 0" & vbLf &
            "B682 268EA 1 0" & vbLf &
            "B683 FA5C 1 0" & vbLf &
            "B684 4453 1 0" & vbLf &
            "B685 26951 1 0" & vbLf &
            "B686 2696F 1 0" & vbLf &
            "B687 8204 1 0" & vbLf &
            "B688 445B 1 0" & vbLf &
            "B689 269DD 1 0" & vbLf &
            "B68A 26A1E 1 0" & vbLf &
            "B68B 823C 1 0" & vbLf &
            "B68C 8249 1 0" & vbLf &
            "B68D 4476 1 0" & vbLf &
            "B68E 26A58 1 0" & vbLf &
            "B68F 447A 1 0" & vbLf &
            "B690 8257 1 0" & vbLf &
            "B691 26A8C 1 0" & vbLf &
            "B692 26AB7 1 0" & vbLf &
            "B693 4491 1 0" & vbLf &
            "B694 FA5D 1 0" & vbLf &
            "B695 FA5E 1 0" & vbLf &
            "B696 8279 1 0" & vbLf &
            "B697 26AFF 1 0" & vbLf &
            "B698 8293 1 0" & vbLf &
            "B699 830C 1 0" & vbLf &
            "B69A 44B3 1 0" & vbLf &
            "B69B 44BE 1 0" & vbLf &
            "B69C 8363 1 0" & vbLf &
            "B69D 44D4 1 0" & vbLf &
            "B69E 26C29 1 0" & vbLf &
            "B69F 83E1 1 0" & vbLf &
            "B6A0 83E5 1 0" & vbLf &
            "B6A1 26C73 1 0" & vbLf &
            "B6A2 8417 1 0" & vbLf &
            "B6A3 FA5F 1 0" & vbLf &
            "B6A4 26CDD 1 0" & vbLf &
            "B6A5 845F 1 0" & vbLf &
            "B6A6 8497 1 0" & vbLf &
            "B6A7 4508 1 0" & vbLf &
            "B6A8 84CE 1 0" & vbLf &
            "B6A9 450D 1 0" & vbLf &
            "B6AA 851B 1 0" & vbLf &
            "B6AB 26E40 1 0" & vbLf &
            "B6AC 26E65 1 0" & vbLf &
            "B6AD 4525 1 0" & vbLf &
            "B6AE 853E 1 0" & vbLf &
            "B6AF 4543 1 0" & vbLf &
            "B6B0 26F94 1 0" & vbLf &
            "B6B1 26FF6 1 0" & vbLf &
            "B6B2 26FF7 1 0" & vbLf &
            "B6B3 26FF8 1 0" & vbLf &
            "B6B4 85D9 1 0" & vbLf &
            "B6B5 85E1 1 0" & vbLf &
            "B6B6 8624 1 0" & vbLf &
            "B6B7 270F4 1 0" & vbLf &
            "B6B8 2710D 1 0" & vbLf &
            "B6B9 8639 1 0" & vbLf &
            "B6BA 27139 1 0" & vbLf &
            "B6BB 865B 1 0" & vbLf &
            "B6BC F936 1 0" & vbLf &
            "B6BD 459D 1 0" & vbLf &
            "B6BE 8687 1 0" & vbLf &
            "B6BF 8689 1 0" & vbLf &
            "B6C0 869D 1 0" & vbLf &
            "B6C1 86E6 1 0" & vbLf &
            "B6C2 45B8 1 0" & vbLf &
            "B6C3 8751 1 0" & vbLf &
            "B6C4 877C 1 0" & vbLf &
            "B6C5 273DA 1 0" & vbLf &
            "B6C6 273DB 1 0" & vbLf &
            "B6C7 273FE 1 0" & vbLf &
            "B6C8 45E5 1 0" & vbLf &
            "B6C9 27410 1 0" & vbLf &
            "B6CA 45EA 1 0" & vbLf &
            "B6CB 27449 1 0" & vbLf &
            "B6CC 87E5 1 0" & vbLf &
            "B6CD 87E6 1 0" & vbLf &
            "B6CE 87EC 1 0" & vbLf &
            "B6CF 87F5 1 0" & vbLf &
            "B6D0 460F 1 0" & vbLf &
            "B6D1 27614 1 0" & vbLf &
            "B6D2 27615 1 0" & vbLf &
            "B6D3 886F 1 0" & vbLf &
            "B6D4 27631 1 0" & vbLf &
            "B6D5 88BC 1 0" & vbLf &
            "B6D6 27684 1 0" & vbLf &
            "B6D7 27693 1 0" & vbLf &
            "B6D8 4641 1 0" & vbLf &
            "B6D9 FA60 1 0" & vbLf &
            "B6DA 2770E 1 0" & vbLf &
            "B6DB 8937 1 0" & vbLf &
            "B6DC 27723 1 0" & vbLf &
            "B6DD 27752 1 0" & vbLf &
            "B6DE 4665 1 0" & vbLf &
            "B6DF 8980 1 0" & vbLf &
            "B6E0 FA61 1 0" & vbLf &
            "B6E1 46A1 1 0" & vbLf &
            "B6E2 46AF 1 0" & vbLf &
            "B6E3 8A21 1 0" & vbLf &
            "B6E4 27985 1 0" & vbLf &
            "B6E5 8AD0 1 0" & vbLf &
            "B6E6 FA62 1 0" & vbLf &
            "B6E7 27A84 1 0" & vbLf &
            "B6E8 8B0D 1 0" & vbLf &
            "B6E9 FA63 1 0" & vbLf &
            "B6EA 470C 1 0" & vbLf &
            "B6EB 8B51 1 0" & vbLf &
            "B6EC 8B69 1 0" & vbLf &
            "B6ED 8B9D 1 0" & vbLf &
            "B6EE 27BB3 1 0" & vbLf &
            "B6EF 27BBE 1 0" & vbLf,
            "B6F0 27BC7 1 0" & vbLf &
            "B6F1 27CB8 1 0" & vbLf &
            "B6F2 4764 1 0" & vbLf &
            "B6F3 FA64 1 0" & vbLf &
            "B6F4 27DA0 1 0" & vbLf &
            "B6F5 8CF1 1 0" & vbLf &
            "B6F6 FA65 1 0" & vbLf &
            "B6F7 27E10 1 0" & vbLf &
            "B6F8 8D0E 1 0" & vbLf &
            "B6F9 27FB7 1 0" & vbLf &
            "B6FA 8E0C 1 0" & vbLf &
            "B6FB 47FD 1 0" & vbLf &
            "B6FC 2808A 1 0" & vbLf &
            "B6FD 280BB 1 0" & vbLf &
            "B6FE 4816 1 0" & vbLf &
            "B741 8E98 1 0" & vbLf &
            "B742 8EB6 1 0" & vbLf &
            "B743 28277 1 0" & vbLf &
            "B744 28282 1 0" & vbLf &
            "B745 4844 1 0" & vbLf &
            "B746 484E 1 0" & vbLf &
            "B747 282F3 1 0" & vbLf &
            "B748 8F2B 1 0" & vbLf &
            "B749 8F4A 1 0" & vbLf &
            "B74A 283CD 1 0" & vbLf &
            "B74B 2840C 1 0" & vbLf &
            "B74C 8FB4 1 0" & vbLf &
            "B74D FA66 1 0" & vbLf &
            "B74E 28455 1 0" & vbLf &
            "B74F FA67 1 0" & vbLf &
            "B750 2856B 1 0" & vbLf &
            "B751 285C8 1 0" & vbLf &
            "B752 285C9 1 0" & vbLf &
            "B753 48B5 1 0" & vbLf &
            "B754 286D7 1 0" & vbLf &
            "B755 90F2 1 0" & vbLf &
            "B756 286FA 1 0" & vbLf &
            "B757 9146 1 0" & vbLf &
            "B758 91C4 1 0" & vbLf &
            "B759 28946 1 0" & vbLf &
            "B75A 28949 1 0" & vbLf &
            "B75B 9217 1 0" & vbLf &
            "B75C 9256 1 0" & vbLf &
            "B75D 2896B 1 0" & vbLf &
            "B75E 28987 1 0" & vbLf &
            "B75F 28988 1 0" & vbLf &
            "B760 289BA 1 0" & vbLf &
            "B761 289BB 1 0" & vbLf &
            "B762 92F7 1 0" & vbLf &
            "B763 9304 1 0" & vbLf &
            "B764 28A1E 1 0" & vbLf &
            "B765 28A29 1 0" & vbLf &
            "B766 934A 1 0" & vbLf &
            "B767 936B 1 0" & vbLf &
            "B768 28A43 1 0" & vbLf &
            "B769 28A71 1 0" & vbLf &
            "B76A 28A99 1 0" & vbLf &
            "B76B 28ACD 1 0" & vbLf &
            "B76C 28ADD 1 0" & vbLf &
            "B76D 28AE4 1 0" & vbLf &
            "B76E 93F1 1 0" & vbLf &
            "B76F 93F5 1 0" & vbLf &
            "B770 28BC1 1 0" & vbLf &
            "B771 28BEF 1 0" & vbLf &
            "B772 9586 1 0" & vbLf &
            "B773 28D10 1 0" & vbLf &
            "B774 28D71 1 0" & vbLf &
            "B775 49B0 1 0" & vbLf &
            "B776 28DFB 1 0" & vbLf &
            "B777 9634 1 0" & vbLf &
            "B778 28E1F 1 0" & vbLf &
            "B779 28E36 1 0" & vbLf &
            "B77A 28E89 1 0" & vbLf &
            "B77B 28EEB 1 0" & vbLf &
            "B77C 49E7 1 0" & vbLf &
            "B77D 28F32 1 0" & vbLf &
            "B77E 96BD 1 0" & vbLf &
            "B77F 49FA 1 0" & vbLf &
            "B780 28FF8 1 0" & vbLf &
            "B781 4A04 1 0" & vbLf &
            "B782 FA68 1 0" & vbLf &
            "B783 9714 1 0" & vbLf &
            "B784 4A29 1 0" & vbLf &
            "B785 9736 1 0" & vbLf &
            "B786 9747 1 0" & vbLf &
            "B787 292A0 1 0" & vbLf &
            "B788 292B1 1 0" & vbLf &
            "B789 FA69 1 0" & vbLf &
            "B78A 9804 1 0" & vbLf &
            "B78B 4ABC 1 0" & vbLf &
            "B78C 29490 1 0" & vbLf &
            "B78D FA6A 1 0" & vbLf &
            "B78E F9D0 1 0" & vbLf &
            "B78F 295CF 1 0" & vbLf &
            "B790 98BC 1 0" & vbLf &
            "B791 98C7 1 0" & vbLf &
            "B792 98CB 1 0" & vbLf &
            "B793 2967F 1 0" & vbLf &
            "B794 98E0 1 0" & vbLf &
            "B795 98F0 1 0" & vbLf &
            "B796 98F1 1 0" & vbLf &
            "B797 4B3B 1 0" & vbLf &
            "B798 296F0 1 0" & vbLf &
            "B799 29719 1 0" & vbLf &
            "B79A 29750 1 0" & vbLf &
            "B79B 99A3 1 0" & vbLf &
            "B79C 298C6 1 0" & vbLf &
            "B79D 99FC 1 0" & vbLf &
            "B79E 9A0A 1 0" & vbLf &
            "B79F 9A1A 1 0" & vbLf &
            "B7A0 9A31 1 0" & vbLf &
            "B7A1 9A52 1 0" & vbLf &
            "B7A2 9A58 1 0" & vbLf &
            "B7A3 4BC2 1 0" & vbLf &
            "B7A4 4BCA 1 0" & vbLf &
            "B7A5 9AB7 1 0" & vbLf &
            "B7A6 4BD2 1 0" & vbLf &
            "B7A7 29A72 1 0" & vbLf &
            "B7A8 4BE8 1 0" & vbLf &
            "B7A9 4C17 1 0" & vbLf &
            "B7AA 4C20 1 0" & vbLf &
            "B7AB 9B76 1 0" & vbLf &
            "B7AC 29DDB 1 0" & vbLf &
            "B7AD 9BEE 1 0" & vbLf &
            "B7AE 29E15 1 0" & vbLf &
            "B7AF 29E3D 1 0" & vbLf &
            "B7B0 29E49 1 0" & vbLf &
            "B7B1 9C1D 1 0" & vbLf &
            "B7B2 29E8A 1 0" & vbLf &
            "B7B3 29EC4 1 0" & vbLf &
            "B7B4 29EDB 1 0" & vbLf &
            "B7B5 29EE9 1 0" & vbLf &
            "B7B6 9C65 1 0" & vbLf &
            "B7B7 9C6D 1 0" & vbLf &
            "B7B8 9C7A 1 0" & vbLf &
            "B7B9 29FCE 1 0" & vbLf &
            "B7BA 4CC4 1 0" & vbLf &
            "B7BB 2A01A 1 0" & vbLf &
            "B7BC 4CD1 1 0" & vbLf &
            "B7BD 2A02F 1 0" & vbLf &
            "B7BE 9D52 1 0" & vbLf &
            "B7BF 2A082 1 0" & vbLf &
            "B7C0 9D73 1 0" & vbLf &
            "B7C1 9D99 1 0" & vbLf &
            "B7C2 2A0F9 1 0" & vbLf &
            "B7C3 9DBD 1 0" & vbLf &
            "B7C4 9DC0 1 0" & vbLf &
            "B7C5 9DE3 1 0" & vbLf &
            "B7C6 2A190 1 0" & vbLf &
            "B7C7 4D07 1 0" & vbLf &
            "B7C8 9E0D 1 0" & vbLf &
            "B7C9 2A38C 1 0" & vbLf &
            "B7CA 9EBD 1 0" & vbLf &
            "B7CB 9EC3 1 0" & vbLf &
            "B7CC 2A437 1 0" & vbLf &
            "B7CD 4D77 1 0" & vbLf &
            "B7CE 2A5F1 1 0" & vbLf &
            "B7CF 2A602 1 0" & vbLf &
            "B7D0 2A61A 1 0" & vbLf &
            "B7D1 2A6B2 1 0" & vbLf &
            "B841 4E02 1 0" & vbLf &
            "B842 4E04 1 0" & vbLf &
            "B843 4E05 1 0" & vbLf &
            "B844 4E0C 1 0" & vbLf &
            "B845 4E12 1 0" & vbLf &
            "B846 4E1F 1 0" & vbLf &
            "B847 4E23 1 0" & vbLf &
            "B848 4E24 1 0" & vbLf &
            "B849 4E2B 1 0" & vbLf &
            "B84A 4E2E 1 0" & vbLf &
            "B84B 4E2F 1 0" & vbLf &
            "B84C 4E30 1 0" & vbLf &
            "B84D 4E35 1 0" & vbLf &
            "B84E 4E40 1 0" & vbLf &
            "B84F 4E41 1 0" & vbLf &
            "B850 4E44 1 0" & vbLf &
            "B851 4E47 1 0" & vbLf &
            "B852 4E51 1 0" & vbLf &
            "B853 4E5A 1 0" & vbLf &
            "B854 4E5C 1 0" & vbLf &
            "B855 4E63 1 0" & vbLf &
            "B856 4E68 1 0" & vbLf &
            "B857 4E69 1 0" & vbLf &
            "B858 4E74 1 0" & vbLf &
            "B859 4E75 1 0" & vbLf &
            "B85A 4E79 1 0" & vbLf &
            "B85B 4E7F 1 0" & vbLf &
            "B85C 4E8D 1 0" & vbLf &
            "B85D 4E96 1 0" & vbLf &
            "B85E 4E97 1 0" & vbLf &
            "B85F 4E9D 1 0" & vbLf &
            "B860 4EAF 1 0" & vbLf &
            "B861 4EB9 1 0" & vbLf &
            "B862 4EC3 1 0" & vbLf &
            "B863 4ED0 1 0" & vbLf &
            "B864 4EDA 1 0" & vbLf &
            "B865 4EDB 1 0" & vbLf &
            "B866 4EE0 1 0" & vbLf &
            "B867 4EE2 1 0" & vbLf &
            "B868 4EE8 1 0" & vbLf &
            "B869 4EEF 1 0" & vbLf &
            "B86A 4EF1 1 0" & vbLf &
            "B86B 4EF3 1 0" & vbLf &
            "B86C 4EF5 1 0" & vbLf &
            "B86D 4EFD 1 0" & vbLf &
            "B86E 4EFE 1 0" & vbLf &
            "B86F 4EFF 1 0" & vbLf &
            "B870 4F02 1 0" & vbLf &
            "B871 4F08 1 0" & vbLf,
            "B872 4F0B 1 0" & vbLf &
            "B873 4F0C 1 0" & vbLf &
            "B874 4F12 1 0" & vbLf &
            "B875 4F15 1 0" & vbLf &
            "B876 4F16 1 0" & vbLf &
            "B877 4F17 1 0" & vbLf &
            "B878 4F19 1 0" & vbLf &
            "B879 4F2E 1 0" & vbLf &
            "B87A 4F31 1 0" & vbLf &
            "B87B 4F33 1 0" & vbLf &
            "B87C 4F35 1 0" & vbLf &
            "B87D 4F37 1 0" & vbLf &
            "B87E 4F3B 1 0" & vbLf &
            "B87F 4F3E 1 0" & vbLf &
            "B880 4F40 1 0" & vbLf &
            "B881 4F42 1 0" & vbLf &
            "B882 4F48 1 0" & vbLf &
            "B883 4F49 1 0" & vbLf &
            "B884 4F4B 1 0" & vbLf &
            "B885 4F4C 1 0" & vbLf &
            "B886 4F52 1 0" & vbLf &
            "B887 4F54 1 0" & vbLf &
            "B888 4F58 1 0" & vbLf &
            "B889 4F5F 1 0" & vbLf &
            "B88A 4F60 1 0" & vbLf &
            "B88B 4F63 1 0" & vbLf &
            "B88C 4F6A 1 0" & vbLf &
            "B88D 4F6C 1 0" & vbLf &
            "B88E 4F6E 1 0" & vbLf &
            "B88F 4F71 1 0" & vbLf &
            "B890 4F77 1 0" & vbLf &
            "B891 4F78 1 0" & vbLf &
            "B892 4F79 1 0" & vbLf &
            "B893 4F7A 1 0" & vbLf &
            "B894 4F7D 1 0" & vbLf &
            "B895 4F7E 1 0" & vbLf &
            "B896 4F81 1 0" & vbLf &
            "B897 4F82 1 0" & vbLf &
            "B898 4F84 1 0" & vbLf &
            "B899 4F85 1 0" & vbLf &
            "B89A 4F89 1 0" & vbLf &
            "B89B 4F8C 1 0" & vbLf &
            "B89C 4F8E 1 0" & vbLf &
            "B89D 4F90 1 0" & vbLf &
            "B89E 4F93 1 0" & vbLf &
            "B89F 4F97 1 0" & vbLf &
            "B8A0 4F99 1 0" & vbLf &
            "B8A1 4F9E 1 0" & vbLf &
            "B8A2 4F9F 1 0" & vbLf &
            "B8A3 4FB2 1 0" & vbLf &
            "B8A4 4FB7 1 0" & vbLf &
            "B8A5 4FB9 1 0" & vbLf &
            "B8A6 4FBB 1 0" & vbLf &
            "B8A7 4FBC 1 0" & vbLf &
            "B8A8 4FBD 1 0" & vbLf &
            "B8A9 4FBE 1 0" & vbLf &
            "B8AA 4FC0 1 0" & vbLf &
            "B8AB 4FC1 1 0" & vbLf &
            "B8AC 4FC5 1 0" & vbLf &
            "B8AD 4FC6 1 0" & vbLf &
            "B8AE 4FC8 1 0" & vbLf &
            "B8AF 4FCB 1 0" & vbLf &
            "B8B0 4FCC 1 0" & vbLf &
            "B8B1 4FCF 1 0" & vbLf &
            "B8B2 4FD2 1 0" & vbLf &
            "B8B3 4FDC 1 0" & vbLf &
            "B8B4 4FE0 1 0" & vbLf &
            "B8B5 4FE2 1 0" & vbLf &
            "B8B6 4FF0 1 0" & vbLf &
            "B8B7 4FF2 1 0" & vbLf &
            "B8B8 4FFC 1 0" & vbLf &
            "B8B9 4FFD 1 0" & vbLf &
            "B8BA 5000 1 0" & vbLf &
            "B8BB 5001 1 0" & vbLf &
            "B8BC 5004 1 0" & vbLf &
            "B8BD 5007 1 0" & vbLf &
            "B8BE 500A 1 0" & vbLf &
            "B8BF 500C 1 0" & vbLf &
            "B8C0 500E 1 0" & vbLf &
            "B8C1 5010 1 0" & vbLf &
            "B8C2 5013 1 0" & vbLf &
            "B8C3 5017 1 0" & vbLf &
            "B8C4 5018 1 0" & vbLf &
            "B8C5 501B 1 0" & vbLf &
            "B8C6 501C 1 0" & vbLf &
            "B8C7 501D 1 0" & vbLf &
            "B8C8 5027 1 0" & vbLf &
            "B8C9 502E 1 0" & vbLf &
            "B8CA 5030 1 0" & vbLf &
            "B8CB 5032 1 0" & vbLf &
            "B8CC 5033 1 0" & vbLf &
            "B8CD 5035 1 0" & vbLf &
            "B8CE 503B 1 0" & vbLf &
            "B8CF 5041 1 0" & vbLf &
            "B8D0 5045 1 0" & vbLf &
            "B8D1 504A 1 0" & vbLf &
            "B8D2 504C 1 0" & vbLf &
            "B8D3 504E 1 0" & vbLf &
            "B8D4 5051 1 0" & vbLf &
            "B8D5 5052 1 0" & vbLf &
            "B8D6 5053 1 0" & vbLf &
            "B8D7 5057 1 0" & vbLf &
            "B8D8 5059 1 0" & vbLf &
            "B8D9 505F 1 0" & vbLf &
            "B8DA 5060 1 0" & vbLf &
            "B8DB 5062 1 0" & vbLf &
            "B8DC 5063 1 0" & vbLf &
            "B8DD 5066 1 0" & vbLf &
            "B8DE 5067 1 0" & vbLf &
            "B8DF 506A 1 0" & vbLf &
            "B8E0 506D 1 0" & vbLf &
            "B8E1 5071 1 0" & vbLf &
            "B8E2 5081 1 0" & vbLf &
            "B8E3 5083 1 0" & vbLf &
            "B8E4 5084 1 0" & vbLf &
            "B8E5 5086 1 0" & vbLf &
            "B8E6 508A 1 0" & vbLf &
            "B8E7 508E 1 0" & vbLf &
            "B8E8 508F 1 0" & vbLf &
            "B8E9 5090 1 0" & vbLf &
            "B8EA 5092 1 0" & vbLf &
            "B8EB 5093 1 0" & vbLf &
            "B8EC 5096 1 0" & vbLf &
            "B8ED 509B 1 0" & vbLf &
            "B8EE 509C 1 0" & vbLf &
            "B8EF 509E 1 0" & vbLf &
            "B8F0 509F 1 0" & vbLf &
            "B8F1 50A0 1 0" & vbLf &
            "B8F2 50A1 1 0" & vbLf &
            "B8F3 50A2 1 0" & vbLf &
            "B8F4 50AA 1 0" & vbLf &
            "B8F5 50AF 1 0" & vbLf &
            "B8F6 50B0 1 0" & vbLf &
            "B8F7 50B9 1 0" & vbLf &
            "B8F8 50BA 1 0" & vbLf &
            "B8F9 50BD 1 0" & vbLf &
            "B8FA 50C0 1 0" & vbLf &
            "B8FB 50C3 1 0" & vbLf &
            "B8FC 50C4 1 0" & vbLf &
            "B8FD 50C7 1 0" & vbLf &
            "B8FE 50CC 1 0" & vbLf &
            "B941 50CE 1 0" & vbLf &
            "B942 50D0 1 0" & vbLf &
            "B943 50D3 1 0" & vbLf &
            "B944 50D4 1 0" & vbLf &
            "B945 50DC 1 0" & vbLf &
            "B946 50DD 1 0" & vbLf &
            "B947 50DF 1 0" & vbLf &
            "B948 50E2 1 0" & vbLf &
            "B949 50E4 1 0" & vbLf &
            "B94A 50E6 1 0" & vbLf &
            "B94B 50E8 1 0" & vbLf &
            "B94C 50E9 1 0" & vbLf &
            "B94D 50EF 1 0" & vbLf &
            "B94E 50F1 1 0" & vbLf &
            "B94F 50F2 1 0" & vbLf &
            "B950 50F6 1 0" & vbLf &
            "B951 50FA 1 0" & vbLf &
            "B952 50FE 1 0" & vbLf &
            "B953 5103 1 0" & vbLf &
            "B954 5106 1 0" & vbLf &
            "B955 5107 1 0" & vbLf &
            "B956 5108 1 0" & vbLf &
            "B957 510B 1 0" & vbLf &
            "B958 510C 1 0" & vbLf &
            "B959 510D 1 0" & vbLf &
            "B95A 510E 1 0" & vbLf &
            "B95B 5110 1 0" & vbLf &
            "B95C 5117 1 0" & vbLf &
            "B95D 5119 1 0" & vbLf &
            "B95E 511B 1 0" & vbLf &
            "B95F 511C 1 0" & vbLf &
            "B960 511D 1 0" & vbLf &
            "B961 511E 1 0" & vbLf &
            "B962 5123 1 0" & vbLf &
            "B963 5127 1 0" & vbLf &
            "B964 5128 1 0" & vbLf &
            "B965 512C 1 0" & vbLf &
            "B966 512D 1 0" & vbLf &
            "B967 512F 1 0" & vbLf &
            "B968 5131 1 0" & vbLf &
            "B969 5133 1 0" & vbLf &
            "B96A 5134 1 0" & vbLf &
            "B96B 5135 1 0" & vbLf &
            "B96C 5138 1 0" & vbLf &
            "B96D 5139 1 0" & vbLf &
            "B96E 5142 1 0" & vbLf &
            "B96F 514F 1 0" & vbLf &
            "B970 5153 1 0" & vbLf &
            "B971 5155 1 0" & vbLf &
            "B972 5157 1 0" & vbLf &
            "B973 5158 1 0" & vbLf &
            "B974 515F 1 0" & vbLf &
            "B975 5166 1 0" & vbLf &
            "B976 517E 1 0" & vbLf &
            "B977 5183 1 0" & vbLf &
            "B978 5184 1 0" & vbLf &
            "B979 518B 1 0" & vbLf &
            "B97A 518E 1 0" & vbLf &
            "B97B 5198 1 0" & vbLf &
            "B97C 51A1 1 0" & vbLf &
            "B97D 51A3 1 0" & vbLf &
            "B97E 51AD 1 0" & vbLf &
            "B97F 51B8 1 0" & vbLf &
            "B980 51BA 1 0" & vbLf &
            "B981 51BC 1 0" & vbLf &
            "B982 51BF 1 0" & vbLf &
            "B983 51C2 1 0" & vbLf &
            "B984 51C8 1 0" & vbLf &
            "B985 51CF 1 0" & vbLf &
            "B986 51D1 1 0" & vbLf &
            "B987 51D2 1 0" & vbLf &
            "B988 51D3 1 0" & vbLf &
            "B989 51D5 1 0" & vbLf &
            "B98A 51D8 1 0" & vbLf,
            "B98B 51DE 1 0" & vbLf &
            "B98C 51E2 1 0" & vbLf &
            "B98D 51E5 1 0" & vbLf &
            "B98E 51EE 1 0" & vbLf &
            "B98F 51F2 1 0" & vbLf &
            "B990 51F3 1 0" & vbLf &
            "B991 51F4 1 0" & vbLf &
            "B992 51F7 1 0" & vbLf &
            "B993 5201 1 0" & vbLf &
            "B994 5202 1 0" & vbLf &
            "B995 5205 1 0" & vbLf &
            "B996 5212 1 0" & vbLf &
            "B997 5213 1 0" & vbLf &
            "B998 5216 1 0" & vbLf &
            "B999 5218 1 0" & vbLf &
            "B99A 5222 1 0" & vbLf &
            "B99B 5228 1 0" & vbLf &
            "B99C 5231 1 0" & vbLf &
            "B99D 5232 1 0" & vbLf &
            "B99E 5235 1 0" & vbLf &
            "B99F 523C 1 0" & vbLf &
            "B9A0 5245 1 0" & vbLf &
            "B9A1 5249 1 0" & vbLf &
            "B9A2 5255 1 0" & vbLf &
            "B9A3 5257 1 0" & vbLf &
            "B9A4 5258 1 0" & vbLf &
            "B9A5 525A 1 0" & vbLf &
            "B9A6 525C 1 0" & vbLf &
            "B9A7 525F 1 0" & vbLf &
            "B9A8 5260 1 0" & vbLf &
            "B9A9 5261 1 0" & vbLf &
            "B9AA 5266 1 0" & vbLf &
            "B9AB 526E 1 0" & vbLf &
            "B9AC 5277 1 0" & vbLf &
            "B9AD 5278 1 0" & vbLf &
            "B9AE 5279 1 0" & vbLf &
            "B9AF 5280 1 0" & vbLf &
            "B9B0 5282 1 0" & vbLf &
            "B9B1 5285 1 0" & vbLf &
            "B9B2 528A 1 0" & vbLf &
            "B9B3 528C 1 0" & vbLf &
            "B9B4 5293 1 0" & vbLf &
            "B9B5 5295 1 0" & vbLf &
            "B9B6 5296 1 0" & vbLf &
            "B9B7 5297 1 0" & vbLf &
            "B9B8 5298 1 0" & vbLf &
            "B9B9 529A 1 0" & vbLf &
            "B9BA 52A4 1 0" & vbLf &
            "B9BB 52A5 1 0" & vbLf &
            "B9BC 52A7 1 0" & vbLf &
            "B9BD 52B0 1 0" & vbLf &
            "B9BE 52B6 1 0" & vbLf &
            "B9BF 52B7 1 0" & vbLf &
            "B9C0 52B8 1 0" & vbLf &
            "B9C1 52BA 1 0" & vbLf &
            "B9C2 52BB 1 0" & vbLf &
            "B9C3 52BD 1 0" & vbLf &
            "B9C4 52C4 1 0" & vbLf &
            "B9C5 52C6 1 0" & vbLf &
            "B9C6 52C8 1 0" & vbLf &
            "B9C7 52CC 1 0" & vbLf &
            "B9C8 52CF 1 0" & vbLf &
            "B9C9 52D1 1 0" & vbLf &
            "B9CA 52D4 1 0" & vbLf &
            "B9CB 52D6 1 0" & vbLf &
            "B9CC 52DC 1 0" & vbLf &
            "B9CD 52E1 1 0" & vbLf &
            "B9CE 52E5 1 0" & vbLf &
            "B9CF 52E8 1 0" & vbLf &
            "B9D0 52E9 1 0" & vbLf &
            "B9D1 52EA 1 0" & vbLf &
            "B9D2 52EC 1 0" & vbLf &
            "B9D3 52F0 1 0" & vbLf &
            "B9D4 52F1 1 0" & vbLf &
            "B9D5 52F4 1 0" & vbLf &
            "B9D6 52F6 1 0" & vbLf &
            "B9D7 52F7 1 0" & vbLf &
            "B9D8 5303 1 0" & vbLf &
            "B9D9 530A 1 0" & vbLf &
            "B9DA 530B 1 0" & vbLf &
            "B9DB 530C 1 0" & vbLf &
            "B9DC 5311 1 0" & vbLf &
            "B9DD 5313 1 0" & vbLf &
            "B9DE 5318 1 0" & vbLf &
            "B9DF 531B 1 0" & vbLf &
            "B9E0 531C 1 0" & vbLf &
            "B9E1 531E 1 0" & vbLf &
            "B9E2 531F 1 0" & vbLf &
            "B9E3 5325 1 0" & vbLf &
            "B9E4 5327 1 0" & vbLf &
            "B9E5 5328 1 0" & vbLf &
            "B9E6 5329 1 0" & vbLf &
            "B9E7 532B 1 0" & vbLf &
            "B9E8 532C 1 0" & vbLf &
            "B9E9 532D 1 0" & vbLf &
            "B9EA 5330 1 0" & vbLf &
            "B9EB 5332 1 0" & vbLf &
            "B9EC 5335 1 0" & vbLf &
            "B9ED 533C 1 0" & vbLf &
            "B9EE 533D 1 0" & vbLf &
            "B9EF 533E 1 0" & vbLf &
            "B9F0 5342 1 0" & vbLf &
            "B9F1 534B 1 0" & vbLf &
            "B9F2 534C 1 0" & vbLf &
            "B9F3 5359 1 0" & vbLf &
            "B9F4 535B 1 0" & vbLf &
            "B9F5 5361 1 0" & vbLf &
            "B9F6 5363 1 0" & vbLf &
            "B9F7 5365 1 0" & vbLf &
            "B9F8 536C 1 0" & vbLf &
            "B9F9 536D 1 0" & vbLf &
            "B9FA 5379 1 0" & vbLf &
            "B9FB 537E 1 0" & vbLf &
            "B9FC 5383 1 0" & vbLf &
            "B9FD 5387 1 0" & vbLf &
            "B9FE 5388 1 0" & vbLf &
            "BA41 538E 1 0" & vbLf &
            "BA42 5394 1 0" & vbLf &
            "BA43 5399 1 0" & vbLf &
            "BA44 539D 1 0" & vbLf &
            "BA45 53A1 1 0" & vbLf &
            "BA46 53A4 1 0" & vbLf &
            "BA47 53AA 1 0" & vbLf &
            "BA48 53AB 1 0" & vbLf &
            "BA49 53AF 1 0" & vbLf &
            "BA4A 53B4 1 0" & vbLf &
            "BA4B 53B5 1 0" & vbLf &
            "BA4C 53B7 1 0" & vbLf &
            "BA4D 53B8 1 0" & vbLf &
            "BA4E 53BA 1 0" & vbLf &
            "BA4F 53BD 1 0" & vbLf &
            "BA50 53C0 1 0" & vbLf &
            "BA51 53C5 1 0" & vbLf &
            "BA52 53CF 1 0" & vbLf &
            "BA53 53D2 1 0" & vbLf &
            "BA54 53D3 1 0" & vbLf &
            "BA55 53D5 1 0" & vbLf &
            "BA56 53DA 1 0" & vbLf &
            "BA57 53DE 1 0" & vbLf &
            "BA58 53E0 1 0" & vbLf &
            "BA59 53E6 1 0" & vbLf &
            "BA5A 53E7 1 0" & vbLf &
            "BA5B 53F5 1 0" & vbLf &
            "BA5C 5402 1 0" & vbLf &
            "BA5D 5413 1 0" & vbLf &
            "BA5E 541A 1 0" & vbLf &
            "BA5F 5421 1 0" & vbLf &
            "BA60 5427 1 0" & vbLf &
            "BA61 5428 1 0" & vbLf &
            "BA62 542A 1 0" & vbLf &
            "BA63 542F 1 0" & vbLf &
            "BA64 5431 1 0" & vbLf &
            "BA65 5434 1 0" & vbLf &
            "BA66 5435 1 0" & vbLf &
            "BA67 5443 1 0" & vbLf &
            "BA68 5444 1 0" & vbLf &
            "BA69 5447 1 0" & vbLf &
            "BA6A 544D 1 0" & vbLf &
            "BA6B 544F 1 0" & vbLf &
            "BA6C 545E 1 0" & vbLf &
            "BA6D 5462 1 0" & vbLf &
            "BA6E 5464 1 0" & vbLf &
            "BA6F 5466 1 0" & vbLf &
            "BA70 5467 1 0" & vbLf &
            "BA71 5469 1 0" & vbLf &
            "BA72 546B 1 0" & vbLf &
            "BA73 546D 1 0" & vbLf &
            "BA74 546E 1 0" & vbLf &
            "BA75 5474 1 0" & vbLf &
            "BA76 547F 1 0" & vbLf &
            "BA77 5481 1 0" & vbLf &
            "BA78 5483 1 0" & vbLf &
            "BA79 5485 1 0" & vbLf &
            "BA7A 5488 1 0" & vbLf &
            "BA7B 5489 1 0" & vbLf &
            "BA7C 548D 1 0" & vbLf &
            "BA7D 5491 1 0" & vbLf &
            "BA7E 5495 1 0" & vbLf &
            "BA7F 5496 1 0" & vbLf &
            "BA80 549F 1 0" & vbLf &
            "BA81 54A1 1 0" & vbLf &
            "BA82 54A6 1 0" & vbLf &
            "BA83 54A7 1 0" & vbLf &
            "BA84 54AA 1 0" & vbLf &
            "BA85 54AD 1 0" & vbLf &
            "BA86 54AE 1 0" & vbLf &
            "BA87 54B1 1 0" & vbLf &
            "BA88 54B7 1 0" & vbLf &
            "BA89 54B9 1 0" & vbLf &
            "BA8A 54BA 1 0" & vbLf &
            "BA8B 54BB 1 0" & vbLf &
            "BA8C 54BF 1 0" & vbLf &
            "BA8D 54C6 1 0" & vbLf &
            "BA8E 54CA 1 0" & vbLf &
            "BA8F 54CD 1 0" & vbLf &
            "BA90 54CE 1 0" & vbLf &
            "BA91 54E0 1 0" & vbLf &
            "BA92 54EA 1 0" & vbLf &
            "BA93 54EC 1 0" & vbLf &
            "BA94 54EF 1 0" & vbLf &
            "BA95 54F6 1 0" & vbLf &
            "BA96 54FC 1 0" & vbLf &
            "BA97 54FE 1 0" & vbLf &
            "BA98 5500 1 0" & vbLf &
            "BA99 5501 1 0" & vbLf &
            "BA9A 5505 1 0" & vbLf &
            "BA9B 5508 1 0" & vbLf &
            "BA9C 5509 1 0" & vbLf &
            "BA9D 550C 1 0" & vbLf &
            "BA9E 550D 1 0" & vbLf &
            "BA9F 550E 1 0" & vbLf &
            "BAA0 5515 1 0" & vbLf &
            "BAA1 552A 1 0" & vbLf &
            "BAA2 552B 1 0" & vbLf &
            "BAA3 5532 1 0" & vbLf,
            "BAA4 5535 1 0" & vbLf &
            "BAA5 5536 1 0" & vbLf &
            "BAA6 553B 1 0" & vbLf &
            "BAA7 553C 1 0" & vbLf &
            "BAA8 553D 1 0" & vbLf &
            "BAA9 5541 1 0" & vbLf &
            "BAAA 5547 1 0" & vbLf &
            "BAAB 5549 1 0" & vbLf &
            "BAAC 554A 1 0" & vbLf &
            "BAAD 554D 1 0" & vbLf &
            "BAAE 5550 1 0" & vbLf &
            "BAAF 5551 1 0" & vbLf &
            "BAB0 5558 1 0" & vbLf &
            "BAB1 555A 1 0" & vbLf &
            "BAB2 555B 1 0" & vbLf &
            "BAB3 555E 1 0" & vbLf &
            "BAB4 5560 1 0" & vbLf &
            "BAB5 5561 1 0" & vbLf &
            "BAB6 5564 1 0" & vbLf &
            "BAB7 5566 1 0" & vbLf &
            "BAB8 557F 1 0" & vbLf &
            "BAB9 5581 1 0" & vbLf &
            "BABA 5582 1 0" & vbLf &
            "BABB 5588 1 0" & vbLf &
            "BABC 558E 1 0" & vbLf &
            "BABD 558F 1 0" & vbLf &
            "BABE 5591 1 0" & vbLf &
            "BABF 5592 1 0" & vbLf &
            "BAC0 5593 1 0" & vbLf &
            "BAC1 5594 1 0" & vbLf &
            "BAC2 5597 1 0" & vbLf &
            "BAC3 55A3 1 0" & vbLf &
            "BAC4 55A4 1 0" & vbLf &
            "BAC5 55AD 1 0" & vbLf &
            "BAC6 55B2 1 0" & vbLf &
            "BAC7 55BF 1 0" & vbLf &
            "BAC8 55C1 1 0" & vbLf &
            "BAC9 55C3 1 0" & vbLf &
            "BACA 55C6 1 0" & vbLf &
            "BACB 55C9 1 0" & vbLf &
            "BACC 55CB 1 0" & vbLf &
            "BACD 55CC 1 0" & vbLf &
            "BACE 55CE 1 0" & vbLf &
            "BACF 55D1 1 0" & vbLf &
            "BAD0 55D2 1 0" & vbLf &
            "BAD1 55D3 1 0" & vbLf &
            "BAD2 55D7 1 0" & vbLf &
            "BAD3 55D8 1 0" & vbLf &
            "BAD4 55DB 1 0" & vbLf &
            "BAD5 55DE 1 0" & vbLf &
            "BAD6 55E2 1 0" & vbLf &
            "BAD7 55E9 1 0" & vbLf &
            "BAD8 55F6 1 0" & vbLf &
            "BAD9 55FF 1 0" & vbLf &
            "BADA 5605 1 0" & vbLf &
            "BADB 5608 1 0" & vbLf &
            "BADC 560A 1 0" & vbLf &
            "BADD 560D 1 0" & vbLf &
            "BADE 560E 1 0" & vbLf &
            "BADF 560F 1 0" & vbLf &
            "BAE0 5610 1 0" & vbLf &
            "BAE1 5611 1 0" & vbLf &
            "BAE2 5612 1 0" & vbLf &
            "BAE3 5619 1 0" & vbLf &
            "BAE4 562C 1 0" & vbLf &
            "BAE5 5630 1 0" & vbLf &
            "BAE6 5633 1 0" & vbLf &
            "BAE7 5635 1 0" & vbLf &
            "BAE8 5637 1 0" & vbLf &
            "BAE9 5639 1 0" & vbLf &
            "BAEA 563B 1 0" & vbLf &
            "BAEB 563C 1 0" & vbLf &
            "BAEC 563D 1 0" & vbLf &
            "BAED 563F 1 0" & vbLf &
            "BAEE 5640 1 0" & vbLf &
            "BAEF 5641 1 0" & vbLf &
            "BAF0 5643 1 0" & vbLf &
            "BAF1 5644 1 0" & vbLf &
            "BAF2 5646 1 0" & vbLf &
            "BAF3 5649 1 0" & vbLf &
            "BAF4 564B 1 0" & vbLf &
            "BAF5 564D 1 0" & vbLf &
            "BAF6 564F 1 0" & vbLf &
            "BAF7 5654 1 0" & vbLf &
            "BAF8 565E 1 0" & vbLf &
            "BAF9 5660 1 0" & vbLf &
            "BAFA 5661 1 0" & vbLf &
            "BAFB 5662 1 0" & vbLf &
            "BAFC 5663 1 0" & vbLf &
            "BAFD 5666 1 0" & vbLf &
            "BAFE 5669 1 0" & vbLf &
            "BB41 566D 1 0" & vbLf &
            "BB42 566F 1 0" & vbLf &
            "BB43 5671 1 0" & vbLf &
            "BB44 5672 1 0" & vbLf &
            "BB45 5675 1 0" & vbLf &
            "BB46 5684 1 0" & vbLf &
            "BB47 5685 1 0" & vbLf &
            "BB48 5688 1 0" & vbLf &
            "BB49 568B 1 0" & vbLf &
            "BB4A 568C 1 0" & vbLf &
            "BB4B 5695 1 0" & vbLf &
            "BB4C 5699 1 0" & vbLf &
            "BB4D 569A 1 0" & vbLf &
            "BB4E 569D 1 0" & vbLf &
            "BB4F 569E 1 0" & vbLf &
            "BB50 569F 1 0" & vbLf &
            "BB51 56A6 1 0" & vbLf &
            "BB52 56A7 1 0" & vbLf &
            "BB53 56A8 1 0" & vbLf &
            "BB54 56A9 1 0" & vbLf &
            "BB55 56AB 1 0" & vbLf &
            "BB56 56AC 1 0" & vbLf &
            "BB57 56AD 1 0" & vbLf &
            "BB58 56B1 1 0" & vbLf &
            "BB59 56B3 1 0" & vbLf &
            "BB5A 56B7 1 0" & vbLf &
            "BB5B 56BE 1 0" & vbLf &
            "BB5C 56C5 1 0" & vbLf &
            "BB5D 56C9 1 0" & vbLf &
            "BB5E 56CA 1 0" & vbLf &
            "BB5F 56CB 1 0" & vbLf &
            "BB60 56CC 1 0" & vbLf &
            "BB61 56CD 1 0" & vbLf &
            "BB62 56CF 1 0" & vbLf &
            "BB63 56D0 1 0" & vbLf &
            "BB64 56D9 1 0" & vbLf &
            "BB65 56DC 1 0" & vbLf &
            "BB66 56DD 1 0" & vbLf &
            "BB67 56DF 1 0" & vbLf &
            "BB68 56E1 1 0" & vbLf &
            "BB69 56E4 1 0" & vbLf &
            "BB6A 56E5 1 0" & vbLf &
            "BB6B 56E6 1 0" & vbLf &
            "BB6C 56E7 1 0" & vbLf &
            "BB6D 56E8 1 0" & vbLf &
            "BB6E 56EB 1 0" & vbLf &
            "BB6F 56ED 1 0" & vbLf &
            "BB70 56F1 1 0" & vbLf &
            "BB71 56F6 1 0" & vbLf &
            "BB72 56F7 1 0" & vbLf &
            "BB73 5701 1 0" & vbLf &
            "BB74 5702 1 0" & vbLf &
            "BB75 5707 1 0" & vbLf &
            "BB76 570A 1 0" & vbLf &
            "BB77 570C 1 0" & vbLf &
            "BB78 5711 1 0" & vbLf &
            "BB79 5715 1 0" & vbLf &
            "BB7A 571A 1 0" & vbLf &
            "BB7B 571B 1 0" & vbLf &
            "BB7C 571D 1 0" & vbLf &
            "BB7D 5720 1 0" & vbLf &
            "BB7E 5722 1 0" & vbLf &
            "BB7F 5723 1 0" & vbLf &
            "BB80 5724 1 0" & vbLf &
            "BB81 5725 1 0" & vbLf &
            "BB82 5729 1 0" & vbLf &
            "BB83 572A 1 0" & vbLf &
            "BB84 572C 1 0" & vbLf &
            "BB85 572E 1 0" & vbLf &
            "BB86 572F 1 0" & vbLf &
            "BB87 5733 1 0" & vbLf &
            "BB88 5734 1 0" & vbLf &
            "BB89 573D 1 0" & vbLf &
            "BB8A 573E 1 0" & vbLf &
            "BB8B 573F 1 0" & vbLf &
            "BB8C 5745 1 0" & vbLf &
            "BB8D 5746 1 0" & vbLf &
            "BB8E 574C 1 0" & vbLf &
            "BB8F 574D 1 0" & vbLf &
            "BB90 5752 1 0" & vbLf &
            "BB91 5762 1 0" & vbLf &
            "BB92 5767 1 0" & vbLf &
            "BB93 5768 1 0" & vbLf &
            "BB94 576B 1 0" & vbLf &
            "BB95 576D 1 0" & vbLf &
            "BB96 576E 1 0" & vbLf &
            "BB97 576F 1 0" & vbLf &
            "BB98 5770 1 0" & vbLf &
            "BB99 5771 1 0" & vbLf &
            "BB9A 5773 1 0" & vbLf &
            "BB9B 5774 1 0" & vbLf &
            "BB9C 5775 1 0" & vbLf &
            "BB9D 5777 1 0" & vbLf &
            "BB9E 5779 1 0" & vbLf &
            "BB9F 577A 1 0" & vbLf &
            "BBA0 577B 1 0" & vbLf &
            "BBA1 577C 1 0" & vbLf &
            "BBA2 577E 1 0" & vbLf &
            "BBA3 5781 1 0" & vbLf &
            "BBA4 5783 1 0" & vbLf &
            "BBA5 578C 1 0" & vbLf &
            "BBA6 5794 1 0" & vbLf &
            "BBA7 5795 1 0" & vbLf &
            "BBA8 5797 1 0" & vbLf &
            "BBA9 5799 1 0" & vbLf &
            "BBAA 579A 1 0" & vbLf &
            "BBAB 579C 1 0" & vbLf &
            "BBAC 579D 1 0" & vbLf &
            "BBAD 579E 1 0" & vbLf &
            "BBAE 579F 1 0" & vbLf &
            "BBAF 57A1 1 0" & vbLf &
            "BBB0 57A7 1 0" & vbLf &
            "BBB1 57A8 1 0" & vbLf &
            "BBB2 57A9 1 0" & vbLf &
            "BBB3 57B8 1 0" & vbLf &
            "BBB4 57BD 1 0" & vbLf &
            "BBB5 57CC 1 0" & vbLf &
            "BBB6 57CF 1 0" & vbLf &
            "BBB7 57D5 1 0" & vbLf &
            "BBB8 57DD 1 0" & vbLf &
            "BBB9 57DE 1 0" & vbLf &
            "BBBA 57E1 1 0" & vbLf &
            "BBBB 57E4 1 0" & vbLf &
            "BBBC 57E6 1 0" & vbLf,
            "BBBD 57E7 1 0" & vbLf &
            "BBBE 57E9 1 0" & vbLf &
            "BBBF 57ED 1 0" & vbLf &
            "BBC0 57F0 1 0" & vbLf &
            "BBC1 57F5 1 0" & vbLf &
            "BBC2 57F6 1 0" & vbLf &
            "BBC3 57F8 1 0" & vbLf &
            "BBC4 57FD 1 0" & vbLf &
            "BBC5 57FE 1 0" & vbLf &
            "BBC6 57FF 1 0" & vbLf &
            "BBC7 5803 1 0" & vbLf &
            "BBC8 5804 1 0" & vbLf &
            "BBC9 5808 1 0" & vbLf &
            "BBCA 5809 1 0" & vbLf &
            "BBCB 580C 1 0" & vbLf &
            "BBCC 580D 1 0" & vbLf &
            "BBCD 581B 1 0" & vbLf &
            "BBCE 581E 1 0" & vbLf &
            "BBCF 581F 1 0" & vbLf &
            "BBD0 5820 1 0" & vbLf &
            "BBD1 5826 1 0" & vbLf &
            "BBD2 5827 1 0" & vbLf &
            "BBD3 582D 1 0" & vbLf &
            "BBD4 5832 1 0" & vbLf &
            "BBD5 5839 1 0" & vbLf &
            "BBD6 583F 1 0" & vbLf &
            "BBD7 5849 1 0" & vbLf &
            "BBD8 584C 1 0" & vbLf &
            "BBD9 584D 1 0" & vbLf &
            "BBDA 584F 1 0" & vbLf &
            "BBDB 5850 1 0" & vbLf &
            "BBDC 5855 1 0" & vbLf &
            "BBDD 585F 1 0" & vbLf &
            "BBDE 5861 1 0" & vbLf &
            "BBDF 5864 1 0" & vbLf &
            "BBE0 5867 1 0" & vbLf &
            "BBE1 5868 1 0" & vbLf &
            "BBE2 5878 1 0" & vbLf &
            "BBE3 587C 1 0" & vbLf &
            "BBE4 587F 1 0" & vbLf &
            "BBE5 5880 1 0" & vbLf &
            "BBE6 5881 1 0" & vbLf &
            "BBE7 5887 1 0" & vbLf &
            "BBE8 5888 1 0" & vbLf &
            "BBE9 5889 1 0" & vbLf &
            "BBEA 588A 1 0" & vbLf &
            "BBEB 588C 1 0" & vbLf &
            "BBEC 588D 1 0" & vbLf &
            "BBED 588F 1 0" & vbLf &
            "BBEE 5890 1 0" & vbLf &
            "BBEF 5894 1 0" & vbLf &
            "BBF0 5896 1 0" & vbLf &
            "BBF1 589D 1 0" & vbLf &
            "BBF2 58A0 1 0" & vbLf &
            "BBF3 58A1 1 0" & vbLf &
            "BBF4 58A2 1 0" & vbLf &
            "BBF5 58A6 1 0" & vbLf &
            "BBF6 58A9 1 0" & vbLf &
            "BBF7 58B1 1 0" & vbLf &
            "BBF8 58BC 1 0" & vbLf &
            "BBF9 58C2 1 0" & vbLf &
            "BBFA 58C4 1 0" & vbLf &
            "BBFB 58C8 1 0" & vbLf &
            "BBFC 58CD 1 0" & vbLf &
            "BBFD 58CE 1 0" & vbLf &
            "BBFE 58D0 1 0" & vbLf &
            "BC41 58D2 1 0" & vbLf &
            "BC42 58D4 1 0" & vbLf &
            "BC43 58D6 1 0" & vbLf &
            "BC44 58DA 1 0" & vbLf &
            "BC45 58DD 1 0" & vbLf &
            "BC46 58E1 1 0" & vbLf &
            "BC47 58E2 1 0" & vbLf &
            "BC48 58E9 1 0" & vbLf &
            "BC49 58F3 1 0" & vbLf &
            "BC4A 5905 1 0" & vbLf &
            "BC4B 5906 1 0" & vbLf &
            "BC4C 590C 1 0" & vbLf &
            "BC4D 5912 1 0" & vbLf &
            "BC4E 5913 1 0" & vbLf &
            "BC4F 5914 1 0" & vbLf &
            "BC50 591D 1 0" & vbLf &
            "BC51 5921 1 0" & vbLf &
            "BC52 5923 1 0" & vbLf &
            "BC53 5924 1 0" & vbLf &
            "BC54 5928 1 0" & vbLf &
            "BC55 592F 1 0" & vbLf &
            "BC56 5930 1 0" & vbLf &
            "BC57 5933 1 0" & vbLf &
            "BC58 5935 1 0" & vbLf &
            "BC59 5936 1 0" & vbLf &
            "BC5A 593F 1 0" & vbLf &
            "BC5B 5943 1 0" & vbLf &
            "BC5C 5946 1 0" & vbLf &
            "BC5D 5952 1 0" & vbLf &
            "BC5E 5959 1 0" & vbLf &
            "BC5F 595E 1 0" & vbLf &
            "BC60 595F 1 0" & vbLf &
            "BC61 5961 1 0" & vbLf &
            "BC62 596B 1 0" & vbLf &
            "BC63 596D 1 0" & vbLf &
            "BC64 596F 1 0" & vbLf &
            "BC65 5972 1 0" & vbLf &
            "BC66 5975 1 0" & vbLf &
            "BC67 5976 1 0" & vbLf &
            "BC68 5979 1 0" & vbLf &
            "BC69 597B 1 0" & vbLf &
            "BC6A 597C 1 0" & vbLf &
            "BC6B 598B 1 0" & vbLf &
            "BC6C 598C 1 0" & vbLf &
            "BC6D 598E 1 0" & vbLf &
            "BC6E 5992 1 0" & vbLf &
            "BC6F 5995 1 0" & vbLf &
            "BC70 5997 1 0" & vbLf &
            "BC71 599F 1 0" & vbLf &
            "BC72 59A7 1 0" & vbLf &
            "BC73 59AD 1 0" & vbLf &
            "BC74 59AE 1 0" & vbLf &
            "BC75 59AF 1 0" & vbLf &
            "BC76 59B0 1 0" & vbLf &
            "BC77 59B3 1 0" & vbLf &
            "BC78 59B7 1 0" & vbLf &
            "BC79 59BC 1 0" & vbLf &
            "BC7A 59C1 1 0" & vbLf &
            "BC7B 59C3 1 0" & vbLf &
            "BC7C 59C4 1 0" & vbLf &
            "BC7D 59C8 1 0" & vbLf &
            "BC7E 59CA 1 0" & vbLf &
            "BC7F 59CD 1 0" & vbLf &
            "BC80 59D2 1 0" & vbLf &
            "BC81 59DD 1 0" & vbLf &
            "BC82 59DE 1 0" & vbLf &
            "BC83 59DF 1 0" & vbLf &
            "BC84 59E3 1 0" & vbLf &
            "BC85 59E4 1 0" & vbLf &
            "BC86 59E7 1 0" & vbLf &
            "BC87 59EE 1 0" & vbLf &
            "BC88 59EF 1 0" & vbLf &
            "BC89 59F1 1 0" & vbLf &
            "BC8A 59F2 1 0" & vbLf &
            "BC8B 59F4 1 0" & vbLf &
            "BC8C 59F7 1 0" & vbLf &
            "BC8D 5A00 1 0" & vbLf &
            "BC8E 5A04 1 0" & vbLf &
            "BC8F 5A0C 1 0" & vbLf &
            "BC90 5A0D 1 0" & vbLf &
            "BC91 5A0E 1 0" & vbLf &
            "BC92 5A12 1 0" & vbLf &
            "BC93 5A13 1 0" & vbLf &
            "BC94 5A1E 1 0" & vbLf &
            "BC95 5A23 1 0" & vbLf &
            "BC96 5A24 1 0" & vbLf &
            "BC97 5A27 1 0" & vbLf &
            "BC98 5A28 1 0" & vbLf &
            "BC99 5A2A 1 0" & vbLf &
            "BC9A 5A2D 1 0" & vbLf &
            "BC9B 5A30 1 0" & vbLf &
            "BC9C 5A44 1 0" & vbLf &
            "BC9D 5A45 1 0" & vbLf &
            "BC9E 5A47 1 0" & vbLf &
            "BC9F 5A48 1 0" & vbLf &
            "BCA0 5A4C 1 0" & vbLf &
            "BCA1 5A50 1 0" & vbLf &
            "BCA2 5A55 1 0" & vbLf &
            "BCA3 5A5E 1 0" & vbLf &
            "BCA4 5A63 1 0" & vbLf &
            "BCA5 5A65 1 0" & vbLf &
            "BCA6 5A67 1 0" & vbLf &
            "BCA7 5A6D 1 0" & vbLf &
            "BCA8 5A77 1 0" & vbLf &
            "BCA9 5A7A 1 0" & vbLf &
            "BCAA 5A7B 1 0" & vbLf &
            "BCAB 5A7E 1 0" & vbLf &
            "BCAC 5A8B 1 0" & vbLf &
            "BCAD 5A90 1 0" & vbLf &
            "BCAE 5A93 1 0" & vbLf &
            "BCAF 5A96 1 0" & vbLf &
            "BCB0 5A99 1 0" & vbLf &
            "BCB1 5A9C 1 0" & vbLf &
            "BCB2 5A9E 1 0" & vbLf &
            "BCB3 5A9F 1 0" & vbLf &
            "BCB4 5AA0 1 0" & vbLf &
            "BCB5 5AA2 1 0" & vbLf &
            "BCB6 5AA7 1 0" & vbLf &
            "BCB7 5AAC 1 0" & vbLf &
            "BCB8 5AB1 1 0" & vbLf &
            "BCB9 5AB2 1 0" & vbLf &
            "BCBA 5AB3 1 0" & vbLf &
            "BCBB 5AB5 1 0" & vbLf &
            "BCBC 5AB8 1 0" & vbLf &
            "BCBD 5ABA 1 0" & vbLf &
            "BCBE 5ABB 1 0" & vbLf &
            "BCBF 5ABF 1 0" & vbLf &
            "BCC0 5AC4 1 0" & vbLf &
            "BCC1 5AC6 1 0" & vbLf &
            "BCC2 5AC8 1 0" & vbLf &
            "BCC3 5ACF 1 0" & vbLf &
            "BCC4 5ADA 1 0" & vbLf &
            "BCC5 5ADC 1 0" & vbLf &
            "BCC6 5AE0 1 0" & vbLf &
            "BCC7 5AE5 1 0" & vbLf &
            "BCC8 5AEA 1 0" & vbLf &
            "BCC9 5AEE 1 0" & vbLf &
            "BCCA 5AF5 1 0" & vbLf &
            "BCCB 5AF6 1 0" & vbLf &
            "BCCC 5AFD 1 0" & vbLf &
            "BCCD 5B00 1 0" & vbLf &
            "BCCE 5B01 1 0" & vbLf &
            "BCCF 5B08 1 0" & vbLf &
            "BCD0 5B17 1 0" & vbLf &
            "BCD1 5B19 1 0" & vbLf &
            "BCD2 5B1B 1 0" & vbLf &
            "BCD3 5B1D 1 0" & vbLf &
            "BCD4 5B21 1 0" & vbLf &
            "BCD5 5B25 1 0" & vbLf,
            "BCD6 5B2D 1 0" & vbLf &
            "BCD7 5B34 1 0" & vbLf &
            "BCD8 5B38 1 0" & vbLf &
            "BCD9 5B41 1 0" & vbLf &
            "BCDA 5B4B 1 0" & vbLf &
            "BCDB 5B4C 1 0" & vbLf &
            "BCDC 5B52 1 0" & vbLf &
            "BCDD 5B5E 1 0" & vbLf &
            "BCDE 5B68 1 0" & vbLf &
            "BCDF 5B6E 1 0" & vbLf &
            "BCE0 5B6F 1 0" & vbLf &
            "BCE1 5B7C 1 0" & vbLf &
            "BCE2 5B7D 1 0" & vbLf &
            "BCE3 5B7E 1 0" & vbLf &
            "BCE4 5B7F 1 0" & vbLf &
            "BCE5 5B81 1 0" & vbLf &
            "BCE6 5B84 1 0" & vbLf &
            "BCE7 5B86 1 0" & vbLf &
            "BCE8 5B8A 1 0" & vbLf &
            "BCE9 5B8E 1 0" & vbLf &
            "BCEA 5B90 1 0" & vbLf &
            "BCEB 5B91 1 0" & vbLf &
            "BCEC 5B93 1 0" & vbLf &
            "BCED 5B94 1 0" & vbLf &
            "BCEE 5B96 1 0" & vbLf &
            "BCEF 5BA8 1 0" & vbLf &
            "BCF0 5BA9 1 0" & vbLf &
            "BCF1 5BAC 1 0" & vbLf &
            "BCF2 5BAD 1 0" & vbLf &
            "BCF3 5BAF 1 0" & vbLf &
            "BCF4 5BB1 1 0" & vbLf &
            "BCF5 5BB2 1 0" & vbLf &
            "BCF6 5BB7 1 0" & vbLf &
            "BCF7 5BBA 1 0" & vbLf &
            "BCF8 5BBC 1 0" & vbLf &
            "BCF9 5BC1 1 0" & vbLf &
            "BCFA 5BCD 1 0" & vbLf &
            "BCFB 5BCF 1 0" & vbLf &
            "BCFC 5BD6 1 0" & vbLf &
            "BCFD 5BD7 1 0" & vbLf &
            "BCFE 5BD9 1 0" & vbLf &
            "BD41 5BDA 1 0" & vbLf &
            "BD42 5BE0 1 0" & vbLf &
            "BD43 5BEF 1 0" & vbLf &
            "BD44 5BF1 1 0" & vbLf &
            "BD45 5BF4 1 0" & vbLf &
            "BD46 5BFD 1 0" & vbLf &
            "BD47 5C0C 1 0" & vbLf &
            "BD48 5C17 1 0" & vbLf &
            "BD49 5C1F 1 0" & vbLf &
            "BD4A 5C23 1 0" & vbLf &
            "BD4B 5C26 1 0" & vbLf &
            "BD4C 5C29 1 0" & vbLf &
            "BD4D 5C2B 1 0" & vbLf &
            "BD4E 5C2C 1 0" & vbLf &
            "BD4F 5C2E 1 0" & vbLf &
            "BD50 5C30 1 0" & vbLf &
            "BD51 5C32 1 0" & vbLf &
            "BD52 5C35 1 0" & vbLf &
            "BD53 5C36 1 0" & vbLf &
            "BD54 5C59 1 0" & vbLf &
            "BD55 5C5A 1 0" & vbLf &
            "BD56 5C5C 1 0" & vbLf &
            "BD57 5C62 1 0" & vbLf &
            "BD58 5C63 1 0" & vbLf &
            "BD59 5C67 1 0" & vbLf &
            "BD5A 5C68 1 0" & vbLf &
            "BD5B 5C69 1 0" & vbLf &
            "BD5C 5C6D 1 0" & vbLf &
            "BD5D 5C70 1 0" & vbLf &
            "BD5E 5C74 1 0" & vbLf &
            "BD5F 5C75 1 0" & vbLf &
            "BD60 5C7A 1 0" & vbLf &
            "BD61 5C7B 1 0" & vbLf &
            "BD62 5C7C 1 0" & vbLf &
            "BD63 5C7D 1 0" & vbLf &
            "BD64 5C87 1 0" & vbLf &
            "BD65 5C88 1 0" & vbLf &
            "BD66 5C8A 1 0" & vbLf &
            "BD67 5C8F 1 0" & vbLf &
            "BD68 5C92 1 0" & vbLf &
            "BD69 5C9D 1 0" & vbLf &
            "BD6A 5C9F 1 0" & vbLf &
            "BD6B 5CA0 1 0" & vbLf &
            "BD6C 5CA2 1 0" & vbLf &
            "BD6D 5CA3 1 0" & vbLf &
            "BD6E 5CAA 1 0" & vbLf &
            "BD6F 5CB2 1 0" & vbLf &
            "BD70 5CB4 1 0" & vbLf &
            "BD71 5CB5 1 0" & vbLf &
            "BD72 5CC9 1 0" & vbLf &
            "BD73 5CCB 1 0" & vbLf &
            "BD74 5CD2 1 0" & vbLf &
            "BD75 5CD7 1 0" & vbLf &
            "BD76 5CDD 1 0" & vbLf &
            "BD77 5CEE 1 0" & vbLf &
            "BD78 5CF1 1 0" & vbLf &
            "BD79 5CF2 1 0" & vbLf &
            "BD7A 5CF4 1 0" & vbLf &
            "BD7B 5D01 1 0" & vbLf &
            "BD7C 5D06 1 0" & vbLf &
            "BD7D 5D0D 1 0" & vbLf &
            "BD7E 5D12 1 0" & vbLf &
            "BD7F 5D23 1 0" & vbLf &
            "BD80 5D24 1 0" & vbLf &
            "BD81 5D26 1 0" & vbLf &
            "BD82 5D2B 1 0" & vbLf &
            "BD83 5D31 1 0" & vbLf &
            "BD84 5D34 1 0" & vbLf &
            "BD85 5D39 1 0" & vbLf &
            "BD86 5D3D 1 0" & vbLf &
            "BD87 5D3F 1 0" & vbLf &
            "BD88 5D43 1 0" & vbLf &
            "BD89 5D46 1 0" & vbLf &
            "BD8A 5D48 1 0" & vbLf &
            "BD8B 5D4A 1 0" & vbLf &
            "BD8C 5D51 1 0" & vbLf &
            "BD8D 5D55 1 0" & vbLf &
            "BD8E 5D59 1 0" & vbLf &
            "BD8F 5D5F 1 0" & vbLf &
            "BD90 5D60 1 0" & vbLf &
            "BD91 5D61 1 0" & vbLf &
            "BD92 5D62 1 0" & vbLf &
            "BD93 5D64 1 0" & vbLf &
            "BD94 5D6A 1 0" & vbLf &
            "BD95 5D70 1 0" & vbLf &
            "BD96 5D79 1 0" & vbLf &
            "BD97 5D7A 1 0" & vbLf &
            "BD98 5D7E 1 0" & vbLf &
            "BD99 5D7F 1 0" & vbLf &
            "BD9A 5D81 1 0" & vbLf &
            "BD9B 5D83 1 0" & vbLf &
            "BD9C 5D88 1 0" & vbLf &
            "BD9D 5D8A 1 0" & vbLf &
            "BD9E 5D92 1 0" & vbLf &
            "BD9F 5D93 1 0" & vbLf &
            "BDA0 5D94 1 0" & vbLf &
            "BDA1 5D95 1 0" & vbLf &
            "BDA2 5D99 1 0" & vbLf &
            "BDA3 5D9B 1 0" & vbLf &
            "BDA4 5D9F 1 0" & vbLf &
            "BDA5 5DA0 1 0" & vbLf &
            "BDA6 5DA7 1 0" & vbLf &
            "BDA7 5DAB 1 0" & vbLf &
            "BDA8 5DB0 1 0" & vbLf &
            "BDA9 5DB2 1 0" & vbLf &
            "BDAA 5DB4 1 0" & vbLf &
            "BDAB 5DC3 1 0" & vbLf &
            "BDAC 5DC7 1 0" & vbLf &
            "BDAD 5DCB 1 0" & vbLf &
            "BDAE 5DCE 1 0" & vbLf &
            "BDAF 5DD8 1 0" & vbLf &
            "BDB0 5DD9 1 0" & vbLf &
            "BDB1 5DE0 1 0" & vbLf &
            "BDB2 5DE4 1 0" & vbLf &
            "BDB3 5DE9 1 0" & vbLf &
            "BDB4 5DF8 1 0" & vbLf &
            "BDB5 5DF9 1 0" & vbLf &
            "BDB6 5E00 1 0" & vbLf &
            "BDB7 5E07 1 0" & vbLf &
            "BDB8 5E0D 1 0" & vbLf &
            "BDB9 5E12 1 0" & vbLf &
            "BDBA 5E14 1 0" & vbLf &
            "BDBB 5E15 1 0" & vbLf &
            "BDBC 5E18 1 0" & vbLf &
            "BDBD 5E1F 1 0" & vbLf &
            "BDBE 5E20 1 0" & vbLf &
            "BDBF 5E28 1 0" & vbLf &
            "BDC0 5E2E 1 0" & vbLf &
            "BDC1 5E32 1 0" & vbLf &
            "BDC2 5E35 1 0" & vbLf &
            "BDC3 5E3E 1 0" & vbLf &
            "BDC4 5E49 1 0" & vbLf &
            "BDC5 5E4B 1 0" & vbLf &
            "BDC6 5E50 1 0" & vbLf &
            "BDC7 5E51 1 0" & vbLf &
            "BDC8 5E56 1 0" & vbLf &
            "BDC9 5E58 1 0" & vbLf &
            "BDCA 5E5B 1 0" & vbLf &
            "BDCB 5E5C 1 0" & vbLf &
            "BDCC 5E5E 1 0" & vbLf &
            "BDCD 5E68 1 0" & vbLf &
            "BDCE 5E6A 1 0" & vbLf &
            "BDCF 5E6B 1 0" & vbLf &
            "BDD0 5E6C 1 0" & vbLf &
            "BDD1 5E6D 1 0" & vbLf &
            "BDD2 5E6E 1 0" & vbLf &
            "BDD3 5E70 1 0" & vbLf &
            "BDD4 5E80 1 0" & vbLf &
            "BDD5 5E8B 1 0" & vbLf &
            "BDD6 5E8E 1 0" & vbLf &
            "BDD7 5EA2 1 0" & vbLf &
            "BDD8 5EA4 1 0" & vbLf &
            "BDD9 5EA5 1 0" & vbLf &
            "BDDA 5EA8 1 0" & vbLf &
            "BDDB 5EAA 1 0" & vbLf &
            "BDDC 5EAC 1 0" & vbLf &
            "BDDD 5EB1 1 0" & vbLf &
            "BDDE 5EB3 1 0" & vbLf &
            "BDDF 5EBD 1 0" & vbLf &
            "BDE0 5EBE 1 0" & vbLf &
            "BDE1 5EBF 1 0" & vbLf &
            "BDE2 5EC6 1 0" & vbLf &
            "BDE3 5ECB 1 0" & vbLf &
            "BDE4 5ECC 1 0" & vbLf &
            "BDE5 5ECE 1 0" & vbLf &
            "BDE6 5ED1 1 0" & vbLf &
            "BDE7 5ED2 1 0" & vbLf &
            "BDE8 5ED4 1 0" & vbLf &
            "BDE9 5ED5 1 0" & vbLf &
            "BDEA 5EDC 1 0" & vbLf &
            "BDEB 5EDE 1 0" & vbLf &
            "BDEC 5EE5 1 0" & vbLf &
            "BDED 5EEB 1 0" & vbLf &
            "BDEE 5F02 1 0" & vbLf,
            "BDEF 5F06 1 0" & vbLf &
            "BDF0 5F07 1 0" & vbLf &
            "BDF1 5F08 1 0" & vbLf &
            "BDF2 5F0E 1 0" & vbLf &
            "BDF3 5F19 1 0" & vbLf &
            "BDF4 5F1C 1 0" & vbLf &
            "BDF5 5F1D 1 0" & vbLf &
            "BDF6 5F22 1 0" & vbLf &
            "BDF7 5F23 1 0" & vbLf &
            "BDF8 5F24 1 0" & vbLf &
            "BDF9 5F28 1 0" & vbLf &
            "BDFA 5F2B 1 0" & vbLf &
            "BDFB 5F2C 1 0" & vbLf &
            "BDFC 5F2E 1 0" & vbLf &
            "BDFD 5F30 1 0" & vbLf &
            "BDFE 5F36 1 0" & vbLf &
            "BE41 5F3B 1 0" & vbLf &
            "BE42 5F3D 1 0" & vbLf &
            "BE43 5F3F 1 0" & vbLf &
            "BE44 5F40 1 0" & vbLf &
            "BE45 5F44 1 0" & vbLf &
            "BE46 5F47 1 0" & vbLf &
            "BE47 5F4D 1 0" & vbLf &
            "BE48 5F50 1 0" & vbLf &
            "BE49 5F54 1 0" & vbLf &
            "BE4A 5F58 1 0" & vbLf &
            "BE4B 5F5B 1 0" & vbLf &
            "BE4C 5F60 1 0" & vbLf &
            "BE4D 5F63 1 0" & vbLf &
            "BE4E 5F64 1 0" & vbLf &
            "BE4F 5F6F 1 0" & vbLf &
            "BE50 5F72 1 0" & vbLf &
            "BE51 5F74 1 0" & vbLf &
            "BE52 5F75 1 0" & vbLf &
            "BE53 5F78 1 0" & vbLf &
            "BE54 5F7A 1 0" & vbLf &
            "BE55 5F7D 1 0" & vbLf &
            "BE56 5F7E 1 0" & vbLf &
            "BE57 5F89 1 0" & vbLf &
            "BE58 5F8D 1 0" & vbLf &
            "BE59 5F8F 1 0" & vbLf &
            "BE5A 5F96 1 0" & vbLf &
            "BE5B 5F9C 1 0" & vbLf &
            "BE5C 5F9D 1 0" & vbLf &
            "BE5D 5FA2 1 0" & vbLf &
            "BE5E 5FA4 1 0" & vbLf &
            "BE5F 5FA7 1 0" & vbLf &
            "BE60 5FAB 1 0" & vbLf &
            "BE61 5FAC 1 0" & vbLf &
            "BE62 5FAF 1 0" & vbLf &
            "BE63 5FB0 1 0" & vbLf &
            "BE64 5FB1 1 0" & vbLf &
            "BE65 5FB8 1 0" & vbLf &
            "BE66 5FC4 1 0" & vbLf &
            "BE67 5FC7 1 0" & vbLf &
            "BE68 5FC8 1 0" & vbLf &
            "BE69 5FC9 1 0" & vbLf &
            "BE6A 5FCB 1 0" & vbLf &
            "BE6B 5FD0 1 0" & vbLf &
            "BE6C 5FD1 1 0" & vbLf &
            "BE6D 5FD2 1 0" & vbLf &
            "BE6E 5FD3 1 0" & vbLf &
            "BE6F 5FD4 1 0" & vbLf &
            "BE70 5FE1 1 0" & vbLf &
            "BE71 5FE2 1 0" & vbLf &
            "BE72 5FE8 1 0" & vbLf &
            "BE73 5FE9 1 0" & vbLf &
            "BE74 5FEA 1 0" & vbLf &
            "BE75 5FEC 1 0" & vbLf &
            "BE76 5FED 1 0" & vbLf &
            "BE77 5FEE 1 0" & vbLf &
            "BE78 5FEF 1 0" & vbLf &
            "BE79 5FF2 1 0" & vbLf &
            "BE7A 5FF3 1 0" & vbLf &
            "BE7B 5FF6 1 0" & vbLf &
            "BE7C 5FFA 1 0" & vbLf &
            "BE7D 5FFC 1 0" & vbLf &
            "BE7E 6007 1 0" & vbLf &
            "BE7F 600A 1 0" & vbLf &
            "BE80 600D 1 0" & vbLf &
            "BE81 6013 1 0" & vbLf &
            "BE82 6014 1 0" & vbLf &
            "BE83 6017 1 0" & vbLf &
            "BE84 6018 1 0" & vbLf &
            "BE85 601A 1 0" & vbLf &
            "BE86 601F 1 0" & vbLf &
            "BE87 6024 1 0" & vbLf &
            "BE88 602D 1 0" & vbLf &
            "BE89 6033 1 0" & vbLf &
            "BE8A 6035 1 0" & vbLf &
            "BE8B 6040 1 0" & vbLf &
            "BE8C 6047 1 0" & vbLf &
            "BE8D 6048 1 0" & vbLf &
            "BE8E 6049 1 0" & vbLf &
            "BE8F 604C 1 0" & vbLf &
            "BE90 6051 1 0" & vbLf &
            "BE91 6054 1 0" & vbLf &
            "BE92 6056 1 0" & vbLf &
            "BE93 6057 1 0" & vbLf &
            "BE94 6061 1 0" & vbLf &
            "BE95 6067 1 0" & vbLf &
            "BE96 6071 1 0" & vbLf &
            "BE97 607E 1 0" & vbLf &
            "BE98 607F 1 0" & vbLf &
            "BE99 6082 1 0" & vbLf &
            "BE9A 6086 1 0" & vbLf &
            "BE9B 6088 1 0" & vbLf &
            "BE9C 608E 1 0" & vbLf &
            "BE9D 6091 1 0" & vbLf &
            "BE9E 6093 1 0" & vbLf &
            "BE9F 6095 1 0" & vbLf &
            "BEA0 6098 1 0" & vbLf &
            "BEA1 609D 1 0" & vbLf &
            "BEA2 609E 1 0" & vbLf &
            "BEA3 60A2 1 0" & vbLf &
            "BEA4 60A4 1 0" & vbLf &
            "BEA5 60A5 1 0" & vbLf &
            "BEA6 60A8 1 0" & vbLf &
            "BEA7 60B0 1 0" & vbLf &
            "BEA8 60B1 1 0" & vbLf &
            "BEA9 60B7 1 0" & vbLf &
            "BEAA 60BB 1 0" & vbLf &
            "BEAB 60BE 1 0" & vbLf &
            "BEAC 60C2 1 0" & vbLf &
            "BEAD 60C4 1 0" & vbLf &
            "BEAE 60C8 1 0" & vbLf &
            "BEAF 60C9 1 0" & vbLf &
            "BEB0 60CA 1 0" & vbLf &
            "BEB1 60CB 1 0" & vbLf &
            "BEB2 60CE 1 0" & vbLf &
            "BEB3 60CF 1 0" & vbLf &
            "BEB4 60D4 1 0" & vbLf &
            "BEB5 60D9 1 0" & vbLf &
            "BEB6 60DB 1 0" & vbLf &
            "BEB7 60DD 1 0" & vbLf &
            "BEB8 60E2 1 0" & vbLf &
            "BEB9 60E5 1 0" & vbLf &
            "BEBA 60F5 1 0" & vbLf &
            "BEBB 60F8 1 0" & vbLf &
            "BEBC 60FC 1 0" & vbLf &
            "BEBD 60FD 1 0" & vbLf &
            "BEBE 6102 1 0" & vbLf &
            "BEBF 6107 1 0" & vbLf &
            "BEC0 610A 1 0" & vbLf &
            "BEC1 610C 1 0" & vbLf &
            "BEC2 6110 1 0" & vbLf &
            "BEC3 6112 1 0" & vbLf &
            "BEC4 6113 1 0" & vbLf &
            "BEC5 6114 1 0" & vbLf &
            "BEC6 6116 1 0" & vbLf &
            "BEC7 6117 1 0" & vbLf &
            "BEC8 6119 1 0" & vbLf &
            "BEC9 611C 1 0" & vbLf &
            "BECA 611E 1 0" & vbLf &
            "BECB 6122 1 0" & vbLf &
            "BECC 612A 1 0" & vbLf &
            "BECD 612B 1 0" & vbLf &
            "BECE 6131 1 0" & vbLf &
            "BECF 6135 1 0" & vbLf &
            "BED0 6136 1 0" & vbLf &
            "BED1 6139 1 0" & vbLf &
            "BED2 6141 1 0" & vbLf &
            "BED3 6145 1 0" & vbLf &
            "BED4 6146 1 0" & vbLf &
            "BED5 6149 1 0" & vbLf &
            "BED6 615E 1 0" & vbLf &
            "BED7 6160 1 0" & vbLf &
            "BED8 616C 1 0" & vbLf &
            "BED9 6172 1 0" & vbLf &
            "BEDA 6178 1 0" & vbLf &
            "BEDB 617B 1 0" & vbLf &
            "BEDC 617C 1 0" & vbLf &
            "BEDD 617F 1 0" & vbLf &
            "BEDE 6180 1 0" & vbLf &
            "BEDF 6181 1 0" & vbLf &
            "BEE0 6183 1 0" & vbLf &
            "BEE1 6184 1 0" & vbLf &
            "BEE2 618B 1 0" & vbLf &
            "BEE3 618D 1 0" & vbLf &
            "BEE4 6192 1 0" & vbLf &
            "BEE5 6193 1 0" & vbLf &
            "BEE6 6197 1 0" & vbLf &
            "BEE7 619C 1 0" & vbLf &
            "BEE8 619D 1 0" & vbLf &
            "BEE9 619F 1 0" & vbLf &
            "BEEA 61A0 1 0" & vbLf &
            "BEEB 61A5 1 0" & vbLf &
            "BEEC 61A8 1 0" & vbLf &
            "BEED 61AA 1 0" & vbLf &
            "BEEE 61AD 1 0" & vbLf &
            "BEEF 61B8 1 0" & vbLf &
            "BEF0 61B9 1 0" & vbLf &
            "BEF1 61BC 1 0" & vbLf &
            "BEF2 61C0 1 0" & vbLf &
            "BEF3 61C1 1 0" & vbLf &
            "BEF4 61C2 1 0" & vbLf &
            "BEF5 61CE 1 0" & vbLf &
            "BEF6 61CF 1 0" & vbLf &
            "BEF7 61D5 1 0" & vbLf &
            "BEF8 61DC 1 0" & vbLf &
            "BEF9 61DD 1 0" & vbLf &
            "BEFA 61DE 1 0" & vbLf &
            "BEFB 61DF 1 0" & vbLf &
            "BEFC 61E1 1 0" & vbLf &
            "BEFD 61E2 1 0" & vbLf &
            "BEFE 61E5 1 0" & vbLf &
            "BF41 61E7 1 0" & vbLf &
            "BF42 61E9 1 0" & vbLf &
            "BF43 61EC 1 0" & vbLf &
            "BF44 61ED 1 0" & vbLf &
            "BF45 61EF 1 0" & vbLf &
            "BF46 6201 1 0" & vbLf &
            "BF47 6203 1 0" & vbLf &
            "BF48 6204 1 0" & vbLf &
            "BF49 6207 1 0" & vbLf,
            "BF4A 6215 1 0" & vbLf &
            "BF4B 621C 1 0" & vbLf &
            "BF4C 6220 1 0" & vbLf &
            "BF4D 6222 1 0" & vbLf &
            "BF4E 6223 1 0" & vbLf &
            "BF4F 6227 1 0" & vbLf &
            "BF50 6229 1 0" & vbLf &
            "BF51 622B 1 0" & vbLf &
            "BF52 6239 1 0" & vbLf &
            "BF53 623D 1 0" & vbLf &
            "BF54 6242 1 0" & vbLf &
            "BF55 6243 1 0" & vbLf &
            "BF56 6244 1 0" & vbLf &
            "BF57 6246 1 0" & vbLf &
            "BF58 624C 1 0" & vbLf &
            "BF59 6250 1 0" & vbLf &
            "BF5A 6251 1 0" & vbLf &
            "BF5B 6252 1 0" & vbLf &
            "BF5C 6254 1 0" & vbLf &
            "BF5D 6256 1 0" & vbLf &
            "BF5E 625A 1 0" & vbLf &
            "BF5F 625C 1 0" & vbLf &
            "BF60 6264 1 0" & vbLf &
            "BF61 626D 1 0" & vbLf &
            "BF62 626F 1 0" & vbLf &
            "BF63 6273 1 0" & vbLf &
            "BF64 627A 1 0" & vbLf &
            "BF65 627D 1 0" & vbLf &
            "BF66 628D 1 0" & vbLf &
            "BF67 628E 1 0" & vbLf &
            "BF68 628F 1 0" & vbLf &
            "BF69 6290 1 0" & vbLf &
            "BF6A 62A8 1 0" & vbLf &
            "BF6B 62B3 1 0" & vbLf &
            "BF6C 62B6 1 0" & vbLf &
            "BF6D 62B7 1 0" & vbLf &
            "BF6E 62BA 1 0" & vbLf &
            "BF6F 62BE 1 0" & vbLf &
            "BF70 62BF 1 0" & vbLf &
            "BF71 62C4 1 0" & vbLf &
            "BF72 62CE 1 0" & vbLf &
            "BF73 62D5 1 0" & vbLf &
            "BF74 62D6 1 0" & vbLf &
            "BF75 62DA 1 0" & vbLf &
            "BF76 62EA 1 0" & vbLf &
            "BF77 62F2 1 0" & vbLf &
            "BF78 62F4 1 0" & vbLf &
            "BF79 62FC 1 0" & vbLf &
            "BF7A 62FD 1 0" & vbLf &
            "BF7B 6303 1 0" & vbLf &
            "BF7C 6304 1 0" & vbLf &
            "BF7D 630A 1 0" & vbLf &
            "BF7E 630B 1 0" & vbLf &
            "BF7F 630D 1 0" & vbLf &
            "BF80 6310 1 0" & vbLf &
            "BF81 6313 1 0" & vbLf &
            "BF82 6316 1 0" & vbLf &
            "BF83 6318 1 0" & vbLf &
            "BF84 6329 1 0" & vbLf &
            "BF85 632A 1 0" & vbLf &
            "BF86 632D 1 0" & vbLf &
            "BF87 6335 1 0" & vbLf &
            "BF88 6336 1 0" & vbLf &
            "BF89 6339 1 0" & vbLf &
            "BF8A 633C 1 0" & vbLf &
            "BF8B 6341 1 0" & vbLf &
            "BF8C 6342 1 0" & vbLf &
            "BF8D 6343 1 0" & vbLf &
            "BF8E 6344 1 0" & vbLf &
            "BF8F 6346 1 0" & vbLf &
            "BF90 634A 1 0" & vbLf &
            "BF91 634B 1 0" & vbLf &
            "BF92 634E 1 0" & vbLf &
            "BF93 6352 1 0" & vbLf &
            "BF94 6353 1 0" & vbLf &
            "BF95 6354 1 0" & vbLf &
            "BF96 6358 1 0" & vbLf &
            "BF97 635B 1 0" & vbLf &
            "BF98 6365 1 0" & vbLf &
            "BF99 6366 1 0" & vbLf &
            "BF9A 636C 1 0" & vbLf &
            "BF9B 636D 1 0" & vbLf &
            "BF9C 6371 1 0" & vbLf &
            "BF9D 6374 1 0" & vbLf &
            "BF9E 6375 1 0" & vbLf &
            "BF9F 6378 1 0" & vbLf &
            "BFA0 637C 1 0" & vbLf &
            "BFA1 637D 1 0" & vbLf &
            "BFA2 637F 1 0" & vbLf &
            "BFA3 6382 1 0" & vbLf &
            "BFA4 6384 1 0" & vbLf &
            "BFA5 6387 1 0" & vbLf &
            "BFA6 638A 1 0" & vbLf &
            "BFA7 6390 1 0" & vbLf &
            "BFA8 6394 1 0" & vbLf &
            "BFA9 6395 1 0" & vbLf &
            "BFAA 6399 1 0" & vbLf &
            "BFAB 639A 1 0" & vbLf &
            "BFAC 639E 1 0" & vbLf &
            "BFAD 63A4 1 0" & vbLf &
            "BFAE 63A6 1 0" & vbLf &
            "BFAF 63AD 1 0" & vbLf &
            "BFB0 63AE 1 0" & vbLf &
            "BFB1 63AF 1 0" & vbLf &
            "BFB2 63BD 1 0" & vbLf &
            "BFB3 63C1 1 0" & vbLf &
            "BFB4 63C5 1 0" & vbLf &
            "BFB5 63C8 1 0" & vbLf &
            "BFB6 63CE 1 0" & vbLf &
            "BFB7 63D1 1 0" & vbLf &
            "BFB8 63D3 1 0" & vbLf &
            "BFB9 63D4 1 0" & vbLf &
            "BFBA 63D5 1 0" & vbLf &
            "BFBB 63DC 1 0" & vbLf &
            "BFBC 63E0 1 0" & vbLf &
            "BFBD 63E5 1 0" & vbLf &
            "BFBE 63EA 1 0" & vbLf &
            "BFBF 63EC 1 0" & vbLf &
            "BFC0 63F2 1 0" & vbLf &
            "BFC1 63F3 1 0" & vbLf &
            "BFC2 63F8 1 0" & vbLf &
            "BFC3 63F9 1 0" & vbLf &
            "BFC4 6409 1 0" & vbLf &
            "BFC5 640A 1 0" & vbLf &
            "BFC6 6410 1 0" & vbLf &
            "BFC7 6412 1 0" & vbLf &
            "BFC8 6414 1 0" & vbLf &
            "BFC9 6418 1 0" & vbLf &
            "BFCA 641E 1 0" & vbLf &
            "BFCB 6420 1 0" & vbLf &
            "BFCC 6422 1 0" & vbLf &
            "BFCD 6424 1 0" & vbLf &
            "BFCE 6425 1 0" & vbLf &
            "BFCF 6429 1 0" & vbLf &
            "BFD0 642A 1 0" & vbLf &
            "BFD1 642F 1 0" & vbLf &
            "BFD2 6430 1 0" & vbLf &
            "BFD3 6435 1 0" & vbLf &
            "BFD4 643D 1 0" & vbLf &
            "BFD5 643F 1 0" & vbLf &
            "BFD6 644B 1 0" & vbLf &
            "BFD7 644F 1 0" & vbLf &
            "BFD8 6451 1 0" & vbLf &
            "BFD9 6452 1 0" & vbLf &
            "BFDA 6453 1 0" & vbLf &
            "BFDB 6454 1 0" & vbLf &
            "BFDC 645A 1 0" & vbLf &
            "BFDD 645B 1 0" & vbLf &
            "BFDE 645C 1 0" & vbLf &
            "BFDF 645D 1 0" & vbLf &
            "BFE0 645F 1 0" & vbLf &
            "BFE1 6461 1 0" & vbLf &
            "BFE2 6463 1 0" & vbLf &
            "BFE3 646D 1 0" & vbLf &
            "BFE4 6473 1 0" & vbLf &
            "BFE5 6474 1 0" & vbLf &
            "BFE6 647B 1 0" & vbLf &
            "BFE7 647D 1 0" & vbLf &
            "BFE8 6485 1 0" & vbLf &
            "BFE9 6487 1 0" & vbLf &
            "BFEA 648F 1 0" & vbLf &
            "BFEB 6490 1 0" & vbLf &
            "BFEC 6491 1 0" & vbLf &
            "BFED 6498 1 0" & vbLf &
            "BFEE 6499 1 0" & vbLf &
            "BFEF 649B 1 0" & vbLf &
            "BFF0 649F 1 0" & vbLf &
            "BFF1 64A1 1 0" & vbLf &
            "BFF2 64A3 1 0" & vbLf &
            "BFF3 64A6 1 0" & vbLf &
            "BFF4 64A8 1 0" & vbLf &
            "BFF5 64AC 1 0" & vbLf &
            "BFF6 64B3 1 0" & vbLf &
            "BFF7 64BD 1 0" & vbLf &
            "BFF8 64BE 1 0" & vbLf &
            "BFF9 64BF 1 0" & vbLf &
            "BFFA 64C4 1 0" & vbLf &
            "BFFB 64C9 1 0" & vbLf &
            "BFFC 64CA 1 0" & vbLf &
            "BFFD 64CB 1 0" & vbLf &
            "BFFE 64CC 1 0" & vbLf &
            "C041 64D0 1 0" & vbLf &
            "C042 64D1 1 0" & vbLf &
            "C043 64D5 1 0" & vbLf &
            "C044 64D7 1 0" & vbLf &
            "C045 64E4 1 0" & vbLf &
            "C046 64E5 1 0" & vbLf &
            "C047 64E9 1 0" & vbLf &
            "C048 64EA 1 0" & vbLf &
            "C049 64ED 1 0" & vbLf &
            "C04A 64F0 1 0" & vbLf &
            "C04B 64F5 1 0" & vbLf &
            "C04C 64F7 1 0" & vbLf &
            "C04D 64FB 1 0" & vbLf &
            "C04E 64FF 1 0" & vbLf &
            "C04F 6501 1 0" & vbLf &
            "C050 6504 1 0" & vbLf &
            "C051 6508 1 0" & vbLf &
            "C052 6509 1 0" & vbLf &
            "C053 650A 1 0" & vbLf &
            "C054 650F 1 0" & vbLf &
            "C055 6513 1 0" & vbLf &
            "C056 6514 1 0" & vbLf &
            "C057 6516 1 0" & vbLf &
            "C058 6519 1 0" & vbLf &
            "C059 651B 1 0" & vbLf &
            "C05A 651E 1 0" & vbLf &
            "C05B 651F 1 0" & vbLf &
            "C05C 6522 1 0" & vbLf &
            "C05D 6526 1 0" & vbLf &
            "C05E 6529 1 0" & vbLf &
            "C05F 652E 1 0" & vbLf &
            "C060 6531 1 0" & vbLf &
            "C061 653A 1 0" & vbLf &
            "C062 653C 1 0" & vbLf,
            "C063 653D 1 0" & vbLf &
            "C064 6543 1 0" & vbLf &
            "C065 6547 1 0" & vbLf &
            "C066 6549 1 0" & vbLf &
            "C067 6550 1 0" & vbLf &
            "C068 6552 1 0" & vbLf &
            "C069 6554 1 0" & vbLf &
            "C06A 655F 1 0" & vbLf &
            "C06B 6560 1 0" & vbLf &
            "C06C 6567 1 0" & vbLf &
            "C06D 656B 1 0" & vbLf &
            "C06E 657A 1 0" & vbLf &
            "C06F 657D 1 0" & vbLf &
            "C070 6581 1 0" & vbLf &
            "C071 6585 1 0" & vbLf &
            "C072 658A 1 0" & vbLf &
            "C073 6592 1 0" & vbLf &
            "C074 6595 1 0" & vbLf &
            "C075 6598 1 0" & vbLf &
            "C076 659D 1 0" & vbLf &
            "C077 65A0 1 0" & vbLf &
            "C078 65A3 1 0" & vbLf &
            "C079 65A6 1 0" & vbLf &
            "C07A 65AE 1 0" & vbLf &
            "C07B 65B2 1 0" & vbLf &
            "C07C 65B3 1 0" & vbLf &
            "C07D 65B4 1 0" & vbLf &
            "C07E 65BF 1 0" & vbLf &
            "C07F 65C2 1 0" & vbLf &
            "C080 65C8 1 0" & vbLf &
            "C081 65C9 1 0" & vbLf &
            "C082 65CE 1 0" & vbLf &
            "C083 65D0 1 0" & vbLf &
            "C084 65D4 1 0" & vbLf &
            "C085 65D6 1 0" & vbLf &
            "C086 65D8 1 0" & vbLf &
            "C087 65DF 1 0" & vbLf &
            "C088 65F0 1 0" & vbLf &
            "C089 65F2 1 0" & vbLf &
            "C08A 65F4 1 0" & vbLf &
            "C08B 65F5 1 0" & vbLf &
            "C08C 65F9 1 0" & vbLf &
            "C08D 65FE 1 0" & vbLf &
            "C08E 65FF 1 0" & vbLf &
            "C08F 6604 1 0" & vbLf &
            "C090 6608 1 0" & vbLf &
            "C091 660D 1 0" & vbLf &
            "C092 6611 1 0" & vbLf &
            "C093 6612 1 0" & vbLf &
            "C094 6616 1 0" & vbLf &
            "C095 661D 1 0" & vbLf &
            "C096 6621 1 0" & vbLf &
            "C097 6622 1 0" & vbLf &
            "C098 6623 1 0" & vbLf &
            "C099 6626 1 0" & vbLf &
            "C09A 6629 1 0" & vbLf &
            "C09B 662A 1 0" & vbLf &
            "C09C 662B 1 0" & vbLf &
            "C09D 662C 1 0" & vbLf &
            "C09E 6630 1 0" & vbLf &
            "C09F 6633 1 0" & vbLf &
            "C0A0 6637 1 0" & vbLf &
            "C0A1 6639 1 0" & vbLf &
            "C0A2 6640 1 0" & vbLf &
            "C0A3 6645 1 0" & vbLf &
            "C0A4 6646 1 0" & vbLf &
            "C0A5 664A 1 0" & vbLf &
            "C0A6 664C 1 0" & vbLf &
            "C0A7 664E 1 0" & vbLf &
            "C0A8 6651 1 0" & vbLf &
            "C0A9 6658 1 0" & vbLf &
            "C0AA 665B 1 0" & vbLf &
            "C0AB 665C 1 0" & vbLf &
            "C0AC 6660 1 0" & vbLf &
            "C0AD 6661 1 0" & vbLf &
            "C0AE 666A 1 0" & vbLf &
            "C0AF 666B 1 0" & vbLf &
            "C0B0 666C 1 0" & vbLf &
            "C0B1 6675 1 0" & vbLf &
            "C0B2 6677 1 0" & vbLf &
            "C0B3 6678 1 0" & vbLf &
            "C0B4 6679 1 0" & vbLf &
            "C0B5 667B 1 0" & vbLf &
            "C0B6 667C 1 0" & vbLf &
            "C0B7 667E 1 0" & vbLf &
            "C0B8 667F 1 0" & vbLf &
            "C0B9 6680 1 0" & vbLf &
            "C0BA 668B 1 0" & vbLf &
            "C0BB 668C 1 0" & vbLf &
            "C0BC 668D 1 0" & vbLf &
            "C0BD 6690 1 0" & vbLf &
            "C0BE 6692 1 0" & vbLf &
            "C0BF 669A 1 0" & vbLf &
            "C0C0 669B 1 0" & vbLf &
            "C0C1 669C 1 0" & vbLf &
            "C0C2 669F 1 0" & vbLf &
            "C0C3 66A4 1 0" & vbLf &
            "C0C4 66AD 1 0" & vbLf &
            "C0C5 66B1 1 0" & vbLf &
            "C0C6 66B5 1 0" & vbLf &
            "C0C7 66BB 1 0" & vbLf &
            "C0C8 66C0 1 0" & vbLf &
            "C0C9 66C2 1 0" & vbLf &
            "C0CA 66C3 1 0" & vbLf &
            "C0CB 66C8 1 0" & vbLf &
            "C0CC 66CC 1 0" & vbLf &
            "C0CD 66CE 1 0" & vbLf &
            "C0CE 66CF 1 0" & vbLf &
            "C0CF 66D4 1 0" & vbLf &
            "C0D0 66DB 1 0" & vbLf &
            "C0D1 66DF 1 0" & vbLf &
            "C0D2 66E8 1 0" & vbLf &
            "C0D3 66EB 1 0" & vbLf &
            "C0D4 66EC 1 0" & vbLf &
            "C0D5 66EE 1 0" & vbLf &
            "C0D6 6705 1 0" & vbLf &
            "C0D7 6707 1 0" & vbLf &
            "C0D8 6713 1 0" & vbLf &
            "C0D9 6719 1 0" & vbLf &
            "C0DA 671C 1 0" & vbLf &
            "C0DB 6720 1 0" & vbLf &
            "C0DC 6722 1 0" & vbLf &
            "C0DD 6733 1 0" & vbLf &
            "C0DE 673E 1 0" & vbLf &
            "C0DF 6745 1 0" & vbLf &
            "C0E0 6747 1 0" & vbLf &
            "C0E1 6748 1 0" & vbLf &
            "C0E2 674C 1 0" & vbLf &
            "C0E3 6754 1 0" & vbLf &
            "C0E4 6755 1 0" & vbLf &
            "C0E5 675D 1 0" & vbLf &
            "C0E6 676C 1 0" & vbLf &
            "C0E7 676E 1 0" & vbLf &
            "C0E8 6774 1 0" & vbLf &
            "C0E9 6776 1 0" & vbLf &
            "C0EA 677B 1 0" & vbLf &
            "C0EB 6781 1 0" & vbLf &
            "C0EC 6784 1 0" & vbLf &
            "C0ED 678E 1 0" & vbLf &
            "C0EE 678F 1 0" & vbLf &
            "C0EF 6791 1 0" & vbLf &
            "C0F0 6793 1 0" & vbLf &
            "C0F1 6796 1 0" & vbLf &
            "C0F2 6798 1 0" & vbLf &
            "C0F3 6799 1 0" & vbLf &
            "C0F4 679B 1 0" & vbLf &
            "C0F5 67B0 1 0" & vbLf &
            "C0F6 67B1 1 0" & vbLf &
            "C0F7 67B2 1 0" & vbLf &
            "C0F8 67B5 1 0" & vbLf &
            "C0F9 67BC 1 0" & vbLf &
            "C0FA 67BD 1 0" & vbLf &
            "C0FB 67C2 1 0" & vbLf &
            "C0FC 67C3 1 0" & vbLf &
            "C0FD 67C5 1 0" & vbLf &
            "C0FE 67C8 1 0" & vbLf &
            "C141 67C9 1 0" & vbLf &
            "C142 67D2 1 0" & vbLf &
            "C143 67D7 1 0" & vbLf &
            "C144 67D9 1 0" & vbLf &
            "C145 67DC 1 0" & vbLf &
            "C146 67E1 1 0" & vbLf &
            "C147 67E6 1 0" & vbLf &
            "C148 67F0 1 0" & vbLf &
            "C149 67F2 1 0" & vbLf &
            "C14A 67F6 1 0" & vbLf &
            "C14B 67F7 1 0" & vbLf &
            "C14C 67F9 1 0" & vbLf &
            "C14D 6814 1 0" & vbLf &
            "C14E 6819 1 0" & vbLf &
            "C14F 681D 1 0" & vbLf &
            "C150 681F 1 0" & vbLf &
            "C151 6827 1 0" & vbLf &
            "C152 6828 1 0" & vbLf &
            "C153 682C 1 0" & vbLf &
            "C154 682D 1 0" & vbLf &
            "C155 682F 1 0" & vbLf &
            "C156 6830 1 0" & vbLf &
            "C157 6831 1 0" & vbLf &
            "C158 6833 1 0" & vbLf &
            "C159 683B 1 0" & vbLf &
            "C15A 683F 1 0" & vbLf &
            "C15B 6845 1 0" & vbLf &
            "C15C 684A 1 0" & vbLf &
            "C15D 684C 1 0" & vbLf &
            "C15E 6855 1 0" & vbLf &
            "C15F 6857 1 0" & vbLf &
            "C160 6858 1 0" & vbLf &
            "C161 685B 1 0" & vbLf &
            "C162 686B 1 0" & vbLf &
            "C163 686E 1 0" & vbLf &
            "C164 686F 1 0" & vbLf &
            "C165 6870 1 0" & vbLf &
            "C166 6871 1 0" & vbLf &
            "C167 6872 1 0" & vbLf &
            "C168 6875 1 0" & vbLf &
            "C169 6879 1 0" & vbLf &
            "C16A 687A 1 0" & vbLf &
            "C16B 687B 1 0" & vbLf &
            "C16C 687C 1 0" & vbLf &
            "C16D 6882 1 0" & vbLf &
            "C16E 6884 1 0" & vbLf &
            "C16F 6886 1 0" & vbLf &
            "C170 6888 1 0" & vbLf &
            "C171 6896 1 0" & vbLf &
            "C172 6898 1 0" & vbLf &
            "C173 689A 1 0" & vbLf &
            "C174 689C 1 0" & vbLf &
            "C175 68A1 1 0" & vbLf &
            "C176 68A3 1 0" & vbLf &
            "C177 68A5 1 0" & vbLf &
            "C178 68A9 1 0" & vbLf &
            "C179 68AA 1 0" & vbLf &
            "C17A 68AE 1 0" & vbLf &
            "C17B 68B2 1 0" & vbLf,
            "C17C 68BB 1 0" & vbLf &
            "C17D 68C5 1 0" & vbLf &
            "C17E 68CC 1 0" & vbLf &
            "C17F 68D0 1 0" & vbLf &
            "C180 68D1 1 0" & vbLf &
            "C181 68D3 1 0" & vbLf &
            "C182 68D6 1 0" & vbLf &
            "C183 68D9 1 0" & vbLf &
            "C184 68DC 1 0" & vbLf &
            "C185 68DD 1 0" & vbLf &
            "C186 68E5 1 0" & vbLf &
            "C187 68E8 1 0" & vbLf &
            "C188 68EA 1 0" & vbLf &
            "C189 68EB 1 0" & vbLf &
            "C18A 68EC 1 0" & vbLf &
            "C18B 68ED 1 0" & vbLf &
            "C18C 68F0 1 0" & vbLf &
            "C18D 68F1 1 0" & vbLf &
            "C18E 68F5 1 0" & vbLf &
            "C18F 68F6 1 0" & vbLf &
            "C190 68FB 1 0" & vbLf &
            "C191 68FC 1 0" & vbLf &
            "C192 68FD 1 0" & vbLf &
            "C193 6906 1 0" & vbLf &
            "C194 6909 1 0" & vbLf &
            "C195 690A 1 0" & vbLf &
            "C196 6910 1 0" & vbLf &
            "C197 6911 1 0" & vbLf &
            "C198 6913 1 0" & vbLf &
            "C199 6916 1 0" & vbLf &
            "C19A 6917 1 0" & vbLf &
            "C19B 6931 1 0" & vbLf &
            "C19C 6933 1 0" & vbLf &
            "C19D 6935 1 0" & vbLf &
            "C19E 6938 1 0" & vbLf &
            "C19F 693B 1 0" & vbLf &
            "C1A0 6942 1 0" & vbLf &
            "C1A1 6945 1 0" & vbLf &
            "C1A2 6949 1 0" & vbLf &
            "C1A3 694E 1 0" & vbLf &
            "C1A4 6957 1 0" & vbLf &
            "C1A5 695B 1 0" & vbLf &
            "C1A6 6963 1 0" & vbLf &
            "C1A7 6964 1 0" & vbLf &
            "C1A8 6965 1 0" & vbLf &
            "C1A9 6966 1 0" & vbLf &
            "C1AA 6969 1 0" & vbLf &
            "C1AB 696C 1 0" & vbLf &
            "C1AC 6970 1 0" & vbLf &
            "C1AD 6971 1 0" & vbLf &
            "C1AE 6972 1 0" & vbLf &
            "C1AF 697A 1 0" & vbLf &
            "C1B0 697B 1 0" & vbLf &
            "C1B1 697F 1 0" & vbLf &
            "C1B2 6980 1 0" & vbLf &
            "C1B3 698D 1 0" & vbLf &
            "C1B4 6992 1 0" & vbLf &
            "C1B5 6996 1 0" & vbLf &
            "C1B6 69A1 1 0" & vbLf &
            "C1B7 69A5 1 0" & vbLf &
            "C1B8 69A6 1 0" & vbLf &
            "C1B9 69A8 1 0" & vbLf &
            "C1BA 69AB 1 0" & vbLf &
            "C1BB 69AD 1 0" & vbLf &
            "C1BC 69AF 1 0" & vbLf &
            "C1BD 69B7 1 0" & vbLf &
            "C1BE 69B8 1 0" & vbLf &
            "C1BF 69BA 1 0" & vbLf &
            "C1C0 69BC 1 0" & vbLf &
            "C1C1 69C5 1 0" & vbLf &
            "C1C2 69C8 1 0" & vbLf &
            "C1C3 69D1 1 0" & vbLf &
            "C1C4 69D6 1 0" & vbLf &
            "C1C5 69D7 1 0" & vbLf &
            "C1C6 69E5 1 0" & vbLf &
            "C1C7 69EE 1 0" & vbLf &
            "C1C8 69EF 1 0" & vbLf &
            "C1C9 69F1 1 0" & vbLf &
            "C1CA 69F3 1 0" & vbLf &
            "C1CB 69F5 1 0" & vbLf &
            "C1CC 69FE 1 0" & vbLf &
            "C1CD 6A00 1 0" & vbLf &
            "C1CE 6A01 1 0" & vbLf &
            "C1CF 6A03 1 0" & vbLf &
            "C1D0 6A0F 1 0" & vbLf &
            "C1D1 6A11 1 0" & vbLf &
            "C1D2 6A15 1 0" & vbLf &
            "C1D3 6A1A 1 0" & vbLf &
            "C1D4 6A1D 1 0" & vbLf &
            "C1D5 6A20 1 0" & vbLf &
            "C1D6 6A24 1 0" & vbLf &
            "C1D7 6A28 1 0" & vbLf &
            "C1D8 6A32 1 0" & vbLf &
            "C1D9 6A34 1 0" & vbLf &
            "C1DA 6A37 1 0" & vbLf &
            "C1DB 6A3B 1 0" & vbLf &
            "C1DC 6A3E 1 0" & vbLf &
            "C1DD 6A3F 1 0" & vbLf &
            "C1DE 6A45 1 0" & vbLf &
            "C1DF 6A49 1 0" & vbLf &
            "C1E0 6A4A 1 0" & vbLf &
            "C1E1 6A4E 1 0" & vbLf &
            "C1E2 6A50 1 0" & vbLf &
            "C1E3 6A51 1 0" & vbLf &
            "C1E4 6A52 1 0" & vbLf &
            "C1E5 6A55 1 0" & vbLf &
            "C1E6 6A56 1 0" & vbLf &
            "C1E7 6A5B 1 0" & vbLf &
            "C1E8 6A64 1 0" & vbLf &
            "C1E9 6A67 1 0" & vbLf &
            "C1EA 6A6A 1 0" & vbLf &
            "C1EB 6A71 1 0" & vbLf &
            "C1EC 6A81 1 0" & vbLf &
            "C1ED 6A83 1 0" & vbLf &
            "C1EE 6A86 1 0" & vbLf &
            "C1EF 6A87 1 0" & vbLf &
            "C1F0 6A89 1 0" & vbLf &
            "C1F1 6A8B 1 0" & vbLf &
            "C1F2 6A91 1 0" & vbLf &
            "C1F3 6A9B 1 0" & vbLf &
            "C1F4 6A9D 1 0" & vbLf &
            "C1F5 6A9E 1 0" & vbLf &
            "C1F6 6A9F 1 0" & vbLf &
            "C1F7 6AA5 1 0" & vbLf &
            "C1F8 6AAB 1 0" & vbLf &
            "C1F9 6AAF 1 0" & vbLf &
            "C1FA 6AB0 1 0" & vbLf &
            "C1FB 6AB1 1 0" & vbLf &
            "C1FC 6AB4 1 0" & vbLf &
            "C1FD 6ABD 1 0" & vbLf &
            "C1FE 6ABE 1 0" & vbLf &
            "C241 6ABF 1 0" & vbLf &
            "C242 6AC6 1 0" & vbLf &
            "C243 6AC8 1 0" & vbLf &
            "C244 6AC9 1 0" & vbLf &
            "C245 6ACC 1 0" & vbLf &
            "C246 6AD0 1 0" & vbLf &
            "C247 6AD4 1 0" & vbLf &
            "C248 6AD5 1 0" & vbLf &
            "C249 6AD6 1 0" & vbLf &
            "C24A 6ADC 1 0" & vbLf &
            "C24B 6ADD 1 0" & vbLf &
            "C24C 6AE7 1 0" & vbLf &
            "C24D 6AEC 1 0" & vbLf &
            "C24E 6AF0 1 0" & vbLf &
            "C24F 6AF1 1 0" & vbLf &
            "C250 6AF2 1 0" & vbLf &
            "C251 6AFC 1 0" & vbLf &
            "C252 6AFD 1 0" & vbLf &
            "C253 6B02 1 0" & vbLf &
            "C254 6B03 1 0" & vbLf &
            "C255 6B06 1 0" & vbLf &
            "C256 6B07 1 0" & vbLf &
            "C257 6B09 1 0" & vbLf &
            "C258 6B0F 1 0" & vbLf &
            "C259 6B10 1 0" & vbLf &
            "C25A 6B11 1 0" & vbLf &
            "C25B 6B17 1 0" & vbLf &
            "C25C 6B1B 1 0" & vbLf &
            "C25D 6B1E 1 0" & vbLf &
            "C25E 6B24 1 0" & vbLf &
            "C25F 6B28 1 0" & vbLf &
            "C260 6B2B 1 0" & vbLf &
            "C261 6B2C 1 0" & vbLf &
            "C262 6B2F 1 0" & vbLf &
            "C263 6B35 1 0" & vbLf &
            "C264 6B36 1 0" & vbLf &
            "C265 6B3B 1 0" & vbLf &
            "C266 6B3F 1 0" & vbLf &
            "C267 6B46 1 0" & vbLf &
            "C268 6B4A 1 0" & vbLf &
            "C269 6B4D 1 0" & vbLf &
            "C26A 6B52 1 0" & vbLf &
            "C26B 6B56 1 0" & vbLf &
            "C26C 6B58 1 0" & vbLf &
            "C26D 6B5D 1 0" & vbLf &
            "C26E 6B60 1 0" & vbLf &
            "C26F 6B67 1 0" & vbLf &
            "C270 6B6B 1 0" & vbLf &
            "C271 6B6E 1 0" & vbLf &
            "C272 6B70 1 0" & vbLf &
            "C273 6B75 1 0" & vbLf &
            "C274 6B7D 1 0" & vbLf &
            "C275 6B7E 1 0" & vbLf &
            "C276 6B82 1 0" & vbLf &
            "C277 6B85 1 0" & vbLf &
            "C278 6B97 1 0" & vbLf &
            "C279 6B9B 1 0" & vbLf &
            "C27A 6B9F 1 0" & vbLf &
            "C27B 6BA0 1 0" & vbLf &
            "C27C 6BA2 1 0" & vbLf &
            "C27D 6BA3 1 0" & vbLf &
            "C27E 6BA8 1 0" & vbLf &
            "C27F 6BA9 1 0" & vbLf &
            "C280 6BAC 1 0" & vbLf &
            "C281 6BAD 1 0" & vbLf &
            "C282 6BAE 1 0" & vbLf &
            "C283 6BB0 1 0" & vbLf &
            "C284 6BB8 1 0" & vbLf &
            "C285 6BB9 1 0" & vbLf &
            "C286 6BBD 1 0" & vbLf &
            "C287 6BBE 1 0" & vbLf &
            "C288 6BC3 1 0" & vbLf &
            "C289 6BC4 1 0" & vbLf &
            "C28A 6BC9 1 0" & vbLf &
            "C28B 6BCC 1 0" & vbLf &
            "C28C 6BDA 1 0" & vbLf &
            "C28D 6BE1 1 0" & vbLf &
            "C28E 6BE3 1 0" & vbLf &
            "C28F 6BE6 1 0" & vbLf &
            "C290 6BE7 1 0" & vbLf &
            "C291 6BEE 1 0" & vbLf &
            "C292 6BF1 1 0" & vbLf &
            "C293 6BF7 1 0" & vbLf &
            "C294 6BF9 1 0" & vbLf,
            "C295 6BFF 1 0" & vbLf &
            "C296 6C02 1 0" & vbLf &
            "C297 6C04 1 0" & vbLf &
            "C298 6C05 1 0" & vbLf &
            "C299 6C09 1 0" & vbLf &
            "C29A 6C0D 1 0" & vbLf &
            "C29B 6C0E 1 0" & vbLf &
            "C29C 6C10 1 0" & vbLf &
            "C29D 6C12 1 0" & vbLf &
            "C29E 6C19 1 0" & vbLf &
            "C29F 6C1F 1 0" & vbLf &
            "C2A0 6C26 1 0" & vbLf &
            "C2A1 6C27 1 0" & vbLf &
            "C2A2 6C28 1 0" & vbLf &
            "C2A3 6C2C 1 0" & vbLf &
            "C2A4 6C2E 1 0" & vbLf &
            "C2A5 6C33 1 0" & vbLf &
            "C2A6 6C35 1 0" & vbLf &
            "C2A7 6C36 1 0" & vbLf &
            "C2A8 6C3A 1 0" & vbLf &
            "C2A9 6C3B 1 0" & vbLf &
            "C2AA 6C4A 1 0" & vbLf &
            "C2AB 6C4B 1 0" & vbLf &
            "C2AC 6C4D 1 0" & vbLf &
            "C2AD 6C4F 1 0" & vbLf &
            "C2AE 6C52 1 0" & vbLf &
            "C2AF 6C54 1 0" & vbLf &
            "C2B0 6C59 1 0" & vbLf &
            "C2B1 6C5B 1 0" & vbLf &
            "C2B2 6C67 1 0" & vbLf &
            "C2B3 6C6B 1 0" & vbLf &
            "C2B4 6C6D 1 0" & vbLf &
            "C2B5 6C74 1 0" & vbLf &
            "C2B6 6C76 1 0" & vbLf &
            "C2B7 6C78 1 0" & vbLf &
            "C2B8 6C79 1 0" & vbLf &
            "C2B9 6C7B 1 0" & vbLf &
            "C2BA 6C85 1 0" & vbLf &
            "C2BB 6C87 1 0" & vbLf &
            "C2BC 6C89 1 0" & vbLf &
            "C2BD 6C94 1 0" & vbLf &
            "C2BE 6C95 1 0" & vbLf &
            "C2BF 6C97 1 0" & vbLf &
            "C2C0 6C98 1 0" & vbLf &
            "C2C1 6C9C 1 0" & vbLf &
            "C2C2 6C9F 1 0" & vbLf &
            "C2C3 6CB0 1 0" & vbLf &
            "C2C4 6CB2 1 0" & vbLf &
            "C2C5 6CB4 1 0" & vbLf &
            "C2C6 6CC2 1 0" & vbLf &
            "C2C7 6CC6 1 0" & vbLf &
            "C2C8 6CCD 1 0" & vbLf &
            "C2C9 6CCF 1 0" & vbLf &
            "C2CA 6CD0 1 0" & vbLf &
            "C2CB 6CD1 1 0" & vbLf &
            "C2CC 6CD2 1 0" & vbLf &
            "C2CD 6CD4 1 0" & vbLf &
            "C2CE 6CD6 1 0" & vbLf &
            "C2CF 6CDC 1 0" & vbLf &
            "C2D0 6CE0 1 0" & vbLf &
            "C2D1 6CE7 1 0" & vbLf &
            "C2D2 6CE9 1 0" & vbLf &
            "C2D3 6CEB 1 0" & vbLf &
            "C2D4 6CEC 1 0" & vbLf &
            "C2D5 6CEE 1 0" & vbLf &
            "C2D6 6CF2 1 0" & vbLf &
            "C2D7 6CF4 1 0" & vbLf &
            "C2D8 6D07 1 0" & vbLf &
            "C2D9 6D0A 1 0" & vbLf &
            "C2DA 6D0E 1 0" & vbLf &
            "C2DB 6D0F 1 0" & vbLf &
            "C2DC 6D11 1 0" & vbLf &
            "C2DD 6D13 1 0" & vbLf &
            "C2DE 6D1A 1 0" & vbLf &
            "C2DF 6D26 1 0" & vbLf &
            "C2E0 6D27 1 0" & vbLf &
            "C2E1 6D28 1 0" & vbLf &
            "C2E2 6D2E 1 0" & vbLf &
            "C2E3 6D2F 1 0" & vbLf &
            "C2E4 6D31 1 0" & vbLf &
            "C2E5 6D39 1 0" & vbLf &
            "C2E6 6D3C 1 0" & vbLf &
            "C2E7 6D3F 1 0" & vbLf &
            "C2E8 6D57 1 0" & vbLf &
            "C2E9 6D5E 1 0" & vbLf &
            "C2EA 6D5F 1 0" & vbLf &
            "C2EB 6D61 1 0" & vbLf &
            "C2EC 6D65 1 0" & vbLf &
            "C2ED 6D67 1 0" & vbLf &
            "C2EE 6D70 1 0" & vbLf &
            "C2EF 6D7C 1 0" & vbLf &
            "C2F0 6D82 1 0" & vbLf &
            "C2F1 6D91 1 0" & vbLf &
            "C2F2 6D92 1 0" & vbLf &
            "C2F3 6D94 1 0" & vbLf &
            "C2F4 6D97 1 0" & vbLf &
            "C2F5 6D98 1 0" & vbLf &
            "C2F6 6DAA 1 0" & vbLf &
            "C2F7 6DB4 1 0" & vbLf &
            "C2F8 6DB7 1 0" & vbLf &
            "C2F9 6DB9 1 0" & vbLf &
            "C2FA 6DBD 1 0" & vbLf &
            "C2FB 6DBF 1 0" & vbLf &
            "C2FC 6DC4 1 0" & vbLf &
            "C2FD 6DC8 1 0" & vbLf &
            "C2FE 6DCA 1 0" & vbLf &
            "C341 6DCE 1 0" & vbLf &
            "C342 6DD6 1 0" & vbLf &
            "C343 6DDB 1 0" & vbLf &
            "C344 6DDD 1 0" & vbLf &
            "C345 6DDF 1 0" & vbLf &
            "C346 6DE0 1 0" & vbLf &
            "C347 6DE2 1 0" & vbLf &
            "C348 6DE5 1 0" & vbLf &
            "C349 6DE9 1 0" & vbLf &
            "C34A 6DEF 1 0" & vbLf &
            "C34B 6DF0 1 0" & vbLf &
            "C34C 6DF4 1 0" & vbLf &
            "C34D 6DF6 1 0" & vbLf &
            "C34E 6E00 1 0" & vbLf &
            "C34F 6E04 1 0" & vbLf &
            "C350 6E1E 1 0" & vbLf &
            "C351 6E22 1 0" & vbLf &
            "C352 6E32 1 0" & vbLf &
            "C353 6E36 1 0" & vbLf &
            "C354 6E3B 1 0" & vbLf &
            "C355 6E44 1 0" & vbLf &
            "C356 6E45 1 0" & vbLf &
            "C357 6E48 1 0" & vbLf &
            "C358 6E49 1 0" & vbLf &
            "C359 6E4B 1 0" & vbLf &
            "C35A 6E4F 1 0" & vbLf &
            "C35B 6E51 1 0" & vbLf &
            "C35C 6E52 1 0" & vbLf &
            "C35D 6E53 1 0" & vbLf &
            "C35E 6E54 1 0" & vbLf &
            "C35F 6E57 1 0" & vbLf &
            "C360 6E5D 1 0" & vbLf &
            "C361 6E5E 1 0" & vbLf &
            "C362 6E62 1 0" & vbLf &
            "C363 6E63 1 0" & vbLf &
            "C364 6E68 1 0" & vbLf &
            "C365 6E73 1 0" & vbLf &
            "C366 6E7B 1 0" & vbLf &
            "C367 6E7D 1 0" & vbLf &
            "C368 6E8D 1 0" & vbLf &
            "C369 6E93 1 0" & vbLf &
            "C36A 6E99 1 0" & vbLf &
            "C36B 6EA0 1 0" & vbLf &
            "C36C 6EA7 1 0" & vbLf &
            "C36D 6EAD 1 0" & vbLf &
            "C36E 6EAE 1 0" & vbLf &
            "C36F 6EB1 1 0" & vbLf &
            "C370 6EB3 1 0" & vbLf &
            "C371 6EBB 1 0" & vbLf &
            "C372 6EC0 1 0" & vbLf &
            "C373 6EC1 1 0" & vbLf &
            "C374 6EC3 1 0" & vbLf &
            "C375 6EC7 1 0" & vbLf &
            "C376 6EC8 1 0" & vbLf &
            "C377 6ECA 1 0" & vbLf &
            "C378 6ECD 1 0" & vbLf &
            "C379 6ECE 1 0" & vbLf &
            "C37A 6ECF 1 0" & vbLf &
            "C37B 6EEB 1 0" & vbLf &
            "C37C 6EED 1 0" & vbLf &
            "C37D 6EEE 1 0" & vbLf &
            "C37E 6EF9 1 0" & vbLf &
            "C37F 6EFB 1 0" & vbLf &
            "C380 6EFD 1 0" & vbLf &
            "C381 6F04 1 0" & vbLf &
            "C382 6F08 1 0" & vbLf &
            "C383 6F0A 1 0" & vbLf &
            "C384 6F0C 1 0" & vbLf &
            "C385 6F0D 1 0" & vbLf &
            "C386 6F16 1 0" & vbLf &
            "C387 6F18 1 0" & vbLf &
            "C388 6F1A 1 0" & vbLf &
            "C389 6F1B 1 0" & vbLf &
            "C38A 6F26 1 0" & vbLf &
            "C38B 6F29 1 0" & vbLf &
            "C38C 6F2A 1 0" & vbLf &
            "C38D 6F2D 1 0" & vbLf &
            "C38E 6F2F 1 0" & vbLf &
            "C38F 6F30 1 0" & vbLf &
            "C390 6F33 1 0" & vbLf &
            "C391 6F36 1 0" & vbLf &
            "C392 6F3B 1 0" & vbLf &
            "C393 6F3C 1 0" & vbLf &
            "C394 6F4F 1 0" & vbLf &
            "C395 6F51 1 0" & vbLf &
            "C396 6F52 1 0" & vbLf &
            "C397 6F53 1 0" & vbLf &
            "C398 6F57 1 0" & vbLf &
            "C399 6F59 1 0" & vbLf &
            "C39A 6F5A 1 0" & vbLf &
            "C39B 6F5D 1 0" & vbLf &
            "C39C 6F5E 1 0" & vbLf &
            "C39D 6F61 1 0" & vbLf &
            "C39E 6F62 1 0" & vbLf &
            "C39F 6F68 1 0" & vbLf &
            "C3A0 6F6C 1 0" & vbLf &
            "C3A1 6F7D 1 0" & vbLf &
            "C3A2 6F7E 1 0" & vbLf &
            "C3A3 6F83 1 0" & vbLf &
            "C3A4 6F87 1 0" & vbLf &
            "C3A5 6F8B 1 0" & vbLf &
            "C3A6 6F8C 1 0" & vbLf &
            "C3A7 6F8D 1 0" & vbLf &
            "C3A8 6F90 1 0" & vbLf &
            "C3A9 6F92 1 0" & vbLf &
            "C3AA 6F93 1 0" & vbLf &
            "C3AB 6F94 1 0" & vbLf &
            "C3AC 6F96 1 0" & vbLf &
            "C3AD 6F9A 1 0" & vbLf,
            "C3AE 6F9F 1 0" & vbLf &
            "C3AF 6FA0 1 0" & vbLf &
            "C3B0 6FA5 1 0" & vbLf &
            "C3B1 6FA6 1 0" & vbLf &
            "C3B2 6FA7 1 0" & vbLf &
            "C3B3 6FA8 1 0" & vbLf &
            "C3B4 6FAE 1 0" & vbLf &
            "C3B5 6FAF 1 0" & vbLf &
            "C3B6 6FB0 1 0" & vbLf &
            "C3B7 6FB6 1 0" & vbLf &
            "C3B8 6FBC 1 0" & vbLf &
            "C3B9 6FC5 1 0" & vbLf &
            "C3BA 6FC7 1 0" & vbLf &
            "C3BB 6FC8 1 0" & vbLf &
            "C3BC 6FCA 1 0" & vbLf &
            "C3BD 6FDA 1 0" & vbLf &
            "C3BE 6FDE 1 0" & vbLf &
            "C3BF 6FE8 1 0" & vbLf &
            "C3C0 6FE9 1 0" & vbLf &
            "C3C1 6FF0 1 0" & vbLf &
            "C3C2 6FF9 1 0" & vbLf &
            "C3C3 6FFC 1 0" & vbLf &
            "C3C4 6FFD 1 0" & vbLf &
            "C3C5 7000 1 0" & vbLf &
            "C3C6 7006 1 0" & vbLf &
            "C3C7 700D 1 0" & vbLf &
            "C3C8 7017 1 0" & vbLf &
            "C3C9 7020 1 0" & vbLf &
            "C3CA 7023 1 0" & vbLf &
            "C3CB 702F 1 0" & vbLf &
            "C3CC 7034 1 0" & vbLf &
            "C3CD 7037 1 0" & vbLf &
            "C3CE 7039 1 0" & vbLf &
            "C3CF 703C 1 0" & vbLf &
            "C3D0 7043 1 0" & vbLf &
            "C3D1 7044 1 0" & vbLf &
            "C3D2 7048 1 0" & vbLf &
            "C3D3 7049 1 0" & vbLf &
            "C3D4 704A 1 0" & vbLf &
            "C3D5 704B 1 0" & vbLf &
            "C3D6 704E 1 0" & vbLf &
            "C3D7 7054 1 0" & vbLf &
            "C3D8 7055 1 0" & vbLf &
            "C3D9 705D 1 0" & vbLf &
            "C3DA 705E 1 0" & vbLf &
            "C3DB 7064 1 0" & vbLf &
            "C3DC 7065 1 0" & vbLf &
            "C3DD 706C 1 0" & vbLf &
            "C3DE 706E 1 0" & vbLf &
            "C3DF 7075 1 0" & vbLf &
            "C3E0 7076 1 0" & vbLf &
            "C3E1 707E 1 0" & vbLf &
            "C3E2 7081 1 0" & vbLf &
            "C3E3 7086 1 0" & vbLf &
            "C3E4 7094 1 0" & vbLf &
            "C3E5 7095 1 0" & vbLf &
            "C3E6 7096 1 0" & vbLf &
            "C3E7 7097 1 0" & vbLf &
            "C3E8 7098 1 0" & vbLf &
            "C3E9 709B 1 0" & vbLf &
            "C3EA 70A4 1 0" & vbLf &
            "C3EB 70B0 1 0" & vbLf &
            "C3EC 70B1 1 0" & vbLf &
            "C3ED 70B4 1 0" & vbLf &
            "C3EE 70B7 1 0" & vbLf &
            "C3EF 70CA 1 0" & vbLf &
            "C3F0 70D1 1 0" & vbLf &
            "C3F1 70D3 1 0" & vbLf &
            "C3F2 70D4 1 0" & vbLf &
            "C3F3 70D5 1 0" & vbLf &
            "C3F4 70D6 1 0" & vbLf &
            "C3F5 70D8 1 0" & vbLf &
            "C3F6 70DC 1 0" & vbLf &
            "C3F7 70E4 1 0" & vbLf &
            "C3F8 70FA 1 0" & vbLf &
            "C3F9 7103 1 0" & vbLf &
            "C3FA 7105 1 0" & vbLf &
            "C3FB 7106 1 0" & vbLf &
            "C3FC 7107 1 0" & vbLf &
            "C3FD 710B 1 0" & vbLf &
            "C3FE 710C 1 0" & vbLf &
            "C441 711E 1 0" & vbLf &
            "C442 7120 1 0" & vbLf &
            "C443 712B 1 0" & vbLf &
            "C444 712D 1 0" & vbLf &
            "C445 712F 1 0" & vbLf &
            "C446 7130 1 0" & vbLf &
            "C447 7131 1 0" & vbLf &
            "C448 7138 1 0" & vbLf &
            "C449 7141 1 0" & vbLf &
            "C44A 7145 1 0" & vbLf &
            "C44B 714A 1 0" & vbLf &
            "C44C 714B 1 0" & vbLf &
            "C44D 7150 1 0" & vbLf &
            "C44E 7152 1 0" & vbLf &
            "C44F 7157 1 0" & vbLf &
            "C450 715A 1 0" & vbLf &
            "C451 715E 1 0" & vbLf &
            "C452 7160 1 0" & vbLf &
            "C453 7168 1 0" & vbLf &
            "C454 7179 1 0" & vbLf &
            "C455 7180 1 0" & vbLf &
            "C456 7185 1 0" & vbLf &
            "C457 7187 1 0" & vbLf &
            "C458 718C 1 0" & vbLf &
            "C459 7192 1 0" & vbLf &
            "C45A 719A 1 0" & vbLf &
            "C45B 719B 1 0" & vbLf &
            "C45C 71A0 1 0" & vbLf &
            "C45D 71A2 1 0" & vbLf &
            "C45E 71AF 1 0" & vbLf &
            "C45F 71B0 1 0" & vbLf &
            "C460 71B2 1 0" & vbLf &
            "C461 71B3 1 0" & vbLf &
            "C462 71BA 1 0" & vbLf &
            "C463 71BF 1 0" & vbLf &
            "C464 71C0 1 0" & vbLf &
            "C465 71C4 1 0" & vbLf &
            "C466 71CB 1 0" & vbLf &
            "C467 71CC 1 0" & vbLf &
            "C468 71D3 1 0" & vbLf &
            "C469 71D6 1 0" & vbLf &
            "C46A 71D9 1 0" & vbLf &
            "C46B 71DA 1 0" & vbLf &
            "C46C 71DC 1 0" & vbLf &
            "C46D 71F8 1 0" & vbLf &
            "C46E 7200 1 0" & vbLf &
            "C46F 7207 1 0" & vbLf &
            "C470 7208 1 0" & vbLf &
            "C471 7209 1 0" & vbLf &
            "C472 7213 1 0" & vbLf &
            "C473 7217 1 0" & vbLf &
            "C474 721A 1 0" & vbLf &
            "C475 721D 1 0" & vbLf &
            "C476 721F 1 0" & vbLf &
            "C477 7224 1 0" & vbLf &
            "C478 722B 1 0" & vbLf &
            "C479 722F 1 0" & vbLf &
            "C47A 7234 1 0" & vbLf &
            "C47B 7238 1 0" & vbLf &
            "C47C 7239 1 0" & vbLf &
            "C47D 7241 1 0" & vbLf &
            "C47E 7242 1 0" & vbLf &
            "C47F 7243 1 0" & vbLf &
            "C480 7245 1 0" & vbLf &
            "C481 724E 1 0" & vbLf &
            "C482 724F 1 0" & vbLf &
            "C483 7250 1 0" & vbLf &
            "C484 7253 1 0" & vbLf &
            "C485 7255 1 0" & vbLf &
            "C486 7256 1 0" & vbLf &
            "C487 725A 1 0" & vbLf &
            "C488 725C 1 0" & vbLf &
            "C489 725E 1 0" & vbLf &
            "C48A 7260 1 0" & vbLf &
            "C48B 7263 1 0" & vbLf &
            "C48C 7268 1 0" & vbLf &
            "C48D 726B 1 0" & vbLf &
            "C48E 726E 1 0" & vbLf &
            "C48F 726F 1 0" & vbLf &
            "C490 7271 1 0" & vbLf &
            "C491 7277 1 0" & vbLf &
            "C492 7278 1 0" & vbLf &
            "C493 727B 1 0" & vbLf &
            "C494 727C 1 0" & vbLf &
            "C495 727F 1 0" & vbLf &
            "C496 7284 1 0" & vbLf &
            "C497 7289 1 0" & vbLf &
            "C498 728D 1 0" & vbLf &
            "C499 728E 1 0" & vbLf &
            "C49A 7293 1 0" & vbLf &
            "C49B 729B 1 0" & vbLf &
            "C49C 72A8 1 0" & vbLf &
            "C49D 72AD 1 0" & vbLf &
            "C49E 72AE 1 0" & vbLf &
            "C49F 72B4 1 0" & vbLf &
            "C4A0 72C1 1 0" & vbLf &
            "C4A1 72C7 1 0" & vbLf &
            "C4A2 72C9 1 0" & vbLf &
            "C4A3 72CC 1 0" & vbLf &
            "C4A4 72D5 1 0" & vbLf &
            "C4A5 72D6 1 0" & vbLf &
            "C4A6 72D8 1 0" & vbLf &
            "C4A7 72DF 1 0" & vbLf &
            "C4A8 72E5 1 0" & vbLf &
            "C4A9 72F3 1 0" & vbLf &
            "C4AA 72F4 1 0" & vbLf &
            "C4AB 72FA 1 0" & vbLf &
            "C4AC 72FB 1 0" & vbLf &
            "C4AD 72FE 1 0" & vbLf &
            "C4AE 7302 1 0" & vbLf &
            "C4AF 7304 1 0" & vbLf &
            "C4B0 7305 1 0" & vbLf &
            "C4B1 7307 1 0" & vbLf &
            "C4B2 730B 1 0" & vbLf &
            "C4B3 730D 1 0" & vbLf &
            "C4B4 7312 1 0" & vbLf &
            "C4B5 7313 1 0" & vbLf &
            "C4B6 7318 1 0" & vbLf &
            "C4B7 7319 1 0" & vbLf &
            "C4B8 731E 1 0" & vbLf &
            "C4B9 7322 1 0" & vbLf &
            "C4BA 7327 1 0" & vbLf &
            "C4BB 7328 1 0" & vbLf &
            "C4BC 732C 1 0" & vbLf &
            "C4BD 7331 1 0" & vbLf &
            "C4BE 7332 1 0" & vbLf &
            "C4BF 7335 1 0" & vbLf &
            "C4C0 733A 1 0" & vbLf &
            "C4C1 733B 1 0" & vbLf &
            "C4C2 733D 1 0" & vbLf &
            "C4C3 7343 1 0" & vbLf &
            "C4C4 734D 1 0" & vbLf &
            "C4C5 7350 1 0" & vbLf &
            "C4C6 7352 1 0" & vbLf,
            "C4C7 7356 1 0" & vbLf &
            "C4C8 7358 1 0" & vbLf &
            "C4C9 735D 1 0" & vbLf &
            "C4CA 735E 1 0" & vbLf &
            "C4CB 735F 1 0" & vbLf &
            "C4CC 7360 1 0" & vbLf &
            "C4CD 7366 1 0" & vbLf &
            "C4CE 7367 1 0" & vbLf &
            "C4CF 7369 1 0" & vbLf &
            "C4D0 736B 1 0" & vbLf &
            "C4D1 736C 1 0" & vbLf &
            "C4D2 736E 1 0" & vbLf &
            "C4D3 736F 1 0" & vbLf &
            "C4D4 7371 1 0" & vbLf &
            "C4D5 7379 1 0" & vbLf &
            "C4D6 737C 1 0" & vbLf &
            "C4D7 7380 1 0" & vbLf &
            "C4D8 7381 1 0" & vbLf &
            "C4D9 7383 1 0" & vbLf &
            "C4DA 7385 1 0" & vbLf &
            "C4DB 7386 1 0" & vbLf &
            "C4DC 738E 1 0" & vbLf &
            "C4DD 7390 1 0" & vbLf &
            "C4DE 7393 1 0" & vbLf &
            "C4DF 7395 1 0" & vbLf &
            "C4E0 7397 1 0" & vbLf &
            "C4E1 7398 1 0" & vbLf &
            "C4E2 739C 1 0" & vbLf &
            "C4E3 739E 1 0" & vbLf &
            "C4E4 739F 1 0" & vbLf &
            "C4E5 73A0 1 0" & vbLf &
            "C4E6 73A2 1 0" & vbLf &
            "C4E7 73A5 1 0" & vbLf &
            "C4E8 73A6 1 0" & vbLf &
            "C4E9 73AA 1 0" & vbLf &
            "C4EA 73AB 1 0" & vbLf &
            "C4EB 73AD 1 0" & vbLf &
            "C4EC 73B5 1 0" & vbLf &
            "C4ED 73B7 1 0" & vbLf &
            "C4EE 73B9 1 0" & vbLf &
            "C4EF 73BC 1 0" & vbLf &
            "C4F0 73BF 1 0" & vbLf &
            "C4F1 73C5 1 0" & vbLf &
            "C4F2 73C6 1 0" & vbLf &
            "C4F3 73CB 1 0" & vbLf &
            "C4F4 73CC 1 0" & vbLf &
            "C4F5 73CF 1 0" & vbLf &
            "C4F6 73D3 1 0" & vbLf &
            "C4F7 73D9 1 0" & vbLf &
            "C4F8 73DD 1 0" & vbLf &
            "C4F9 73E1 1 0" & vbLf &
            "C4FA 73E6 1 0" & vbLf &
            "C4FB 73E7 1 0" & vbLf &
            "C4FC 73E9 1 0" & vbLf &
            "C4FD 73F4 1 0" & vbLf &
            "C4FE 73F7 1 0" & vbLf &
            "C541 73F9 1 0" & vbLf &
            "C542 73FA 1 0" & vbLf &
            "C543 73FB 1 0" & vbLf &
            "C544 73FD 1 0" & vbLf &
            "C545 73FF 1 0" & vbLf &
            "C546 7400 1 0" & vbLf &
            "C547 7401 1 0" & vbLf &
            "C548 7404 1 0" & vbLf &
            "C549 740A 1 0" & vbLf &
            "C54A 7411 1 0" & vbLf &
            "C54B 741A 1 0" & vbLf &
            "C54C 741B 1 0" & vbLf &
            "C54D 7424 1 0" & vbLf &
            "C54E 7428 1 0" & vbLf &
            "C54F 742B 1 0" & vbLf &
            "C550 742C 1 0" & vbLf &
            "C551 742D 1 0" & vbLf &
            "C552 742F 1 0" & vbLf &
            "C553 7430 1 0" & vbLf &
            "C554 7431 1 0" & vbLf &
            "C555 7439 1 0" & vbLf &
            "C556 7440 1 0" & vbLf &
            "C557 7443 1 0" & vbLf &
            "C558 7444 1 0" & vbLf &
            "C559 7446 1 0" & vbLf &
            "C55A 7447 1 0" & vbLf &
            "C55B 744B 1 0" & vbLf &
            "C55C 744D 1 0" & vbLf &
            "C55D 7451 1 0" & vbLf &
            "C55E 7452 1 0" & vbLf &
            "C55F 7457 1 0" & vbLf &
            "C560 745D 1 0" & vbLf &
            "C561 7466 1 0" & vbLf &
            "C562 7467 1 0" & vbLf &
            "C563 7468 1 0" & vbLf &
            "C564 746B 1 0" & vbLf &
            "C565 746D 1 0" & vbLf &
            "C566 746E 1 0" & vbLf &
            "C567 7471 1 0" & vbLf &
            "C568 7472 1 0" & vbLf &
            "C569 7480 1 0" & vbLf &
            "C56A 7481 1 0" & vbLf &
            "C56B 7485 1 0" & vbLf &
            "C56C 7486 1 0" & vbLf &
            "C56D 7487 1 0" & vbLf &
            "C56E 748F 1 0" & vbLf &
            "C56F 7490 1 0" & vbLf &
            "C570 7491 1 0" & vbLf &
            "C571 7492 1 0" & vbLf &
            "C572 7498 1 0" & vbLf &
            "C573 7499 1 0" & vbLf &
            "C574 749A 1 0" & vbLf &
            "C575 749C 1 0" & vbLf &
            "C576 74A0 1 0" & vbLf &
            "C577 74A1 1 0" & vbLf &
            "C578 74A3 1 0" & vbLf &
            "C579 74A6 1 0" & vbLf &
            "C57A 74A8 1 0" & vbLf &
            "C57B 74A9 1 0" & vbLf &
            "C57C 74AA 1 0" & vbLf &
            "C57D 74AB 1 0" & vbLf &
            "C57E 74AE 1 0" & vbLf &
            "C57F 74AF 1 0" & vbLf &
            "C580 74B1 1 0" & vbLf &
            "C581 74B2 1 0" & vbLf &
            "C582 74B5 1 0" & vbLf &
            "C583 74B9 1 0" & vbLf &
            "C584 74BB 1 0" & vbLf &
            "C585 74BF 1 0" & vbLf &
            "C586 74C8 1 0" & vbLf &
            "C587 74C9 1 0" & vbLf &
            "C588 74CC 1 0" & vbLf &
            "C589 74D0 1 0" & vbLf &
            "C58A 74D3 1 0" & vbLf &
            "C58B 74D8 1 0" & vbLf &
            "C58C 74DA 1 0" & vbLf &
            "C58D 74DB 1 0" & vbLf &
            "C58E 74DE 1 0" & vbLf &
            "C58F 74DF 1 0" & vbLf &
            "C590 74E4 1 0" & vbLf &
            "C591 74E8 1 0" & vbLf &
            "C592 74EA 1 0" & vbLf &
            "C593 74EB 1 0" & vbLf &
            "C594 74EF 1 0" & vbLf &
            "C595 74F4 1 0" & vbLf &
            "C596 74FA 1 0" & vbLf &
            "C597 74FB 1 0" & vbLf &
            "C598 74FC 1 0" & vbLf &
            "C599 74FF 1 0" & vbLf &
            "C59A 7506 1 0" & vbLf &
            "C59B 7512 1 0" & vbLf &
            "C59C 7516 1 0" & vbLf &
            "C59D 7517 1 0" & vbLf &
            "C59E 7520 1 0" & vbLf &
            "C59F 7521 1 0" & vbLf &
            "C5A0 7524 1 0" & vbLf &
            "C5A1 7527 1 0" & vbLf &
            "C5A2 7529 1 0" & vbLf &
            "C5A3 752A 1 0" & vbLf &
            "C5A4 7536 1 0" & vbLf &
            "C5A5 7539 1 0" & vbLf &
            "C5A6 753D 1 0" & vbLf &
            "C5A7 753E 1 0" & vbLf &
            "C5A8 753F 1 0" & vbLf &
            "C5A9 7540 1 0" & vbLf &
            "C5AA 7543 1 0" & vbLf &
            "C5AB 7547 1 0" & vbLf &
            "C5AC 7548 1 0" & vbLf &
            "C5AD 754E 1 0" & vbLf &
            "C5AE 7550 1 0" & vbLf &
            "C5AF 7552 1 0" & vbLf &
            "C5B0 7557 1 0" & vbLf &
            "C5B1 755E 1 0" & vbLf &
            "C5B2 755F 1 0" & vbLf &
            "C5B3 7561 1 0" & vbLf &
            "C5B4 7571 1 0" & vbLf &
            "C5B5 7579 1 0" & vbLf &
            "C5B6 757A 1 0" & vbLf &
            "C5B7 757B 1 0" & vbLf &
            "C5B8 757C 1 0" & vbLf &
            "C5B9 757D 1 0" & vbLf &
            "C5BA 757E 1 0" & vbLf &
            "C5BB 7581 1 0" & vbLf &
            "C5BC 7585 1 0" & vbLf &
            "C5BD 7590 1 0" & vbLf &
            "C5BE 7592 1 0" & vbLf &
            "C5BF 7593 1 0" & vbLf &
            "C5C0 7595 1 0" & vbLf &
            "C5C1 7599 1 0" & vbLf &
            "C5C2 759C 1 0" & vbLf &
            "C5C3 75A2 1 0" & vbLf &
            "C5C4 75A4 1 0" & vbLf &
            "C5C5 75B4 1 0" & vbLf &
            "C5C6 75BA 1 0" & vbLf &
            "C5C7 75BF 1 0" & vbLf &
            "C5C8 75C0 1 0" & vbLf &
            "C5C9 75C1 1 0" & vbLf &
            "C5CA 75C4 1 0" & vbLf &
            "C5CB 75C6 1 0" & vbLf &
            "C5CC 75CC 1 0" & vbLf &
            "C5CD 75CE 1 0" & vbLf &
            "C5CE 75CF 1 0" & vbLf &
            "C5CF 75D7 1 0" & vbLf &
            "C5D0 75DC 1 0" & vbLf &
            "C5D1 75DF 1 0" & vbLf &
            "C5D2 75E0 1 0" & vbLf &
            "C5D3 75E1 1 0" & vbLf &
            "C5D4 75E4 1 0" & vbLf &
            "C5D5 75E7 1 0" & vbLf &
            "C5D6 75EC 1 0" & vbLf &
            "C5D7 75EE 1 0" & vbLf &
            "C5D8 75EF 1 0" & vbLf &
            "C5D9 75F1 1 0" & vbLf &
            "C5DA 75F9 1 0" & vbLf &
            "C5DB 7600 1 0" & vbLf &
            "C5DC 7602 1 0" & vbLf &
            "C5DD 7603 1 0" & vbLf &
            "C5DE 7604 1 0" & vbLf &
            "C5DF 7607 1 0" & vbLf,
            "C5E0 7608 1 0" & vbLf &
            "C5E1 760A 1 0" & vbLf &
            "C5E2 760C 1 0" & vbLf &
            "C5E3 760F 1 0" & vbLf &
            "C5E4 7612 1 0" & vbLf &
            "C5E5 7613 1 0" & vbLf &
            "C5E6 7615 1 0" & vbLf &
            "C5E7 7616 1 0" & vbLf &
            "C5E8 7619 1 0" & vbLf &
            "C5E9 761B 1 0" & vbLf &
            "C5EA 761C 1 0" & vbLf &
            "C5EB 761D 1 0" & vbLf &
            "C5EC 761E 1 0" & vbLf &
            "C5ED 7623 1 0" & vbLf &
            "C5EE 7625 1 0" & vbLf &
            "C5EF 7626 1 0" & vbLf &
            "C5F0 7629 1 0" & vbLf &
            "C5F1 762D 1 0" & vbLf &
            "C5F2 7632 1 0" & vbLf &
            "C5F3 7633 1 0" & vbLf &
            "C5F4 7635 1 0" & vbLf &
            "C5F5 7638 1 0" & vbLf &
            "C5F6 7639 1 0" & vbLf &
            "C5F7 763A 1 0" & vbLf &
            "C5F8 763C 1 0" & vbLf &
            "C5F9 7640 1 0" & vbLf &
            "C5FA 7641 1 0" & vbLf &
            "C5FB 7643 1 0" & vbLf &
            "C5FC 7644 1 0" & vbLf &
            "C5FD 7645 1 0" & vbLf &
            "C5FE 7649 1 0" & vbLf &
            "C641 764A 1 0" & vbLf &
            "C642 764B 1 0" & vbLf &
            "C643 7655 1 0" & vbLf &
            "C644 7659 1 0" & vbLf &
            "C645 765F 1 0" & vbLf &
            "C646 7664 1 0" & vbLf &
            "C647 7665 1 0" & vbLf &
            "C648 766D 1 0" & vbLf &
            "C649 766E 1 0" & vbLf &
            "C64A 766F 1 0" & vbLf &
            "C64B 7671 1 0" & vbLf &
            "C64C 7674 1 0" & vbLf &
            "C64D 7681 1 0" & vbLf &
            "C64E 7685 1 0" & vbLf &
            "C64F 768C 1 0" & vbLf &
            "C650 768D 1 0" & vbLf &
            "C651 7695 1 0" & vbLf &
            "C652 769D 1 0" & vbLf &
            "C653 769F 1 0" & vbLf &
            "C654 76A0 1 0" & vbLf &
            "C655 76A2 1 0" & vbLf &
            "C656 76A3 1 0" & vbLf &
            "C657 76A4 1 0" & vbLf &
            "C658 76A5 1 0" & vbLf &
            "C659 76A7 1 0" & vbLf &
            "C65A 76A8 1 0" & vbLf &
            "C65B 76AA 1 0" & vbLf &
            "C65C 76AD 1 0" & vbLf &
            "C65D 76BD 1 0" & vbLf &
            "C65E 76C1 1 0" & vbLf &
            "C65F 76C5 1 0" & vbLf &
            "C660 76C9 1 0" & vbLf &
            "C661 76CB 1 0" & vbLf &
            "C662 76CC 1 0" & vbLf &
            "C663 76CE 1 0" & vbLf &
            "C664 76D4 1 0" & vbLf &
            "C665 76D9 1 0" & vbLf &
            "C666 76E0 1 0" & vbLf &
            "C667 76E6 1 0" & vbLf &
            "C668 76E8 1 0" & vbLf &
            "C669 76EC 1 0" & vbLf &
            "C66A 76F0 1 0" & vbLf &
            "C66B 76F1 1 0" & vbLf &
            "C66C 76F6 1 0" & vbLf &
            "C66D 76F9 1 0" & vbLf &
            "C66E 76FC 1 0" & vbLf &
            "C66F 7700 1 0" & vbLf &
            "C670 7706 1 0" & vbLf &
            "C671 770A 1 0" & vbLf &
            "C672 770E 1 0" & vbLf &
            "C673 7712 1 0" & vbLf &
            "C674 7714 1 0" & vbLf &
            "C675 7715 1 0" & vbLf &
            "C676 7717 1 0" & vbLf &
            "C677 7719 1 0" & vbLf &
            "C678 771A 1 0" & vbLf &
            "C679 771C 1 0" & vbLf &
            "C67A 7722 1 0" & vbLf &
            "C67B 7728 1 0" & vbLf &
            "C67C 772D 1 0" & vbLf &
            "C67D 772E 1 0" & vbLf &
            "C67E 772F 1 0" & vbLf &
            "C67F 7734 1 0" & vbLf &
            "C680 7735 1 0" & vbLf &
            "C681 7736 1 0" & vbLf &
            "C682 7739 1 0" & vbLf &
            "C683 773D 1 0" & vbLf &
            "C684 773E 1 0" & vbLf &
            "C685 7742 1 0" & vbLf &
            "C686 7745 1 0" & vbLf &
            "C687 774A 1 0" & vbLf &
            "C688 774D 1 0" & vbLf &
            "C689 774E 1 0" & vbLf &
            "C68A 774F 1 0" & vbLf &
            "C68B 7752 1 0" & vbLf &
            "C68C 7756 1 0" & vbLf &
            "C68D 7757 1 0" & vbLf &
            "C68E 775C 1 0" & vbLf &
            "C68F 775E 1 0" & vbLf &
            "C690 775F 1 0" & vbLf &
            "C691 7760 1 0" & vbLf &
            "C692 7762 1 0" & vbLf &
            "C693 7764 1 0" & vbLf &
            "C694 7767 1 0" & vbLf &
            "C695 776A 1 0" & vbLf &
            "C696 776C 1 0" & vbLf &
            "C697 7770 1 0" & vbLf &
            "C698 7772 1 0" & vbLf &
            "C699 7773 1 0" & vbLf &
            "C69A 7774 1 0" & vbLf &
            "C69B 777A 1 0" & vbLf &
            "C69C 777D 1 0" & vbLf &
            "C69D 7780 1 0" & vbLf &
            "C69E 7784 1 0" & vbLf &
            "C69F 778C 1 0" & vbLf &
            "C6A0 778D 1 0" & vbLf &
            "C6A1 7794 1 0" & vbLf &
            "C6A2 7795 1 0" & vbLf &
            "C6A3 7796 1 0" & vbLf &
            "C6A4 779A 1 0" & vbLf &
            "C6A5 779F 1 0" & vbLf &
            "C6A6 77A2 1 0" & vbLf &
            "C6A7 77A7 1 0" & vbLf &
            "C6A8 77AA 1 0" & vbLf &
            "C6A9 77AE 1 0" & vbLf &
            "C6AA 77AF 1 0" & vbLf &
            "C6AB 77B1 1 0" & vbLf &
            "C6AC 77B5 1 0" & vbLf &
            "C6AD 77BE 1 0" & vbLf &
            "C6AE 77C3 1 0" & vbLf &
            "C6AF 77C9 1 0" & vbLf &
            "C6B0 77D1 1 0" & vbLf &
            "C6B1 77D2 1 0" & vbLf &
            "C6B2 77D5 1 0" & vbLf &
            "C6B3 77D9 1 0" & vbLf &
            "C6B4 77DE 1 0" & vbLf &
            "C6B5 77DF 1 0" & vbLf &
            "C6B6 77E0 1 0" & vbLf &
            "C6B7 77E4 1 0" & vbLf &
            "C6B8 77E6 1 0" & vbLf &
            "C6B9 77EA 1 0" & vbLf &
            "C6BA 77EC 1 0" & vbLf &
            "C6BB 77F0 1 0" & vbLf &
            "C6BC 77F1 1 0" & vbLf &
            "C6BD 77F4 1 0" & vbLf &
            "C6BE 77F8 1 0" & vbLf &
            "C6BF 77FB 1 0" & vbLf &
            "C6C0 7805 1 0" & vbLf &
            "C6C1 7806 1 0" & vbLf &
            "C6C2 7809 1 0" & vbLf &
            "C6C3 780D 1 0" & vbLf &
            "C6C4 780E 1 0" & vbLf &
            "C6C5 7811 1 0" & vbLf &
            "C6C6 781D 1 0" & vbLf &
            "C6C7 7822 1 0" & vbLf &
            "C6C8 7823 1 0" & vbLf &
            "C6C9 782D 1 0" & vbLf &
            "C6CA 782E 1 0" & vbLf &
            "C6CB 7830 1 0" & vbLf &
            "C6CC 7835 1 0" & vbLf &
            "C6CD 7837 1 0" & vbLf &
            "C6CE 7843 1 0" & vbLf &
            "C6CF 7844 1 0" & vbLf &
            "C6D0 7847 1 0" & vbLf &
            "C6D1 7848 1 0" & vbLf &
            "C6D2 784C 1 0" & vbLf &
            "C6D3 7852 1 0" & vbLf &
            "C6D4 785C 1 0" & vbLf &
            "C6D5 785E 1 0" & vbLf &
            "C6D6 7860 1 0" & vbLf &
            "C6D7 7861 1 0" & vbLf &
            "C6D8 7863 1 0" & vbLf &
            "C6D9 7868 1 0" & vbLf &
            "C6DA 786A 1 0" & vbLf &
            "C6DB 786E 1 0" & vbLf &
            "C6DC 787E 1 0" & vbLf &
            "C6DD 788A 1 0" & vbLf &
            "C6DE 788F 1 0" & vbLf &
            "C6DF 7894 1 0" & vbLf &
            "C6E0 7898 1 0" & vbLf &
            "C6E1 789D 1 0" & vbLf &
            "C6E2 789E 1 0" & vbLf &
            "C6E3 789F 1 0" & vbLf &
            "C6E4 78A1 1 0" & vbLf &
            "C6E5 78A4 1 0" & vbLf &
            "C6E6 78A8 1 0" & vbLf &
            "C6E7 78AC 1 0" & vbLf &
            "C6E8 78AD 1 0" & vbLf &
            "C6E9 78B0 1 0" & vbLf &
            "C6EA 78B1 1 0" & vbLf &
            "C6EB 78B2 1 0" & vbLf &
            "C6EC 78B3 1 0" & vbLf &
            "C6ED 78BB 1 0" & vbLf &
            "C6EE 78BD 1 0" & vbLf &
            "C6EF 78BF 1 0" & vbLf &
            "C6F0 78C7 1 0" & vbLf &
            "C6F1 78C8 1 0" & vbLf &
            "C6F2 78C9 1 0" & vbLf &
            "C6F3 78CC 1 0" & vbLf &
            "C6F4 78CE 1 0" & vbLf &
            "C6F5 78D2 1 0" & vbLf &
            "C6F6 78D3 1 0" & vbLf &
            "C6F7 78D5 1 0" & vbLf &
            "C6F8 78D6 1 0" & vbLf,
            "C6F9 78DB 1 0" & vbLf &
            "C6FA 78DF 1 0" & vbLf &
            "C6FB 78E0 1 0" & vbLf &
            "C6FC 78E1 1 0" & vbLf &
            "C6FD 78E4 1 0" & vbLf &
            "C6FE 78E6 1 0" & vbLf &
            "C741 78EA 1 0" & vbLf &
            "C742 78F2 1 0" & vbLf &
            "C743 78F3 1 0" & vbLf &
            "C744 78F6 1 0" & vbLf &
            "C745 78F7 1 0" & vbLf &
            "C746 78FA 1 0" & vbLf &
            "C747 78FB 1 0" & vbLf &
            "C748 78FF 1 0" & vbLf &
            "C749 7900 1 0" & vbLf &
            "C74A 7906 1 0" & vbLf &
            "C74B 790C 1 0" & vbLf &
            "C74C 7910 1 0" & vbLf &
            "C74D 791A 1 0" & vbLf &
            "C74E 791C 1 0" & vbLf &
            "C74F 791E 1 0" & vbLf &
            "C750 791F 1 0" & vbLf &
            "C751 7920 1 0" & vbLf &
            "C752 7925 1 0" & vbLf &
            "C753 7927 1 0" & vbLf &
            "C754 7929 1 0" & vbLf &
            "C755 792D 1 0" & vbLf &
            "C756 7931 1 0" & vbLf &
            "C757 7934 1 0" & vbLf &
            "C758 7935 1 0" & vbLf &
            "C759 793B 1 0" & vbLf &
            "C75A 793D 1 0" & vbLf &
            "C75B 793F 1 0" & vbLf &
            "C75C 7944 1 0" & vbLf &
            "C75D 7945 1 0" & vbLf &
            "C75E 7946 1 0" & vbLf &
            "C75F 794A 1 0" & vbLf &
            "C760 794B 1 0" & vbLf &
            "C761 794F 1 0" & vbLf &
            "C762 7951 1 0" & vbLf &
            "C763 7954 1 0" & vbLf &
            "C764 7958 1 0" & vbLf &
            "C765 795B 1 0" & vbLf &
            "C766 795C 1 0" & vbLf &
            "C767 7967 1 0" & vbLf &
            "C768 7969 1 0" & vbLf &
            "C769 796B 1 0" & vbLf &
            "C76A 7972 1 0" & vbLf &
            "C76B 7979 1 0" & vbLf &
            "C76C 797B 1 0" & vbLf &
            "C76D 797C 1 0" & vbLf &
            "C76E 797E 1 0" & vbLf &
            "C76F 798B 1 0" & vbLf &
            "C770 798C 1 0" & vbLf &
            "C771 7991 1 0" & vbLf &
            "C772 7993 1 0" & vbLf &
            "C773 7995 1 0" & vbLf &
            "C774 7996 1 0" & vbLf &
            "C775 7998 1 0" & vbLf &
            "C776 799C 1 0" & vbLf &
            "C777 79A1 1 0" & vbLf &
            "C778 79A8 1 0" & vbLf &
            "C779 79A9 1 0" & vbLf &
            "C77A 79AB 1 0" & vbLf &
            "C77B 79AF 1 0" & vbLf &
            "C77C 79B1 1 0" & vbLf &
            "C77D 79B4 1 0" & vbLf &
            "C77E 79B8 1 0" & vbLf &
            "C77F 79BB 1 0" & vbLf &
            "C780 79C2 1 0" & vbLf &
            "C781 79C4 1 0" & vbLf &
            "C782 79C7 1 0" & vbLf &
            "C783 79C8 1 0" & vbLf &
            "C784 79CA 1 0" & vbLf &
            "C785 79CF 1 0" & vbLf &
            "C786 79D4 1 0" & vbLf &
            "C787 79D6 1 0" & vbLf &
            "C788 79DA 1 0" & vbLf &
            "C789 79DD 1 0" & vbLf &
            "C78A 79DE 1 0" & vbLf &
            "C78B 79E0 1 0" & vbLf &
            "C78C 79E2 1 0" & vbLf &
            "C78D 79E5 1 0" & vbLf &
            "C78E 79EA 1 0" & vbLf &
            "C78F 79EB 1 0" & vbLf &
            "C790 79ED 1 0" & vbLf &
            "C791 79F1 1 0" & vbLf &
            "C792 79F8 1 0" & vbLf &
            "C793 79FC 1 0" & vbLf &
            "C794 7A02 1 0" & vbLf &
            "C795 7A03 1 0" & vbLf &
            "C796 7A07 1 0" & vbLf &
            "C797 7A09 1 0" & vbLf &
            "C798 7A0A 1 0" & vbLf &
            "C799 7A0C 1 0" & vbLf &
            "C79A 7A11 1 0" & vbLf &
            "C79B 7A15 1 0" & vbLf &
            "C79C 7A1B 1 0" & vbLf &
            "C79D 7A1E 1 0" & vbLf &
            "C79E 7A21 1 0" & vbLf &
            "C79F 7A27 1 0" & vbLf &
            "C7A0 7A2B 1 0" & vbLf &
            "C7A1 7A2D 1 0" & vbLf &
            "C7A2 7A2F 1 0" & vbLf &
            "C7A3 7A30 1 0" & vbLf &
            "C7A4 7A34 1 0" & vbLf &
            "C7A5 7A35 1 0" & vbLf &
            "C7A6 7A38 1 0" & vbLf &
            "C7A7 7A39 1 0" & vbLf &
            "C7A8 7A3A 1 0" & vbLf &
            "C7A9 7A44 1 0" & vbLf &
            "C7AA 7A45 1 0" & vbLf &
            "C7AB 7A47 1 0" & vbLf &
            "C7AC 7A48 1 0" & vbLf &
            "C7AD 7A4C 1 0" & vbLf &
            "C7AE 7A55 1 0" & vbLf &
            "C7AF 7A56 1 0" & vbLf &
            "C7B0 7A59 1 0" & vbLf &
            "C7B1 7A5C 1 0" & vbLf &
            "C7B2 7A5D 1 0" & vbLf &
            "C7B3 7A5F 1 0" & vbLf &
            "C7B4 7A60 1 0" & vbLf &
            "C7B5 7A65 1 0" & vbLf &
            "C7B6 7A67 1 0" & vbLf &
            "C7B7 7A6A 1 0" & vbLf &
            "C7B8 7A6D 1 0" & vbLf &
            "C7B9 7A75 1 0" & vbLf &
            "C7BA 7A78 1 0" & vbLf &
            "C7BB 7A7E 1 0" & vbLf &
            "C7BC 7A80 1 0" & vbLf &
            "C7BD 7A82 1 0" & vbLf &
            "C7BE 7A85 1 0" & vbLf &
            "C7BF 7A86 1 0" & vbLf &
            "C7C0 7A8A 1 0" & vbLf &
            "C7C1 7A8B 1 0" & vbLf &
            "C7C2 7A90 1 0" & vbLf &
            "C7C3 7A91 1 0" & vbLf &
            "C7C4 7A94 1 0" & vbLf &
            "C7C5 7A9E 1 0" & vbLf &
            "C7C6 7AA0 1 0" & vbLf &
            "C7C7 7AA3 1 0" & vbLf &
            "C7C8 7AAC 1 0" & vbLf &
            "C7C9 7AB3 1 0" & vbLf &
            "C7CA 7AB5 1 0" & vbLf &
            "C7CB 7AB9 1 0" & vbLf &
            "C7CC 7ABB 1 0" & vbLf &
            "C7CD 7ABC 1 0" & vbLf &
            "C7CE 7AC6 1 0" & vbLf &
            "C7CF 7AC9 1 0" & vbLf &
            "C7D0 7ACC 1 0" & vbLf &
            "C7D1 7ACE 1 0" & vbLf &
            "C7D2 7ADB 1 0" & vbLf &
            "C7D3 7AE8 1 0" & vbLf &
            "C7D4 7AE9 1 0" & vbLf &
            "C7D5 7AEC 1 0" & vbLf &
            "C7D6 7AF1 1 0" & vbLf &
            "C7D7 7AF4 1 0" & vbLf &
            "C7D8 7AFB 1 0" & vbLf &
            "C7D9 7AFD 1 0" & vbLf &
            "C7DA 7AFE 1 0" & vbLf &
            "C7DB 7B07 1 0" & vbLf &
            "C7DC 7B14 1 0" & vbLf &
            "C7DD 7B1F 1 0" & vbLf &
            "C7DE 7B23 1 0" & vbLf &
            "C7DF 7B27 1 0" & vbLf &
            "C7E0 7B29 1 0" & vbLf &
            "C7E1 7B2A 1 0" & vbLf &
            "C7E2 7B2B 1 0" & vbLf &
            "C7E3 7B2D 1 0" & vbLf &
            "C7E4 7B2E 1 0" & vbLf &
            "C7E5 7B2F 1 0" & vbLf &
            "C7E6 7B30 1 0" & vbLf &
            "C7E7 7B31 1 0" & vbLf &
            "C7E8 7B34 1 0" & vbLf &
            "C7E9 7B3D 1 0" & vbLf &
            "C7EA 7B3F 1 0" & vbLf &
            "C7EB 7B40 1 0" & vbLf &
            "C7EC 7B41 1 0" & vbLf &
            "C7ED 7B47 1 0" & vbLf &
            "C7EE 7B4E 1 0" & vbLf &
            "C7EF 7B55 1 0" & vbLf &
            "C7F0 7B60 1 0" & vbLf &
            "C7F1 7B64 1 0" & vbLf &
            "C7F2 7B66 1 0" & vbLf &
            "C7F3 7B69 1 0" & vbLf &
            "C7F4 7B6A 1 0" & vbLf &
            "C7F5 7B6D 1 0" & vbLf &
            "C7F6 7B6F 1 0" & vbLf &
            "C7F7 7B72 1 0" & vbLf &
            "C7F8 7B73 1 0" & vbLf &
            "C7F9 7B77 1 0" & vbLf &
            "C7FA 7B84 1 0" & vbLf &
            "C7FB 7B89 1 0" & vbLf &
            "C7FC 7B8E 1 0" & vbLf &
            "C7FD 7B90 1 0" & vbLf &
            "C7FE 7B91 1 0" & vbLf &
            "C841 7B96 1 0" & vbLf &
            "C842 7B9B 1 0" & vbLf &
            "C843 7BA0 1 0" & vbLf &
            "C844 7BA5 1 0" & vbLf &
            "C845 7BAC 1 0" & vbLf &
            "C846 7BAF 1 0" & vbLf &
            "C847 7BB0 1 0" & vbLf &
            "C848 7BB2 1 0" & vbLf &
            "C849 7BB5 1 0" & vbLf &
            "C84A 7BB6 1 0" & vbLf &
            "C84B 7BBA 1 0" & vbLf &
            "C84C 7BBB 1 0" & vbLf &
            "C84D 7BBC 1 0" & vbLf &
            "C84E 7BBD 1 0" & vbLf &
            "C84F 7BC2 1 0" & vbLf &
            "C850 7BC5 1 0" & vbLf &
            "C851 7BC8 1 0" & vbLf &
            "C852 7BCA 1 0" & vbLf &
            "C853 7BD4 1 0" & vbLf,
            "C854 7BD6 1 0" & vbLf &
            "C855 7BD7 1 0" & vbLf &
            "C856 7BD9 1 0" & vbLf &
            "C857 7BDA 1 0" & vbLf &
            "C858 7BDB 1 0" & vbLf &
            "C859 7BE8 1 0" & vbLf &
            "C85A 7BEA 1 0" & vbLf &
            "C85B 7BF2 1 0" & vbLf &
            "C85C 7BF4 1 0" & vbLf &
            "C85D 7BF5 1 0" & vbLf &
            "C85E 7BF8 1 0" & vbLf &
            "C85F 7BF9 1 0" & vbLf &
            "C860 7BFA 1 0" & vbLf &
            "C861 7BFC 1 0" & vbLf &
            "C862 7BFE 1 0" & vbLf &
            "C863 7C01 1 0" & vbLf &
            "C864 7C02 1 0" & vbLf &
            "C865 7C03 1 0" & vbLf &
            "C866 7C04 1 0" & vbLf &
            "C867 7C06 1 0" & vbLf &
            "C868 7C09 1 0" & vbLf &
            "C869 7C0B 1 0" & vbLf &
            "C86A 7C0C 1 0" & vbLf &
            "C86B 7C0E 1 0" & vbLf &
            "C86C 7C0F 1 0" & vbLf &
            "C86D 7C19 1 0" & vbLf &
            "C86E 7C1B 1 0" & vbLf &
            "C86F 7C20 1 0" & vbLf &
            "C870 7C25 1 0" & vbLf &
            "C871 7C26 1 0" & vbLf &
            "C872 7C28 1 0" & vbLf &
            "C873 7C2C 1 0" & vbLf &
            "C874 7C31 1 0" & vbLf &
            "C875 7C33 1 0" & vbLf &
            "C876 7C34 1 0" & vbLf &
            "C877 7C36 1 0" & vbLf &
            "C878 7C39 1 0" & vbLf &
            "C879 7C3A 1 0" & vbLf &
            "C87A 7C46 1 0" & vbLf &
            "C87B 7C4A 1 0" & vbLf &
            "C87C 7C51 1 0" & vbLf &
            "C87D 7C52 1 0" & vbLf &
            "C87E 7C53 1 0" & vbLf &
            "C87F 7C55 1 0" & vbLf &
            "C880 7C59 1 0" & vbLf &
            "C881 7C5A 1 0" & vbLf &
            "C882 7C5B 1 0" & vbLf &
            "C883 7C5C 1 0" & vbLf &
            "C884 7C5D 1 0" & vbLf &
            "C885 7C5E 1 0" & vbLf &
            "C886 7C61 1 0" & vbLf &
            "C887 7C63 1 0" & vbLf &
            "C888 7C67 1 0" & vbLf &
            "C889 7C69 1 0" & vbLf &
            "C88A 7C6D 1 0" & vbLf &
            "C88B 7C6E 1 0" & vbLf &
            "C88C 7C70 1 0" & vbLf &
            "C88D 7C72 1 0" & vbLf &
            "C88E 7C79 1 0" & vbLf &
            "C88F 7C7C 1 0" & vbLf &
            "C890 7C7D 1 0" & vbLf &
            "C891 7C86 1 0" & vbLf &
            "C892 7C87 1 0" & vbLf &
            "C893 7C8F 1 0" & vbLf &
            "C894 7C94 1 0" & vbLf &
            "C895 7C9E 1 0" & vbLf &
            "C896 7CA0 1 0" & vbLf &
            "C897 7CA6 1 0" & vbLf &
            "C898 7CB0 1 0" & vbLf &
            "C899 7CB6 1 0" & vbLf &
            "C89A 7CB7 1 0" & vbLf &
            "C89B 7CBA 1 0" & vbLf &
            "C89C 7CBB 1 0" & vbLf &
            "C89D 7CBC 1 0" & vbLf &
            "C89E 7CBF 1 0" & vbLf &
            "C89F 7CC4 1 0" & vbLf &
            "C8A0 7CC7 1 0" & vbLf &
            "C8A1 7CC8 1 0" & vbLf &
            "C8A2 7CC9 1 0" & vbLf &
            "C8A3 7CCD 1 0" & vbLf &
            "C8A4 7CCF 1 0" & vbLf &
            "C8A5 7CD3 1 0" & vbLf &
            "C8A6 7CD4 1 0" & vbLf &
            "C8A7 7CD5 1 0" & vbLf &
            "C8A8 7CD7 1 0" & vbLf &
            "C8A9 7CD9 1 0" & vbLf &
            "C8AA 7CDA 1 0" & vbLf &
            "C8AB 7CDD 1 0" & vbLf &
            "C8AC 7CE6 1 0" & vbLf &
            "C8AD 7CE9 1 0" & vbLf &
            "C8AE 7CEB 1 0" & vbLf &
            "C8AF 7CF5 1 0" & vbLf &
            "C8B0 7D03 1 0" & vbLf &
            "C8B1 7D07 1 0" & vbLf &
            "C8B2 7D08 1 0" & vbLf &
            "C8B3 7D09 1 0" & vbLf &
            "C8B4 7D0F 1 0" & vbLf &
            "C8B5 7D11 1 0" & vbLf &
            "C8B6 7D12 1 0" & vbLf &
            "C8B7 7D13 1 0" & vbLf &
            "C8B8 7D16 1 0" & vbLf &
            "C8B9 7D1D 1 0" & vbLf &
            "C8BA 7D1E 1 0" & vbLf &
            "C8BB 7D23 1 0" & vbLf &
            "C8BC 7D26 1 0" & vbLf &
            "C8BD 7D2A 1 0" & vbLf &
            "C8BE 7D2D 1 0" & vbLf &
            "C8BF 7D31 1 0" & vbLf &
            "C8C0 7D3C 1 0" & vbLf &
            "C8C1 7D3D 1 0" & vbLf &
            "C8C2 7D3E 1 0" & vbLf &
            "C8C3 7D40 1 0" & vbLf &
            "C8C4 7D41 1 0" & vbLf &
            "C8C5 7D47 1 0" & vbLf &
            "C8C6 7D4D 1 0" & vbLf &
            "C8C7 7D51 1 0" & vbLf &
            "C8C8 7D53 1 0" & vbLf &
            "C8C9 7D57 1 0" & vbLf &
            "C8CA 7D59 1 0" & vbLf &
            "C8CB 7D5A 1 0" & vbLf &
            "C8CC 7D5D 1 0" & vbLf &
            "C8CD 7D65 1 0" & vbLf &
            "C8CE 7D67 1 0" & vbLf &
            "C8CF 7D6A 1 0" & vbLf &
            "C8D0 7D70 1 0" & vbLf &
            "C8D1 7D78 1 0" & vbLf &
            "C8D2 7D7A 1 0" & vbLf &
            "C8D3 7D7B 1 0" & vbLf &
            "C8D4 7D7F 1 0" & vbLf &
            "C8D5 7D81 1 0" & vbLf &
            "C8D6 7D82 1 0" & vbLf &
            "C8D7 7D83 1 0" & vbLf &
            "C8D8 7D85 1 0" & vbLf &
            "C8D9 7D86 1 0" & vbLf &
            "C8DA 7D88 1 0" & vbLf &
            "C8DB 7D8B 1 0" & vbLf &
            "C8DC 7D8C 1 0" & vbLf &
            "C8DD 7D8D 1 0" & vbLf &
            "C8DE 7D91 1 0" & vbLf &
            "C8DF 7D96 1 0" & vbLf &
            "C8E0 7D97 1 0" & vbLf &
            "C8E1 7D9D 1 0" & vbLf &
            "C8E2 7D9E 1 0" & vbLf &
            "C8E3 7DA6 1 0" & vbLf &
            "C8E4 7DA7 1 0" & vbLf &
            "C8E5 7DAA 1 0" & vbLf &
            "C8E6 7DB3 1 0" & vbLf &
            "C8E7 7DB6 1 0" & vbLf &
            "C8E8 7DB9 1 0" & vbLf &
            "C8E9 7DC2 1 0" & vbLf &
            "C8EA 7DC3 1 0" & vbLf &
            "C8EB 7DC4 1 0" & vbLf &
            "C8EC 7DC5 1 0" & vbLf &
            "C8ED 7DC6 1 0" & vbLf &
            "C8EE 7DCC 1 0" & vbLf &
            "C8EF 7DCD 1 0" & vbLf &
            "C8F0 7DCE 1 0" & vbLf &
            "C8F1 7DD7 1 0" & vbLf &
            "C8F2 7DD9 1 0" & vbLf &
            "C8F3 7DE2 1 0" & vbLf &
            "C8F4 7DE5 1 0" & vbLf &
            "C8F5 7DE6 1 0" & vbLf &
            "C8F6 7DEA 1 0" & vbLf &
            "C8F7 7DEB 1 0" & vbLf &
            "C8F8 7DED 1 0" & vbLf &
            "C8F9 7DF1 1 0" & vbLf &
            "C8FA 7DF5 1 0" & vbLf &
            "C8FB 7DF6 1 0" & vbLf &
            "C8FC 7DF9 1 0" & vbLf &
            "C8FD 7DFA 1 0" & vbLf &
            "C8FE 7E00 1 0" & vbLf &
            "C941 7E08 1 0" & vbLf &
            "C942 7E10 1 0" & vbLf &
            "C943 7E11 1 0" & vbLf &
            "C944 7E15 1 0" & vbLf &
            "C945 7E17 1 0" & vbLf &
            "C946 7E1C 1 0" & vbLf &
            "C947 7E1D 1 0" & vbLf &
            "C948 7E20 1 0" & vbLf &
            "C949 7E27 1 0" & vbLf &
            "C94A 7E28 1 0" & vbLf &
            "C94B 7E2C 1 0" & vbLf &
            "C94C 7E2D 1 0" & vbLf &
            "C94D 7E2F 1 0" & vbLf &
            "C94E 7E33 1 0" & vbLf &
            "C94F 7E36 1 0" & vbLf &
            "C950 7E3F 1 0" & vbLf &
            "C951 7E44 1 0" & vbLf &
            "C952 7E45 1 0" & vbLf &
            "C953 7E47 1 0" & vbLf &
            "C954 7E4E 1 0" & vbLf &
            "C955 7E50 1 0" & vbLf &
            "C956 7E58 1 0" & vbLf &
            "C957 7E5F 1 0" & vbLf &
            "C958 7E61 1 0" & vbLf &
            "C959 7E62 1 0" & vbLf &
            "C95A 7E65 1 0" & vbLf &
            "C95B 7E6B 1 0" & vbLf &
            "C95C 7E6E 1 0" & vbLf &
            "C95D 7E6F 1 0" & vbLf &
            "C95E 7E73 1 0" & vbLf &
            "C95F 7E78 1 0" & vbLf &
            "C960 7E7E 1 0" & vbLf &
            "C961 7E81 1 0" & vbLf &
            "C962 7E86 1 0" & vbLf &
            "C963 7E87 1 0" & vbLf &
            "C964 7E8D 1 0" & vbLf &
            "C965 7E91 1 0" & vbLf &
            "C966 7E95 1 0" & vbLf &
            "C967 7E98 1 0" & vbLf &
            "C968 7E9A 1 0" & vbLf &
            "C969 7E9D 1 0" & vbLf &
            "C96A 7E9E 1 0" & vbLf &
            "C96B 7F3B 1 0" & vbLf &
            "C96C 7F3C 1 0" & vbLf,
            "C96D 7F3D 1 0" & vbLf &
            "C96E 7F3E 1 0" & vbLf &
            "C96F 7F3F 1 0" & vbLf &
            "C970 7F43 1 0" & vbLf &
            "C971 7F44 1 0" & vbLf &
            "C972 7F4F 1 0" & vbLf &
            "C973 7F52 1 0" & vbLf &
            "C974 7F53 1 0" & vbLf &
            "C975 7F5B 1 0" & vbLf &
            "C976 7F5C 1 0" & vbLf &
            "C977 7F5D 1 0" & vbLf &
            "C978 7F61 1 0" & vbLf &
            "C979 7F63 1 0" & vbLf &
            "C97A 7F64 1 0" & vbLf &
            "C97B 7F65 1 0" & vbLf &
            "C97C 7F66 1 0" & vbLf &
            "C97D 7F6D 1 0" & vbLf &
            "C97E 7F71 1 0" & vbLf &
            "C97F 7F7D 1 0" & vbLf &
            "C980 7F7E 1 0" & vbLf &
            "C981 7F7F 1 0" & vbLf &
            "C982 7F80 1 0" & vbLf &
            "C983 7F8B 1 0" & vbLf &
            "C984 7F8D 1 0" & vbLf &
            "C985 7F8F 1 0" & vbLf &
            "C986 7F90 1 0" & vbLf &
            "C987 7F91 1 0" & vbLf &
            "C988 7F96 1 0" & vbLf &
            "C989 7F97 1 0" & vbLf &
            "C98A 7F9C 1 0" & vbLf &
            "C98B 7FA2 1 0" & vbLf &
            "C98C 7FA6 1 0" & vbLf &
            "C98D 7FAA 1 0" & vbLf &
            "C98E 7FAD 1 0" & vbLf &
            "C98F 7FB4 1 0" & vbLf &
            "C990 7FBC 1 0" & vbLf &
            "C991 7FBF 1 0" & vbLf &
            "C992 7FC0 1 0" & vbLf &
            "C993 7FC3 1 0" & vbLf &
            "C994 7FC8 1 0" & vbLf &
            "C995 7FCE 1 0" & vbLf &
            "C996 7FCF 1 0" & vbLf &
            "C997 7FDB 1 0" & vbLf &
            "C998 7FDF 1 0" & vbLf &
            "C999 7FE3 1 0" & vbLf &
            "C99A 7FE5 1 0" & vbLf &
            "C99B 7FE8 1 0" & vbLf &
            "C99C 7FEC 1 0" & vbLf &
            "C99D 7FEE 1 0" & vbLf &
            "C99E 7FEF 1 0" & vbLf &
            "C99F 7FF2 1 0" & vbLf &
            "C9A0 7FFA 1 0" & vbLf &
            "C9A1 7FFD 1 0" & vbLf &
            "C9A2 7FFE 1 0" & vbLf &
            "C9A3 7FFF 1 0" & vbLf &
            "C9A4 8007 1 0" & vbLf &
            "C9A5 8008 1 0" & vbLf &
            "C9A6 800A 1 0" & vbLf &
            "C9A7 800D 1 0" & vbLf &
            "C9A8 800E 1 0" & vbLf &
            "C9A9 800F 1 0" & vbLf &
            "C9AA 8011 1 0" & vbLf &
            "C9AB 8013 1 0" & vbLf &
            "C9AC 8014 1 0" & vbLf &
            "C9AD 8016 1 0" & vbLf &
            "C9AE 801D 1 0" & vbLf &
            "C9AF 801E 1 0" & vbLf &
            "C9B0 801F 1 0" & vbLf &
            "C9B1 8020 1 0" & vbLf &
            "C9B2 8024 1 0" & vbLf &
            "C9B3 8026 1 0" & vbLf &
            "C9B4 802C 1 0" & vbLf &
            "C9B5 802E 1 0" & vbLf &
            "C9B6 8030 1 0" & vbLf &
            "C9B7 8034 1 0" & vbLf &
            "C9B8 8035 1 0" & vbLf &
            "C9B9 8037 1 0" & vbLf &
            "C9BA 8039 1 0" & vbLf &
            "C9BB 803A 1 0" & vbLf &
            "C9BC 803C 1 0" & vbLf &
            "C9BD 803E 1 0" & vbLf &
            "C9BE 8040 1 0" & vbLf &
            "C9BF 8044 1 0" & vbLf &
            "C9C0 8060 1 0" & vbLf &
            "C9C1 8064 1 0" & vbLf &
            "C9C2 8066 1 0" & vbLf &
            "C9C3 806D 1 0" & vbLf &
            "C9C4 8071 1 0" & vbLf &
            "C9C5 8075 1 0" & vbLf &
            "C9C6 8081 1 0" & vbLf &
            "C9C7 8088 1 0" & vbLf &
            "C9C8 808E 1 0" & vbLf &
            "C9C9 809C 1 0" & vbLf &
            "C9CA 809E 1 0" & vbLf &
            "C9CB 80A6 1 0" & vbLf &
            "C9CC 80A7 1 0" & vbLf &
            "C9CD 80AB 1 0" & vbLf &
            "C9CE 80B8 1 0" & vbLf &
            "C9CF 80B9 1 0" & vbLf &
            "C9D0 80C8 1 0" & vbLf &
            "C9D1 80CD 1 0" & vbLf &
            "C9D2 80CF 1 0" & vbLf &
            "C9D3 80D2 1 0" & vbLf &
            "C9D4 80D4 1 0" & vbLf &
            "C9D5 80D5 1 0" & vbLf &
            "C9D6 80D7 1 0" & vbLf &
            "C9D7 80D8 1 0" & vbLf &
            "C9D8 80E0 1 0" & vbLf &
            "C9D9 80ED 1 0" & vbLf &
            "C9DA 80EE 1 0" & vbLf &
            "C9DB 80F0 1 0" & vbLf &
            "C9DC 80F2 1 0" & vbLf &
            "C9DD 80F3 1 0" & vbLf &
            "C9DE 80F6 1 0" & vbLf &
            "C9DF 80F9 1 0" & vbLf &
            "C9E0 80FA 1 0" & vbLf &
            "C9E1 80FE 1 0" & vbLf &
            "C9E2 8103 1 0" & vbLf &
            "C9E3 810B 1 0" & vbLf &
            "C9E4 8116 1 0" & vbLf &
            "C9E5 8117 1 0" & vbLf &
            "C9E6 8118 1 0" & vbLf &
            "C9E7 811C 1 0" & vbLf &
            "C9E8 811E 1 0" & vbLf &
            "C9E9 8120 1 0" & vbLf &
            "C9EA 8124 1 0" & vbLf &
            "C9EB 8127 1 0" & vbLf &
            "C9EC 812C 1 0" & vbLf &
            "C9ED 8130 1 0" & vbLf &
            "C9EE 8135 1 0" & vbLf &
            "C9EF 813A 1 0" & vbLf &
            "C9F0 813C 1 0" & vbLf &
            "C9F1 8145 1 0" & vbLf &
            "C9F2 8147 1 0" & vbLf &
            "C9F3 814A 1 0" & vbLf &
            "C9F4 814C 1 0" & vbLf &
            "C9F5 8152 1 0" & vbLf &
            "C9F6 8157 1 0" & vbLf &
            "C9F7 8160 1 0" & vbLf &
            "C9F8 8161 1 0" & vbLf &
            "C9F9 8167 1 0" & vbLf &
            "C9FA 8168 1 0" & vbLf &
            "C9FB 8169 1 0" & vbLf &
            "C9FC 816D 1 0" & vbLf &
            "C9FD 816F 1 0" & vbLf &
            "C9FE 8177 1 0" & vbLf &
            "CA41 8181 1 0" & vbLf &
            "CA42 8184 1 0" & vbLf &
            "CA43 8185 1 0" & vbLf &
            "CA44 8186 1 0" & vbLf &
            "CA45 818B 1 0" & vbLf &
            "CA46 818E 1 0" & vbLf &
            "CA47 8190 1 0" & vbLf &
            "CA48 8196 1 0" & vbLf &
            "CA49 8198 1 0" & vbLf &
            "CA4A 819B 1 0" & vbLf &
            "CA4B 819E 1 0" & vbLf &
            "CA4C 81A2 1 0" & vbLf &
            "CA4D 81AE 1 0" & vbLf &
            "CA4E 81B2 1 0" & vbLf &
            "CA4F 81B4 1 0" & vbLf &
            "CA50 81BB 1 0" & vbLf &
            "CA51 81C3 1 0" & vbLf &
            "CA52 81C5 1 0" & vbLf &
            "CA53 81CA 1 0" & vbLf &
            "CA54 81CB 1 0" & vbLf &
            "CA55 81CE 1 0" & vbLf &
            "CA56 81CF 1 0" & vbLf &
            "CA57 81D5 1 0" & vbLf &
            "CA58 81D7 1 0" & vbLf &
            "CA59 81DB 1 0" & vbLf &
            "CA5A 81DD 1 0" & vbLf &
            "CA5B 81DE 1 0" & vbLf &
            "CA5C 81E1 1 0" & vbLf &
            "CA5D 81E4 1 0" & vbLf &
            "CA5E 81EB 1 0" & vbLf &
            "CA5F 81EC 1 0" & vbLf &
            "CA60 81F0 1 0" & vbLf &
            "CA61 81F1 1 0" & vbLf &
            "CA62 81F2 1 0" & vbLf &
            "CA63 81F5 1 0" & vbLf &
            "CA64 81F6 1 0" & vbLf &
            "CA65 81F8 1 0" & vbLf &
            "CA66 81F9 1 0" & vbLf &
            "CA67 81FD 1 0" & vbLf &
            "CA68 81FF 1 0" & vbLf &
            "CA69 8200 1 0" & vbLf &
            "CA6A 8203 1 0" & vbLf &
            "CA6B 820F 1 0" & vbLf &
            "CA6C 8213 1 0" & vbLf &
            "CA6D 8214 1 0" & vbLf &
            "CA6E 8219 1 0" & vbLf &
            "CA6F 821A 1 0" & vbLf &
            "CA70 821D 1 0" & vbLf &
            "CA71 8221 1 0" & vbLf &
            "CA72 8222 1 0" & vbLf &
            "CA73 8228 1 0" & vbLf &
            "CA74 8232 1 0" & vbLf &
            "CA75 8234 1 0" & vbLf &
            "CA76 823A 1 0" & vbLf &
            "CA77 8243 1 0" & vbLf &
            "CA78 8244 1 0" & vbLf &
            "CA79 8245 1 0" & vbLf &
            "CA7A 8246 1 0" & vbLf &
            "CA7B 824B 1 0" & vbLf &
            "CA7C 824E 1 0" & vbLf &
            "CA7D 824F 1 0" & vbLf &
            "CA7E 8251 1 0" & vbLf &
            "CA7F 8256 1 0" & vbLf &
            "CA80 825C 1 0" & vbLf &
            "CA81 8260 1 0" & vbLf &
            "CA82 8263 1 0" & vbLf &
            "CA83 8267 1 0" & vbLf &
            "CA84 826D 1 0" & vbLf &
            "CA85 8274 1 0" & vbLf,
            "CA86 827B 1 0" & vbLf &
            "CA87 827D 1 0" & vbLf &
            "CA88 827F 1 0" & vbLf &
            "CA89 8280 1 0" & vbLf &
            "CA8A 8281 1 0" & vbLf &
            "CA8B 8283 1 0" & vbLf &
            "CA8C 8284 1 0" & vbLf &
            "CA8D 8287 1 0" & vbLf &
            "CA8E 8289 1 0" & vbLf &
            "CA8F 828A 1 0" & vbLf &
            "CA90 828E 1 0" & vbLf &
            "CA91 8291 1 0" & vbLf &
            "CA92 8294 1 0" & vbLf &
            "CA93 8296 1 0" & vbLf &
            "CA94 8298 1 0" & vbLf &
            "CA95 829A 1 0" & vbLf &
            "CA96 829B 1 0" & vbLf &
            "CA97 82A0 1 0" & vbLf &
            "CA98 82A1 1 0" & vbLf &
            "CA99 82A3 1 0" & vbLf &
            "CA9A 82A4 1 0" & vbLf &
            "CA9B 82A7 1 0" & vbLf &
            "CA9C 82A8 1 0" & vbLf &
            "CA9D 82A9 1 0" & vbLf &
            "CA9E 82AA 1 0" & vbLf &
            "CA9F 82AE 1 0" & vbLf &
            "CAA0 82B0 1 0" & vbLf &
            "CAA1 82B2 1 0" & vbLf &
            "CAA2 82B4 1 0" & vbLf &
            "CAA3 82B7 1 0" & vbLf &
            "CAA4 82BA 1 0" & vbLf &
            "CAA5 82BC 1 0" & vbLf &
            "CAA6 82BE 1 0" & vbLf &
            "CAA7 82BF 1 0" & vbLf &
            "CAA8 82C6 1 0" & vbLf &
            "CAA9 82D0 1 0" & vbLf &
            "CAAA 82D5 1 0" & vbLf &
            "CAAB 82DA 1 0" & vbLf &
            "CAAC 82E0 1 0" & vbLf &
            "CAAD 82E2 1 0" & vbLf &
            "CAAE 82E4 1 0" & vbLf &
            "CAAF 82E8 1 0" & vbLf &
            "CAB0 82EA 1 0" & vbLf &
            "CAB1 82ED 1 0" & vbLf &
            "CAB2 82EF 1 0" & vbLf &
            "CAB3 82F6 1 0" & vbLf &
            "CAB4 82F7 1 0" & vbLf &
            "CAB5 82FD 1 0" & vbLf &
            "CAB6 82FE 1 0" & vbLf &
            "CAB7 8300 1 0" & vbLf &
            "CAB8 8307 1 0" & vbLf &
            "CAB9 8308 1 0" & vbLf &
            "CABA 830A 1 0" & vbLf &
            "CABB 830B 1 0" & vbLf &
            "CABC 831B 1 0" & vbLf &
            "CABD 831D 1 0" & vbLf &
            "CABE 831E 1 0" & vbLf &
            "CABF 831F 1 0" & vbLf &
            "CAC0 8321 1 0" & vbLf &
            "CAC1 8322 1 0" & vbLf &
            "CAC2 832C 1 0" & vbLf &
            "CAC3 832D 1 0" & vbLf &
            "CAC4 832E 1 0" & vbLf &
            "CAC5 8330 1 0" & vbLf &
            "CAC6 8333 1 0" & vbLf &
            "CAC7 8337 1 0" & vbLf &
            "CAC8 833A 1 0" & vbLf &
            "CAC9 833C 1 0" & vbLf &
            "CACA 833D 1 0" & vbLf &
            "CACB 8342 1 0" & vbLf &
            "CACC 8343 1 0" & vbLf &
            "CACD 8344 1 0" & vbLf &
            "CACE 8347 1 0" & vbLf &
            "CACF 834D 1 0" & vbLf &
            "CAD0 834E 1 0" & vbLf &
            "CAD1 8351 1 0" & vbLf &
            "CAD2 8353 1 0" & vbLf &
            "CAD3 8354 1 0" & vbLf &
            "CAD4 8355 1 0" & vbLf &
            "CAD5 8356 1 0" & vbLf &
            "CAD6 8357 1 0" & vbLf &
            "CAD7 8370 1 0" & vbLf &
            "CAD8 8378 1 0" & vbLf &
            "CAD9 837D 1 0" & vbLf &
            "CADA 8380 1 0" & vbLf &
            "CADB 8382 1 0" & vbLf &
            "CADC 8384 1 0" & vbLf &
            "CADD 8386 1 0" & vbLf &
            "CADE 838D 1 0" & vbLf &
            "CADF 8392 1 0" & vbLf &
            "CAE0 8394 1 0" & vbLf &
            "CAE1 8395 1 0" & vbLf &
            "CAE2 8398 1 0" & vbLf &
            "CAE3 8399 1 0" & vbLf &
            "CAE4 839B 1 0" & vbLf &
            "CAE5 839C 1 0" & vbLf &
            "CAE6 839D 1 0" & vbLf &
            "CAE7 83A6 1 0" & vbLf &
            "CAE8 83A7 1 0" & vbLf &
            "CAE9 83A9 1 0" & vbLf &
            "CAEA 83AC 1 0" & vbLf &
            "CAEB 83AD 1 0" & vbLf &
            "CAEC 83BE 1 0" & vbLf &
            "CAED 83BF 1 0" & vbLf &
            "CAEE 83C0 1 0" & vbLf &
            "CAEF 83C9 1 0" & vbLf &
            "CAF0 83CF 1 0" & vbLf &
            "CAF1 83D0 1 0" & vbLf &
            "CAF2 83D1 1 0" & vbLf &
            "CAF3 83D4 1 0" & vbLf &
            "CAF4 83DD 1 0" & vbLf &
            "CAF5 83E8 1 0" & vbLf &
            "CAF6 83EA 1 0" & vbLf &
            "CAF7 83F8 1 0" & vbLf &
            "CAF8 83F9 1 0" & vbLf &
            "CAF9 83FC 1 0" & vbLf &
            "CAFA 8401 1 0" & vbLf &
            "CAFB 8406 1 0" & vbLf &
            "CAFC 840A 1 0" & vbLf &
            "CAFD 840F 1 0" & vbLf &
            "CAFE 8411 1 0" & vbLf &
            "CB41 8415 1 0" & vbLf &
            "CB42 8419 1 0" & vbLf &
            "CB43 842F 1 0" & vbLf &
            "CB44 8439 1 0" & vbLf &
            "CB45 8445 1 0" & vbLf &
            "CB46 8447 1 0" & vbLf &
            "CB47 844A 1 0" & vbLf &
            "CB48 844D 1 0" & vbLf &
            "CB49 844F 1 0" & vbLf &
            "CB4A 8451 1 0" & vbLf &
            "CB4B 8452 1 0" & vbLf &
            "CB4C 8456 1 0" & vbLf &
            "CB4D 8458 1 0" & vbLf &
            "CB4E 8459 1 0" & vbLf &
            "CB4F 845A 1 0" & vbLf &
            "CB50 845C 1 0" & vbLf &
            "CB51 8460 1 0" & vbLf &
            "CB52 8464 1 0" & vbLf &
            "CB53 8465 1 0" & vbLf &
            "CB54 8467 1 0" & vbLf &
            "CB55 846A 1 0" & vbLf &
            "CB56 8470 1 0" & vbLf &
            "CB57 8473 1 0" & vbLf &
            "CB58 8474 1 0" & vbLf &
            "CB59 8476 1 0" & vbLf &
            "CB5A 8478 1 0" & vbLf &
            "CB5B 847C 1 0" & vbLf &
            "CB5C 847D 1 0" & vbLf &
            "CB5D 8481 1 0" & vbLf &
            "CB5E 8485 1 0" & vbLf &
            "CB5F 8492 1 0" & vbLf &
            "CB60 8493 1 0" & vbLf &
            "CB61 8495 1 0" & vbLf &
            "CB62 849E 1 0" & vbLf &
            "CB63 84A6 1 0" & vbLf &
            "CB64 84A8 1 0" & vbLf &
            "CB65 84A9 1 0" & vbLf &
            "CB66 84AA 1 0" & vbLf &
            "CB67 84AF 1 0" & vbLf &
            "CB68 84B1 1 0" & vbLf &
            "CB69 84BA 1 0" & vbLf &
            "CB6A 84BD 1 0" & vbLf &
            "CB6B 84BE 1 0" & vbLf &
            "CB6C 84C0 1 0" & vbLf &
            "CB6D 84C2 1 0" & vbLf &
            "CB6E 84C7 1 0" & vbLf &
            "CB6F 84C8 1 0" & vbLf &
            "CB70 84CC 1 0" & vbLf &
            "CB71 84CF 1 0" & vbLf &
            "CB72 84D3 1 0" & vbLf &
            "CB73 84E7 1 0" & vbLf &
            "CB74 84EA 1 0" & vbLf &
            "CB75 84EF 1 0" & vbLf &
            "CB76 84F0 1 0" & vbLf &
            "CB77 84F1 1 0" & vbLf &
            "CB78 84F2 1 0" & vbLf &
            "CB79 84F7 1 0" & vbLf &
            "CB7A 84FA 1 0" & vbLf &
            "CB7B 84FB 1 0" & vbLf &
            "CB7C 84FD 1 0" & vbLf &
            "CB7D 8502 1 0" & vbLf &
            "CB7E 8503 1 0" & vbLf &
            "CB7F 8507 1 0" & vbLf &
            "CB80 850C 1 0" & vbLf &
            "CB81 850E 1 0" & vbLf &
            "CB82 8510 1 0" & vbLf &
            "CB83 851C 1 0" & vbLf &
            "CB84 851E 1 0" & vbLf &
            "CB85 8522 1 0" & vbLf &
            "CB86 8523 1 0" & vbLf &
            "CB87 8524 1 0" & vbLf &
            "CB88 8525 1 0" & vbLf &
            "CB89 8527 1 0" & vbLf &
            "CB8A 852A 1 0" & vbLf &
            "CB8B 852B 1 0" & vbLf &
            "CB8C 852F 1 0" & vbLf &
            "CB8D 8532 1 0" & vbLf &
            "CB8E 8533 1 0" & vbLf &
            "CB8F 8534 1 0" & vbLf &
            "CB90 8536 1 0" & vbLf &
            "CB91 853F 1 0" & vbLf &
            "CB92 8546 1 0" & vbLf &
            "CB93 854F 1 0" & vbLf &
            "CB94 8550 1 0" & vbLf &
            "CB95 8551 1 0" & vbLf &
            "CB96 8552 1 0" & vbLf &
            "CB97 8556 1 0" & vbLf &
            "CB98 855C 1 0" & vbLf &
            "CB99 855D 1 0" & vbLf &
            "CB9A 855E 1 0" & vbLf &
            "CB9B 855F 1 0" & vbLf &
            "CB9C 8560 1 0" & vbLf &
            "CB9D 8561 1 0" & vbLf &
            "CB9E 8562 1 0" & vbLf,
            "CB9F 8564 1 0" & vbLf &
            "CBA0 856F 1 0" & vbLf &
            "CBA1 8579 1 0" & vbLf &
            "CBA2 857A 1 0" & vbLf &
            "CBA3 857B 1 0" & vbLf &
            "CBA4 857D 1 0" & vbLf &
            "CBA5 857F 1 0" & vbLf &
            "CBA6 8581 1 0" & vbLf &
            "CBA7 8585 1 0" & vbLf &
            "CBA8 8586 1 0" & vbLf &
            "CBA9 8589 1 0" & vbLf &
            "CBAA 858B 1 0" & vbLf &
            "CBAB 858C 1 0" & vbLf &
            "CBAC 858F 1 0" & vbLf &
            "CBAD 8593 1 0" & vbLf &
            "CBAE 8598 1 0" & vbLf &
            "CBAF 859D 1 0" & vbLf &
            "CBB0 859F 1 0" & vbLf &
            "CBB1 85A0 1 0" & vbLf &
            "CBB2 85A2 1 0" & vbLf &
            "CBB3 85A5 1 0" & vbLf &
            "CBB4 85A7 1 0" & vbLf &
            "CBB5 85AD 1 0" & vbLf &
            "CBB6 85B4 1 0" & vbLf &
            "CBB7 85B6 1 0" & vbLf &
            "CBB8 85B7 1 0" & vbLf &
            "CBB9 85B8 1 0" & vbLf &
            "CBBA 85BC 1 0" & vbLf &
            "CBBB 85BD 1 0" & vbLf &
            "CBBC 85BE 1 0" & vbLf &
            "CBBD 85BF 1 0" & vbLf &
            "CBBE 85C2 1 0" & vbLf &
            "CBBF 85C7 1 0" & vbLf &
            "CBC0 85CA 1 0" & vbLf &
            "CBC1 85CB 1 0" & vbLf &
            "CBC2 85CE 1 0" & vbLf &
            "CBC3 85D8 1 0" & vbLf &
            "CBC4 85DA 1 0" & vbLf &
            "CBC5 85DF 1 0" & vbLf &
            "CBC6 85E0 1 0" & vbLf &
            "CBC7 85E6 1 0" & vbLf &
            "CBC8 85E8 1 0" & vbLf &
            "CBC9 85ED 1 0" & vbLf &
            "CBCA 85F3 1 0" & vbLf &
            "CBCB 85F6 1 0" & vbLf &
            "CBCC 85FC 1 0" & vbLf &
            "CBCD 85FF 1 0" & vbLf &
            "CBCE 8600 1 0" & vbLf &
            "CBCF 8604 1 0" & vbLf &
            "CBD0 8605 1 0" & vbLf &
            "CBD1 860D 1 0" & vbLf &
            "CBD2 860E 1 0" & vbLf &
            "CBD3 8610 1 0" & vbLf &
            "CBD4 8611 1 0" & vbLf &
            "CBD5 8612 1 0" & vbLf &
            "CBD6 8618 1 0" & vbLf &
            "CBD7 8619 1 0" & vbLf &
            "CBD8 861B 1 0" & vbLf &
            "CBD9 861E 1 0" & vbLf &
            "CBDA 8621 1 0" & vbLf &
            "CBDB 8627 1 0" & vbLf &
            "CBDC 8629 1 0" & vbLf &
            "CBDD 8636 1 0" & vbLf &
            "CBDE 8638 1 0" & vbLf &
            "CBDF 863A 1 0" & vbLf &
            "CBE0 863C 1 0" & vbLf &
            "CBE1 863D 1 0" & vbLf &
            "CBE2 8640 1 0" & vbLf &
            "CBE3 8641 1 0" & vbLf &
            "CBE4 8642 1 0" & vbLf &
            "CBE5 8646 1 0" & vbLf &
            "CBE6 8652 1 0" & vbLf &
            "CBE7 8653 1 0" & vbLf &
            "CBE8 8656 1 0" & vbLf &
            "CBE9 8657 1 0" & vbLf &
            "CBEA 8658 1 0" & vbLf &
            "CBEB 8659 1 0" & vbLf &
            "CBEC 865D 1 0" & vbLf &
            "CBED 8660 1 0" & vbLf &
            "CBEE 8661 1 0" & vbLf &
            "CBEF 8662 1 0" & vbLf &
            "CBF0 8663 1 0" & vbLf &
            "CBF1 8664 1 0" & vbLf &
            "CBF2 8669 1 0" & vbLf &
            "CBF3 866C 1 0" & vbLf &
            "CBF4 866F 1 0" & vbLf &
            "CBF5 8675 1 0" & vbLf &
            "CBF6 8676 1 0" & vbLf &
            "CBF7 8677 1 0" & vbLf &
            "CBF8 867A 1 0" & vbLf &
            "CBF9 8688 1 0" & vbLf &
            "CBFA 868D 1 0" & vbLf &
            "CBFB 8691 1 0" & vbLf &
            "CBFC 8696 1 0" & vbLf &
            "CBFD 8698 1 0" & vbLf &
            "CBFE 869A 1 0" & vbLf &
            "CC41 869C 1 0" & vbLf &
            "CC42 86A1 1 0" & vbLf &
            "CC43 86A6 1 0" & vbLf &
            "CC44 86A7 1 0" & vbLf &
            "CC45 86A8 1 0" & vbLf &
            "CC46 86AD 1 0" & vbLf &
            "CC47 86B1 1 0" & vbLf &
            "CC48 86B3 1 0" & vbLf &
            "CC49 86B4 1 0" & vbLf &
            "CC4A 86B5 1 0" & vbLf &
            "CC4B 86B7 1 0" & vbLf &
            "CC4C 86B8 1 0" & vbLf &
            "CC4D 86B9 1 0" & vbLf &
            "CC4E 86BF 1 0" & vbLf &
            "CC4F 86C0 1 0" & vbLf &
            "CC50 86C1 1 0" & vbLf &
            "CC51 86C3 1 0" & vbLf &
            "CC52 86C5 1 0" & vbLf &
            "CC53 86D1 1 0" & vbLf &
            "CC54 86D2 1 0" & vbLf &
            "CC55 86D5 1 0" & vbLf &
            "CC56 86D7 1 0" & vbLf &
            "CC57 86DA 1 0" & vbLf &
            "CC58 86DC 1 0" & vbLf &
            "CC59 86E0 1 0" & vbLf &
            "CC5A 86E3 1 0" & vbLf &
            "CC5B 86E5 1 0" & vbLf &
            "CC5C 86E7 1 0" & vbLf &
            "CC5D 86FA 1 0" & vbLf &
            "CC5E 86FC 1 0" & vbLf &
            "CC5F 86FD 1 0" & vbLf &
            "CC60 8704 1 0" & vbLf &
            "CC61 8705 1 0" & vbLf &
            "CC62 8707 1 0" & vbLf &
            "CC63 870B 1 0" & vbLf &
            "CC64 870E 1 0" & vbLf &
            "CC65 870F 1 0" & vbLf &
            "CC66 8710 1 0" & vbLf &
            "CC67 8713 1 0" & vbLf &
            "CC68 8714 1 0" & vbLf &
            "CC69 8719 1 0" & vbLf &
            "CC6A 871E 1 0" & vbLf &
            "CC6B 871F 1 0" & vbLf &
            "CC6C 8721 1 0" & vbLf &
            "CC6D 8723 1 0" & vbLf &
            "CC6E 8728 1 0" & vbLf &
            "CC6F 872E 1 0" & vbLf &
            "CC70 872F 1 0" & vbLf &
            "CC71 8731 1 0" & vbLf &
            "CC72 8732 1 0" & vbLf &
            "CC73 8739 1 0" & vbLf &
            "CC74 873A 1 0" & vbLf &
            "CC75 873C 1 0" & vbLf &
            "CC76 873D 1 0" & vbLf &
            "CC77 873E 1 0" & vbLf &
            "CC78 8740 1 0" & vbLf &
            "CC79 8743 1 0" & vbLf &
            "CC7A 8745 1 0" & vbLf &
            "CC7B 874D 1 0" & vbLf &
            "CC7C 8758 1 0" & vbLf &
            "CC7D 875D 1 0" & vbLf &
            "CC7E 8761 1 0" & vbLf &
            "CC7F 8764 1 0" & vbLf &
            "CC80 8765 1 0" & vbLf &
            "CC81 876F 1 0" & vbLf &
            "CC82 8771 1 0" & vbLf &
            "CC83 8772 1 0" & vbLf &
            "CC84 877B 1 0" & vbLf &
            "CC85 8783 1 0" & vbLf &
            "CC86 8784 1 0" & vbLf &
            "CC87 8785 1 0" & vbLf &
            "CC88 8786 1 0" & vbLf &
            "CC89 8787 1 0" & vbLf &
            "CC8A 8788 1 0" & vbLf &
            "CC8B 8789 1 0" & vbLf &
            "CC8C 878B 1 0" & vbLf &
            "CC8D 878C 1 0" & vbLf &
            "CC8E 8790 1 0" & vbLf &
            "CC8F 8793 1 0" & vbLf &
            "CC90 8795 1 0" & vbLf &
            "CC91 8797 1 0" & vbLf &
            "CC92 8798 1 0" & vbLf &
            "CC93 8799 1 0" & vbLf &
            "CC94 879E 1 0" & vbLf &
            "CC95 87A0 1 0" & vbLf &
            "CC96 87A3 1 0" & vbLf &
            "CC97 87A7 1 0" & vbLf &
            "CC98 87AC 1 0" & vbLf &
            "CC99 87AD 1 0" & vbLf &
            "CC9A 87AE 1 0" & vbLf &
            "CC9B 87B1 1 0" & vbLf &
            "CC9C 87B5 1 0" & vbLf &
            "CC9D 87BE 1 0" & vbLf &
            "CC9E 87BF 1 0" & vbLf &
            "CC9F 87C1 1 0" & vbLf &
            "CCA0 87C8 1 0" & vbLf &
            "CCA1 87C9 1 0" & vbLf &
            "CCA2 87CA 1 0" & vbLf &
            "CCA3 87CE 1 0" & vbLf &
            "CCA4 87D5 1 0" & vbLf &
            "CCA5 87D6 1 0" & vbLf &
            "CCA6 87D9 1 0" & vbLf &
            "CCA7 87DA 1 0" & vbLf &
            "CCA8 87DC 1 0" & vbLf &
            "CCA9 87DF 1 0" & vbLf &
            "CCAA 87E2 1 0" & vbLf &
            "CCAB 87E3 1 0" & vbLf &
            "CCAC 87E4 1 0" & vbLf &
            "CCAD 87EA 1 0" & vbLf &
            "CCAE 87EB 1 0" & vbLf &
            "CCAF 87ED 1 0" & vbLf &
            "CCB0 87F1 1 0" & vbLf &
            "CCB1 87F3 1 0" & vbLf &
            "CCB2 87F8 1 0" & vbLf &
            "CCB3 87FA 1 0" & vbLf &
            "CCB4 87FF 1 0" & vbLf &
            "CCB5 8801 1 0" & vbLf &
            "CCB6 8803 1 0" & vbLf &
            "CCB7 8806 1 0" & vbLf,
            "CCB8 8809 1 0" & vbLf &
            "CCB9 880A 1 0" & vbLf &
            "CCBA 880B 1 0" & vbLf &
            "CCBB 8810 1 0" & vbLf &
            "CCBC 8812 1 0" & vbLf &
            "CCBD 8813 1 0" & vbLf &
            "CCBE 8814 1 0" & vbLf &
            "CCBF 8818 1 0" & vbLf &
            "CCC0 8819 1 0" & vbLf &
            "CCC1 881A 1 0" & vbLf &
            "CCC2 881B 1 0" & vbLf &
            "CCC3 881C 1 0" & vbLf &
            "CCC4 881E 1 0" & vbLf &
            "CCC5 881F 1 0" & vbLf &
            "CCC6 8828 1 0" & vbLf &
            "CCC7 882D 1 0" & vbLf &
            "CCC8 882E 1 0" & vbLf &
            "CCC9 8830 1 0" & vbLf &
            "CCCA 8832 1 0" & vbLf &
            "CCCB 8835 1 0" & vbLf &
            "CCCC 883A 1 0" & vbLf &
            "CCCD 883C 1 0" & vbLf &
            "CCCE 8841 1 0" & vbLf &
            "CCCF 8843 1 0" & vbLf &
            "CCD0 8845 1 0" & vbLf &
            "CCD1 8848 1 0" & vbLf &
            "CCD2 8849 1 0" & vbLf &
            "CCD3 884A 1 0" & vbLf &
            "CCD4 884B 1 0" & vbLf &
            "CCD5 884E 1 0" & vbLf &
            "CCD6 8851 1 0" & vbLf &
            "CCD7 8855 1 0" & vbLf &
            "CCD8 8856 1 0" & vbLf &
            "CCD9 8858 1 0" & vbLf &
            "CCDA 885A 1 0" & vbLf &
            "CCDB 885C 1 0" & vbLf &
            "CCDC 885F 1 0" & vbLf &
            "CCDD 8860 1 0" & vbLf &
            "CCDE 8864 1 0" & vbLf &
            "CCDF 8869 1 0" & vbLf &
            "CCE0 8871 1 0" & vbLf &
            "CCE1 8879 1 0" & vbLf &
            "CCE2 887B 1 0" & vbLf &
            "CCE3 8880 1 0" & vbLf &
            "CCE4 8898 1 0" & vbLf &
            "CCE5 889A 1 0" & vbLf &
            "CCE6 889B 1 0" & vbLf &
            "CCE7 889C 1 0" & vbLf &
            "CCE8 889F 1 0" & vbLf &
            "CCE9 88A0 1 0" & vbLf &
            "CCEA 88A8 1 0" & vbLf &
            "CCEB 88AA 1 0" & vbLf &
            "CCEC 88BA 1 0" & vbLf &
            "CCED 88BD 1 0" & vbLf &
            "CCEE 88BE 1 0" & vbLf &
            "CCEF 88C0 1 0" & vbLf &
            "CCF0 88CA 1 0" & vbLf &
            "CCF1 88CB 1 0" & vbLf &
            "CCF2 88CC 1 0" & vbLf &
            "CCF3 88CD 1 0" & vbLf &
            "CCF4 88CE 1 0" & vbLf &
            "CCF5 88D1 1 0" & vbLf &
            "CCF6 88D2 1 0" & vbLf &
            "CCF7 88D3 1 0" & vbLf &
            "CCF8 88DB 1 0" & vbLf &
            "CCF9 88DE 1 0" & vbLf &
            "CCFA 88E7 1 0" & vbLf &
            "CCFB 88EF 1 0" & vbLf &
            "CCFC 88F0 1 0" & vbLf &
            "CCFD 88F1 1 0" & vbLf &
            "CCFE 88F7 1 0" & vbLf &
            "CD41 8901 1 0" & vbLf &
            "CD42 8906 1 0" & vbLf &
            "CD43 890D 1 0" & vbLf &
            "CD44 890E 1 0" & vbLf &
            "CD45 890F 1 0" & vbLf &
            "CD46 8915 1 0" & vbLf &
            "CD47 8916 1 0" & vbLf &
            "CD48 8918 1 0" & vbLf &
            "CD49 8919 1 0" & vbLf &
            "CD4A 891A 1 0" & vbLf &
            "CD4B 8920 1 0" & vbLf &
            "CD4C 8926 1 0" & vbLf &
            "CD4D 8927 1 0" & vbLf &
            "CD4E 8928 1 0" & vbLf &
            "CD4F 8930 1 0" & vbLf &
            "CD50 8931 1 0" & vbLf &
            "CD51 8932 1 0" & vbLf &
            "CD52 8935 1 0" & vbLf &
            "CD53 8939 1 0" & vbLf &
            "CD54 893A 1 0" & vbLf &
            "CD55 893E 1 0" & vbLf &
            "CD56 8940 1 0" & vbLf &
            "CD57 8942 1 0" & vbLf &
            "CD58 8945 1 0" & vbLf &
            "CD59 8946 1 0" & vbLf &
            "CD5A 8949 1 0" & vbLf &
            "CD5B 894F 1 0" & vbLf &
            "CD5C 8952 1 0" & vbLf &
            "CD5D 8957 1 0" & vbLf &
            "CD5E 895A 1 0" & vbLf &
            "CD5F 895B 1 0" & vbLf &
            "CD60 895C 1 0" & vbLf &
            "CD61 8961 1 0" & vbLf &
            "CD62 8962 1 0" & vbLf &
            "CD63 8963 1 0" & vbLf &
            "CD64 896B 1 0" & vbLf &
            "CD65 896E 1 0" & vbLf &
            "CD66 8970 1 0" & vbLf &
            "CD67 8973 1 0" & vbLf &
            "CD68 8975 1 0" & vbLf &
            "CD69 897A 1 0" & vbLf &
            "CD6A 897B 1 0" & vbLf &
            "CD6B 897C 1 0" & vbLf &
            "CD6C 897D 1 0" & vbLf &
            "CD6D 8989 1 0" & vbLf &
            "CD6E 898D 1 0" & vbLf &
            "CD6F 8990 1 0" & vbLf &
            "CD70 8994 1 0" & vbLf &
            "CD71 8995 1 0" & vbLf &
            "CD72 899B 1 0" & vbLf &
            "CD73 899C 1 0" & vbLf &
            "CD74 899F 1 0" & vbLf &
            "CD75 89A0 1 0" & vbLf &
            "CD76 89A5 1 0" & vbLf &
            "CD77 89B0 1 0" & vbLf &
            "CD78 89B4 1 0" & vbLf &
            "CD79 89B5 1 0" & vbLf &
            "CD7A 89B6 1 0" & vbLf &
            "CD7B 89B7 1 0" & vbLf &
            "CD7C 89BC 1 0" & vbLf &
            "CD7D 89D4 1 0" & vbLf &
            "CD7E 89D5 1 0" & vbLf &
            "CD7F 89D6 1 0" & vbLf &
            "CD80 89D7 1 0" & vbLf &
            "CD81 89D8 1 0" & vbLf &
            "CD82 89E5 1 0" & vbLf &
            "CD83 89E9 1 0" & vbLf &
            "CD84 89EB 1 0" & vbLf &
            "CD85 89ED 1 0" & vbLf &
            "CD86 89F1 1 0" & vbLf &
            "CD87 89F3 1 0" & vbLf &
            "CD88 89F6 1 0" & vbLf &
            "CD89 89F9 1 0" & vbLf &
            "CD8A 89FD 1 0" & vbLf &
            "CD8B 89FF 1 0" & vbLf &
            "CD8C 8A04 1 0" & vbLf &
            "CD8D 8A05 1 0" & vbLf &
            "CD8E 8A07 1 0" & vbLf &
            "CD8F 8A0F 1 0" & vbLf &
            "CD90 8A11 1 0" & vbLf &
            "CD91 8A14 1 0" & vbLf &
            "CD92 8A15 1 0" & vbLf &
            "CD93 8A1E 1 0" & vbLf &
            "CD94 8A20 1 0" & vbLf &
            "CD95 8A22 1 0" & vbLf &
            "CD96 8A24 1 0" & vbLf &
            "CD97 8A26 1 0" & vbLf &
            "CD98 8A2B 1 0" & vbLf &
            "CD99 8A2C 1 0" & vbLf &
            "CD9A 8A2F 1 0" & vbLf &
            "CD9B 8A35 1 0" & vbLf &
            "CD9C 8A3D 1 0" & vbLf &
            "CD9D 8A3E 1 0" & vbLf &
            "CD9E 8A40 1 0" & vbLf &
            "CD9F 8A43 1 0" & vbLf &
            "CDA0 8A45 1 0" & vbLf &
            "CDA1 8A47 1 0" & vbLf &
            "CDA2 8A49 1 0" & vbLf &
            "CDA3 8A4D 1 0" & vbLf &
            "CDA4 8A4E 1 0" & vbLf &
            "CDA5 8A53 1 0" & vbLf &
            "CDA6 8A56 1 0" & vbLf &
            "CDA7 8A57 1 0" & vbLf &
            "CDA8 8A58 1 0" & vbLf &
            "CDA9 8A5C 1 0" & vbLf &
            "CDAA 8A5D 1 0" & vbLf &
            "CDAB 8A61 1 0" & vbLf &
            "CDAC 8A65 1 0" & vbLf &
            "CDAD 8A67 1 0" & vbLf &
            "CDAE 8A75 1 0" & vbLf &
            "CDAF 8A76 1 0" & vbLf &
            "CDB0 8A77 1 0" & vbLf &
            "CDB1 8A7A 1 0" & vbLf &
            "CDB2 8A7B 1 0" & vbLf &
            "CDB3 8A7E 1 0" & vbLf &
            "CDB4 8A7F 1 0" & vbLf &
            "CDB5 8A80 1 0" & vbLf &
            "CDB6 8A83 1 0" & vbLf &
            "CDB7 8A86 1 0" & vbLf &
            "CDB8 8A8B 1 0" & vbLf &
            "CDB9 8A8F 1 0" & vbLf &
            "CDBA 8A90 1 0" & vbLf &
            "CDBB 8A92 1 0" & vbLf &
            "CDBC 8A96 1 0" & vbLf &
            "CDBD 8A97 1 0" & vbLf &
            "CDBE 8A99 1 0" & vbLf &
            "CDBF 8A9F 1 0" & vbLf &
            "CDC0 8AA9 1 0" & vbLf &
            "CDC1 8AAE 1 0" & vbLf &
            "CDC2 8AAF 1 0" & vbLf &
            "CDC3 8AB3 1 0" & vbLf &
            "CDC4 8AB6 1 0" & vbLf &
            "CDC5 8AB7 1 0" & vbLf &
            "CDC6 8ABB 1 0" & vbLf &
            "CDC7 8AC3 1 0" & vbLf &
            "CDC8 8AC6 1 0" & vbLf &
            "CDC9 8AC8 1 0" & vbLf &
            "CDCA 8AC9 1 0" & vbLf &
            "CDCB 8ACA 1 0" & vbLf &
            "CDCC 8AD1 1 0" & vbLf &
            "CDCD 8AD3 1 0" & vbLf &
            "CDCE 8AD4 1 0" & vbLf &
            "CDCF 8AD5 1 0" & vbLf &
            "CDD0 8AD7 1 0" & vbLf,
            "CDD1 8ADD 1 0" & vbLf &
            "CDD2 8AEC 1 0" & vbLf &
            "CDD3 8AF0 1 0" & vbLf &
            "CDD4 8AF4 1 0" & vbLf &
            "CDD5 8AF5 1 0" & vbLf &
            "CDD6 8AFC 1 0" & vbLf &
            "CDD7 8AFF 1 0" & vbLf &
            "CDD8 8B05 1 0" & vbLf &
            "CDD9 8B06 1 0" & vbLf &
            "CDDA 8B0A 1 0" & vbLf &
            "CDDB 8B0B 1 0" & vbLf &
            "CDDC 8B11 1 0" & vbLf &
            "CDDD 8B1C 1 0" & vbLf &
            "CDDE 8B1E 1 0" & vbLf &
            "CDDF 8B1F 1 0" & vbLf &
            "CDE0 8B2D 1 0" & vbLf &
            "CDE1 8B30 1 0" & vbLf &
            "CDE2 8B37 1 0" & vbLf &
            "CDE3 8B3C 1 0" & vbLf &
            "CDE4 8B42 1 0" & vbLf &
            "CDE5 8B43 1 0" & vbLf &
            "CDE6 8B44 1 0" & vbLf &
            "CDE7 8B45 1 0" & vbLf &
            "CDE8 8B46 1 0" & vbLf &
            "CDE9 8B48 1 0" & vbLf &
            "CDEA 8B4D 1 0" & vbLf &
            "CDEB 8B52 1 0" & vbLf &
            "CDEC 8B54 1 0" & vbLf &
            "CDED 8B59 1 0" & vbLf &
            "CDEE 8B5E 1 0" & vbLf &
            "CDEF 8B63 1 0" & vbLf &
            "CDF0 8B6D 1 0" & vbLf &
            "CDF1 8B76 1 0" & vbLf &
            "CDF2 8B78 1 0" & vbLf &
            "CDF3 8B79 1 0" & vbLf &
            "CDF4 8B7C 1 0" & vbLf &
            "CDF5 8B7E 1 0" & vbLf &
            "CDF6 8B81 1 0" & vbLf &
            "CDF7 8B84 1 0" & vbLf &
            "CDF8 8B85 1 0" & vbLf &
            "CDF9 8B8B 1 0" & vbLf &
            "CDFA 8B8D 1 0" & vbLf &
            "CDFB 8B8F 1 0" & vbLf &
            "CDFC 8B94 1 0" & vbLf &
            "CDFD 8B95 1 0" & vbLf &
            "CDFE 8B9C 1 0" & vbLf &
            "CE41 8B9E 1 0" & vbLf &
            "CE42 8B9F 1 0" & vbLf &
            "CE43 8C38 1 0" & vbLf &
            "CE44 8C39 1 0" & vbLf &
            "CE45 8C3D 1 0" & vbLf &
            "CE46 8C3E 1 0" & vbLf &
            "CE47 8C45 1 0" & vbLf &
            "CE48 8C47 1 0" & vbLf &
            "CE49 8C49 1 0" & vbLf &
            "CE4A 8C4B 1 0" & vbLf &
            "CE4B 8C4F 1 0" & vbLf &
            "CE4C 8C51 1 0" & vbLf &
            "CE4D 8C53 1 0" & vbLf &
            "CE4E 8C54 1 0" & vbLf &
            "CE4F 8C57 1 0" & vbLf &
            "CE50 8C58 1 0" & vbLf &
            "CE51 8C59 1 0" & vbLf &
            "CE52 8C5B 1 0" & vbLf &
            "CE53 8C5D 1 0" & vbLf &
            "CE54 8C63 1 0" & vbLf &
            "CE55 8C64 1 0" & vbLf &
            "CE56 8C66 1 0" & vbLf &
            "CE57 8C68 1 0" & vbLf &
            "CE58 8C69 1 0" & vbLf &
            "CE59 8C6D 1 0" & vbLf &
            "CE5A 8C73 1 0" & vbLf &
            "CE5B 8C75 1 0" & vbLf &
            "CE5C 8C76 1 0" & vbLf &
            "CE5D 8C7B 1 0" & vbLf &
            "CE5E 8C7E 1 0" & vbLf &
            "CE5F 8C86 1 0" & vbLf &
            "CE60 8C87 1 0" & vbLf &
            "CE61 8C8B 1 0" & vbLf &
            "CE62 8C90 1 0" & vbLf &
            "CE63 8C92 1 0" & vbLf &
            "CE64 8C93 1 0" & vbLf &
            "CE65 8C99 1 0" & vbLf &
            "CE66 8C9B 1 0" & vbLf &
            "CE67 8C9C 1 0" & vbLf &
            "CE68 8CA4 1 0" & vbLf &
            "CE69 8CB9 1 0" & vbLf &
            "CE6A 8CBA 1 0" & vbLf &
            "CE6B 8CC5 1 0" & vbLf &
            "CE6C 8CC6 1 0" & vbLf &
            "CE6D 8CC9 1 0" & vbLf &
            "CE6E 8CCB 1 0" & vbLf &
            "CE6F 8CCF 1 0" & vbLf &
            "CE70 8CD5 1 0" & vbLf &
            "CE71 8CD6 1 0" & vbLf &
            "CE72 8CD9 1 0" & vbLf &
            "CE73 8CDD 1 0" & vbLf &
            "CE74 8CE1 1 0" & vbLf &
            "CE75 8CE8 1 0" & vbLf &
            "CE76 8CEC 1 0" & vbLf &
            "CE77 8CEF 1 0" & vbLf &
            "CE78 8CF2 1 0" & vbLf &
            "CE79 8CF5 1 0" & vbLf &
            "CE7A 8CF7 1 0" & vbLf &
            "CE7B 8CF8 1 0" & vbLf &
            "CE7C 8CFE 1 0" & vbLf &
            "CE7D 8CFF 1 0" & vbLf &
            "CE7E 8D01 1 0" & vbLf &
            "CE7F 8D03 1 0" & vbLf &
            "CE80 8D09 1 0" & vbLf &
            "CE81 8D17 1 0" & vbLf &
            "CE82 8D1B 1 0" & vbLf &
            "CE83 8D65 1 0" & vbLf &
            "CE84 8D69 1 0" & vbLf &
            "CE85 8D6C 1 0" & vbLf &
            "CE86 8D6E 1 0" & vbLf &
            "CE87 8D7F 1 0" & vbLf &
            "CE88 8D82 1 0" & vbLf &
            "CE89 8D84 1 0" & vbLf &
            "CE8A 8D88 1 0" & vbLf &
            "CE8B 8D8D 1 0" & vbLf &
            "CE8C 8D90 1 0" & vbLf &
            "CE8D 8D91 1 0" & vbLf &
            "CE8E 8D95 1 0" & vbLf &
            "CE8F 8D9E 1 0" & vbLf &
            "CE90 8D9F 1 0" & vbLf &
            "CE91 8DA0 1 0" & vbLf &
            "CE92 8DA6 1 0" & vbLf &
            "CE93 8DAB 1 0" & vbLf &
            "CE94 8DAC 1 0" & vbLf &
            "CE95 8DAF 1 0" & vbLf &
            "CE96 8DB2 1 0" & vbLf &
            "CE97 8DB5 1 0" & vbLf &
            "CE98 8DB7 1 0" & vbLf &
            "CE99 8DB9 1 0" & vbLf &
            "CE9A 8DBB 1 0" & vbLf &
            "CE9B 8DBC 1 0" & vbLf &
            "CE9C 8DC0 1 0" & vbLf &
            "CE9D 8DC5 1 0" & vbLf &
            "CE9E 8DC6 1 0" & vbLf &
            "CE9F 8DC7 1 0" & vbLf &
            "CEA0 8DC8 1 0" & vbLf &
            "CEA1 8DCA 1 0" & vbLf &
            "CEA2 8DCE 1 0" & vbLf &
            "CEA3 8DD1 1 0" & vbLf &
            "CEA4 8DD4 1 0" & vbLf &
            "CEA5 8DD5 1 0" & vbLf &
            "CEA6 8DD7 1 0" & vbLf &
            "CEA7 8DD9 1 0" & vbLf &
            "CEA8 8DE4 1 0" & vbLf &
            "CEA9 8DE5 1 0" & vbLf &
            "CEAA 8DE7 1 0" & vbLf &
            "CEAB 8DEC 1 0" & vbLf &
            "CEAC 8DF0 1 0" & vbLf &
            "CEAD 8DF1 1 0" & vbLf &
            "CEAE 8DF2 1 0" & vbLf &
            "CEAF 8DF4 1 0" & vbLf &
            "CEB0 8DFD 1 0" & vbLf &
            "CEB1 8E01 1 0" & vbLf &
            "CEB2 8E04 1 0" & vbLf &
            "CEB3 8E05 1 0" & vbLf &
            "CEB4 8E06 1 0" & vbLf &
            "CEB5 8E0B 1 0" & vbLf &
            "CEB6 8E11 1 0" & vbLf &
            "CEB7 8E14 1 0" & vbLf &
            "CEB8 8E16 1 0" & vbLf &
            "CEB9 8E20 1 0" & vbLf &
            "CEBA 8E21 1 0" & vbLf &
            "CEBB 8E22 1 0" & vbLf &
            "CEBC 8E23 1 0" & vbLf &
            "CEBD 8E26 1 0" & vbLf &
            "CEBE 8E27 1 0" & vbLf &
            "CEBF 8E31 1 0" & vbLf &
            "CEC0 8E33 1 0" & vbLf &
            "CEC1 8E36 1 0" & vbLf &
            "CEC2 8E37 1 0" & vbLf &
            "CEC3 8E38 1 0" & vbLf &
            "CEC4 8E39 1 0" & vbLf &
            "CEC5 8E3D 1 0" & vbLf &
            "CEC6 8E40 1 0" & vbLf &
            "CEC7 8E41 1 0" & vbLf &
            "CEC8 8E4B 1 0" & vbLf &
            "CEC9 8E4D 1 0" & vbLf &
            "CECA 8E4E 1 0" & vbLf &
            "CECB 8E4F 1 0" & vbLf &
            "CECC 8E54 1 0" & vbLf &
            "CECD 8E5B 1 0" & vbLf &
            "CECE 8E5C 1 0" & vbLf &
            "CECF 8E5D 1 0" & vbLf &
            "CED0 8E5E 1 0" & vbLf &
            "CED1 8E61 1 0" & vbLf &
            "CED2 8E62 1 0" & vbLf &
            "CED3 8E69 1 0" & vbLf &
            "CED4 8E6C 1 0" & vbLf &
            "CED5 8E6D 1 0" & vbLf &
            "CED6 8E6F 1 0" & vbLf &
            "CED7 8E70 1 0" & vbLf &
            "CED8 8E71 1 0" & vbLf &
            "CED9 8E79 1 0" & vbLf &
            "CEDA 8E7A 1 0" & vbLf &
            "CEDB 8E7B 1 0" & vbLf &
            "CEDC 8E82 1 0" & vbLf &
            "CEDD 8E83 1 0" & vbLf &
            "CEDE 8E89 1 0" & vbLf &
            "CEDF 8E90 1 0" & vbLf &
            "CEE0 8E92 1 0" & vbLf &
            "CEE1 8E95 1 0" & vbLf &
            "CEE2 8E9A 1 0" & vbLf &
            "CEE3 8E9B 1 0" & vbLf &
            "CEE4 8E9D 1 0" & vbLf &
            "CEE5 8E9E 1 0" & vbLf &
            "CEE6 8EA2 1 0" & vbLf &
            "CEE7 8EA7 1 0" & vbLf &
            "CEE8 8EA9 1 0" & vbLf &
            "CEE9 8EAD 1 0" & vbLf,
            "CEEA 8EAE 1 0" & vbLf &
            "CEEB 8EB3 1 0" & vbLf &
            "CEEC 8EB5 1 0" & vbLf &
            "CEED 8EBA 1 0" & vbLf &
            "CEEE 8EBB 1 0" & vbLf &
            "CEEF 8EC0 1 0" & vbLf &
            "CEF0 8EC1 1 0" & vbLf &
            "CEF1 8EC3 1 0" & vbLf &
            "CEF2 8EC4 1 0" & vbLf &
            "CEF3 8EC7 1 0" & vbLf &
            "CEF4 8ED1 1 0" & vbLf &
            "CEF5 8ED4 1 0" & vbLf &
            "CEF6 8EDC 1 0" & vbLf &
            "CEF7 8EE8 1 0" & vbLf &
            "CEF8 8EED 1 0" & vbLf &
            "CEF9 8EEE 1 0" & vbLf &
            "CEFA 8EF0 1 0" & vbLf &
            "CEFB 8EF1 1 0" & vbLf &
            "CEFC 8EF7 1 0" & vbLf &
            "CEFD 8EF9 1 0" & vbLf &
            "CEFE 8EFA 1 0" & vbLf &
            "CF41 8F00 1 0" & vbLf &
            "CF42 8F02 1 0" & vbLf &
            "CF43 8F07 1 0" & vbLf &
            "CF44 8F08 1 0" & vbLf &
            "CF45 8F0F 1 0" & vbLf &
            "CF46 8F10 1 0" & vbLf &
            "CF47 8F16 1 0" & vbLf &
            "CF48 8F17 1 0" & vbLf &
            "CF49 8F18 1 0" & vbLf &
            "CF4A 8F1E 1 0" & vbLf &
            "CF4B 8F20 1 0" & vbLf &
            "CF4C 8F21 1 0" & vbLf &
            "CF4D 8F23 1 0" & vbLf &
            "CF4E 8F25 1 0" & vbLf &
            "CF4F 8F27 1 0" & vbLf &
            "CF50 8F28 1 0" & vbLf &
            "CF51 8F2C 1 0" & vbLf &
            "CF52 8F2D 1 0" & vbLf &
            "CF53 8F2E 1 0" & vbLf &
            "CF54 8F34 1 0" & vbLf &
            "CF55 8F35 1 0" & vbLf &
            "CF56 8F36 1 0" & vbLf &
            "CF57 8F37 1 0" & vbLf &
            "CF58 8F3A 1 0" & vbLf &
            "CF59 8F40 1 0" & vbLf &
            "CF5A 8F41 1 0" & vbLf &
            "CF5B 8F43 1 0" & vbLf &
            "CF5C 8F47 1 0" & vbLf &
            "CF5D 8F4F 1 0" & vbLf &
            "CF5E 8F51 1 0" & vbLf &
            "CF5F 8F52 1 0" & vbLf &
            "CF60 8F53 1 0" & vbLf &
            "CF61 8F54 1 0" & vbLf &
            "CF62 8F55 1 0" & vbLf &
            "CF63 8F58 1 0" & vbLf &
            "CF64 8F5D 1 0" & vbLf &
            "CF65 8F5E 1 0" & vbLf &
            "CF66 8F65 1 0" & vbLf &
            "CF67 8F9D 1 0" & vbLf &
            "CF68 8FA0 1 0" & vbLf &
            "CF69 8FA1 1 0" & vbLf &
            "CF6A 8FA4 1 0" & vbLf &
            "CF6B 8FA5 1 0" & vbLf &
            "CF6C 8FA6 1 0" & vbLf &
            "CF6D 8FB5 1 0" & vbLf &
            "CF6E 8FB6 1 0" & vbLf &
            "CF6F 8FB8 1 0" & vbLf &
            "CF70 8FBE 1 0" & vbLf &
            "CF71 8FC0 1 0" & vbLf &
            "CF72 8FC1 1 0" & vbLf &
            "CF73 8FC6 1 0" & vbLf &
            "CF74 8FCA 1 0" & vbLf &
            "CF75 8FCB 1 0" & vbLf &
            "CF76 8FCD 1 0" & vbLf &
            "CF77 8FD0 1 0" & vbLf &
            "CF78 8FD2 1 0" & vbLf &
            "CF79 8FD3 1 0" & vbLf &
            "CF7A 8FD5 1 0" & vbLf &
            "CF7B 8FE0 1 0" & vbLf &
            "CF7C 8FE3 1 0" & vbLf &
            "CF7D 8FE4 1 0" & vbLf &
            "CF7E 8FE8 1 0" & vbLf &
            "CF7F 8FEE 1 0" & vbLf &
            "CF80 8FF1 1 0" & vbLf &
            "CF81 8FF5 1 0" & vbLf &
            "CF82 8FF6 1 0" & vbLf &
            "CF83 8FFB 1 0" & vbLf &
            "CF84 8FFE 1 0" & vbLf &
            "CF85 9002 1 0" & vbLf &
            "CF86 9004 1 0" & vbLf &
            "CF87 9008 1 0" & vbLf &
            "CF88 900C 1 0" & vbLf &
            "CF89 9018 1 0" & vbLf &
            "CF8A 901B 1 0" & vbLf &
            "CF8B 9028 1 0" & vbLf &
            "CF8C 9029 1 0" & vbLf &
            "CF8D 902A 1 0" & vbLf &
            "CF8E 902C 1 0" & vbLf &
            "CF8F 902D 1 0" & vbLf &
            "CF90 902F 1 0" & vbLf &
            "CF91 9033 1 0" & vbLf &
            "CF92 9034 1 0" & vbLf &
            "CF93 9037 1 0" & vbLf &
            "CF94 903F 1 0" & vbLf &
            "CF95 9043 1 0" & vbLf &
            "CF96 9044 1 0" & vbLf &
            "CF97 904C 1 0" & vbLf &
            "CF98 905B 1 0" & vbLf &
            "CF99 905D 1 0" & vbLf &
            "CF9A 9062 1 0" & vbLf &
            "CF9B 9066 1 0" & vbLf &
            "CF9C 906C 1 0" & vbLf &
            "CF9D 9070 1 0" & vbLf &
            "CF9E 9074 1 0" & vbLf &
            "CF9F 9079 1 0" & vbLf &
            "CFA0 9085 1 0" & vbLf &
            "CFA1 9088 1 0" & vbLf &
            "CFA2 908B 1 0" & vbLf &
            "CFA3 908C 1 0" & vbLf &
            "CFA4 908E 1 0" & vbLf &
            "CFA5 9090 1 0" & vbLf &
            "CFA6 9095 1 0" & vbLf &
            "CFA7 9097 1 0" & vbLf &
            "CFA8 9098 1 0" & vbLf &
            "CFA9 9099 1 0" & vbLf &
            "CFAA 909B 1 0" & vbLf &
            "CFAB 90A0 1 0" & vbLf &
            "CFAC 90A1 1 0" & vbLf &
            "CFAD 90A2 1 0" & vbLf &
            "CFAE 90A5 1 0" & vbLf &
            "CFAF 90B0 1 0" & vbLf &
            "CFB0 90B2 1 0" & vbLf &
            "CFB1 90B3 1 0" & vbLf &
            "CFB2 90B4 1 0" & vbLf &
            "CFB3 90B6 1 0" & vbLf &
            "CFB4 90BD 1 0" & vbLf &
            "CFB5 90BE 1 0" & vbLf &
            "CFB6 90C3 1 0" & vbLf &
            "CFB7 90C4 1 0" & vbLf &
            "CFB8 90C5 1 0" & vbLf &
            "CFB9 90C7 1 0" & vbLf &
            "CFBA 90C8 1 0" & vbLf &
            "CFBB 90CC 1 0" & vbLf &
            "CFBC 90D2 1 0" & vbLf &
            "CFBD 90D5 1 0" & vbLf &
            "CFBE 90D7 1 0" & vbLf &
            "CFBF 90D8 1 0" & vbLf &
            "CFC0 90D9 1 0" & vbLf &
            "CFC1 90DC 1 0" & vbLf &
            "CFC2 90DD 1 0" & vbLf &
            "CFC3 90DF 1 0" & vbLf &
            "CFC4 90E5 1 0" & vbLf &
            "CFC5 90EB 1 0" & vbLf &
            "CFC6 90EF 1 0" & vbLf &
            "CFC7 90F0 1 0" & vbLf &
            "CFC8 90F4 1 0" & vbLf &
            "CFC9 90F6 1 0" & vbLf &
            "CFCA 90FE 1 0" & vbLf &
            "CFCB 90FF 1 0" & vbLf &
            "CFCC 9100 1 0" & vbLf &
            "CFCD 9104 1 0" & vbLf &
            "CFCE 9105 1 0" & vbLf &
            "CFCF 9106 1 0" & vbLf &
            "CFD0 9108 1 0" & vbLf &
            "CFD1 910D 1 0" & vbLf &
            "CFD2 9110 1 0" & vbLf &
            "CFD3 9114 1 0" & vbLf &
            "CFD4 9116 1 0" & vbLf &
            "CFD5 9117 1 0" & vbLf &
            "CFD6 9118 1 0" & vbLf &
            "CFD7 911A 1 0" & vbLf &
            "CFD8 911C 1 0" & vbLf &
            "CFD9 911E 1 0" & vbLf &
            "CFDA 9120 1 0" & vbLf &
            "CFDB 9122 1 0" & vbLf &
            "CFDC 9123 1 0" & vbLf &
            "CFDD 9125 1 0" & vbLf &
            "CFDE 9129 1 0" & vbLf &
            "CFDF 912E 1 0" & vbLf &
            "CFE0 912F 1 0" & vbLf &
            "CFE1 9131 1 0" & vbLf &
            "CFE2 9134 1 0" & vbLf &
            "CFE3 9136 1 0" & vbLf &
            "CFE4 9137 1 0" & vbLf &
            "CFE5 9139 1 0" & vbLf &
            "CFE6 913A 1 0" & vbLf &
            "CFE7 913C 1 0" & vbLf &
            "CFE8 913D 1 0" & vbLf &
            "CFE9 9143 1 0" & vbLf &
            "CFEA 9147 1 0" & vbLf &
            "CFEB 9148 1 0" & vbLf &
            "CFEC 914F 1 0" & vbLf &
            "CFED 9153 1 0" & vbLf &
            "CFEE 9157 1 0" & vbLf &
            "CFEF 9159 1 0" & vbLf &
            "CFF0 915A 1 0" & vbLf &
            "CFF1 915B 1 0" & vbLf &
            "CFF2 9161 1 0" & vbLf &
            "CFF3 9164 1 0" & vbLf &
            "CFF4 9167 1 0" & vbLf &
            "CFF5 916D 1 0" & vbLf &
            "CFF6 9174 1 0" & vbLf &
            "CFF7 9179 1 0" & vbLf &
            "CFF8 917A 1 0" & vbLf &
            "CFF9 917B 1 0" & vbLf &
            "CFFA 9181 1 0" & vbLf &
            "CFFB 9183 1 0" & vbLf &
            "CFFC 9185 1 0" & vbLf &
            "CFFD 9186 1 0" & vbLf &
            "CFFE 918A 1 0" & vbLf &
            "D041 918E 1 0" & vbLf &
            "D042 9191 1 0" & vbLf &
            "D043 9193 1 0" & vbLf &
            "D044 9194 1 0" & vbLf,
            "D045 9195 1 0" & vbLf &
            "D046 9198 1 0" & vbLf &
            "D047 919E 1 0" & vbLf &
            "D048 91A1 1 0" & vbLf &
            "D049 91A6 1 0" & vbLf &
            "D04A 91A8 1 0" & vbLf &
            "D04B 91AC 1 0" & vbLf &
            "D04C 91AD 1 0" & vbLf &
            "D04D 91AE 1 0" & vbLf &
            "D04E 91B0 1 0" & vbLf &
            "D04F 91B1 1 0" & vbLf &
            "D050 91B2 1 0" & vbLf &
            "D051 91B3 1 0" & vbLf &
            "D052 91B6 1 0" & vbLf &
            "D053 91BB 1 0" & vbLf &
            "D054 91BC 1 0" & vbLf &
            "D055 91BD 1 0" & vbLf &
            "D056 91BF 1 0" & vbLf &
            "D057 91C2 1 0" & vbLf &
            "D058 91C3 1 0" & vbLf &
            "D059 91C5 1 0" & vbLf &
            "D05A 91D3 1 0" & vbLf &
            "D05B 91D4 1 0" & vbLf &
            "D05C 91D9 1 0" & vbLf &
            "D05D 91E9 1 0" & vbLf &
            "D05E 91EA 1 0" & vbLf &
            "D05F 91EC 1 0" & vbLf &
            "D060 91EF 1 0" & vbLf &
            "D061 91F0 1 0" & vbLf &
            "D062 91F1 1 0" & vbLf &
            "D063 91F7 1 0" & vbLf &
            "D064 91F9 1 0" & vbLf &
            "D065 91FB 1 0" & vbLf &
            "D066 91FD 1 0" & vbLf &
            "D067 9200 1 0" & vbLf &
            "D068 9201 1 0" & vbLf &
            "D069 9204 1 0" & vbLf &
            "D06A 9205 1 0" & vbLf &
            "D06B 9207 1 0" & vbLf &
            "D06C 9209 1 0" & vbLf &
            "D06D 920C 1 0" & vbLf &
            "D06E 9212 1 0" & vbLf &
            "D06F 9213 1 0" & vbLf &
            "D070 9216 1 0" & vbLf &
            "D071 9218 1 0" & vbLf &
            "D072 921C 1 0" & vbLf &
            "D073 921D 1 0" & vbLf &
            "D074 9223 1 0" & vbLf &
            "D075 9224 1 0" & vbLf &
            "D076 9225 1 0" & vbLf &
            "D077 9226 1 0" & vbLf &
            "D078 9228 1 0" & vbLf &
            "D079 922E 1 0" & vbLf &
            "D07A 922F 1 0" & vbLf &
            "D07B 9230 1 0" & vbLf &
            "D07C 9233 1 0" & vbLf &
            "D07D 9235 1 0" & vbLf &
            "D07E 9236 1 0" & vbLf &
            "D07F 9238 1 0" & vbLf &
            "D080 923E 1 0" & vbLf &
            "D081 9242 1 0" & vbLf &
            "D082 9243 1 0" & vbLf &
            "D083 9246 1 0" & vbLf &
            "D084 9247 1 0" & vbLf &
            "D085 924A 1 0" & vbLf &
            "D086 924D 1 0" & vbLf &
            "D087 924F 1 0" & vbLf &
            "D088 9258 1 0" & vbLf &
            "D089 925C 1 0" & vbLf &
            "D08A 925D 1 0" & vbLf &
            "D08B 9260 1 0" & vbLf &
            "D08C 9261 1 0" & vbLf &
            "D08D 9265 1 0" & vbLf &
            "D08E 9268 1 0" & vbLf &
            "D08F 9269 1 0" & vbLf &
            "D090 926E 1 0" & vbLf &
            "D091 926F 1 0" & vbLf &
            "D092 9270 1 0" & vbLf &
            "D093 9275 1 0" & vbLf &
            "D094 9276 1 0" & vbLf &
            "D095 9279 1 0" & vbLf &
            "D096 927B 1 0" & vbLf &
            "D097 927C 1 0" & vbLf &
            "D098 927D 1 0" & vbLf &
            "D099 927F 1 0" & vbLf &
            "D09A 9289 1 0" & vbLf &
            "D09B 928A 1 0" & vbLf &
            "D09C 928D 1 0" & vbLf &
            "D09D 928E 1 0" & vbLf &
            "D09E 9292 1 0" & vbLf &
            "D09F 9297 1 0" & vbLf &
            "D0A0 9299 1 0" & vbLf &
            "D0A1 929F 1 0" & vbLf &
            "D0A2 92A0 1 0" & vbLf &
            "D0A3 92A4 1 0" & vbLf &
            "D0A4 92A5 1 0" & vbLf &
            "D0A5 92A8 1 0" & vbLf &
            "D0A6 92AB 1 0" & vbLf &
            "D0A7 92AF 1 0" & vbLf &
            "D0A8 92B2 1 0" & vbLf &
            "D0A9 92B6 1 0" & vbLf &
            "D0AA 92B8 1 0" & vbLf &
            "D0AB 92BA 1 0" & vbLf &
            "D0AC 92BB 1 0" & vbLf &
            "D0AD 92BC 1 0" & vbLf &
            "D0AE 92BD 1 0" & vbLf &
            "D0AF 92BF 1 0" & vbLf &
            "D0B0 92C0 1 0" & vbLf &
            "D0B1 92C1 1 0" & vbLf &
            "D0B2 92C2 1 0" & vbLf &
            "D0B3 92C3 1 0" & vbLf &
            "D0B4 92C5 1 0" & vbLf &
            "D0B5 92C6 1 0" & vbLf &
            "D0B6 92C7 1 0" & vbLf &
            "D0B7 92C8 1 0" & vbLf &
            "D0B8 92CB 1 0" & vbLf &
            "D0B9 92CC 1 0" & vbLf &
            "D0BA 92CD 1 0" & vbLf &
            "D0BB 92CE 1 0" & vbLf &
            "D0BC 92D8 1 0" & vbLf &
            "D0BD 92DC 1 0" & vbLf &
            "D0BE 92DD 1 0" & vbLf &
            "D0BF 92DF 1 0" & vbLf &
            "D0C0 92E1 1 0" & vbLf &
            "D0C1 92E3 1 0" & vbLf &
            "D0C2 92E5 1 0" & vbLf &
            "D0C3 92E8 1 0" & vbLf &
            "D0C4 92EC 1 0" & vbLf &
            "D0C5 92EE 1 0" & vbLf &
            "D0C6 92F0 1 0" & vbLf &
            "D0C7 9300 1 0" & vbLf &
            "D0C8 9308 1 0" & vbLf &
            "D0C9 930D 1 0" & vbLf &
            "D0CA 9311 1 0" & vbLf &
            "D0CB 9314 1 0" & vbLf &
            "D0CC 9315 1 0" & vbLf &
            "D0CD 931C 1 0" & vbLf &
            "D0CE 931F 1 0" & vbLf &
            "D0CF 9324 1 0" & vbLf &
            "D0D0 9327 1 0" & vbLf &
            "D0D1 9329 1 0" & vbLf &
            "D0D2 932A 1 0" & vbLf &
            "D0D3 9333 1 0" & vbLf &
            "D0D4 9334 1 0" & vbLf &
            "D0D5 9336 1 0" & vbLf &
            "D0D6 9337 1 0" & vbLf &
            "D0D7 9347 1 0" & vbLf &
            "D0D8 9349 1 0" & vbLf &
            "D0D9 9350 1 0" & vbLf &
            "D0DA 9351 1 0" & vbLf &
            "D0DB 9352 1 0" & vbLf &
            "D0DC 9355 1 0" & vbLf &
            "D0DD 9358 1 0" & vbLf &
            "D0DE 935A 1 0" & vbLf &
            "D0DF 935E 1 0" & vbLf &
            "D0E0 9364 1 0" & vbLf &
            "D0E1 9365 1 0" & vbLf &
            "D0E2 9367 1 0" & vbLf &
            "D0E3 9369 1 0" & vbLf &
            "D0E4 936A 1 0" & vbLf &
            "D0E5 936D 1 0" & vbLf &
            "D0E6 936F 1 0" & vbLf &
            "D0E7 9371 1 0" & vbLf &
            "D0E8 9373 1 0" & vbLf &
            "D0E9 9374 1 0" & vbLf &
            "D0EA 9376 1 0" & vbLf &
            "D0EB 937A 1 0" & vbLf &
            "D0EC 937D 1 0" & vbLf &
            "D0ED 937F 1 0" & vbLf &
            "D0EE 9380 1 0" & vbLf &
            "D0EF 9381 1 0" & vbLf &
            "D0F0 9382 1 0" & vbLf &
            "D0F1 9388 1 0" & vbLf &
            "D0F2 938A 1 0" & vbLf &
            "D0F3 938B 1 0" & vbLf &
            "D0F4 938D 1 0" & vbLf &
            "D0F5 938F 1 0" & vbLf &
            "D0F6 9392 1 0" & vbLf &
            "D0F7 9395 1 0" & vbLf &
            "D0F8 9398 1 0" & vbLf &
            "D0F9 939B 1 0" & vbLf &
            "D0FA 939E 1 0" & vbLf &
            "D0FB 93A1 1 0" & vbLf &
            "D0FC 93A3 1 0" & vbLf &
            "D0FD 93A6 1 0" & vbLf &
            "D0FE 93A8 1 0" & vbLf &
            "D141 93A9 1 0" & vbLf &
            "D142 93AB 1 0" & vbLf &
            "D143 93B4 1 0" & vbLf &
            "D144 93B5 1 0" & vbLf &
            "D145 93B6 1 0" & vbLf &
            "D146 93BA 1 0" & vbLf &
            "D147 93C1 1 0" & vbLf &
            "D148 93C4 1 0" & vbLf &
            "D149 93C5 1 0" & vbLf &
            "D14A 93C7 1 0" & vbLf &
            "D14B 93C9 1 0" & vbLf &
            "D14C 93CA 1 0" & vbLf &
            "D14D 93CB 1 0" & vbLf &
            "D14E 93CC 1 0" & vbLf &
            "D14F 93CD 1 0" & vbLf &
            "D150 93D3 1 0" & vbLf &
            "D151 93D9 1 0" & vbLf &
            "D152 93DC 1 0" & vbLf &
            "D153 93DF 1 0" & vbLf &
            "D154 93E2 1 0" & vbLf &
            "D155 93E6 1 0" & vbLf &
            "D156 93E7 1 0" & vbLf &
            "D157 93F7 1 0" & vbLf &
            "D158 93F9 1 0" & vbLf &
            "D159 93FA 1 0" & vbLf &
            "D15A 93FB 1 0" & vbLf &
            "D15B 93FD 1 0" & vbLf &
            "D15C 9401 1 0" & vbLf &
            "D15D 9402 1 0" & vbLf,
            "D15E 9404 1 0" & vbLf &
            "D15F 9408 1 0" & vbLf &
            "D160 9409 1 0" & vbLf &
            "D161 940D 1 0" & vbLf &
            "D162 940E 1 0" & vbLf &
            "D163 940F 1 0" & vbLf &
            "D164 9415 1 0" & vbLf &
            "D165 9416 1 0" & vbLf &
            "D166 9417 1 0" & vbLf &
            "D167 941F 1 0" & vbLf &
            "D168 942E 1 0" & vbLf &
            "D169 942F 1 0" & vbLf &
            "D16A 9432 1 0" & vbLf &
            "D16B 9433 1 0" & vbLf &
            "D16C 9434 1 0" & vbLf &
            "D16D 943B 1 0" & vbLf &
            "D16E 943D 1 0" & vbLf &
            "D16F 943F 1 0" & vbLf &
            "D170 9443 1 0" & vbLf &
            "D171 944A 1 0" & vbLf &
            "D172 944C 1 0" & vbLf &
            "D173 9455 1 0" & vbLf &
            "D174 9459 1 0" & vbLf &
            "D175 945C 1 0" & vbLf &
            "D176 945F 1 0" & vbLf &
            "D177 9461 1 0" & vbLf &
            "D178 9463 1 0" & vbLf &
            "D179 9468 1 0" & vbLf &
            "D17A 946B 1 0" & vbLf &
            "D17B 946D 1 0" & vbLf &
            "D17C 946E 1 0" & vbLf &
            "D17D 946F 1 0" & vbLf &
            "D17E 9471 1 0" & vbLf &
            "D17F 9472 1 0" & vbLf &
            "D180 9483 1 0" & vbLf &
            "D181 9484 1 0" & vbLf &
            "D182 9578 1 0" & vbLf &
            "D183 9579 1 0" & vbLf &
            "D184 957E 1 0" & vbLf &
            "D185 9584 1 0" & vbLf &
            "D186 9588 1 0" & vbLf &
            "D187 958C 1 0" & vbLf &
            "D188 958D 1 0" & vbLf &
            "D189 958E 1 0" & vbLf &
            "D18A 959D 1 0" & vbLf &
            "D18B 959E 1 0" & vbLf &
            "D18C 959F 1 0" & vbLf &
            "D18D 95A1 1 0" & vbLf &
            "D18E 95A6 1 0" & vbLf &
            "D18F 95A9 1 0" & vbLf &
            "D190 95AB 1 0" & vbLf &
            "D191 95AC 1 0" & vbLf &
            "D192 95B4 1 0" & vbLf &
            "D193 95B6 1 0" & vbLf &
            "D194 95BA 1 0" & vbLf &
            "D195 95BD 1 0" & vbLf &
            "D196 95BF 1 0" & vbLf &
            "D197 95C6 1 0" & vbLf &
            "D198 95C8 1 0" & vbLf &
            "D199 95C9 1 0" & vbLf &
            "D19A 95CB 1 0" & vbLf &
            "D19B 95D0 1 0" & vbLf &
            "D19C 95D1 1 0" & vbLf &
            "D19D 95D2 1 0" & vbLf &
            "D19E 95D3 1 0" & vbLf &
            "D19F 95D9 1 0" & vbLf &
            "D1A0 95DA 1 0" & vbLf &
            "D1A1 95DD 1 0" & vbLf &
            "D1A2 95DE 1 0" & vbLf &
            "D1A3 95DF 1 0" & vbLf &
            "D1A4 95E0 1 0" & vbLf &
            "D1A5 95E4 1 0" & vbLf &
            "D1A6 95E6 1 0" & vbLf &
            "D1A7 961D 1 0" & vbLf &
            "D1A8 961E 1 0" & vbLf &
            "D1A9 9622 1 0" & vbLf &
            "D1AA 9624 1 0" & vbLf &
            "D1AB 9625 1 0" & vbLf &
            "D1AC 9626 1 0" & vbLf &
            "D1AD 962C 1 0" & vbLf &
            "D1AE 9631 1 0" & vbLf &
            "D1AF 9633 1 0" & vbLf &
            "D1B0 9637 1 0" & vbLf &
            "D1B1 9638 1 0" & vbLf &
            "D1B2 9639 1 0" & vbLf &
            "D1B3 963A 1 0" & vbLf &
            "D1B4 963C 1 0" & vbLf &
            "D1B5 963D 1 0" & vbLf &
            "D1B6 9641 1 0" & vbLf &
            "D1B7 9652 1 0" & vbLf &
            "D1B8 9654 1 0" & vbLf &
            "D1B9 9656 1 0" & vbLf &
            "D1BA 9657 1 0" & vbLf &
            "D1BB 9658 1 0" & vbLf &
            "D1BC 9661 1 0" & vbLf &
            "D1BD 966E 1 0" & vbLf &
            "D1BE 9674 1 0" & vbLf &
            "D1BF 967B 1 0" & vbLf &
            "D1C0 967C 1 0" & vbLf &
            "D1C1 967E 1 0" & vbLf &
            "D1C2 967F 1 0" & vbLf &
            "D1C3 9681 1 0" & vbLf &
            "D1C4 9682 1 0" & vbLf &
            "D1C5 9683 1 0" & vbLf &
            "D1C6 9684 1 0" & vbLf &
            "D1C7 9689 1 0" & vbLf &
            "D1C8 9691 1 0" & vbLf &
            "D1C9 9696 1 0" & vbLf &
            "D1CA 969A 1 0" & vbLf &
            "D1CB 969F 1 0" & vbLf &
            "D1CC 96A4 1 0" & vbLf &
            "D1CD 96A5 1 0" & vbLf &
            "D1CE 96A6 1 0" & vbLf &
            "D1CF 96A9 1 0" & vbLf &
            "D1D0 96AE 1 0" & vbLf &
            "D1D1 96B3 1 0" & vbLf &
            "D1D2 96BA 1 0" & vbLf &
            "D1D3 96CA 1 0" & vbLf &
            "D1D4 96D2 1 0" & vbLf &
            "D1D5 96D8 1 0" & vbLf &
            "D1D6 96DA 1 0" & vbLf &
            "D1D7 96DD 1 0" & vbLf &
            "D1D8 96DE 1 0" & vbLf &
            "D1D9 96DF 1 0" & vbLf &
            "D1DA 96E9 1 0" & vbLf &
            "D1DB 96EF 1 0" & vbLf &
            "D1DC 96F1 1 0" & vbLf &
            "D1DD 96FA 1 0" & vbLf &
            "D1DE 9702 1 0" & vbLf &
            "D1DF 9703 1 0" & vbLf &
            "D1E0 9705 1 0" & vbLf &
            "D1E1 9709 1 0" & vbLf &
            "D1E2 971A 1 0" & vbLf &
            "D1E3 971B 1 0" & vbLf &
            "D1E4 971D 1 0" & vbLf &
            "D1E5 9721 1 0" & vbLf &
            "D1E6 9722 1 0" & vbLf &
            "D1E7 9723 1 0" & vbLf &
            "D1E8 9728 1 0" & vbLf &
            "D1E9 9731 1 0" & vbLf &
            "D1EA 9741 1 0" & vbLf &
            "D1EB 974A 1 0" & vbLf &
            "D1EC 974E 1 0" & vbLf &
            "D1ED 9757 1 0" & vbLf &
            "D1EE 9758 1 0" & vbLf &
            "D1EF 975A 1 0" & vbLf &
            "D1F0 975B 1 0" & vbLf &
            "D1F1 9763 1 0" & vbLf &
            "D1F2 9767 1 0" & vbLf &
            "D1F3 976A 1 0" & vbLf &
            "D1F4 976E 1 0" & vbLf &
            "D1F5 9773 1 0" & vbLf &
            "D1F6 9776 1 0" & vbLf &
            "D1F7 9777 1 0" & vbLf &
            "D1F8 9778 1 0" & vbLf &
            "D1F9 977B 1 0" & vbLf &
            "D1FA 977D 1 0" & vbLf &
            "D1FB 977F 1 0" & vbLf &
            "D1FC 9780 1 0" & vbLf &
            "D1FD 9789 1 0" & vbLf &
            "D1FE 9795 1 0" & vbLf &
            "D241 9796 1 0" & vbLf &
            "D242 9797 1 0" & vbLf &
            "D243 9799 1 0" & vbLf &
            "D244 979A 1 0" & vbLf &
            "D245 979E 1 0" & vbLf &
            "D246 979F 1 0" & vbLf &
            "D247 97A2 1 0" & vbLf &
            "D248 97AC 1 0" & vbLf &
            "D249 97AE 1 0" & vbLf &
            "D24A 97B1 1 0" & vbLf &
            "D24B 97B2 1 0" & vbLf &
            "D24C 97B5 1 0" & vbLf &
            "D24D 97B6 1 0" & vbLf &
            "D24E 97B8 1 0" & vbLf &
            "D24F 97B9 1 0" & vbLf &
            "D250 97BA 1 0" & vbLf &
            "D251 97BC 1 0" & vbLf &
            "D252 97BE 1 0" & vbLf &
            "D253 97BF 1 0" & vbLf &
            "D254 97C1 1 0" & vbLf &
            "D255 97C4 1 0" & vbLf &
            "D256 97C5 1 0" & vbLf &
            "D257 97C7 1 0" & vbLf &
            "D258 97C9 1 0" & vbLf &
            "D259 97CA 1 0" & vbLf &
            "D25A 97CC 1 0" & vbLf &
            "D25B 97CD 1 0" & vbLf &
            "D25C 97CE 1 0" & vbLf &
            "D25D 97D0 1 0" & vbLf &
            "D25E 97D1 1 0" & vbLf &
            "D25F 97D4 1 0" & vbLf &
            "D260 97D7 1 0" & vbLf &
            "D261 97D8 1 0" & vbLf &
            "D262 97D9 1 0" & vbLf &
            "D263 97DB 1 0" & vbLf &
            "D264 97DD 1 0" & vbLf &
            "D265 97DE 1 0" & vbLf &
            "D266 97E0 1 0" & vbLf &
            "D267 97E1 1 0" & vbLf &
            "D268 97E4 1 0" & vbLf &
            "D269 97EF 1 0" & vbLf &
            "D26A 97F1 1 0" & vbLf &
            "D26B 97F4 1 0" & vbLf &
            "D26C 97F7 1 0" & vbLf &
            "D26D 97F8 1 0" & vbLf &
            "D26E 97FA 1 0" & vbLf &
            "D26F 9807 1 0" & vbLf &
            "D270 980A 1 0" & vbLf &
            "D271 980D 1 0" & vbLf &
            "D272 980E 1 0" & vbLf &
            "D273 9814 1 0" & vbLf &
            "D274 9816 1 0" & vbLf &
            "D275 9819 1 0" & vbLf &
            "D276 981C 1 0" & vbLf,
            "D277 981E 1 0" & vbLf &
            "D278 9820 1 0" & vbLf &
            "D279 9823 1 0" & vbLf &
            "D27A 9825 1 0" & vbLf &
            "D27B 9826 1 0" & vbLf &
            "D27C 982B 1 0" & vbLf &
            "D27D 982E 1 0" & vbLf &
            "D27E 982F 1 0" & vbLf &
            "D27F 9830 1 0" & vbLf &
            "D280 9832 1 0" & vbLf &
            "D281 9833 1 0" & vbLf &
            "D282 9835 1 0" & vbLf &
            "D283 983E 1 0" & vbLf &
            "D284 9844 1 0" & vbLf &
            "D285 9847 1 0" & vbLf &
            "D286 984A 1 0" & vbLf &
            "D287 9851 1 0" & vbLf &
            "D288 9852 1 0" & vbLf &
            "D289 9853 1 0" & vbLf &
            "D28A 9856 1 0" & vbLf &
            "D28B 9859 1 0" & vbLf &
            "D28C 985A 1 0" & vbLf &
            "D28D 9862 1 0" & vbLf &
            "D28E 9863 1 0" & vbLf &
            "D28F 9866 1 0" & vbLf &
            "D290 986A 1 0" & vbLf &
            "D291 986C 1 0" & vbLf &
            "D292 98AB 1 0" & vbLf &
            "D293 98AD 1 0" & vbLf &
            "D294 98AE 1 0" & vbLf &
            "D295 98B0 1 0" & vbLf &
            "D296 98B4 1 0" & vbLf &
            "D297 98B7 1 0" & vbLf &
            "D298 98B8 1 0" & vbLf &
            "D299 98BA 1 0" & vbLf &
            "D29A 98BB 1 0" & vbLf &
            "D29B 98BF 1 0" & vbLf &
            "D29C 98C2 1 0" & vbLf &
            "D29D 98C5 1 0" & vbLf &
            "D29E 98C8 1 0" & vbLf &
            "D29F 98CC 1 0" & vbLf &
            "D2A0 98E1 1 0" & vbLf &
            "D2A1 98E3 1 0" & vbLf &
            "D2A2 98E5 1 0" & vbLf &
            "D2A3 98E6 1 0" & vbLf &
            "D2A4 98E7 1 0" & vbLf &
            "D2A5 98EA 1 0" & vbLf &
            "D2A6 98F3 1 0" & vbLf &
            "D2A7 98F6 1 0" & vbLf &
            "D2A8 9902 1 0" & vbLf &
            "D2A9 9907 1 0" & vbLf &
            "D2AA 9908 1 0" & vbLf &
            "D2AB 9911 1 0" & vbLf &
            "D2AC 9915 1 0" & vbLf &
            "D2AD 9916 1 0" & vbLf &
            "D2AE 9917 1 0" & vbLf &
            "D2AF 991A 1 0" & vbLf &
            "D2B0 991B 1 0" & vbLf &
            "D2B1 991C 1 0" & vbLf &
            "D2B2 991F 1 0" & vbLf &
            "D2B3 9922 1 0" & vbLf &
            "D2B4 9926 1 0" & vbLf &
            "D2B5 992B 1 0" & vbLf &
            "D2B6 9931 1 0" & vbLf &
            "D2B7 9932 1 0" & vbLf &
            "D2B8 9933 1 0" & vbLf &
            "D2B9 9934 1 0" & vbLf &
            "D2BA 9935 1 0" & vbLf &
            "D2BB 9939 1 0" & vbLf &
            "D2BC 993A 1 0" & vbLf &
            "D2BD 993B 1 0" & vbLf &
            "D2BE 993C 1 0" & vbLf &
            "D2BF 9940 1 0" & vbLf &
            "D2C0 9941 1 0" & vbLf &
            "D2C1 9946 1 0" & vbLf &
            "D2C2 9947 1 0" & vbLf &
            "D2C3 9948 1 0" & vbLf &
            "D2C4 994D 1 0" & vbLf &
            "D2C5 994E 1 0" & vbLf &
            "D2C6 9954 1 0" & vbLf &
            "D2C7 9958 1 0" & vbLf &
            "D2C8 9959 1 0" & vbLf &
            "D2C9 995B 1 0" & vbLf &
            "D2CA 995C 1 0" & vbLf &
            "D2CB 995E 1 0" & vbLf &
            "D2CC 995F 1 0" & vbLf &
            "D2CD 9960 1 0" & vbLf &
            "D2CE 999B 1 0" & vbLf &
            "D2CF 999D 1 0" & vbLf &
            "D2D0 999F 1 0" & vbLf &
            "D2D1 99A6 1 0" & vbLf &
            "D2D2 99B0 1 0" & vbLf &
            "D2D3 99B1 1 0" & vbLf &
            "D2D4 99B2 1 0" & vbLf &
            "D2D5 99B5 1 0" & vbLf &
            "D2D6 99B9 1 0" & vbLf &
            "D2D7 99BA 1 0" & vbLf &
            "D2D8 99BD 1 0" & vbLf &
            "D2D9 99BF 1 0" & vbLf &
            "D2DA 99C3 1 0" & vbLf &
            "D2DB 99C9 1 0" & vbLf &
            "D2DC 99D3 1 0" & vbLf &
            "D2DD 99D4 1 0" & vbLf &
            "D2DE 99D9 1 0" & vbLf &
            "D2DF 99DA 1 0" & vbLf &
            "D2E0 99DC 1 0" & vbLf &
            "D2E1 99DE 1 0" & vbLf &
            "D2E2 99E7 1 0" & vbLf &
            "D2E3 99EA 1 0" & vbLf &
            "D2E4 99EB 1 0" & vbLf &
            "D2E5 99EC 1 0" & vbLf &
            "D2E6 99F0 1 0" & vbLf &
            "D2E7 99F4 1 0" & vbLf &
            "D2E8 99F5 1 0" & vbLf &
            "D2E9 99F9 1 0" & vbLf &
            "D2EA 99FD 1 0" & vbLf &
            "D2EB 99FE 1 0" & vbLf &
            "D2EC 9A02 1 0" & vbLf &
            "D2ED 9A03 1 0" & vbLf &
            "D2EE 9A04 1 0" & vbLf &
            "D2EF 9A0B 1 0" & vbLf &
            "D2F0 9A0C 1 0" & vbLf &
            "D2F1 9A10 1 0" & vbLf &
            "D2F2 9A11 1 0" & vbLf &
            "D2F3 9A16 1 0" & vbLf &
            "D2F4 9A1E 1 0" & vbLf &
            "D2F5 9A20 1 0" & vbLf &
            "D2F6 9A22 1 0" & vbLf &
            "D2F7 9A23 1 0" & vbLf &
            "D2F8 9A24 1 0" & vbLf &
            "D2F9 9A27 1 0" & vbLf &
            "D2FA 9A2D 1 0" & vbLf &
            "D2FB 9A2E 1 0" & vbLf &
            "D2FC 9A33 1 0" & vbLf &
            "D2FD 9A35 1 0" & vbLf &
            "D2FE 9A36 1 0" & vbLf &
            "D341 9A38 1 0" & vbLf &
            "D342 9A41 1 0" & vbLf &
            "D343 9A44 1 0" & vbLf &
            "D344 9A47 1 0" & vbLf &
            "D345 9A4A 1 0" & vbLf &
            "D346 9A4B 1 0" & vbLf &
            "D347 9A4C 1 0" & vbLf &
            "D348 9A51 1 0" & vbLf &
            "D349 9A54 1 0" & vbLf &
            "D34A 9A56 1 0" & vbLf &
            "D34B 9A5D 1 0" & vbLf &
            "D34C 9AAA 1 0" & vbLf &
            "D34D 9AAC 1 0" & vbLf &
            "D34E 9AAE 1 0" & vbLf &
            "D34F 9AAF 1 0" & vbLf &
            "D350 9AB2 1 0" & vbLf &
            "D351 9AB4 1 0" & vbLf &
            "D352 9AB5 1 0" & vbLf &
            "D353 9AB6 1 0" & vbLf &
            "D354 9AB9 1 0" & vbLf &
            "D355 9ABB 1 0" & vbLf &
            "D356 9ABE 1 0" & vbLf &
            "D357 9ABF 1 0" & vbLf &
            "D358 9AC1 1 0" & vbLf &
            "D359 9AC3 1 0" & vbLf &
            "D35A 9AC6 1 0" & vbLf &
            "D35B 9AC8 1 0" & vbLf &
            "D35C 9ACE 1 0" & vbLf &
            "D35D 9AD0 1 0" & vbLf &
            "D35E 9AD2 1 0" & vbLf &
            "D35F 9AD5 1 0" & vbLf &
            "D360 9AD6 1 0" & vbLf &
            "D361 9AD7 1 0" & vbLf &
            "D362 9ADB 1 0" & vbLf &
            "D363 9AE0 1 0" & vbLf &
            "D364 9AE4 1 0" & vbLf &
            "D365 9AE5 1 0" & vbLf &
            "D366 9AE7 1 0" & vbLf &
            "D367 9AE9 1 0" & vbLf &
            "D368 9AEC 1 0" & vbLf &
            "D369 9AF2 1 0" & vbLf &
            "D36A 9AF3 1 0" & vbLf &
            "D36B 9AF5 1 0" & vbLf &
            "D36C 9AF9 1 0" & vbLf &
            "D36D 9AFA 1 0" & vbLf &
            "D36E 9AFD 1 0" & vbLf &
            "D36F 9AFF 1 0" & vbLf &
            "D370 9B00 1 0" & vbLf &
            "D371 9B01 1 0" & vbLf &
            "D372 9B02 1 0" & vbLf &
            "D373 9B03 1 0" & vbLf &
            "D374 9B04 1 0" & vbLf &
            "D375 9B05 1 0" & vbLf &
            "D376 9B08 1 0" & vbLf &
            "D377 9B09 1 0" & vbLf &
            "D378 9B0B 1 0" & vbLf &
            "D379 9B0C 1 0" & vbLf &
            "D37A 9B0D 1 0" & vbLf &
            "D37B 9B0E 1 0" & vbLf &
            "D37C 9B10 1 0" & vbLf &
            "D37D 9B12 1 0" & vbLf &
            "D37E 9B16 1 0" & vbLf &
            "D37F 9B19 1 0" & vbLf &
            "D380 9B1B 1 0" & vbLf &
            "D381 9B1C 1 0" & vbLf &
            "D382 9B20 1 0" & vbLf &
            "D383 9B26 1 0" & vbLf &
            "D384 9B2B 1 0" & vbLf &
            "D385 9B2D 1 0" & vbLf &
            "D386 9B33 1 0" & vbLf &
            "D387 9B34 1 0" & vbLf &
            "D388 9B35 1 0" & vbLf &
            "D389 9B37 1 0" & vbLf &
            "D38A 9B39 1 0" & vbLf &
            "D38B 9B3A 1 0" & vbLf &
            "D38C 9B3D 1 0" & vbLf &
            "D38D 9B48 1 0" & vbLf &
            "D38E 9B4B 1 0" & vbLf &
            "D38F 9B4C 1 0" & vbLf,
            "D390 9B55 1 0" & vbLf &
            "D391 9B56 1 0" & vbLf &
            "D392 9B57 1 0" & vbLf &
            "D393 9B5B 1 0" & vbLf &
            "D394 9B5E 1 0" & vbLf &
            "D395 9B61 1 0" & vbLf &
            "D396 9B63 1 0" & vbLf &
            "D397 9B65 1 0" & vbLf &
            "D398 9B66 1 0" & vbLf &
            "D399 9B68 1 0" & vbLf &
            "D39A 9B6A 1 0" & vbLf &
            "D39B 9B6B 1 0" & vbLf &
            "D39C 9B6C 1 0" & vbLf &
            "D39D 9B6D 1 0" & vbLf &
            "D39E 9B6E 1 0" & vbLf &
            "D39F 9B73 1 0" & vbLf &
            "D3A0 9B77 1 0" & vbLf &
            "D3A1 9B78 1 0" & vbLf &
            "D3A2 9B79 1 0" & vbLf &
            "D3A3 9B7F 1 0" & vbLf &
            "D3A4 9B80 1 0" & vbLf &
            "D3A5 9B84 1 0" & vbLf &
            "D3A6 9B85 1 0" & vbLf &
            "D3A7 9B86 1 0" & vbLf &
            "D3A8 9B87 1 0" & vbLf &
            "D3A9 9B89 1 0" & vbLf &
            "D3AA 9B8A 1 0" & vbLf &
            "D3AB 9B8B 1 0" & vbLf &
            "D3AC 9B8D 1 0" & vbLf &
            "D3AD 9B90 1 0" & vbLf &
            "D3AE 9B94 1 0" & vbLf &
            "D3AF 9B9A 1 0" & vbLf &
            "D3B0 9B9D 1 0" & vbLf &
            "D3B1 9B9E 1 0" & vbLf &
            "D3B2 9BA6 1 0" & vbLf &
            "D3B3 9BA7 1 0" & vbLf &
            "D3B4 9BA9 1 0" & vbLf &
            "D3B5 9BAC 1 0" & vbLf &
            "D3B6 9BB0 1 0" & vbLf &
            "D3B7 9BB2 1 0" & vbLf &
            "D3B8 9BB7 1 0" & vbLf &
            "D3B9 9BB8 1 0" & vbLf &
            "D3BA 9BBC 1 0" & vbLf &
            "D3BB 9BBE 1 0" & vbLf &
            "D3BC 9BBF 1 0" & vbLf &
            "D3BD 9BC1 1 0" & vbLf &
            "D3BE 9BC7 1 0" & vbLf &
            "D3BF 9BC8 1 0" & vbLf &
            "D3C0 9BCE 1 0" & vbLf &
            "D3C1 9BD0 1 0" & vbLf &
            "D3C2 9BD7 1 0" & vbLf &
            "D3C3 9BD8 1 0" & vbLf &
            "D3C4 9BDD 1 0" & vbLf &
            "D3C5 9BDF 1 0" & vbLf &
            "D3C6 9BE5 1 0" & vbLf &
            "D3C7 9BE7 1 0" & vbLf &
            "D3C8 9BEA 1 0" & vbLf &
            "D3C9 9BEB 1 0" & vbLf &
            "D3CA 9BEF 1 0" & vbLf &
            "D3CB 9BF3 1 0" & vbLf &
            "D3CC 9BF7 1 0" & vbLf &
            "D3CD 9BF8 1 0" & vbLf &
            "D3CE 9BF9 1 0" & vbLf &
            "D3CF 9BFA 1 0" & vbLf &
            "D3D0 9BFD 1 0" & vbLf &
            "D3D1 9BFF 1 0" & vbLf &
            "D3D2 9C02 1 0" & vbLf &
            "D3D3 9C0B 1 0" & vbLf &
            "D3D4 9C0F 1 0" & vbLf &
            "D3D5 9C11 1 0" & vbLf &
            "D3D6 9C16 1 0" & vbLf &
            "D3D7 9C18 1 0" & vbLf &
            "D3D8 9C19 1 0" & vbLf &
            "D3D9 9C1A 1 0" & vbLf &
            "D3DA 9C1C 1 0" & vbLf &
            "D3DB 9C1E 1 0" & vbLf &
            "D3DC 9C22 1 0" & vbLf &
            "D3DD 9C23 1 0" & vbLf &
            "D3DE 9C26 1 0" & vbLf &
            "D3DF 9C27 1 0" & vbLf &
            "D3E0 9C28 1 0" & vbLf &
            "D3E1 9C29 1 0" & vbLf &
            "D3E2 9C2A 1 0" & vbLf &
            "D3E3 9C31 1 0" & vbLf &
            "D3E4 9C35 1 0" & vbLf &
            "D3E5 9C36 1 0" & vbLf &
            "D3E6 9C37 1 0" & vbLf &
            "D3E7 9C3D 1 0" & vbLf &
            "D3E8 9C41 1 0" & vbLf &
            "D3E9 9C43 1 0" & vbLf &
            "D3EA 9C44 1 0" & vbLf &
            "D3EB 9C45 1 0" & vbLf &
            "D3EC 9C49 1 0" & vbLf &
            "D3ED 9C4A 1 0" & vbLf &
            "D3EE 9C4E 1 0" & vbLf &
            "D3EF 9C4F 1 0" & vbLf &
            "D3F0 9C50 1 0" & vbLf &
            "D3F1 9C53 1 0" & vbLf &
            "D3F2 9C54 1 0" & vbLf &
            "D3F3 9C56 1 0" & vbLf &
            "D3F4 9C58 1 0" & vbLf &
            "D3F5 9C5B 1 0" & vbLf &
            "D3F6 9C5C 1 0" & vbLf &
            "D3F7 9C5D 1 0" & vbLf &
            "D3F8 9C5E 1 0" & vbLf &
            "D3F9 9C5F 1 0" & vbLf &
            "D3FA 9C63 1 0" & vbLf &
            "D3FB 9C68 1 0" & vbLf &
            "D3FC 9C69 1 0" & vbLf &
            "D3FD 9C6A 1 0" & vbLf &
            "D3FE 9C6B 1 0" & vbLf &
            "D441 9C6E 1 0" & vbLf &
            "D442 9C70 1 0" & vbLf &
            "D443 9C72 1 0" & vbLf &
            "D444 9C75 1 0" & vbLf &
            "D445 9C77 1 0" & vbLf &
            "D446 9C7B 1 0" & vbLf &
            "D447 9CE6 1 0" & vbLf &
            "D448 9CF2 1 0" & vbLf &
            "D449 9CF7 1 0" & vbLf &
            "D44A 9CF9 1 0" & vbLf &
            "D44B 9D02 1 0" & vbLf &
            "D44C 9D0B 1 0" & vbLf &
            "D44D 9D11 1 0" & vbLf &
            "D44E 9D17 1 0" & vbLf &
            "D44F 9D18 1 0" & vbLf &
            "D450 9D1C 1 0" & vbLf &
            "D451 9D1D 1 0" & vbLf &
            "D452 9D1E 1 0" & vbLf &
            "D453 9D2F 1 0" & vbLf &
            "D454 9D30 1 0" & vbLf &
            "D455 9D32 1 0" & vbLf &
            "D456 9D33 1 0" & vbLf &
            "D457 9D34 1 0" & vbLf &
            "D458 9D3A 1 0" & vbLf &
            "D459 9D3C 1 0" & vbLf &
            "D45A 9D3D 1 0" & vbLf &
            "D45B 9D42 1 0" & vbLf &
            "D45C 9D43 1 0" & vbLf &
            "D45D 9D45 1 0" & vbLf &
            "D45E 9D47 1 0" & vbLf &
            "D45F 9D4A 1 0" & vbLf &
            "D460 9D53 1 0" & vbLf &
            "D461 9D54 1 0" & vbLf &
            "D462 9D5F 1 0" & vbLf &
            "D463 9D62 1 0" & vbLf &
            "D464 9D63 1 0" & vbLf &
            "D465 9D65 1 0" & vbLf &
            "D466 9D69 1 0" & vbLf &
            "D467 9D6A 1 0" & vbLf &
            "D468 9D76 1 0" & vbLf &
            "D469 9D77 1 0" & vbLf &
            "D46A 9D7B 1 0" & vbLf &
            "D46B 9D7C 1 0" & vbLf &
            "D46C 9D7E 1 0" & vbLf &
            "D46D 9D83 1 0" & vbLf &
            "D46E 9D84 1 0" & vbLf &
            "D46F 9D86 1 0" & vbLf &
            "D470 9D8A 1 0" & vbLf &
            "D471 9D8D 1 0" & vbLf &
            "D472 9D8E 1 0" & vbLf &
            "D473 9D92 1 0" & vbLf &
            "D474 9D93 1 0" & vbLf &
            "D475 9D95 1 0" & vbLf &
            "D476 9D96 1 0" & vbLf &
            "D477 9D97 1 0" & vbLf &
            "D478 9D98 1 0" & vbLf &
            "D479 9DA1 1 0" & vbLf &
            "D47A 9DAA 1 0" & vbLf &
            "D47B 9DAC 1 0" & vbLf &
            "D47C 9DAE 1 0" & vbLf &
            "D47D 9DB1 1 0" & vbLf &
            "D47E 9DB5 1 0" & vbLf &
            "D47F 9DB9 1 0" & vbLf &
            "D480 9DBC 1 0" & vbLf &
            "D481 9DBF 1 0" & vbLf &
            "D482 9DC3 1 0" & vbLf &
            "D483 9DC7 1 0" & vbLf &
            "D484 9DC9 1 0" & vbLf &
            "D485 9DCA 1 0" & vbLf &
            "D486 9DD4 1 0" & vbLf &
            "D487 9DD5 1 0" & vbLf &
            "D488 9DD6 1 0" & vbLf &
            "D489 9DD7 1 0" & vbLf &
            "D48A 9DDA 1 0" & vbLf &
            "D48B 9DDE 1 0" & vbLf &
            "D48C 9DDF 1 0" & vbLf &
            "D48D 9DE0 1 0" & vbLf &
            "D48E 9DE5 1 0" & vbLf &
            "D48F 9DE7 1 0" & vbLf &
            "D490 9DE9 1 0" & vbLf &
            "D491 9DEB 1 0" & vbLf &
            "D492 9DEE 1 0" & vbLf &
            "D493 9DF0 1 0" & vbLf &
            "D494 9DF3 1 0" & vbLf &
            "D495 9DF4 1 0" & vbLf &
            "D496 9DFE 1 0" & vbLf &
            "D497 9E02 1 0" & vbLf &
            "D498 9E07 1 0" & vbLf &
            "D499 9E0A 1 0" & vbLf &
            "D49A 9E0E 1 0" & vbLf &
            "D49B 9E10 1 0" & vbLf &
            "D49C 9E11 1 0" & vbLf &
            "D49D 9E12 1 0" & vbLf &
            "D49E 9E15 1 0" & vbLf &
            "D49F 9E16 1 0" & vbLf &
            "D4A0 9E1C 1 0" & vbLf &
            "D4A1 9E1D 1 0" & vbLf &
            "D4A2 9E7A 1 0" & vbLf &
            "D4A3 9E7B 1 0" & vbLf &
            "D4A4 9E7C 1 0" & vbLf &
            "D4A5 9E80 1 0" & vbLf &
            "D4A6 9E82 1 0" & vbLf &
            "D4A7 9E83 1 0" & vbLf &
            "D4A8 9E84 1 0" & vbLf,
            "D4A9 9E85 1 0" & vbLf &
            "D4AA 9E87 1 0" & vbLf &
            "D4AB 9E8E 1 0" & vbLf &
            "D4AC 9E8F 1 0" & vbLf &
            "D4AD 9E96 1 0" & vbLf &
            "D4AE 9E98 1 0" & vbLf &
            "D4AF 9E9B 1 0" & vbLf &
            "D4B0 9E9E 1 0" & vbLf &
            "D4B1 9EA4 1 0" & vbLf &
            "D4B2 9EA8 1 0" & vbLf &
            "D4B3 9EAC 1 0" & vbLf &
            "D4B4 9EAE 1 0" & vbLf &
            "D4B5 9EAF 1 0" & vbLf &
            "D4B6 9EB0 1 0" & vbLf &
            "D4B7 9EB3 1 0" & vbLf &
            "D4B8 9EB4 1 0" & vbLf &
            "D4B9 9EB5 1 0" & vbLf &
            "D4BA 9EC6 1 0" & vbLf &
            "D4BB 9EC8 1 0" & vbLf &
            "D4BC 9ECB 1 0" & vbLf &
            "D4BD 9ED5 1 0" & vbLf &
            "D4BE 9EDF 1 0" & vbLf &
            "D4BF 9EE4 1 0" & vbLf &
            "D4C0 9EE7 1 0" & vbLf &
            "D4C1 9EEC 1 0" & vbLf &
            "D4C2 9EED 1 0" & vbLf &
            "D4C3 9EEE 1 0" & vbLf &
            "D4C4 9EF0 1 0" & vbLf &
            "D4C5 9EF1 1 0" & vbLf &
            "D4C6 9EF2 1 0" & vbLf &
            "D4C7 9EF5 1 0" & vbLf &
            "D4C8 9EF8 1 0" & vbLf &
            "D4C9 9EFF 1 0" & vbLf &
            "D4CA 9F02 1 0" & vbLf &
            "D4CB 9F03 1 0" & vbLf &
            "D4CC 9F09 1 0" & vbLf &
            "D4CD 9F0F 1 0" & vbLf &
            "D4CE 9F10 1 0" & vbLf &
            "D4CF 9F11 1 0" & vbLf &
            "D4D0 9F12 1 0" & vbLf &
            "D4D1 9F14 1 0" & vbLf &
            "D4D2 9F16 1 0" & vbLf &
            "D4D3 9F17 1 0" & vbLf &
            "D4D4 9F19 1 0" & vbLf &
            "D4D5 9F1A 1 0" & vbLf &
            "D4D6 9F1B 1 0" & vbLf &
            "D4D7 9F1F 1 0" & vbLf &
            "D4D8 9F22 1 0" & vbLf &
            "D4D9 9F26 1 0" & vbLf &
            "D4DA 9F2A 1 0" & vbLf &
            "D4DB 9F2B 1 0" & vbLf &
            "D4DC 9F2F 1 0" & vbLf &
            "D4DD 9F31 1 0" & vbLf &
            "D4DE 9F32 1 0" & vbLf &
            "D4DF 9F34 1 0" & vbLf &
            "D4E0 9F37 1 0" & vbLf &
            "D4E1 9F39 1 0" & vbLf &
            "D4E2 9F3A 1 0" & vbLf &
            "D4E3 9F3C 1 0" & vbLf &
            "D4E4 9F3D 1 0" & vbLf &
            "D4E5 9F3F 1 0" & vbLf &
            "D4E6 9F41 1 0" & vbLf &
            "D4E7 9F43 1 0" & vbLf &
            "D4E8 9F44 1 0" & vbLf &
            "D4E9 9F45 1 0" & vbLf &
            "D4EA 9F46 1 0" & vbLf &
            "D4EB 9F47 1 0" & vbLf &
            "D4EC 9F53 1 0" & vbLf &
            "D4ED 9F55 1 0" & vbLf &
            "D4EE 9F56 1 0" & vbLf &
            "D4EF 9F57 1 0" & vbLf &
            "D4F0 9F58 1 0" & vbLf &
            "D4F1 9F5A 1 0" & vbLf &
            "D4F2 9F5D 1 0" & vbLf &
            "D4F3 9F5E 1 0" & vbLf &
            "D4F4 9F68 1 0" & vbLf &
            "D4F5 9F69 1 0" & vbLf &
            "D4F6 9F6D 1 0" & vbLf &
            "D4F7 9F6E 1 0" & vbLf &
            "D4F8 9F6F 1 0" & vbLf &
            "D4F9 9F70 1 0" & vbLf &
            "D4FA 9F71 1 0" & vbLf &
            "D4FB 9F73 1 0" & vbLf &
            "D4FC 9F75 1 0" & vbLf &
            "D4FD 9F7A 1 0" & vbLf &
            "D4FE 9F7D 1 0" & vbLf &
            "D541 9F8F 1 0" & vbLf &
            "D542 9F90 1 0" & vbLf &
            "D543 9F91 1 0" & vbLf &
            "D544 9F92 1 0" & vbLf &
            "D545 9F94 1 0" & vbLf &
            "D546 9F96 1 0" & vbLf &
            "D547 9F97 1 0" & vbLf &
            "D548 9F9E 1 0" & vbLf &
            "D549 9FA1 1 0" & vbLf &
            "D54A 9FA2 1 0" & vbLf &
            "D54B 9FA3 1 0" & vbLf &
            "D54C 9FA5 1 0" & vbLf &
            "D641 00A0 1 0" & vbLf &
            "D642 00A1 1 0" & vbLf &
            "D643 00A4 1 0" & vbLf &
            "D644 00A9 1 0" & vbLf &
            "D645 00AA 1 0" & vbLf &
            "D646 00AB 1 0" & vbLf &
            "D647 00AD 1 0" & vbLf &
            "D648 00AE 1 0" & vbLf &
            "D649 00AF 1 0" & vbLf &
            "D64A 00B2 1 0" & vbLf &
            "D64B 00B3 1 0" & vbLf &
            "D64C 00B5 1 0" & vbLf &
            "D64D 00B7 1 0" & vbLf &
            "D64E 00B8 1 0" & vbLf &
            "D64F 00B9 1 0" & vbLf &
            "D650 00BA 1 0" & vbLf &
            "D651 00BB 1 0" & vbLf &
            "D652 00BC 1 0" & vbLf &
            "D653 00BD 1 0" & vbLf &
            "D654 00BE 1 0" & vbLf &
            "D655 00BF 1 0" & vbLf &
            "D656 00C0 1 0" & vbLf &
            "D657 00C1 1 0" & vbLf &
            "D658 00C2 1 0" & vbLf &
            "D659 00C3 1 0" & vbLf &
            "D65A 00C4 1 0" & vbLf &
            "D65B 00C5 1 0" & vbLf &
            "D65C 00C6 1 0" & vbLf &
            "D65D 00C7 1 0" & vbLf &
            "D65E 00C8 1 0" & vbLf &
            "D65F 00C9 1 0" & vbLf &
            "D660 00CA 1 0" & vbLf &
            "D661 00CB 1 0" & vbLf &
            "D662 00CC 1 0" & vbLf &
            "D663 00CD 1 0" & vbLf &
            "D664 00CE 1 0" & vbLf &
            "D665 00CF 1 0" & vbLf &
            "D666 00D0 1 0" & vbLf &
            "D667 00D1 1 0" & vbLf &
            "D668 00D2 1 0" & vbLf &
            "D669 00D3 1 0" & vbLf &
            "D66A 00D4 1 0" & vbLf &
            "D66B 00D5 1 0" & vbLf &
            "D66C 00D6 1 0" & vbLf &
            "D66D 00D8 1 0" & vbLf &
            "D66E 00D9 1 0" & vbLf &
            "D66F 00DA 1 0" & vbLf &
            "D670 00DB 1 0" & vbLf &
            "D671 00DC 1 0" & vbLf &
            "D672 00DD 1 0" & vbLf &
            "D673 00DE 1 0" & vbLf &
            "D674 00DF 1 0" & vbLf &
            "D675 00E0 1 0" & vbLf &
            "D676 00E1 1 0" & vbLf &
            "D677 00E2 1 0" & vbLf &
            "D678 00E3 1 0" & vbLf &
            "D679 00E4 1 0" & vbLf &
            "D67A 00E5 1 0" & vbLf &
            "D67B 00E6 1 0" & vbLf &
            "D67C 00E7 1 0" & vbLf &
            "D67D 00E8 1 0" & vbLf &
            "D67E 00E9 1 0" & vbLf &
            "D67F 00EA 1 0" & vbLf &
            "D680 00EB 1 0" & vbLf &
            "D681 00EC 1 0" & vbLf &
            "D682 00ED 1 0" & vbLf &
            "D683 00EE 1 0" & vbLf &
            "D684 00EF 1 0" & vbLf &
            "D685 00F0 1 0" & vbLf &
            "D686 00F1 1 0" & vbLf &
            "D687 00F2 1 0" & vbLf &
            "D688 00F3 1 0" & vbLf &
            "D689 00F4 1 0" & vbLf &
            "D68A 00F5 1 0" & vbLf &
            "D68B 00F6 1 0" & vbLf &
            "D68C 00F8 1 0" & vbLf &
            "D68D 00F9 1 0" & vbLf &
            "D68E 00FA 1 0" & vbLf &
            "D68F 00FB 1 0" & vbLf &
            "D690 00FC 1 0" & vbLf &
            "D691 00FD 1 0" & vbLf &
            "D692 00FE 1 0" & vbLf &
            "D693 00FF 1 0" & vbLf &
            "D6B8 0100 1 0" & vbLf &
            "D6B9 0101 1 0" & vbLf &
            "D6BA 0102 1 0" & vbLf &
            "D6BB 0103 1 0" & vbLf &
            "D6BC 0104 1 0" & vbLf &
            "D6BD 0105 1 0" & vbLf &
            "D6BE 0106 1 0" & vbLf &
            "D6BF 0107 1 0" & vbLf &
            "D6C0 0108 1 0" & vbLf &
            "D6C1 0109 1 0" & vbLf &
            "D6C2 010A 1 0" & vbLf &
            "D6C3 010B 1 0" & vbLf &
            "D6C4 010C 1 0" & vbLf &
            "D6C5 010D 1 0" & vbLf &
            "D6C6 010E 1 0" & vbLf &
            "D6C7 010F 1 0" & vbLf &
            "D6C8 0110 1 0" & vbLf &
            "D6C9 0111 1 0" & vbLf &
            "D6CA 0112 1 0" & vbLf &
            "D6CB 0113 1 0" & vbLf &
            "D6CC 0114 1 0" & vbLf &
            "D6CD 0115 1 0" & vbLf &
            "D6CE 0116 1 0" & vbLf &
            "D6CF 0117 1 0" & vbLf &
            "D6D0 0118 1 0" & vbLf &
            "D6D1 0119 1 0" & vbLf &
            "D6D2 011A 1 0" & vbLf &
            "D6D3 011B 1 0" & vbLf &
            "D6D4 011C 1 0" & vbLf &
            "D6D5 011D 1 0" & vbLf &
            "D6D6 011E 1 0" & vbLf &
            "D6D7 011F 1 0" & vbLf &
            "D6D8 0120 1 0" & vbLf &
            "D6D9 0121 1 0" & vbLf,
            "D6DA 0122 1 0" & vbLf &
            "D6DB 0123 1 0" & vbLf &
            "D6DC 0124 1 0" & vbLf &
            "D6DD 0125 1 0" & vbLf &
            "D6DE 0126 1 0" & vbLf &
            "D6DF 0127 1 0" & vbLf &
            "D6E0 0128 1 0" & vbLf &
            "D6E1 0129 1 0" & vbLf &
            "D6E2 012A 1 0" & vbLf &
            "D6E3 012B 1 0" & vbLf &
            "D6E4 012C 1 0" & vbLf &
            "D6E5 012D 1 0" & vbLf &
            "D6E6 012E 1 0" & vbLf &
            "D6E7 012F 1 0" & vbLf &
            "D6E8 0130 1 0" & vbLf &
            "D6E9 0131 1 0" & vbLf &
            "D6EA 0132 1 0" & vbLf &
            "D6EB 0133 1 0" & vbLf &
            "D6EC 0134 1 0" & vbLf &
            "D6ED 0135 1 0" & vbLf &
            "D6EE 0136 1 0" & vbLf &
            "D6EF 0137 1 0" & vbLf &
            "D6F0 0138 1 0" & vbLf &
            "D6F1 0139 1 0" & vbLf &
            "D6F2 013A 1 0" & vbLf &
            "D6F3 013B 1 0" & vbLf &
            "D6F4 013C 1 0" & vbLf &
            "D6F5 013D 1 0" & vbLf &
            "D6F6 013E 1 0" & vbLf &
            "D6F7 013F 1 0" & vbLf &
            "D6F8 0140 1 0" & vbLf &
            "D6F9 0141 1 0" & vbLf &
            "D6FA 0142 1 0" & vbLf &
            "D6FB 0143 1 0" & vbLf &
            "D6FC 0144 1 0" & vbLf &
            "D6FD 0145 1 0" & vbLf &
            "D6FE 0146 1 0" & vbLf &
            "D741 0147 1 0" & vbLf &
            "D742 0148 1 0" & vbLf &
            "D743 0149 1 0" & vbLf &
            "D744 014A 1 0" & vbLf &
            "D745 014B 1 0" & vbLf &
            "D746 014C 1 0" & vbLf &
            "D747 014D 1 0" & vbLf &
            "D748 014E 1 0" & vbLf &
            "D749 014F 1 0" & vbLf &
            "D74A 0150 1 0" & vbLf &
            "D74B 0151 1 0" & vbLf &
            "D74C 0152 1 0" & vbLf &
            "D74D 0153 1 0" & vbLf &
            "D74E 0154 1 0" & vbLf &
            "D74F 0155 1 0" & vbLf &
            "D750 0156 1 0" & vbLf &
            "D751 0157 1 0" & vbLf &
            "D752 0158 1 0" & vbLf &
            "D753 0159 1 0" & vbLf &
            "D754 015A 1 0" & vbLf &
            "D755 015B 1 0" & vbLf &
            "D756 015C 1 0" & vbLf &
            "D757 015D 1 0" & vbLf &
            "D758 015E 1 0" & vbLf &
            "D759 015F 1 0" & vbLf &
            "D75A 0160 1 0" & vbLf &
            "D75B 0161 1 0" & vbLf &
            "D75C 0162 1 0" & vbLf &
            "D75D 0163 1 0" & vbLf &
            "D75E 0164 1 0" & vbLf &
            "D75F 0165 1 0" & vbLf &
            "D760 0166 1 0" & vbLf &
            "D761 0167 1 0" & vbLf &
            "D762 0168 1 0" & vbLf &
            "D763 0169 1 0" & vbLf &
            "D764 016A 1 0" & vbLf &
            "D765 016B 1 0" & vbLf &
            "D766 016C 1 0" & vbLf &
            "D767 016D 1 0" & vbLf &
            "D768 016E 1 0" & vbLf &
            "D769 016F 1 0" & vbLf &
            "D76A 0170 1 0" & vbLf &
            "D76B 0171 1 0" & vbLf &
            "D76C 0172 1 0" & vbLf &
            "D76D 0173 1 0" & vbLf &
            "D76E 0174 1 0" & vbLf &
            "D76F 0175 1 0" & vbLf &
            "D770 0176 1 0" & vbLf &
            "D771 0177 1 0" & vbLf &
            "D772 0178 1 0" & vbLf &
            "D773 0179 1 0" & vbLf &
            "D774 017A 1 0" & vbLf &
            "D775 017B 1 0" & vbLf &
            "D776 017C 1 0" & vbLf &
            "D777 017D 1 0" & vbLf &
            "D778 017E 1 0" & vbLf &
            "D779 017F 1 0" & vbLf &
            "D77A 0192 1 0" & vbLf &
            "D77B 01C2 1 0" & vbLf &
            "D77C 01CD 1 0" & vbLf &
            "D77D 01CE 1 0" & vbLf &
            "D77E 01CF 1 0" & vbLf &
            "D77F 01D0 1 0" & vbLf &
            "D780 01D1 1 0" & vbLf &
            "D781 01D2 1 0" & vbLf &
            "D782 01D3 1 0" & vbLf &
            "D783 01D4 1 0" & vbLf &
            "D784 01D5 1 0" & vbLf &
            "D785 01D6 1 0" & vbLf &
            "D786 01D7 1 0" & vbLf &
            "D787 01D8 1 0" & vbLf &
            "D788 01D9 1 0" & vbLf &
            "D789 01DA 1 0" & vbLf &
            "D78A 01DB 1 0" & vbLf &
            "D78B 01DC 1 0" & vbLf &
            "D78C 01F5 1 0" & vbLf &
            "D78D 01FA 1 0" & vbLf &
            "D78E 01FB 1 0" & vbLf &
            "D78F 01FC 1 0" & vbLf &
            "D790 01FD 1 0" & vbLf &
            "D791 01FE 1 0" & vbLf &
            "D792 01FF 1 0" & vbLf &
            "D793 0193 1 0" & vbLf &
            "D794 01F8 1 0" & vbLf &
            "D795 01F9 1 0" & vbLf &
            "D88C 0250 1 0" & vbLf &
            "D88D 0251 1 0" & vbLf &
            "D88E 0252 1 0" & vbLf &
            "D88F 0253 1 0" & vbLf &
            "D890 0254 1 0" & vbLf &
            "D891 0255 1 0" & vbLf &
            "D892 0256 1 0" & vbLf &
            "D893 0257 1 0" & vbLf &
            "D894 0258 1 0" & vbLf &
            "D895 0259 1 0" & vbLf &
            "D896 025A 1 0" & vbLf &
            "D897 025B 1 0" & vbLf &
            "D898 025C 1 0" & vbLf &
            "D899 025D 1 0" & vbLf &
            "D89A 025E 1 0" & vbLf &
            "D89B 025F 1 0" & vbLf &
            "D89C 0260 1 0" & vbLf &
            "D89D 0261 1 0" & vbLf &
            "D89E 0262 1 0" & vbLf &
            "D89F 0263 1 0" & vbLf &
            "D8A0 0264 1 0" & vbLf &
            "D8A1 0265 1 0" & vbLf &
            "D8A2 0266 1 0" & vbLf &
            "D8A3 0267 1 0" & vbLf &
            "D8A4 0268 1 0" & vbLf &
            "D8A5 0269 1 0" & vbLf &
            "D8A6 026A 1 0" & vbLf &
            "D8A7 026B 1 0" & vbLf &
            "D8A8 026C 1 0" & vbLf &
            "D8A9 026D 1 0" & vbLf &
            "D8AA 026E 1 0" & vbLf &
            "D8AB 026F 1 0" & vbLf &
            "D8AC 0270 1 0" & vbLf &
            "D8AD 0271 1 0" & vbLf &
            "D8AE 0272 1 0" & vbLf &
            "D8AF 0273 1 0" & vbLf &
            "D8B0 0274 1 0" & vbLf &
            "D8B1 0275 1 0" & vbLf &
            "D8B2 0276 1 0" & vbLf &
            "D8B3 0277 1 0" & vbLf &
            "D8B4 0278 1 0" & vbLf &
            "D8B5 0279 1 0" & vbLf &
            "D8B6 027A 1 0" & vbLf &
            "D8B7 027B 1 0" & vbLf &
            "D8B8 027C 1 0" & vbLf &
            "D8B9 027D 1 0" & vbLf &
            "D8BA 027E 1 0" & vbLf &
            "D8BB 027F 1 0" & vbLf &
            "D8BC 0280 1 0" & vbLf &
            "D8BD 0281 1 0" & vbLf &
            "D8BE 0282 1 0" & vbLf &
            "D8BF 0283 1 0" & vbLf &
            "D8C0 0284 1 0" & vbLf &
            "D8C1 0285 1 0" & vbLf &
            "D8C2 0286 1 0" & vbLf &
            "D8C3 0287 1 0" & vbLf &
            "D8C4 0288 1 0" & vbLf &
            "D8C5 0289 1 0" & vbLf &
            "D8C6 028A 1 0" & vbLf &
            "D8C7 028B 1 0" & vbLf &
            "D8C8 028C 1 0" & vbLf &
            "D8C9 028D 1 0" & vbLf &
            "D8CA 028E 1 0" & vbLf &
            "D8CB 028F 1 0" & vbLf &
            "D8CC 0290 1 0" & vbLf &
            "D8CD 0291 1 0" & vbLf &
            "D8CE 0292 1 0" & vbLf &
            "D8CF 0293 1 0" & vbLf &
            "D8D0 0294 1 0" & vbLf &
            "D8D1 0295 1 0" & vbLf &
            "D8D2 0296 1 0" & vbLf &
            "D8D3 0297 1 0" & vbLf &
            "D8D4 0298 1 0" & vbLf &
            "D8D5 0299 1 0" & vbLf &
            "D8D6 029A 1 0" & vbLf &
            "D8D7 029B 1 0" & vbLf &
            "D8D8 029C 1 0" & vbLf &
            "D8D9 029D 1 0" & vbLf &
            "D8DA 029E 1 0" & vbLf &
            "D8DB 029F 1 0" & vbLf &
            "D8DC 02A0 1 0" & vbLf &
            "D8DD 02A1 1 0" & vbLf &
            "D8DE 02A2 1 0" & vbLf &
            "D8DF 02A3 1 0" & vbLf &
            "D8E0 02A4 1 0" & vbLf &
            "D8E1 02A5 1 0" & vbLf &
            "D8E2 02A6 1 0" & vbLf &
            "D8E3 02A7 1 0" & vbLf &
            "D8E4 02A8 1 0" & vbLf &
            "D8EC 02C6 1 0" & vbLf &
            "D8ED 02C7 1 0" & vbLf &
            "D8EE 02C8 1 0" & vbLf &
            "D8EF 02C9 1 0" & vbLf,
            "D8F0 02CC 1 0" & vbLf &
            "D8F1 02CD 1 0" & vbLf &
            "D8F2 02D0 1 0" & vbLf &
            "D8F3 02D1 1 0" & vbLf &
            "D8F4 02D2 1 0" & vbLf &
            "D8F5 02D3 1 0" & vbLf &
            "D8F6 02D4 1 0" & vbLf &
            "D8F7 02D5 1 0" & vbLf &
            "D8F8 02D6 1 0" & vbLf &
            "D8F9 02D8 1 0" & vbLf &
            "D8FA 02D9 1 0" & vbLf &
            "D8FB 02DA 1 0" & vbLf &
            "D8FC 02DB 1 0" & vbLf &
            "D8FD 02DC 1 0" & vbLf &
            "D8FE 02DD 1 0" & vbLf &
            "D941 02DE 1 0" & vbLf &
            "D942 02E5 1 0" & vbLf &
            "D943 02E6 1 0" & vbLf &
            "D944 02E7 1 0" & vbLf &
            "D945 02E8 1 0" & vbLf &
            "D946 02E9 1 0" & vbLf &
            "D97E 0374 1 0" & vbLf &
            "D97F 0375 1 0" & vbLf &
            "D980 037A 1 0" & vbLf &
            "D981 037E 1 0" & vbLf &
            "D982 0384 1 0" & vbLf &
            "D983 0385 1 0" & vbLf &
            "D984 0386 1 0" & vbLf &
            "D985 0387 1 0" & vbLf &
            "D986 0388 1 0" & vbLf &
            "D987 0389 1 0" & vbLf &
            "D988 038A 1 0" & vbLf &
            "D989 038C 1 0" & vbLf &
            "D98A 038E 1 0" & vbLf &
            "D98B 038F 1 0" & vbLf &
            "D98C 0390 1 0" & vbLf &
            "D98D 03AA 1 0" & vbLf &
            "D98E 03AB 1 0" & vbLf &
            "D98F 03AC 1 0" & vbLf &
            "D990 03AD 1 0" & vbLf &
            "D991 03AE 1 0" & vbLf &
            "D992 03AF 1 0" & vbLf &
            "D993 03B0 1 0" & vbLf &
            "D994 03C2 1 0" & vbLf &
            "D995 03CA 1 0" & vbLf &
            "D996 03CB 1 0" & vbLf &
            "D997 03CC 1 0" & vbLf &
            "D998 03CD 1 0" & vbLf &
            "D999 03CE 1 0" & vbLf &
            "D9DE 0402 1 0" & vbLf &
            "D9DF 0403 1 0" & vbLf &
            "D9E0 0404 1 0" & vbLf &
            "D9E1 0405 1 0" & vbLf &
            "D9E2 0406 1 0" & vbLf &
            "D9E3 0407 1 0" & vbLf &
            "D9E4 0408 1 0" & vbLf &
            "D9E5 0409 1 0" & vbLf &
            "D9E6 040A 1 0" & vbLf &
            "D9E7 040B 1 0" & vbLf &
            "D9E8 040C 1 0" & vbLf &
            "D9E9 040E 1 0" & vbLf &
            "D9EA 040F 1 0" & vbLf &
            "D9EB 0452 1 0" & vbLf &
            "D9EC 0453 1 0" & vbLf &
            "D9ED 0454 1 0" & vbLf &
            "D9EE 0455 1 0" & vbLf &
            "D9EF 0456 1 0" & vbLf &
            "D9F0 0457 1 0" & vbLf &
            "D9F1 0458 1 0" & vbLf &
            "D9F2 0459 1 0" & vbLf &
            "D9F3 045A 1 0" & vbLf &
            "D9F4 045B 1 0" & vbLf &
            "D9F5 045C 1 0" & vbLf &
            "D9F6 045E 1 0" & vbLf &
            "D9F7 045F 1 0" & vbLf &
            "D9F8 0460 1 0" & vbLf &
            "D9F9 0461 1 0" & vbLf &
            "D9FA 0462 1 0" & vbLf &
            "D9FB 0463 1 0" & vbLf &
            "D9FC 0464 1 0" & vbLf &
            "D9FD 0465 1 0" & vbLf &
            "D9FE 0466 1 0" & vbLf &
            "DA41 0467 1 0" & vbLf &
            "DA42 0468 1 0" & vbLf &
            "DA43 0469 1 0" & vbLf &
            "DA44 046A 1 0" & vbLf &
            "DA45 046B 1 0" & vbLf &
            "DA46 046C 1 0" & vbLf &
            "DA47 046D 1 0" & vbLf &
            "DA48 046E 1 0" & vbLf &
            "DA49 046F 1 0" & vbLf &
            "DA4A 0470 1 0" & vbLf &
            "DA4B 0471 1 0" & vbLf &
            "DA4C 0472 1 0" & vbLf &
            "DA4D 0473 1 0" & vbLf &
            "DA4E 0474 1 0" & vbLf &
            "DA4F 0475 1 0" & vbLf &
            "DA50 0476 1 0" & vbLf &
            "DA51 0477 1 0" & vbLf &
            "DA52 0478 1 0" & vbLf &
            "DA53 0479 1 0" & vbLf &
            "DA54 047A 1 0" & vbLf &
            "DA55 047B 1 0" & vbLf &
            "DA56 047C 1 0" & vbLf &
            "DA57 047D 1 0" & vbLf &
            "DA58 047E 1 0" & vbLf &
            "DA59 047F 1 0" & vbLf &
            "DA5A 0480 1 0" & vbLf &
            "DA5B 0481 1 0" & vbLf &
            "DA5C 0482 1 0" & vbLf &
            "DA5D 0483 1 0" & vbLf &
            "DA5E 0484 1 0" & vbLf &
            "DA5F 0485 1 0" & vbLf &
            "DA60 0486 1 0" & vbLf &
            "DA61 0490 1 0" & vbLf &
            "DA62 0491 1 0" & vbLf &
            "DA63 0492 1 0" & vbLf &
            "DA64 0493 1 0" & vbLf &
            "DA65 0494 1 0" & vbLf &
            "DA66 0495 1 0" & vbLf &
            "DA67 0496 1 0" & vbLf &
            "DA68 0497 1 0" & vbLf &
            "DA69 0498 1 0" & vbLf &
            "DA6A 0499 1 0" & vbLf &
            "DA6B 049A 1 0" & vbLf &
            "DA6C 049B 1 0" & vbLf &
            "DA6D 049C 1 0" & vbLf &
            "DA6E 049D 1 0" & vbLf &
            "DA6F 049E 1 0" & vbLf &
            "DA70 049F 1 0" & vbLf &
            "DA71 04A0 1 0" & vbLf &
            "DA72 04A1 1 0" & vbLf &
            "DA73 04A2 1 0" & vbLf &
            "DA74 04A3 1 0" & vbLf &
            "DA75 04A4 1 0" & vbLf &
            "DA76 04A5 1 0" & vbLf &
            "DA77 04A6 1 0" & vbLf &
            "DA78 04A7 1 0" & vbLf &
            "DA79 04A8 1 0" & vbLf &
            "DA7A 04A9 1 0" & vbLf &
            "DA7B 04AA 1 0" & vbLf &
            "DA7C 04AB 1 0" & vbLf &
            "DA7D 04AC 1 0" & vbLf &
            "DA7E 04AD 1 0" & vbLf &
            "DA7F 04AE 1 0" & vbLf &
            "DA80 04AF 1 0" & vbLf &
            "DA81 04B0 1 0" & vbLf &
            "DA82 04B1 1 0" & vbLf &
            "DA83 04B2 1 0" & vbLf &
            "DA84 04B3 1 0" & vbLf &
            "DA85 04B4 1 0" & vbLf &
            "DA86 04B5 1 0" & vbLf &
            "DA87 04B6 1 0" & vbLf &
            "DA88 04B7 1 0" & vbLf &
            "DA89 04B8 1 0" & vbLf &
            "DA8A 04B9 1 0" & vbLf &
            "DA8B 04BA 1 0" & vbLf &
            "DA8C 04BB 1 0" & vbLf &
            "DA8D 04BC 1 0" & vbLf &
            "DA8E 04BD 1 0" & vbLf &
            "DA8F 04BE 1 0" & vbLf &
            "DA90 04BF 1 0" & vbLf &
            "DA91 04C0 1 0" & vbLf &
            "DA92 04C1 1 0" & vbLf &
            "DA93 04C2 1 0" & vbLf &
            "DA94 04C3 1 0" & vbLf &
            "DA95 04C4 1 0" & vbLf &
            "DA96 04C7 1 0" & vbLf &
            "DA97 04C8 1 0" & vbLf &
            "DA98 04CB 1 0" & vbLf &
            "DA99 04CC 1 0" & vbLf &
            "DA9A 04D0 1 0" & vbLf &
            "DA9B 04D1 1 0" & vbLf &
            "DA9C 04D2 1 0" & vbLf &
            "DA9D 04D3 1 0" & vbLf &
            "DA9E 04D4 1 0" & vbLf &
            "DA9F 04D5 1 0" & vbLf &
            "DAA0 04D6 1 0" & vbLf &
            "DAA1 04D7 1 0" & vbLf &
            "DAA2 04D8 1 0" & vbLf &
            "DAA3 04D9 1 0" & vbLf &
            "DAA4 04DA 1 0" & vbLf &
            "DAA5 04DB 1 0" & vbLf &
            "DAA6 04DC 1 0" & vbLf &
            "DAA7 04DD 1 0" & vbLf &
            "DAA8 04DE 1 0" & vbLf &
            "DAA9 04DF 1 0" & vbLf &
            "DAAA 04E0 1 0" & vbLf &
            "DAAB 04E1 1 0" & vbLf &
            "DAAC 04E2 1 0" & vbLf &
            "DAAD 04E3 1 0" & vbLf &
            "DAAE 04E4 1 0" & vbLf &
            "DAAF 04E5 1 0" & vbLf &
            "DAB0 04E6 1 0" & vbLf &
            "DAB1 04E7 1 0" & vbLf &
            "DAB2 04E8 1 0" & vbLf &
            "DAB3 04E9 1 0" & vbLf &
            "DAB4 04EA 1 0" & vbLf &
            "DAB5 04EB 1 0" & vbLf &
            "DAB6 04EE 1 0" & vbLf &
            "DAB7 04EF 1 0" & vbLf &
            "DAB8 04F0 1 0" & vbLf &
            "DAB9 04F1 1 0" & vbLf &
            "DABA 04F2 1 0" & vbLf &
            "DABB 04F3 1 0" & vbLf &
            "DABC 04F4 1 0" & vbLf &
            "DABD 04F5 1 0" & vbLf &
            "DABE 04F8 1 0" & vbLf &
            "DABF 04F9 1 0" & vbLf &
            "DADE 1E3E 1 0" & vbLf &
            "DADF 1E3F 1 0" & vbLf &
            "DAE0 1E80 1 0" & vbLf &
            "DAE1 1E81 1 0" & vbLf &
            "DAE2 1E82 1 0" & vbLf &
            "DAE3 1E83 1 0" & vbLf,
            "DAE4 1E84 1 0" & vbLf &
            "DAE5 1E85 1 0" & vbLf &
            "DAE6 1EBE 1 0" & vbLf &
            "DAE7 1EBF 1 0" & vbLf &
            "DAE8 1EC0 1 0" & vbLf &
            "DAE9 1EC1 1 0" & vbLf &
            "DAEA 1EF2 1 0" & vbLf &
            "DAEB 1EF3 1 0" & vbLf &
            "DC62 1F72 1 0" & vbLf &
            "DC63 1F70 1 0" & vbLf &
            "DC64 1F71 1 0" & vbLf &
            "DC65 1F73 1 0" & vbLf &
            "DDA4 2000 1 0" & vbLf &
            "DDA5 2001 1 0" & vbLf &
            "DDA6 2002 1 0" & vbLf &
            "DDA7 2003 1 0" & vbLf &
            "DDA8 2004 1 0" & vbLf &
            "DDA9 2005 1 0" & vbLf &
            "DDAA 2006 1 0" & vbLf &
            "DDAB 2007 1 0" & vbLf &
            "DDAC 2008 1 0" & vbLf &
            "DDAD 2009 1 0" & vbLf &
            "DDAE 200A 1 0" & vbLf &
            "DDAF 200B 1 0" & vbLf &
            "DDB0 200C 1 0" & vbLf &
            "DDB1 200D 1 0" & vbLf &
            "DDB2 200E 1 0" & vbLf &
            "DDB3 200F 1 0" & vbLf &
            "DDB4 2011 1 0" & vbLf &
            "DDB5 2012 1 0" & vbLf &
            "DDB6 2013 1 0" & vbLf &
            "DDB7 2015 1 0" & vbLf &
            "DDB8 2017 1 0" & vbLf &
            "DDB9 201A 1 0" & vbLf &
            "DDBA 201B 1 0" & vbLf &
            "DDBB 201E 1 0" & vbLf &
            "DDBC 201F 1 0" & vbLf &
            "DDBD 2022 1 0" & vbLf &
            "DDBE 2023 1 0" & vbLf &
            "DDBF 2024 1 0" & vbLf &
            "DDC0 2027 1 0" & vbLf &
            "DDC1 2028 1 0" & vbLf &
            "DDC2 2029 1 0" & vbLf &
            "DDC3 202A 1 0" & vbLf &
            "DDC4 202B 1 0" & vbLf &
            "DDC5 202C 1 0" & vbLf &
            "DDC6 202D 1 0" & vbLf &
            "DDC7 202E 1 0" & vbLf &
            "DDC8 2031 1 0" & vbLf &
            "DDC9 2034 1 0" & vbLf &
            "DDCA 2035 1 0" & vbLf &
            "DDCB 2036 1 0" & vbLf &
            "DDCC 2037 1 0" & vbLf &
            "DDCD 2038 1 0" & vbLf &
            "DDCE 2039 1 0" & vbLf &
            "DDCF 203A 1 0" & vbLf &
            "DDD0 203C 1 0" & vbLf &
            "DDD1 203D 1 0" & vbLf &
            "DDD2 203F 1 0" & vbLf &
            "DDD3 2040 1 0" & vbLf &
            "DDD4 2041 1 0" & vbLf &
            "DDD5 2042 1 0" & vbLf &
            "DDD6 2043 1 0" & vbLf &
            "DDD7 2044 1 0" & vbLf &
            "DDD8 2045 1 0" & vbLf &
            "DDD9 2046 1 0" & vbLf &
            "DDDA 2047 1 0" & vbLf &
            "DDDB 2048 1 0" & vbLf &
            "DDDC 2049 1 0" & vbLf &
            "DDDD 2051 1 0" & vbLf &
            "DE47 2070 1 0" & vbLf &
            "DE48 2074 1 0" & vbLf &
            "DE49 2075 1 0" & vbLf &
            "DE4A 2076 1 0" & vbLf &
            "DE4B 2077 1 0" & vbLf &
            "DE4C 2078 1 0" & vbLf &
            "DE4D 2079 1 0" & vbLf &
            "DE4E 207A 1 0" & vbLf &
            "DE4F 207B 1 0" & vbLf &
            "DE50 207C 1 0" & vbLf &
            "DE51 207D 1 0" & vbLf &
            "DE52 207E 1 0" & vbLf &
            "DE53 207F 1 0" & vbLf &
            "DE54 2080 1 0" & vbLf &
            "DE55 2081 1 0" & vbLf &
            "DE56 2082 1 0" & vbLf &
            "DE57 2083 1 0" & vbLf &
            "DE58 2084 1 0" & vbLf &
            "DE59 2085 1 0" & vbLf &
            "DE5A 2086 1 0" & vbLf &
            "DE5B 2087 1 0" & vbLf &
            "DE5C 2088 1 0" & vbLf &
            "DE5D 2089 1 0" & vbLf &
            "DE5E 208A 1 0" & vbLf &
            "DE5F 208B 1 0" & vbLf &
            "DE60 208C 1 0" & vbLf &
            "DE61 208D 1 0" & vbLf &
            "DE62 208E 1 0" & vbLf &
            "DE77 20A0 1 0" & vbLf &
            "DE78 20A1 1 0" & vbLf &
            "DE79 20A2 1 0" & vbLf &
            "DE7A 20A3 1 0" & vbLf &
            "DE7B 20A4 1 0" & vbLf &
            "DE7C 20A5 1 0" & vbLf &
            "DE7D 20A6 1 0" & vbLf &
            "DE7E 20A7 1 0" & vbLf &
            "DE7F 20A8 1 0" & vbLf &
            "DE80 20A9 1 0" & vbLf &
            "DE81 20AA 1 0" & vbLf &
            "DEA7 2100 1 0" & vbLf &
            "DEA8 2101 1 0" & vbLf &
            "DEA9 2102 1 0" & vbLf &
            "DEAA 2104 1 0" & vbLf &
            "DEAB 2105 1 0" & vbLf &
            "DEAC 2106 1 0" & vbLf &
            "DEAD 2107 1 0" & vbLf &
            "DEAE 2108 1 0" & vbLf &
            "DEAF 2109 1 0" & vbLf &
            "DEB0 210A 1 0" & vbLf &
            "DEB1 210B 1 0" & vbLf &
            "DEB2 210C 1 0" & vbLf &
            "DEB3 210D 1 0" & vbLf &
            "DEB4 210E 1 0" & vbLf &
            "DEB5 210F 1 0" & vbLf &
            "DEB6 2110 1 0" & vbLf &
            "DEB7 2111 1 0" & vbLf &
            "DEB8 2112 1 0" & vbLf &
            "DEB9 2113 1 0" & vbLf &
            "DEBA 2114 1 0" & vbLf &
            "DEBB 2115 1 0" & vbLf &
            "DEBC 2117 1 0" & vbLf &
            "DEBD 2118 1 0" & vbLf &
            "DEBE 2119 1 0" & vbLf &
            "DEBF 211A 1 0" & vbLf &
            "DEC0 211B 1 0" & vbLf &
            "DEC1 211C 1 0" & vbLf &
            "DEC2 211D 1 0" & vbLf &
            "DEC3 211E 1 0" & vbLf &
            "DEC4 211F 1 0" & vbLf &
            "DEC5 2120 1 0" & vbLf &
            "DEC6 2122 1 0" & vbLf &
            "DEC7 2123 1 0" & vbLf &
            "DEC8 2124 1 0" & vbLf &
            "DEC9 2125 1 0" & vbLf &
            "DECA 2126 1 0" & vbLf &
            "DECB 2127 1 0" & vbLf &
            "DECC 2128 1 0" & vbLf &
            "DECD 2129 1 0" & vbLf &
            "DECE 212A 1 0" & vbLf &
            "DECF 212C 1 0" & vbLf &
            "DED0 212D 1 0" & vbLf &
            "DED1 212E 1 0" & vbLf &
            "DED2 212F 1 0" & vbLf &
            "DED3 2130 1 0" & vbLf &
            "DED4 2131 1 0" & vbLf &
            "DED5 2132 1 0" & vbLf &
            "DED6 2133 1 0" & vbLf &
            "DED7 2134 1 0" & vbLf &
            "DED8 2135 1 0" & vbLf &
            "DED9 2136 1 0" & vbLf &
            "DEDA 2137 1 0" & vbLf &
            "DEDB 2138 1 0" & vbLf &
            "DEF3 2153 1 0" & vbLf &
            "DEF4 2154 1 0" & vbLf &
            "DEF5 2155 1 0" & vbLf &
            "DEF6 2156 1 0" & vbLf &
            "DEF7 2157 1 0" & vbLf &
            "DEF8 2158 1 0" & vbLf &
            "DEF9 2159 1 0" & vbLf &
            "DEFA 215A 1 0" & vbLf &
            "DEFB 215B 1 0" & vbLf &
            "DEFC 215C 1 0" & vbLf &
            "DEFD 215D 1 0" & vbLf &
            "DEFE 215E 1 0" & vbLf &
            "DF41 215F 1 0" & vbLf &
            "DF42 216A 1 0" & vbLf &
            "DF43 216B 1 0" & vbLf &
            "DF44 216C 1 0" & vbLf &
            "DF45 216D 1 0" & vbLf &
            "DF46 216E 1 0" & vbLf &
            "DF47 216F 1 0" & vbLf &
            "DF48 217A 1 0" & vbLf &
            "DF49 217B 1 0" & vbLf &
            "DF4A 217C 1 0" & vbLf &
            "DF4B 217D 1 0" & vbLf &
            "DF4C 217E 1 0" & vbLf &
            "DF4D 217F 1 0" & vbLf &
            "DF4E 2180 1 0" & vbLf &
            "DF4F 2181 1 0" & vbLf &
            "DF50 2182 1 0" & vbLf &
            "DF61 2194 1 0" & vbLf &
            "DF62 2195 1 0" & vbLf &
            "DF63 2196 1 0" & vbLf &
            "DF64 2197 1 0" & vbLf &
            "DF65 2198 1 0" & vbLf &
            "DF66 2199 1 0" & vbLf &
            "DF67 219A 1 0" & vbLf &
            "DF68 219B 1 0" & vbLf &
            "DF69 219C 1 0" & vbLf &
            "DF6A 219D 1 0" & vbLf &
            "DF6B 219E 1 0" & vbLf &
            "DF6C 219F 1 0" & vbLf &
            "DF6D 21A0 1 0" & vbLf &
            "DF6E 21A1 1 0" & vbLf &
            "DF6F 21A2 1 0" & vbLf &
            "DF70 21A3 1 0" & vbLf &
            "DF71 21A4 1 0" & vbLf &
            "DF72 21A5 1 0" & vbLf &
            "DF73 21A6 1 0" & vbLf &
            "DF74 21A7 1 0" & vbLf &
            "DF75 21A8 1 0" & vbLf &
            "DF76 21A9 1 0" & vbLf &
            "DF77 21AA 1 0" & vbLf &
            "DF78 21AB 1 0" & vbLf &
            "DF79 21AC 1 0" & vbLf,
            "DF7A 21AD 1 0" & vbLf &
            "DF7B 21AE 1 0" & vbLf &
            "DF7C 21AF 1 0" & vbLf &
            "DF7D 21B0 1 0" & vbLf &
            "DF7E 21B1 1 0" & vbLf &
            "DF7F 21B2 1 0" & vbLf &
            "DF80 21B3 1 0" & vbLf &
            "DF81 21B4 1 0" & vbLf &
            "DF82 21B5 1 0" & vbLf &
            "DF83 21B6 1 0" & vbLf &
            "DF84 21B7 1 0" & vbLf &
            "DF85 21B8 1 0" & vbLf &
            "DF86 21B9 1 0" & vbLf &
            "DF87 21BA 1 0" & vbLf &
            "DF88 21BB 1 0" & vbLf &
            "DF89 21BC 1 0" & vbLf &
            "DF8A 21BD 1 0" & vbLf &
            "DF8B 21BE 1 0" & vbLf &
            "DF8C 21BF 1 0" & vbLf &
            "DF8D 21C0 1 0" & vbLf &
            "DF8E 21C1 1 0" & vbLf &
            "DF8F 21C2 1 0" & vbLf &
            "DF90 21C3 1 0" & vbLf &
            "DF91 21C4 1 0" & vbLf &
            "DF92 21C5 1 0" & vbLf &
            "DF93 21C6 1 0" & vbLf &
            "DF94 21C7 1 0" & vbLf &
            "DF95 21C8 1 0" & vbLf &
            "DF96 21C9 1 0" & vbLf &
            "DF97 21CA 1 0" & vbLf &
            "DF98 21CB 1 0" & vbLf &
            "DF99 21CC 1 0" & vbLf &
            "DF9A 21CD 1 0" & vbLf &
            "DF9B 21CE 1 0" & vbLf &
            "DF9C 21CF 1 0" & vbLf &
            "DF9D 21D0 1 0" & vbLf &
            "DF9E 21D1 1 0" & vbLf &
            "DF9F 21D3 1 0" & vbLf &
            "DFA0 21D5 1 0" & vbLf &
            "DFA1 21D6 1 0" & vbLf &
            "DFA2 21D7 1 0" & vbLf &
            "DFA3 21D8 1 0" & vbLf &
            "DFA4 21D9 1 0" & vbLf &
            "DFA5 21DA 1 0" & vbLf &
            "DFA6 21DB 1 0" & vbLf &
            "DFA7 21DC 1 0" & vbLf &
            "DFA8 21DD 1 0" & vbLf &
            "DFA9 21DE 1 0" & vbLf &
            "DFAA 21DF 1 0" & vbLf &
            "DFAB 21E0 1 0" & vbLf &
            "DFAC 21E1 1 0" & vbLf &
            "DFAD 21E2 1 0" & vbLf &
            "DFAE 21E3 1 0" & vbLf &
            "DFAF 21E4 1 0" & vbLf &
            "DFB0 21E5 1 0" & vbLf &
            "DFB1 21E6 1 0" & vbLf &
            "DFB2 21E7 1 0" & vbLf &
            "DFB3 21E8 1 0" & vbLf &
            "DFB4 21E9 1 0" & vbLf &
            "DFB5 21EA 1 0" & vbLf &
            "DFCB 2201 1 0" & vbLf &
            "DFCC 2204 1 0" & vbLf &
            "DFCD 2205 1 0" & vbLf &
            "DFCE 2206 1 0" & vbLf &
            "DFCF 2209 1 0" & vbLf &
            "DFD0 220A 1 0" & vbLf &
            "DFD1 220C 1 0" & vbLf &
            "DFD2 220D 1 0" & vbLf &
            "DFD3 220E 1 0" & vbLf &
            "DFD4 220F 1 0" & vbLf &
            "DFD5 2210 1 0" & vbLf &
            "DFD6 2211 1 0" & vbLf &
            "DFD7 2213 1 0" & vbLf &
            "DFD8 2214 1 0" & vbLf &
            "DFD9 2215 1 0" & vbLf &
            "DFDA 2216 1 0" & vbLf &
            "DFDB 2217 1 0" & vbLf &
            "DFDC 2218 1 0" & vbLf &
            "DFDD 2219 1 0" & vbLf &
            "DFDE 221B 1 0" & vbLf &
            "DFDF 221C 1 0" & vbLf &
            "DFE0 221F 1 0" & vbLf &
            "DFE1 2221 1 0" & vbLf &
            "DFE2 2222 1 0" & vbLf &
            "DFE3 2223 1 0" & vbLf &
            "DFE4 2224 1 0" & vbLf &
            "DFE5 2225 1 0" & vbLf &
            "DFE6 2226 1 0" & vbLf &
            "DFE7 222D 1 0" & vbLf &
            "DFE8 222E 1 0" & vbLf &
            "DFE9 222F 1 0" & vbLf &
            "DFEA 2230 1 0" & vbLf &
            "DFEB 2231 1 0" & vbLf &
            "DFEC 2232 1 0" & vbLf &
            "DFED 2233 1 0" & vbLf &
            "DFEE 2236 1 0" & vbLf &
            "DFEF 2237 1 0" & vbLf &
            "DFF0 2238 1 0" & vbLf &
            "DFF1 2239 1 0" & vbLf &
            "DFF2 223A 1 0" & vbLf &
            "DFF3 223B 1 0" & vbLf &
            "DFF4 223C 1 0" & vbLf &
            "DFF5 223E 1 0" & vbLf &
            "DFF6 223F 1 0" & vbLf &
            "DFF7 2240 1 0" & vbLf &
            "DFF8 2241 1 0" & vbLf &
            "DFF9 2242 1 0" & vbLf &
            "DFFA 2243 1 0" & vbLf &
            "DFFB 2244 1 0" & vbLf &
            "DFFC 2245 1 0" & vbLf &
            "DFFD 2246 1 0" & vbLf &
            "DFFE 2247 1 0" & vbLf &
            "E041 2248 1 0" & vbLf &
            "E042 2249 1 0" & vbLf &
            "E043 224A 1 0" & vbLf &
            "E044 224B 1 0" & vbLf &
            "E045 224C 1 0" & vbLf &
            "E046 224D 1 0" & vbLf &
            "E047 224E 1 0" & vbLf &
            "E048 224F 1 0" & vbLf &
            "E049 2250 1 0" & vbLf &
            "E04A 2251 1 0" & vbLf &
            "E04B 2253 1 0" & vbLf &
            "E04C 2254 1 0" & vbLf &
            "E04D 2255 1 0" & vbLf &
            "E04E 2256 1 0" & vbLf &
            "E04F 2257 1 0" & vbLf &
            "E050 2258 1 0" & vbLf &
            "E051 2259 1 0" & vbLf &
            "E052 225A 1 0" & vbLf &
            "E053 225B 1 0" & vbLf &
            "E054 225C 1 0" & vbLf &
            "E055 225D 1 0" & vbLf &
            "E056 225E 1 0" & vbLf &
            "E057 225F 1 0" & vbLf &
            "E058 2262 1 0" & vbLf &
            "E059 2263 1 0" & vbLf &
            "E05A 2264 1 0" & vbLf &
            "E05B 2265 1 0" & vbLf &
            "E05C 2268 1 0" & vbLf &
            "E05D 2269 1 0" & vbLf &
            "E05E 226C 1 0" & vbLf &
            "E05F 226D 1 0" & vbLf &
            "E060 226E 1 0" & vbLf &
            "E061 226F 1 0" & vbLf &
            "E062 2270 1 0" & vbLf &
            "E063 2271 1 0" & vbLf &
            "E064 2272 1 0" & vbLf &
            "E065 2273 1 0" & vbLf &
            "E066 2274 1 0" & vbLf &
            "E067 2275 1 0" & vbLf &
            "E068 2276 1 0" & vbLf &
            "E069 2277 1 0" & vbLf &
            "E06A 2278 1 0" & vbLf &
            "E06B 2279 1 0" & vbLf &
            "E06C 227A 1 0" & vbLf &
            "E06D 227B 1 0" & vbLf &
            "E06E 227C 1 0" & vbLf &
            "E06F 227D 1 0" & vbLf &
            "E070 227E 1 0" & vbLf &
            "E071 227F 1 0" & vbLf &
            "E072 2280 1 0" & vbLf &
            "E073 2281 1 0" & vbLf &
            "E074 2284 1 0" & vbLf &
            "E075 2285 1 0" & vbLf &
            "E076 2288 1 0" & vbLf &
            "E077 2289 1 0" & vbLf &
            "E078 228A 1 0" & vbLf &
            "E079 228B 1 0" & vbLf &
            "E07A 228C 1 0" & vbLf &
            "E07B 228D 1 0" & vbLf &
            "E07C 228E 1 0" & vbLf &
            "E07D 228F 1 0" & vbLf &
            "E07E 2290 1 0" & vbLf &
            "E07F 2291 1 0" & vbLf &
            "E080 2292 1 0" & vbLf &
            "E081 2293 1 0" & vbLf &
            "E082 2294 1 0" & vbLf &
            "E083 2295 1 0" & vbLf &
            "E084 2296 1 0" & vbLf &
            "E085 2297 1 0" & vbLf &
            "E086 2298 1 0" & vbLf &
            "E087 2299 1 0" & vbLf &
            "E088 229A 1 0" & vbLf &
            "E089 229B 1 0" & vbLf &
            "E08A 229C 1 0" & vbLf &
            "E08B 229D 1 0" & vbLf &
            "E08C 229E 1 0" & vbLf &
            "E08D 229F 1 0" & vbLf &
            "E08E 22A0 1 0" & vbLf &
            "E08F 22A1 1 0" & vbLf &
            "E090 22A2 1 0" & vbLf &
            "E091 22A3 1 0" & vbLf &
            "E092 22A4 1 0" & vbLf &
            "E093 22A6 1 0" & vbLf &
            "E094 22A7 1 0" & vbLf &
            "E095 22A8 1 0" & vbLf &
            "E096 22A9 1 0" & vbLf &
            "E097 22AA 1 0" & vbLf &
            "E098 22AB 1 0" & vbLf &
            "E099 22AC 1 0" & vbLf &
            "E09A 22AD 1 0" & vbLf &
            "E09B 22AE 1 0" & vbLf &
            "E09C 22AF 1 0" & vbLf &
            "E09D 22B0 1 0" & vbLf &
            "E09E 22B1 1 0" & vbLf &
            "E09F 22B2 1 0" & vbLf &
            "E0A0 22B3 1 0" & vbLf &
            "E0A1 22B4 1 0" & vbLf &
            "E0A2 22B5 1 0" & vbLf &
            "E0A3 22B6 1 0" & vbLf &
            "E0A4 22B7 1 0" & vbLf &
            "E0A5 22B8 1 0" & vbLf &
            "E0A6 22B9 1 0" & vbLf &
            "E0A7 22BA 1 0" & vbLf,
            "E0A8 22BB 1 0" & vbLf &
            "E0A9 22BC 1 0" & vbLf &
            "E0AA 22BD 1 0" & vbLf &
            "E0AB 22BE 1 0" & vbLf &
            "E0AC 22BF 1 0" & vbLf &
            "E0AD 22C0 1 0" & vbLf &
            "E0AE 22C1 1 0" & vbLf &
            "E0AF 22C2 1 0" & vbLf &
            "E0B0 22C3 1 0" & vbLf &
            "E0B1 22C4 1 0" & vbLf &
            "E0B2 22C5 1 0" & vbLf &
            "E0B3 22C6 1 0" & vbLf &
            "E0B4 22C7 1 0" & vbLf &
            "E0B5 22C8 1 0" & vbLf &
            "E0B6 22C9 1 0" & vbLf &
            "E0B7 22CA 1 0" & vbLf &
            "E0B8 22CB 1 0" & vbLf &
            "E0B9 22CC 1 0" & vbLf &
            "E0BA 22CD 1 0" & vbLf &
            "E0BB 22CE 1 0" & vbLf &
            "E0BC 22CF 1 0" & vbLf &
            "E0BD 22D0 1 0" & vbLf &
            "E0BE 22D1 1 0" & vbLf &
            "E0BF 22D2 1 0" & vbLf &
            "E0C0 22D3 1 0" & vbLf &
            "E0C1 22D4 1 0" & vbLf &
            "E0C2 22D5 1 0" & vbLf &
            "E0C3 22D6 1 0" & vbLf &
            "E0C4 22D7 1 0" & vbLf &
            "E0C5 22D8 1 0" & vbLf &
            "E0C6 22D9 1 0" & vbLf &
            "E0C7 22DA 1 0" & vbLf &
            "E0C8 22DB 1 0" & vbLf &
            "E0C9 22DC 1 0" & vbLf &
            "E0CA 22DD 1 0" & vbLf &
            "E0CB 22DE 1 0" & vbLf &
            "E0CC 22DF 1 0" & vbLf &
            "E0CD 22E0 1 0" & vbLf &
            "E0CE 22E1 1 0" & vbLf &
            "E0CF 22E2 1 0" & vbLf &
            "E0D0 22E3 1 0" & vbLf &
            "E0D1 22E4 1 0" & vbLf &
            "E0D2 22E5 1 0" & vbLf &
            "E0D3 22E6 1 0" & vbLf &
            "E0D4 22E7 1 0" & vbLf &
            "E0D5 22E8 1 0" & vbLf &
            "E0D6 22E9 1 0" & vbLf &
            "E0D7 22EA 1 0" & vbLf &
            "E0D8 22EB 1 0" & vbLf &
            "E0D9 22EC 1 0" & vbLf &
            "E0DA 22ED 1 0" & vbLf &
            "E0DB 22EE 1 0" & vbLf &
            "E0DC 22EF 1 0" & vbLf &
            "E0DD 22F0 1 0" & vbLf &
            "E0DE 22F1 1 0" & vbLf &
            "E0ED 2302 1 0" & vbLf &
            "E0EE 2305 1 0" & vbLf &
            "E0EF 2306 1 0" & vbLf &
            "E0F0 2310 1 0" & vbLf &
            "E0F1 2318 1 0" & vbLf &
            "E0F2 2320 1 0" & vbLf &
            "E0F3 2321 1 0" & vbLf &
            "E0F4 232C 1 0" & vbLf &
            "E0F5 23BE 1 0" & vbLf &
            "E0F6 23BF 1 0" & vbLf &
            "E0F7 23C0 1 0" & vbLf &
            "E0F8 23C1 1 0" & vbLf &
            "E0F9 23C2 1 0" & vbLf &
            "E0FA 23C3 1 0" & vbLf &
            "E0FB 23C4 1 0" & vbLf &
            "E0FC 23C5 1 0" & vbLf &
            "E0FD 23C6 1 0" & vbLf &
            "E0FE 23C7 1 0" & vbLf &
            "E141 23C8 1 0" & vbLf &
            "E142 23C9 1 0" & vbLf &
            "E143 23CA 1 0" & vbLf &
            "E144 23CB 1 0" & vbLf &
            "E145 23CC 1 0" & vbLf &
            "E146 23CE 1 0" & vbLf &
            "E270 2460 1 0" & vbLf &
            "E271 2461 1 0" & vbLf &
            "E272 2462 1 0" & vbLf &
            "E273 2463 1 0" & vbLf &
            "E274 2464 1 0" & vbLf &
            "E275 2465 1 0" & vbLf &
            "E276 2466 1 0" & vbLf &
            "E277 2467 1 0" & vbLf &
            "E278 2468 1 0" & vbLf &
            "E279 2469 1 0" & vbLf &
            "E27A 246A 1 0" & vbLf &
            "E27B 246B 1 0" & vbLf &
            "E27C 246C 1 0" & vbLf &
            "E27D 246D 1 0" & vbLf &
            "E27E 246E 1 0" & vbLf &
            "E27F 246F 1 0" & vbLf &
            "E280 2470 1 0" & vbLf &
            "E281 2471 1 0" & vbLf &
            "E282 2472 1 0" & vbLf &
            "E283 2473 1 0" & vbLf &
            "E284 2474 1 0" & vbLf &
            "E285 2475 1 0" & vbLf &
            "E286 2476 1 0" & vbLf &
            "E287 2477 1 0" & vbLf &
            "E288 2478 1 0" & vbLf &
            "E289 2479 1 0" & vbLf &
            "E28A 247A 1 0" & vbLf &
            "E28B 247B 1 0" & vbLf &
            "E28C 247C 1 0" & vbLf &
            "E28D 247D 1 0" & vbLf &
            "E28E 247E 1 0" & vbLf &
            "E28F 247F 1 0" & vbLf &
            "E290 2480 1 0" & vbLf &
            "E291 2481 1 0" & vbLf &
            "E292 2482 1 0" & vbLf &
            "E293 2483 1 0" & vbLf &
            "E294 2484 1 0" & vbLf &
            "E295 2485 1 0" & vbLf &
            "E296 2486 1 0" & vbLf &
            "E297 2487 1 0" & vbLf &
            "E298 2488 1 0" & vbLf &
            "E299 2489 1 0" & vbLf &
            "E29A 248A 1 0" & vbLf &
            "E29B 248B 1 0" & vbLf &
            "E29C 248C 1 0" & vbLf &
            "E29D 248D 1 0" & vbLf &
            "E29E 248E 1 0" & vbLf &
            "E29F 248F 1 0" & vbLf &
            "E2A0 2490 1 0" & vbLf &
            "E2A1 2491 1 0" & vbLf &
            "E2A2 2492 1 0" & vbLf &
            "E2A3 2493 1 0" & vbLf &
            "E2A4 2494 1 0" & vbLf &
            "E2A5 2495 1 0" & vbLf &
            "E2A6 2496 1 0" & vbLf &
            "E2A7 2497 1 0" & vbLf &
            "E2A8 2498 1 0" & vbLf &
            "E2A9 2499 1 0" & vbLf &
            "E2AA 249A 1 0" & vbLf &
            "E2AB 249B 1 0" & vbLf &
            "E2AC 249C 1 0" & vbLf &
            "E2AD 249D 1 0" & vbLf &
            "E2AE 249E 1 0" & vbLf &
            "E2AF 249F 1 0" & vbLf &
            "E2B0 24A0 1 0" & vbLf &
            "E2B1 24A1 1 0" & vbLf &
            "E2B2 24A2 1 0" & vbLf &
            "E2B3 24A3 1 0" & vbLf &
            "E2B4 24A4 1 0" & vbLf &
            "E2B5 24A5 1 0" & vbLf &
            "E2B6 24A6 1 0" & vbLf &
            "E2B7 24A7 1 0" & vbLf &
            "E2B8 24A8 1 0" & vbLf &
            "E2B9 24A9 1 0" & vbLf &
            "E2BA 24AA 1 0" & vbLf &
            "E2BB 24AB 1 0" & vbLf &
            "E2BC 24AC 1 0" & vbLf &
            "E2BD 24AD 1 0" & vbLf &
            "E2BE 24AE 1 0" & vbLf &
            "E2BF 24AF 1 0" & vbLf &
            "E2C0 24B0 1 0" & vbLf &
            "E2C1 24B1 1 0" & vbLf &
            "E2C2 24B2 1 0" & vbLf &
            "E2C3 24B3 1 0" & vbLf &
            "E2C4 24B4 1 0" & vbLf &
            "E2C5 24B5 1 0" & vbLf &
            "E2C6 24B6 1 0" & vbLf &
            "E2C7 24B7 1 0" & vbLf &
            "E2C8 24B8 1 0" & vbLf &
            "E2C9 24B9 1 0" & vbLf &
            "E2CA 24BA 1 0" & vbLf &
            "E2CB 24BB 1 0" & vbLf &
            "E2CC 24BC 1 0" & vbLf &
            "E2CD 24BD 1 0" & vbLf &
            "E2CE 24BE 1 0" & vbLf &
            "E2CF 24BF 1 0" & vbLf &
            "E2D0 24C0 1 0" & vbLf &
            "E2D1 24C1 1 0" & vbLf &
            "E2D2 24C2 1 0" & vbLf &
            "E2D3 24C3 1 0" & vbLf &
            "E2D4 24C4 1 0" & vbLf &
            "E2D5 24C5 1 0" & vbLf &
            "E2D6 24C6 1 0" & vbLf &
            "E2D7 24C7 1 0" & vbLf &
            "E2D8 24C8 1 0" & vbLf &
            "E2D9 24C9 1 0" & vbLf &
            "E2DA 24CA 1 0" & vbLf &
            "E2DB 24CB 1 0" & vbLf &
            "E2DC 24CC 1 0" & vbLf &
            "E2DD 24CD 1 0" & vbLf &
            "E2DE 24CE 1 0" & vbLf &
            "E2DF 24CF 1 0" & vbLf &
            "E2E0 24D0 1 0" & vbLf &
            "E2E1 24D1 1 0" & vbLf &
            "E2E2 24D2 1 0" & vbLf &
            "E2E3 24D3 1 0" & vbLf &
            "E2E4 24D4 1 0" & vbLf &
            "E2E5 24D5 1 0" & vbLf &
            "E2E6 24D6 1 0" & vbLf &
            "E2E7 24D7 1 0" & vbLf &
            "E2E8 24D8 1 0" & vbLf &
            "E2E9 24D9 1 0" & vbLf &
            "E2EA 24DA 1 0" & vbLf &
            "E2EB 24DB 1 0" & vbLf &
            "E2EC 24DC 1 0" & vbLf &
            "E2ED 24DD 1 0" & vbLf &
            "E2EE 24DE 1 0" & vbLf &
            "E2EF 24DF 1 0" & vbLf &
            "E2F0 24E0 1 0" & vbLf &
            "E2F1 24E1 1 0" & vbLf &
            "E2F2 24E2 1 0" & vbLf &
            "E2F3 24E3 1 0" & vbLf &
            "E2F4 24E4 1 0" & vbLf &
            "E2F5 24E5 1 0" & vbLf &
            "E2F6 24E6 1 0" & vbLf &
            "E2F7 24E7 1 0" & vbLf,
            "E2F8 24E8 1 0" & vbLf &
            "E2F9 24E9 1 0" & vbLf &
            "E2FA 24EA 1 0" & vbLf &
            "E2FB 24EB 1 0" & vbLf &
            "E2FC 24EC 1 0" & vbLf &
            "E2FD 24ED 1 0" & vbLf &
            "E2FE 24EE 1 0" & vbLf &
            "E341 24EF 1 0" & vbLf &
            "E342 24F0 1 0" & vbLf &
            "E343 24F1 1 0" & vbLf &
            "E344 24F2 1 0" & vbLf &
            "E345 24F3 1 0" & vbLf &
            "E346 24F4 1 0" & vbLf &
            "E347 24F5 1 0" & vbLf &
            "E348 24F6 1 0" & vbLf &
            "E349 24F7 1 0" & vbLf &
            "E34A 24F8 1 0" & vbLf &
            "E34B 24F9 1 0" & vbLf &
            "E34C 24FA 1 0" & vbLf &
            "E34D 24FB 1 0" & vbLf &
            "E34E 24FC 1 0" & vbLf &
            "E34F 24FD 1 0" & vbLf &
            "E350 24FE 1 0" & vbLf &
            "E352 2504 1 0" & vbLf &
            "E353 2505 1 0" & vbLf &
            "E354 2506 1 0" & vbLf &
            "E355 2507 1 0" & vbLf &
            "E356 2508 1 0" & vbLf &
            "E357 2509 1 0" & vbLf &
            "E358 250A 1 0" & vbLf &
            "E359 250B 1 0" & vbLf &
            "E35A 250D 1 0" & vbLf &
            "E35B 250E 1 0" & vbLf &
            "E35C 2511 1 0" & vbLf &
            "E35D 2512 1 0" & vbLf &
            "E35E 2515 1 0" & vbLf &
            "E35F 2516 1 0" & vbLf &
            "E360 2519 1 0" & vbLf &
            "E361 251A 1 0" & vbLf &
            "E362 251E 1 0" & vbLf &
            "E363 251F 1 0" & vbLf &
            "E364 2521 1 0" & vbLf &
            "E365 2522 1 0" & vbLf &
            "E366 2526 1 0" & vbLf &
            "E367 2527 1 0" & vbLf &
            "E368 2529 1 0" & vbLf &
            "E369 252A 1 0" & vbLf &
            "E36A 252D 1 0" & vbLf &
            "E36B 252E 1 0" & vbLf &
            "E36C 2531 1 0" & vbLf &
            "E36D 2532 1 0" & vbLf &
            "E36E 2535 1 0" & vbLf &
            "E36F 2536 1 0" & vbLf &
            "E370 2539 1 0" & vbLf &
            "E371 253A 1 0" & vbLf &
            "E372 253D 1 0" & vbLf &
            "E373 253E 1 0" & vbLf &
            "E374 2540 1 0" & vbLf &
            "E375 2541 1 0" & vbLf &
            "E376 2543 1 0" & vbLf &
            "E377 2544 1 0" & vbLf &
            "E378 2545 1 0" & vbLf &
            "E379 2546 1 0" & vbLf &
            "E37A 2547 1 0" & vbLf &
            "E37B 2548 1 0" & vbLf &
            "E37C 2549 1 0" & vbLf &
            "E37D 254A 1 0" & vbLf &
            "E37E 254C 1 0" & vbLf &
            "E37F 254D 1 0" & vbLf &
            "E380 254E 1 0" & vbLf &
            "E381 254F 1 0" & vbLf &
            "E382 2550 1 0" & vbLf &
            "E383 2551 1 0" & vbLf &
            "E384 2552 1 0" & vbLf &
            "E385 2553 1 0" & vbLf &
            "E386 2554 1 0" & vbLf &
            "E387 2555 1 0" & vbLf &
            "E388 2556 1 0" & vbLf &
            "E389 2557 1 0" & vbLf &
            "E38A 2558 1 0" & vbLf &
            "E38B 2559 1 0" & vbLf &
            "E38C 255A 1 0" & vbLf &
            "E38D 255B 1 0" & vbLf &
            "E38E 255C 1 0" & vbLf &
            "E38F 255D 1 0" & vbLf &
            "E390 255E 1 0" & vbLf &
            "E391 255F 1 0" & vbLf &
            "E392 2560 1 0" & vbLf &
            "E393 2561 1 0" & vbLf &
            "E394 2562 1 0" & vbLf &
            "E395 2563 1 0" & vbLf &
            "E396 2564 1 0" & vbLf &
            "E397 2565 1 0" & vbLf &
            "E398 2566 1 0" & vbLf &
            "E399 2567 1 0" & vbLf &
            "E39A 2568 1 0" & vbLf &
            "E39B 2569 1 0" & vbLf &
            "E39C 256A 1 0" & vbLf &
            "E39D 256B 1 0" & vbLf &
            "E39E 256C 1 0" & vbLf &
            "E39F 256D 1 0" & vbLf &
            "E3A0 256E 1 0" & vbLf &
            "E3A1 256F 1 0" & vbLf &
            "E3A2 2570 1 0" & vbLf &
            "E3A3 2571 1 0" & vbLf &
            "E3A4 2572 1 0" & vbLf &
            "E3A5 2573 1 0" & vbLf &
            "E3A6 2574 1 0" & vbLf &
            "E3A7 2575 1 0" & vbLf &
            "E3A8 2576 1 0" & vbLf &
            "E3A9 2577 1 0" & vbLf &
            "E3AA 2578 1 0" & vbLf &
            "E3AB 2579 1 0" & vbLf &
            "E3AC 257A 1 0" & vbLf &
            "E3AD 257B 1 0" & vbLf &
            "E3AE 257C 1 0" & vbLf &
            "E3AF 257D 1 0" & vbLf &
            "E3B0 257E 1 0" & vbLf &
            "E3B1 257F 1 0" & vbLf &
            "E3B2 2580 1 0" & vbLf &
            "E3B3 2581 1 0" & vbLf &
            "E3B4 2582 1 0" & vbLf &
            "E3B5 2583 1 0" & vbLf &
            "E3B6 2584 1 0" & vbLf &
            "E3B7 2585 1 0" & vbLf &
            "E3B8 2586 1 0" & vbLf &
            "E3B9 2587 1 0" & vbLf &
            "E3BA 2588 1 0" & vbLf &
            "E3BB 2589 1 0" & vbLf &
            "E3BC 258A 1 0" & vbLf &
            "E3BD 258B 1 0" & vbLf &
            "E3BE 258C 1 0" & vbLf &
            "E3BF 258D 1 0" & vbLf &
            "E3C0 258E 1 0" & vbLf &
            "E3C1 258F 1 0" & vbLf &
            "E3C2 2590 1 0" & vbLf &
            "E3C3 2591 1 0" & vbLf &
            "E3C4 2592 1 0" & vbLf &
            "E3C5 2593 1 0" & vbLf &
            "E3C6 2594 1 0" & vbLf &
            "E3C7 2595 1 0" & vbLf &
            "E3D2 25A2 1 0" & vbLf &
            "E3D3 25A3 1 0" & vbLf &
            "E3D4 25A4 1 0" & vbLf &
            "E3D5 25A5 1 0" & vbLf &
            "E3D6 25A6 1 0" & vbLf &
            "E3D7 25A7 1 0" & vbLf &
            "E3D8 25A8 1 0" & vbLf &
            "E3D9 25A9 1 0" & vbLf &
            "E3DA 25AA 1 0" & vbLf &
            "E3DB 25AB 1 0" & vbLf &
            "E3DC 25AC 1 0" & vbLf &
            "E3DD 25AD 1 0" & vbLf &
            "E3DE 25AE 1 0" & vbLf &
            "E3DF 25AF 1 0" & vbLf &
            "E3E0 25B0 1 0" & vbLf &
            "E3E1 25B1 1 0" & vbLf &
            "E3E2 25B4 1 0" & vbLf &
            "E3E3 25B5 1 0" & vbLf &
            "E3E4 25B6 1 0" & vbLf &
            "E3E5 25B7 1 0" & vbLf &
            "E3E6 25B8 1 0" & vbLf &
            "E3E7 25B9 1 0" & vbLf &
            "E3E8 25BA 1 0" & vbLf &
            "E3E9 25BB 1 0" & vbLf &
            "E3EA 25BE 1 0" & vbLf &
            "E3EB 25BF 1 0" & vbLf &
            "E3EC 25C0 1 0" & vbLf &
            "E3ED 25C1 1 0" & vbLf &
            "E3EE 25C2 1 0" & vbLf &
            "E3EF 25C3 1 0" & vbLf &
            "E3F0 25C4 1 0" & vbLf &
            "E3F1 25C5 1 0" & vbLf &
            "E3F2 25C8 1 0" & vbLf &
            "E3F3 25C9 1 0" & vbLf &
            "E3F4 25CA 1 0" & vbLf &
            "E3F5 25CC 1 0" & vbLf &
            "E3F6 25CD 1 0" & vbLf &
            "E3F7 25D0 1 0" & vbLf &
            "E3F8 25D1 1 0" & vbLf &
            "E3F9 25D2 1 0" & vbLf &
            "E3FA 25D3 1 0" & vbLf &
            "E3FB 25D4 1 0" & vbLf &
            "E3FC 25D5 1 0" & vbLf &
            "E3FD 25D6 1 0" & vbLf &
            "E3FE 25D7 1 0" & vbLf &
            "E441 25D8 1 0" & vbLf &
            "E442 25D9 1 0" & vbLf &
            "E443 25DA 1 0" & vbLf &
            "E444 25DB 1 0" & vbLf &
            "E445 25DC 1 0" & vbLf &
            "E446 25DD 1 0" & vbLf &
            "E447 25DE 1 0" & vbLf &
            "E448 25DF 1 0" & vbLf &
            "E449 25E0 1 0" & vbLf &
            "E44A 25E1 1 0" & vbLf &
            "E44B 25E2 1 0" & vbLf &
            "E44C 25E3 1 0" & vbLf &
            "E44D 25E4 1 0" & vbLf &
            "E44E 25E5 1 0" & vbLf &
            "E44F 25E6 1 0" & vbLf &
            "E450 25E7 1 0" & vbLf &
            "E451 25E8 1 0" & vbLf &
            "E452 25E9 1 0" & vbLf &
            "E453 25EA 1 0" & vbLf &
            "E454 25EB 1 0" & vbLf &
            "E455 25EC 1 0" & vbLf &
            "E456 25ED 1 0" & vbLf &
            "E457 25EE 1 0" & vbLf &
            "E468 2600 1 0" & vbLf &
            "E469 2601 1 0" & vbLf &
            "E46A 2602 1 0" & vbLf &
            "E46B 2603 1 0" & vbLf &
            "E46C 2604 1 0" & vbLf &
            "E46D 2607 1 0" & vbLf,
            "E46E 2608 1 0" & vbLf &
            "E46F 2609 1 0" & vbLf &
            "E470 260A 1 0" & vbLf &
            "E471 260B 1 0" & vbLf &
            "E472 260C 1 0" & vbLf &
            "E473 260D 1 0" & vbLf &
            "E474 260E 1 0" & vbLf &
            "E475 260F 1 0" & vbLf &
            "E476 2610 1 0" & vbLf &
            "E477 2611 1 0" & vbLf &
            "E478 2612 1 0" & vbLf &
            "E479 2613 1 0" & vbLf &
            "E47A 261A 1 0" & vbLf &
            "E47B 261B 1 0" & vbLf &
            "E47C 261C 1 0" & vbLf &
            "E47D 261D 1 0" & vbLf &
            "E47E 261E 1 0" & vbLf &
            "E47F 261F 1 0" & vbLf &
            "E480 2620 1 0" & vbLf &
            "E481 2621 1 0" & vbLf &
            "E482 2622 1 0" & vbLf &
            "E483 2623 1 0" & vbLf &
            "E484 2624 1 0" & vbLf &
            "E485 2625 1 0" & vbLf &
            "E486 2626 1 0" & vbLf &
            "E487 2627 1 0" & vbLf &
            "E488 2628 1 0" & vbLf &
            "E489 2629 1 0" & vbLf &
            "E48A 262A 1 0" & vbLf &
            "E48B 262B 1 0" & vbLf &
            "E48C 262C 1 0" & vbLf &
            "E48D 262D 1 0" & vbLf &
            "E48E 262E 1 0" & vbLf &
            "E48F 262F 1 0" & vbLf &
            "E490 2630 1 0" & vbLf &
            "E491 2631 1 0" & vbLf &
            "E492 2632 1 0" & vbLf &
            "E493 2633 1 0" & vbLf &
            "E494 2634 1 0" & vbLf &
            "E495 2635 1 0" & vbLf &
            "E496 2636 1 0" & vbLf &
            "E497 2637 1 0" & vbLf &
            "E498 2638 1 0" & vbLf &
            "E499 2639 1 0" & vbLf &
            "E49A 263A 1 0" & vbLf &
            "E49B 263B 1 0" & vbLf &
            "E49C 263C 1 0" & vbLf &
            "E49D 263D 1 0" & vbLf &
            "E49E 263E 1 0" & vbLf &
            "E49F 263F 1 0" & vbLf &
            "E4A0 2641 1 0" & vbLf &
            "E4A1 2643 1 0" & vbLf &
            "E4A2 2644 1 0" & vbLf &
            "E4A3 2645 1 0" & vbLf &
            "E4A4 2646 1 0" & vbLf &
            "E4A5 2647 1 0" & vbLf &
            "E4A6 2648 1 0" & vbLf &
            "E4A7 2649 1 0" & vbLf &
            "E4A8 264A 1 0" & vbLf &
            "E4A9 264B 1 0" & vbLf &
            "E4AA 264C 1 0" & vbLf &
            "E4AB 264D 1 0" & vbLf &
            "E4AC 264E 1 0" & vbLf &
            "E4AD 264F 1 0" & vbLf &
            "E4AE 2650 1 0" & vbLf &
            "E4AF 2651 1 0" & vbLf &
            "E4B0 2652 1 0" & vbLf &
            "E4B1 2653 1 0" & vbLf &
            "E4B2 2654 1 0" & vbLf &
            "E4B3 2655 1 0" & vbLf &
            "E4B4 2656 1 0" & vbLf &
            "E4B5 2657 1 0" & vbLf &
            "E4B6 2658 1 0" & vbLf &
            "E4B7 2659 1 0" & vbLf &
            "E4B8 265A 1 0" & vbLf &
            "E4B9 265B 1 0" & vbLf &
            "E4BA 265C 1 0" & vbLf &
            "E4BB 265D 1 0" & vbLf &
            "E4BC 265E 1 0" & vbLf &
            "E4BD 265F 1 0" & vbLf &
            "E4BE 2660 1 0" & vbLf &
            "E4BF 2661 1 0" & vbLf &
            "E4C0 2662 1 0" & vbLf &
            "E4C1 2663 1 0" & vbLf &
            "E4C2 2664 1 0" & vbLf &
            "E4C3 2665 1 0" & vbLf &
            "E4C4 2666 1 0" & vbLf &
            "E4C5 2667 1 0" & vbLf &
            "E4C6 2668 1 0" & vbLf &
            "E4C7 2669 1 0" & vbLf &
            "E4C8 266B 1 0" & vbLf &
            "E4C9 266C 1 0" & vbLf &
            "E4CA 266E 1 0" & vbLf &
            "E4CB 2616 1 0" & vbLf &
            "E4CC 2617 1 0" & vbLf &
            "E5A3 2701 1 0" & vbLf &
            "E5A4 2702 1 0" & vbLf &
            "E5A5 2703 1 0" & vbLf &
            "E5A6 2704 1 0" & vbLf &
            "E5A7 2706 1 0" & vbLf &
            "E5A8 2707 1 0" & vbLf &
            "E5A9 2708 1 0" & vbLf &
            "E5AA 2709 1 0" & vbLf &
            "E5AB 270C 1 0" & vbLf &
            "E5AC 270D 1 0" & vbLf &
            "E5AD 270E 1 0" & vbLf &
            "E5AE 270F 1 0" & vbLf &
            "E5AF 2710 1 0" & vbLf &
            "E5B0 2711 1 0" & vbLf &
            "E5B1 2712 1 0" & vbLf &
            "E5B2 2713 1 0" & vbLf &
            "E5B3 2714 1 0" & vbLf &
            "E5B4 2715 1 0" & vbLf &
            "E5B5 2716 1 0" & vbLf &
            "E5B6 2717 1 0" & vbLf &
            "E5B7 2718 1 0" & vbLf &
            "E5B8 2719 1 0" & vbLf &
            "E5B9 271A 1 0" & vbLf &
            "E5BA 271B 1 0" & vbLf &
            "E5BB 271C 1 0" & vbLf &
            "E5BC 271D 1 0" & vbLf &
            "E5BD 271E 1 0" & vbLf &
            "E5BE 271F 1 0" & vbLf &
            "E5BF 2720 1 0" & vbLf &
            "E5C0 2721 1 0" & vbLf &
            "E5C1 2722 1 0" & vbLf &
            "E5C2 2723 1 0" & vbLf &
            "E5C3 2724 1 0" & vbLf &
            "E5C4 2725 1 0" & vbLf &
            "E5C5 2726 1 0" & vbLf &
            "E5C6 2727 1 0" & vbLf &
            "E5C7 2729 1 0" & vbLf &
            "E5C8 272A 1 0" & vbLf &
            "E5C9 272B 1 0" & vbLf &
            "E5CA 272C 1 0" & vbLf &
            "E5CB 272D 1 0" & vbLf &
            "E5CC 272E 1 0" & vbLf &
            "E5CD 272F 1 0" & vbLf &
            "E5CE 2730 1 0" & vbLf &
            "E5CF 2731 1 0" & vbLf &
            "E5D0 2732 1 0" & vbLf &
            "E5D1 2733 1 0" & vbLf &
            "E5D2 2734 1 0" & vbLf &
            "E5D3 2735 1 0" & vbLf &
            "E5D4 2736 1 0" & vbLf &
            "E5D5 2737 1 0" & vbLf &
            "E5D6 2738 1 0" & vbLf &
            "E5D7 2739 1 0" & vbLf &
            "E5D8 273A 1 0" & vbLf &
            "E5D9 273B 1 0" & vbLf &
            "E5DA 273C 1 0" & vbLf &
            "E5DB 273D 1 0" & vbLf &
            "E5DC 273E 1 0" & vbLf &
            "E5DD 273F 1 0" & vbLf &
            "E5DE 2740 1 0" & vbLf &
            "E5DF 2741 1 0" & vbLf &
            "E5E0 2742 1 0" & vbLf &
            "E5E1 2743 1 0" & vbLf &
            "E5E2 2744 1 0" & vbLf &
            "E5E3 2745 1 0" & vbLf &
            "E5E4 2746 1 0" & vbLf &
            "E5E5 2747 1 0" & vbLf &
            "E5E6 2748 1 0" & vbLf &
            "E5E7 2749 1 0" & vbLf &
            "E5E8 274A 1 0" & vbLf &
            "E5E9 274B 1 0" & vbLf &
            "E5EA 274D 1 0" & vbLf &
            "E5EB 274F 1 0" & vbLf &
            "E5EC 2750 1 0" & vbLf &
            "E5ED 2751 1 0" & vbLf &
            "E5EE 2752 1 0" & vbLf &
            "E5EF 2756 1 0" & vbLf &
            "E5F0 2758 1 0" & vbLf &
            "E5F1 2759 1 0" & vbLf &
            "E5F2 275A 1 0" & vbLf &
            "E5F3 275B 1 0" & vbLf &
            "E5F4 275C 1 0" & vbLf &
            "E5F5 275D 1 0" & vbLf &
            "E5F6 275E 1 0" & vbLf &
            "E5F7 2761 1 0" & vbLf &
            "E5F8 2762 1 0" & vbLf &
            "E5F9 2763 1 0" & vbLf &
            "E5FA 2764 1 0" & vbLf &
            "E5FB 2765 1 0" & vbLf &
            "E5FC 2766 1 0" & vbLf &
            "E5FD 2767 1 0" & vbLf &
            "E5FE 2776 1 0" & vbLf &
            "E641 2777 1 0" & vbLf &
            "E642 2778 1 0" & vbLf &
            "E643 2779 1 0" & vbLf &
            "E644 277A 1 0" & vbLf &
            "E645 277B 1 0" & vbLf &
            "E646 277C 1 0" & vbLf &
            "E647 277D 1 0" & vbLf &
            "E648 277E 1 0" & vbLf &
            "E649 277F 1 0" & vbLf &
            "E64A 2780 1 0" & vbLf &
            "E64B 2781 1 0" & vbLf &
            "E64C 2782 1 0" & vbLf &
            "E64D 2783 1 0" & vbLf &
            "E64E 2784 1 0" & vbLf &
            "E64F 2785 1 0" & vbLf &
            "E650 2786 1 0" & vbLf &
            "E651 2787 1 0" & vbLf &
            "E652 2788 1 0" & vbLf &
            "E653 2789 1 0" & vbLf &
            "E654 278A 1 0" & vbLf &
            "E655 278B 1 0" & vbLf &
            "E656 278C 1 0" & vbLf &
            "E657 278D 1 0" & vbLf &
            "E658 278E 1 0" & vbLf &
            "E659 278F 1 0" & vbLf &
            "E65A 2790 1 0" & vbLf &
            "E65B 2791 1 0" & vbLf &
            "E65C 2792 1 0" & vbLf,
            "E65D 2793 1 0" & vbLf &
            "E65E 2794 1 0" & vbLf &
            "E65F 2798 1 0" & vbLf &
            "E660 2799 1 0" & vbLf &
            "E661 279A 1 0" & vbLf &
            "E662 279B 1 0" & vbLf &
            "E663 279C 1 0" & vbLf &
            "E664 279D 1 0" & vbLf &
            "E665 279E 1 0" & vbLf &
            "E666 279F 1 0" & vbLf &
            "E667 27A0 1 0" & vbLf &
            "E668 27A1 1 0" & vbLf &
            "E669 27A2 1 0" & vbLf &
            "E66A 27A3 1 0" & vbLf &
            "E66B 27A4 1 0" & vbLf &
            "E66C 27A5 1 0" & vbLf &
            "E66D 27A6 1 0" & vbLf &
            "E66E 27A7 1 0" & vbLf &
            "E66F 27A8 1 0" & vbLf &
            "E670 27A9 1 0" & vbLf &
            "E671 27AA 1 0" & vbLf &
            "E672 27AB 1 0" & vbLf &
            "E673 27AC 1 0" & vbLf &
            "E674 27AD 1 0" & vbLf &
            "E675 27AE 1 0" & vbLf &
            "E676 27AF 1 0" & vbLf &
            "E677 27B1 1 0" & vbLf &
            "E678 27B2 1 0" & vbLf &
            "E679 27B3 1 0" & vbLf &
            "E67A 27B4 1 0" & vbLf &
            "E67B 27B5 1 0" & vbLf &
            "E67C 27B6 1 0" & vbLf &
            "E67D 27B7 1 0" & vbLf &
            "E67E 27B8 1 0" & vbLf &
            "E67F 27B9 1 0" & vbLf &
            "E680 27BA 1 0" & vbLf &
            "E681 27BB 1 0" & vbLf &
            "E682 27BC 1 0" & vbLf &
            "E683 27BD 1 0" & vbLf &
            "E684 27BE 1 0" & vbLf &
            "E6A5 3004 1 0" & vbLf &
            "E6A6 3016 1 0" & vbLf &
            "E6A7 3017 1 0" & vbLf &
            "E6A8 3018 1 0" & vbLf &
            "E6A9 3019 1 0" & vbLf &
            "E6AA 301A 1 0" & vbLf &
            "E6AB 301B 1 0" & vbLf &
            "E6AC 301D 1 0" & vbLf &
            "E6AD 301E 1 0" & vbLf &
            "E6AE 301F 1 0" & vbLf &
            "E6AF 3020 1 0" & vbLf &
            "E6B0 3030 1 0" & vbLf &
            "E6B1 3031 1 0" & vbLf &
            "E6B2 3032 1 0" & vbLf &
            "E6B3 3033 1 0" & vbLf &
            "E6B4 3034 1 0" & vbLf &
            "E6B5 3035 1 0" & vbLf &
            "E6B6 3036 1 0" & vbLf &
            "E6B7 3037 1 0" & vbLf &
            "E6B8 303B 1 0" & vbLf &
            "E6B9 303C 1 0" & vbLf &
            "E6BA 303D 1 0" & vbLf &
            "E6CF 3094 1 0" & vbLf &
            "E6D0 3095 1 0" & vbLf &
            "E6D1 3096 1 0" & vbLf &
            "E6D2 309F 1 0" & vbLf &
            "E6D8 30F7 1 0" & vbLf &
            "E6D9 30F8 1 0" & vbLf &
            "E6DA 30F9 1 0" & vbLf &
            "E6DB 30FA 1 0" & vbLf &
            "E6DC 30A0 1 0" & vbLf &
            "E6DD 30FF 1 0" & vbLf &
            "E6DE 3220 1 0" & vbLf &
            "E6DF 3221 1 0" & vbLf &
            "E6E0 3222 1 0" & vbLf &
            "E6E1 3223 1 0" & vbLf &
            "E6E2 3224 1 0" & vbLf &
            "E6E3 3225 1 0" & vbLf &
            "E6E4 3226 1 0" & vbLf &
            "E6E5 3227 1 0" & vbLf &
            "E6E6 3228 1 0" & vbLf &
            "E6E7 3229 1 0" & vbLf &
            "E6E8 322A 1 0" & vbLf &
            "E6E9 322B 1 0" & vbLf &
            "E6EA 322C 1 0" & vbLf &
            "E6EB 322D 1 0" & vbLf &
            "E6EC 322E 1 0" & vbLf &
            "E6ED 322F 1 0" & vbLf &
            "E6EE 3230 1 0" & vbLf &
            "E6EF 3232 1 0" & vbLf &
            "E6F0 3233 1 0" & vbLf &
            "E6F1 3234 1 0" & vbLf &
            "E6F2 3235 1 0" & vbLf &
            "E6F3 3236 1 0" & vbLf &
            "E6F4 3237 1 0" & vbLf &
            "E6F5 3238 1 0" & vbLf &
            "E6F6 3239 1 0" & vbLf &
            "E6F7 323A 1 0" & vbLf &
            "E6F8 323B 1 0" & vbLf &
            "E6F9 323C 1 0" & vbLf &
            "E6FA 323D 1 0" & vbLf &
            "E6FB 323E 1 0" & vbLf &
            "E6FC 323F 1 0" & vbLf &
            "E6FD 3240 1 0" & vbLf &
            "E6FE 3241 1 0" & vbLf &
            "E741 3242 1 0" & vbLf &
            "E742 3243 1 0" & vbLf &
            "E743 3280 1 0" & vbLf &
            "E744 3281 1 0" & vbLf &
            "E745 3282 1 0" & vbLf &
            "E746 3283 1 0" & vbLf &
            "E747 3284 1 0" & vbLf &
            "E748 3285 1 0" & vbLf &
            "E749 3286 1 0" & vbLf &
            "E74A 3287 1 0" & vbLf &
            "E74B 3288 1 0" & vbLf &
            "E74C 3289 1 0" & vbLf &
            "E74D 328A 1 0" & vbLf &
            "E74E 328B 1 0" & vbLf &
            "E74F 328C 1 0" & vbLf &
            "E750 328D 1 0" & vbLf &
            "E751 328E 1 0" & vbLf &
            "E752 328F 1 0" & vbLf &
            "E753 3290 1 0" & vbLf &
            "E754 3291 1 0" & vbLf &
            "E755 3292 1 0" & vbLf &
            "E756 3293 1 0" & vbLf &
            "E757 3294 1 0" & vbLf &
            "E758 3295 1 0" & vbLf &
            "E759 3296 1 0" & vbLf &
            "E75A 3297 1 0" & vbLf &
            "E75B 3298 1 0" & vbLf &
            "E75C 3299 1 0" & vbLf &
            "E75D 329A 1 0" & vbLf &
            "E75E 329B 1 0" & vbLf &
            "E75F 329C 1 0" & vbLf &
            "E760 329D 1 0" & vbLf &
            "E761 329E 1 0" & vbLf &
            "E762 329F 1 0" & vbLf &
            "E763 32A0 1 0" & vbLf &
            "E764 32A1 1 0" & vbLf &
            "E765 32A2 1 0" & vbLf &
            "E766 32A3 1 0" & vbLf &
            "E767 32A4 1 0" & vbLf &
            "E768 32A5 1 0" & vbLf &
            "E769 32A6 1 0" & vbLf &
            "E76A 32A7 1 0" & vbLf &
            "E76B 32A8 1 0" & vbLf &
            "E76C 32A9 1 0" & vbLf &
            "E76D 32AA 1 0" & vbLf &
            "E76E 32AB 1 0" & vbLf &
            "E76F 32AC 1 0" & vbLf &
            "E770 32AD 1 0" & vbLf &
            "E771 32AE 1 0" & vbLf &
            "E772 32AF 1 0" & vbLf &
            "E773 32B0 1 0" & vbLf &
            "E774 32C0 1 0" & vbLf &
            "E775 32C1 1 0" & vbLf &
            "E776 32C2 1 0" & vbLf &
            "E777 32C3 1 0" & vbLf &
            "E778 32C4 1 0" & vbLf &
            "E779 32C5 1 0" & vbLf &
            "E77A 32C6 1 0" & vbLf &
            "E77B 32C7 1 0" & vbLf &
            "E77C 32C8 1 0" & vbLf &
            "E77D 32C9 1 0" & vbLf &
            "E77E 32CA 1 0" & vbLf &
            "E77F 32CB 1 0" & vbLf &
            "E780 32D0 1 0" & vbLf &
            "E781 32D1 1 0" & vbLf &
            "E782 32D2 1 0" & vbLf &
            "E783 32D3 1 0" & vbLf &
            "E784 32D4 1 0" & vbLf &
            "E785 32D5 1 0" & vbLf &
            "E786 32D6 1 0" & vbLf &
            "E787 32D7 1 0" & vbLf &
            "E788 32D8 1 0" & vbLf &
            "E789 32D9 1 0" & vbLf &
            "E78A 32DA 1 0" & vbLf &
            "E78B 32DB 1 0" & vbLf &
            "E78C 32DC 1 0" & vbLf &
            "E78D 32DD 1 0" & vbLf &
            "E78E 32DE 1 0" & vbLf &
            "E78F 32DF 1 0" & vbLf &
            "E790 32E0 1 0" & vbLf &
            "E791 32E1 1 0" & vbLf &
            "E792 32E2 1 0" & vbLf &
            "E793 32E3 1 0" & vbLf &
            "E794 32E4 1 0" & vbLf &
            "E795 32E5 1 0" & vbLf &
            "E796 32E6 1 0" & vbLf &
            "E797 32E7 1 0" & vbLf &
            "E798 32E8 1 0" & vbLf &
            "E799 32E9 1 0" & vbLf &
            "E79A 32EA 1 0" & vbLf &
            "E79B 32EB 1 0" & vbLf &
            "E79C 32EC 1 0" & vbLf &
            "E79D 32ED 1 0" & vbLf &
            "E79E 32EE 1 0" & vbLf &
            "E79F 32EF 1 0" & vbLf &
            "E7A0 32F0 1 0" & vbLf &
            "E7A1 32F1 1 0" & vbLf &
            "E7A2 32F2 1 0" & vbLf &
            "E7A3 32F3 1 0" & vbLf &
            "E7A4 32F4 1 0" & vbLf &
            "E7A5 32F5 1 0" & vbLf &
            "E7A6 32F6 1 0" & vbLf &
            "E7A7 32F7 1 0" & vbLf &
            "E7A8 32F8 1 0" & vbLf &
            "E7A9 32F9 1 0" & vbLf &
            "E7AA 32FA 1 0" & vbLf &
            "E7AB 32FB 1 0" & vbLf &
            "E7AC 32FC 1 0" & vbLf &
            "E7AD 32FD 1 0" & vbLf &
            "E7AE 32FE 1 0" & vbLf,
            "E7AF 3251 1 0" & vbLf &
            "E7B0 3252 1 0" & vbLf &
            "E7B1 3253 1 0" & vbLf &
            "E7B2 3254 1 0" & vbLf &
            "E7B3 3255 1 0" & vbLf &
            "E7B4 3256 1 0" & vbLf &
            "E7B5 3257 1 0" & vbLf &
            "E7B6 3258 1 0" & vbLf &
            "E7B7 3259 1 0" & vbLf &
            "E7B8 325A 1 0" & vbLf &
            "E7B9 325B 1 0" & vbLf &
            "E7BA 325C 1 0" & vbLf &
            "E7BB 325D 1 0" & vbLf &
            "E7BC 325E 1 0" & vbLf &
            "E7BD 325F 1 0" & vbLf &
            "E7BE 32B1 1 0" & vbLf &
            "E7BF 32B2 1 0" & vbLf &
            "E7C0 32B3 1 0" & vbLf &
            "E7C1 32B4 1 0" & vbLf &
            "E7C2 32B5 1 0" & vbLf &
            "E7C3 32B6 1 0" & vbLf &
            "E7C4 32B7 1 0" & vbLf &
            "E7C5 32B8 1 0" & vbLf &
            "E7C6 32B9 1 0" & vbLf &
            "E7C7 32BA 1 0" & vbLf &
            "E7C8 32BB 1 0" & vbLf &
            "E7C9 32BC 1 0" & vbLf &
            "E7CA 32BD 1 0" & vbLf &
            "E7CB 32BE 1 0" & vbLf &
            "E7CC 32BF 1 0" & vbLf &
            "E861 3300 1 0" & vbLf &
            "E862 3301 1 0" & vbLf &
            "E863 3302 1 0" & vbLf &
            "E864 3303 1 0" & vbLf &
            "E865 3304 1 0" & vbLf &
            "E866 3305 1 0" & vbLf &
            "E867 3306 1 0" & vbLf &
            "E868 3307 1 0" & vbLf &
            "E869 3308 1 0" & vbLf &
            "E86A 3309 1 0" & vbLf &
            "E86B 330A 1 0" & vbLf &
            "E86C 330B 1 0" & vbLf &
            "E86D 330C 1 0" & vbLf &
            "E86E 330D 1 0" & vbLf &
            "E86F 330E 1 0" & vbLf &
            "E870 330F 1 0" & vbLf &
            "E871 3310 1 0" & vbLf &
            "E872 3311 1 0" & vbLf &
            "E873 3312 1 0" & vbLf &
            "E874 3313 1 0" & vbLf &
            "E875 3314 1 0" & vbLf &
            "E876 3315 1 0" & vbLf &
            "E877 3316 1 0" & vbLf &
            "E878 3317 1 0" & vbLf &
            "E879 3318 1 0" & vbLf &
            "E87A 3319 1 0" & vbLf &
            "E87B 331A 1 0" & vbLf &
            "E87C 331B 1 0" & vbLf &
            "E87D 331C 1 0" & vbLf &
            "E87E 331D 1 0" & vbLf &
            "E87F 331E 1 0" & vbLf &
            "E880 331F 1 0" & vbLf &
            "E881 3320 1 0" & vbLf &
            "E882 3321 1 0" & vbLf &
            "E883 3322 1 0" & vbLf &
            "E884 3323 1 0" & vbLf &
            "E885 3324 1 0" & vbLf &
            "E886 3325 1 0" & vbLf &
            "E887 3326 1 0" & vbLf &
            "E888 3327 1 0" & vbLf &
            "E889 3328 1 0" & vbLf &
            "E88A 3329 1 0" & vbLf &
            "E88B 332A 1 0" & vbLf &
            "E88C 332B 1 0" & vbLf &
            "E88D 332C 1 0" & vbLf &
            "E88E 332D 1 0" & vbLf &
            "E88F 332E 1 0" & vbLf &
            "E890 332F 1 0" & vbLf &
            "E891 3330 1 0" & vbLf &
            "E892 3331 1 0" & vbLf &
            "E893 3332 1 0" & vbLf &
            "E894 3333 1 0" & vbLf &
            "E895 3334 1 0" & vbLf &
            "E896 3335 1 0" & vbLf &
            "E897 3336 1 0" & vbLf &
            "E898 3337 1 0" & vbLf &
            "E899 3338 1 0" & vbLf &
            "E89A 3339 1 0" & vbLf &
            "E89B 333A 1 0" & vbLf &
            "E89C 333B 1 0" & vbLf &
            "E89D 333C 1 0" & vbLf &
            "E89E 333D 1 0" & vbLf &
            "E89F 333E 1 0" & vbLf &
            "E8A0 333F 1 0" & vbLf &
            "E8A1 3340 1 0" & vbLf &
            "E8A2 3341 1 0" & vbLf &
            "E8A3 3342 1 0" & vbLf &
            "E8A4 3343 1 0" & vbLf &
            "E8A5 3344 1 0" & vbLf &
            "E8A6 3345 1 0" & vbLf &
            "E8A7 3346 1 0" & vbLf &
            "E8A8 3347 1 0" & vbLf &
            "E8A9 3348 1 0" & vbLf &
            "E8AA 3349 1 0" & vbLf &
            "E8AB 334A 1 0" & vbLf &
            "E8AC 334B 1 0" & vbLf &
            "E8AD 334C 1 0" & vbLf &
            "E8AE 334D 1 0" & vbLf &
            "E8AF 334E 1 0" & vbLf &
            "E8B0 334F 1 0" & vbLf &
            "E8B1 3350 1 0" & vbLf &
            "E8B2 3351 1 0" & vbLf &
            "E8B3 3352 1 0" & vbLf &
            "E8B4 3353 1 0" & vbLf &
            "E8B5 3354 1 0" & vbLf &
            "E8B6 3355 1 0" & vbLf &
            "E8B7 3356 1 0" & vbLf &
            "E8B8 3357 1 0" & vbLf &
            "E8B9 3358 1 0" & vbLf &
            "E8BA 3359 1 0" & vbLf &
            "E8BB 335A 1 0" & vbLf &
            "E8BC 335B 1 0" & vbLf &
            "E8BD 335C 1 0" & vbLf &
            "E8BE 335D 1 0" & vbLf &
            "E8BF 335E 1 0" & vbLf &
            "E8C0 335F 1 0" & vbLf &
            "E8C1 3360 1 0" & vbLf &
            "E8C2 3361 1 0" & vbLf &
            "E8C3 3362 1 0" & vbLf &
            "E8C4 3363 1 0" & vbLf &
            "E8C5 3364 1 0" & vbLf &
            "E8C6 3365 1 0" & vbLf &
            "E8C7 3366 1 0" & vbLf &
            "E8C8 3367 1 0" & vbLf &
            "E8C9 3368 1 0" & vbLf &
            "E8CA 3369 1 0" & vbLf &
            "E8CB 336A 1 0" & vbLf &
            "E8CC 336B 1 0" & vbLf &
            "E8CD 336C 1 0" & vbLf &
            "E8CE 336D 1 0" & vbLf &
            "E8CF 336E 1 0" & vbLf &
            "E8D0 336F 1 0" & vbLf &
            "E8D1 3370 1 0" & vbLf &
            "E8D2 3371 1 0" & vbLf &
            "E8D3 3372 1 0" & vbLf &
            "E8D4 3373 1 0" & vbLf &
            "E8D5 3374 1 0" & vbLf &
            "E8D6 3375 1 0" & vbLf &
            "E8D7 3376 1 0" & vbLf &
            "E8D8 337B 1 0" & vbLf &
            "E8D9 337C 1 0" & vbLf &
            "E8DA 337D 1 0" & vbLf &
            "E8DB 337E 1 0" & vbLf &
            "E8DC 337F 1 0" & vbLf &
            "E8DD 3380 1 0" & vbLf &
            "E8DE 3381 1 0" & vbLf &
            "E8DF 3382 1 0" & vbLf &
            "E8E0 3383 1 0" & vbLf &
            "E8E1 3384 1 0" & vbLf &
            "E8E2 3385 1 0" & vbLf &
            "E8E3 3386 1 0" & vbLf &
            "E8E4 3387 1 0" & vbLf &
            "E8E5 3388 1 0" & vbLf &
            "E8E6 3389 1 0" & vbLf &
            "E8E7 338A 1 0" & vbLf &
            "E8E8 338B 1 0" & vbLf &
            "E8E9 338C 1 0" & vbLf &
            "E8EA 338D 1 0" & vbLf &
            "E8EB 338E 1 0" & vbLf &
            "E8EC 338F 1 0" & vbLf &
            "E8ED 3390 1 0" & vbLf &
            "E8EE 3391 1 0" & vbLf &
            "E8EF 3392 1 0" & vbLf &
            "E8F0 3393 1 0" & vbLf &
            "E8F1 3394 1 0" & vbLf &
            "E8F2 3395 1 0" & vbLf &
            "E8F3 3396 1 0" & vbLf &
            "E8F4 3397 1 0" & vbLf &
            "E8F5 3398 1 0" & vbLf &
            "E8F6 3399 1 0" & vbLf &
            "E8F7 339A 1 0" & vbLf &
            "E8F8 339B 1 0" & vbLf &
            "E8F9 339C 1 0" & vbLf &
            "E8FA 339D 1 0" & vbLf &
            "E8FB 339E 1 0" & vbLf &
            "E8FC 339F 1 0" & vbLf &
            "E8FD 33A0 1 0" & vbLf &
            "E8FE 33A1 1 0" & vbLf &
            "E941 33A2 1 0" & vbLf &
            "E942 33A3 1 0" & vbLf &
            "E943 33A4 1 0" & vbLf &
            "E944 33A5 1 0" & vbLf &
            "E945 33A6 1 0" & vbLf &
            "E946 33A7 1 0" & vbLf &
            "E947 33A8 1 0" & vbLf &
            "E948 33A9 1 0" & vbLf &
            "E949 33AA 1 0" & vbLf &
            "E94A 33AB 1 0" & vbLf &
            "E94B 33AC 1 0" & vbLf &
            "E94C 33AD 1 0" & vbLf &
            "E94D 33AE 1 0" & vbLf &
            "E94E 33AF 1 0" & vbLf &
            "E94F 33B0 1 0" & vbLf &
            "E950 33B1 1 0" & vbLf &
            "E951 33B2 1 0" & vbLf &
            "E952 33B3 1 0" & vbLf &
            "E953 33B4 1 0" & vbLf &
            "E954 33B5 1 0" & vbLf &
            "E955 33B6 1 0" & vbLf &
            "E956 33B7 1 0" & vbLf &
            "E957 33B8 1 0" & vbLf &
            "E958 33B9 1 0" & vbLf &
            "E959 33BA 1 0" & vbLf &
            "E95A 33BB 1 0" & vbLf &
            "E95B 33BC 1 0" & vbLf,
            "E95C 33BD 1 0" & vbLf &
            "E95D 33BE 1 0" & vbLf &
            "E95E 33BF 1 0" & vbLf &
            "E95F 33C0 1 0" & vbLf &
            "E960 33C1 1 0" & vbLf &
            "E961 33C2 1 0" & vbLf &
            "E962 33C3 1 0" & vbLf &
            "E963 33C4 1 0" & vbLf &
            "E964 33C5 1 0" & vbLf &
            "E965 33C6 1 0" & vbLf &
            "E966 33C7 1 0" & vbLf &
            "E967 33C8 1 0" & vbLf &
            "E968 33C9 1 0" & vbLf &
            "E969 33CA 1 0" & vbLf &
            "E96A 33CB 1 0" & vbLf &
            "E96B 33CC 1 0" & vbLf &
            "E96C 33CD 1 0" & vbLf &
            "E96D 33CE 1 0" & vbLf &
            "E96E 33CF 1 0" & vbLf &
            "E96F 33D0 1 0" & vbLf &
            "E970 33D1 1 0" & vbLf &
            "E971 33D2 1 0" & vbLf &
            "E972 33D3 1 0" & vbLf &
            "E973 33D4 1 0" & vbLf &
            "E974 33D5 1 0" & vbLf &
            "E975 33D6 1 0" & vbLf &
            "E976 33D7 1 0" & vbLf &
            "E977 33D8 1 0" & vbLf &
            "E978 33D9 1 0" & vbLf &
            "E979 33DA 1 0" & vbLf &
            "E97A 33DB 1 0" & vbLf &
            "E97B 33DC 1 0" & vbLf &
            "E97C 33DD 1 0" & vbLf &
            "E97D 33E0 1 0" & vbLf &
            "E97E 33E1 1 0" & vbLf &
            "E97F 33E2 1 0" & vbLf &
            "E980 33E3 1 0" & vbLf &
            "E981 33E4 1 0" & vbLf &
            "E982 33E5 1 0" & vbLf &
            "E983 33E6 1 0" & vbLf &
            "E984 33E7 1 0" & vbLf &
            "E985 33E8 1 0" & vbLf &
            "E986 33E9 1 0" & vbLf &
            "E987 33EA 1 0" & vbLf &
            "E988 33EB 1 0" & vbLf &
            "E989 33EC 1 0" & vbLf &
            "E98A 33ED 1 0" & vbLf &
            "E98B 33EE 1 0" & vbLf &
            "E98C 33EF 1 0" & vbLf &
            "E98D 33F0 1 0" & vbLf &
            "E98E 33F1 1 0" & vbLf &
            "E98F 33F2 1 0" & vbLf &
            "E990 33F3 1 0" & vbLf &
            "E991 33F4 1 0" & vbLf &
            "E992 33F5 1 0" & vbLf &
            "E993 33F6 1 0" & vbLf &
            "E994 33F7 1 0" & vbLf &
            "E995 33F8 1 0" & vbLf &
            "E996 33F9 1 0" & vbLf &
            "E997 33FA 1 0" & vbLf &
            "E998 33FB 1 0" & vbLf &
            "E999 33FC 1 0" & vbLf &
            "E99A 33FD 1 0" & vbLf &
            "E99B 33FE 1 0" & vbLf &
            "E9A3 FB01 1 0" & vbLf &
            "E9A4 FB02 1 0" & vbLf &
            "E9F3 FF0D 1 0" & vbLf &
            "E9F4 FF5E 1 0" & vbLf &
            "E9F5 FFE4 1 0" & vbLf &
            "E9F7 FF5F 1 0" & vbLf &
            "E9F8 FF60 1 0" & vbLf &
            "EA51 0300 1 0" & vbLf &
            "EA52 0301 1 0" & vbLf &
            "EA53 0302 1 0" & vbLf &
            "EA54 0303 1 0" & vbLf &
            "EA55 0304 1 0" & vbLf &
            "EA57 0306 1 0" & vbLf &
            "EA59 0308 1 0" & vbLf &
            "EA5C 030B 1 0" & vbLf &
            "EA5D 030C 1 0" & vbLf &
            "EA60 030F 1 0" & vbLf &
            "EA69 0318 1 0" & vbLf &
            "EA6A 0319 1 0" & vbLf &
            "EA6B 031A 1 0" & vbLf &
            "EA6D 031C 1 0" & vbLf &
            "EA6E 031D 1 0" & vbLf &
            "EA6F 031E 1 0" & vbLf &
            "EA70 031F 1 0" & vbLf &
            "EA71 0320 1 0" & vbLf &
            "EA75 0324 1 0" & vbLf &
            "EA76 0325 1 0" & vbLf &
            "EA7A 0329 1 0" & vbLf &
            "EA7B 032A 1 0" & vbLf &
            "EA7D 032C 1 0" & vbLf &
            "EA80 032F 1 0" & vbLf &
            "EA81 0330 1 0" & vbLf &
            "EA85 0334 1 0" & vbLf &
            "EA8A 0339 1 0" & vbLf &
            "EA8B 033A 1 0" & vbLf &
            "EA8C 033B 1 0" & vbLf &
            "EA8D 033C 1 0" & vbLf &
            "EA8E 033D 1 0" & vbLf &
            "EAB2 0361 1 0" & vbLf &
            "EAE4 2423 1 0" & vbLf &
            "EB77 2934 1 0" & vbLf &
            "EB78 2935 1 0" & vbLf &
            "EC44 29BF 1 0" & vbLf &
            "EC7F 29FA 1 0" & vbLf &
            "EC80 29FB 1 0" & vbLf &
            "EC85 31F0 1 0" & vbLf &
            "EC86 31F1 1 0" & vbLf &
            "EC87 31F2 1 0" & vbLf &
            "EC88 31F3 1 0" & vbLf &
            "EC89 31F4 1 0" & vbLf &
            "EC8A 31F5 1 0" & vbLf &
            "EC8B 31F6 1 0" & vbLf &
            "EC8C 31F7 1 0" & vbLf &
            "EC8D 31F8 1 0" & vbLf &
            "EC8E 31F9 1 0" & vbLf &
            "EC8F 31FA 1 0" & vbLf &
            "EC90 31FB 1 0" & vbLf &
            "EC91 31FC 1 0" & vbLf &
            "EC92 31FD 1 0" & vbLf &
            "EC93 31FE 1 0" & vbLf &
            "EC94 31FF 1 0" & vbLf &
            "ECAA FE45 1 0" & vbLf &
            "ECAB FE46 1 0" & vbLf &
            "ECB5 304B+309A 1 0" & vbLf &
            "ECB6 304D+309A 1 0" & vbLf &
            "ECB7 304F+309A 1 0" & vbLf &
            "ECB8 3051+309A 1 0" & vbLf &
            "ECB9 3053+309A 1 0" & vbLf &
            "ECBA 30AB+309A 1 0" & vbLf &
            "ECBB 30AD+309A 1 0" & vbLf &
            "ECBC 30AF+309A 1 0" & vbLf &
            "ECBD 30B1+309A 1 0" & vbLf &
            "ECBE 30B3+309A 1 0" & vbLf &
            "ECBF 30BB+309A 1 0" & vbLf &
            "ECC0 30C4+309A 1 0" & vbLf &
            "ECC1 30C8+309A 1 0" & vbLf &
            "ECC2 31F7+309A 1 0" & vbLf &
            "ECC3 00E6+0300 1 0" & vbLf &
            "ECC4 0254+0300 1 0" & vbLf &
            "ECC5 0254+0301 1 0" & vbLf &
            "ECC6 028C+0300 1 0" & vbLf &
            "ECC7 028C+0301 1 0" & vbLf &
            "ECC8 0259+0300 1 0" & vbLf &
            "ECC9 0259+0301 1 0" & vbLf &
            "ECCA 025A+0300 1 0" & vbLf &
            "ECCB 025A+0301 1 0" & vbLf &
            "ECCC 02E9+02E5 1 0" & vbLf &
            "ECCD 02E5+02E9 1 0" & vbLf &
            "[ccsid 37] sbcs=37 dbcs=-" & vbLf &
            "[ccsid 290] sbcs=290 dbcs=-" & vbLf &
            "[ccsid 930] sbcs=930 dbcs=930" & vbLf &
            "[ccsid 939] sbcs=939 dbcs=930" & vbLf &
            "[ccsid 1390] sbcs=1390 dbcs=1390" & vbLf &
            "[ccsid 1399] sbcs=1399 dbcs=1390" & vbLf
        }
    End Class

End Namespace
