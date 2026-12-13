      *****************************************************************
      * UFDCKJ  日付の拡充（COBOL 版）が使う CP932 の文字の表
      *   tools/gen_cobol_dates_tables.py が作る。手で編集しない。
      *   符号 = 2 バイト文字は 上位バイト * 256 + 下位バイト、半角はそのまま。
      *****************************************************************
       01  KJ-NEN       PIC 9(5) VALUE 37966.
       01  KJ-GATSU     PIC 9(5) VALUE 35982.
       01  KJ-NICHI     PIC 9(5) VALUE 37882.
       01  KJ-GAN       PIC 9(5) VALUE 36019.
       01  KJ-BUN       PIC 9(5) VALUE 38314.
       01  KJ-DO        PIC 9(5) VALUE 37752.
       01  KJ-YOU       PIC 9(5) VALUE 38762.
       01  KJ-JUU       PIC 9(5) VALUE 36700.
       01  KJ-HYAKU     PIC 9(5) VALUE 38227.
       01  KJ-SEN       PIC 9(5) VALUE 37095.
       01  KJ-SP3       PIC 9(5) VALUE 33088.
       01  KJ-WAVE      PIC 9(5) VALUE 33120.
       01  KJ-URU       PIC 9(5) VALUE 35163.
       01  KJ-DIG-V.
           05  FILLER          PIC 9(5) VALUE 33114.
           05  FILLER          PIC 9(5) VALUE 35050.
           05  FILLER          PIC 9(5) VALUE 37873.
           05  FILLER          PIC 9(5) VALUE 36431.
           05  FILLER          PIC 9(5) VALUE 36460.
           05  FILLER          PIC 9(5) VALUE 36060.
           05  FILLER          PIC 9(5) VALUE 39002.
           05  FILLER          PIC 9(5) VALUE 36533.
           05  FILLER          PIC 9(5) VALUE 38058.
           05  FILLER          PIC 9(5) VALUE 35811.
       01  KJ-DIG REDEFINES KJ-DIG-V.
           05  KJ-DIG-C             PIC 9(5) OCCURS 10 TIMES.
       01  KJ-WDK-V.
           05  FILLER          PIC 9(5) VALUE 35982.
           05  FILLER          PIC 9(5) VALUE 35278.
           05  FILLER          PIC 9(5) VALUE 36997.
           05  FILLER          PIC 9(5) VALUE 38616.
           05  FILLER          PIC 9(5) VALUE 35808.
           05  FILLER          PIC 9(5) VALUE 37753.
           05  FILLER          PIC 9(5) VALUE 37882.
       01  KJ-WDK REDEFINES KJ-WDK-V.
           05  KJ-WDK-C             PIC 9(5) OCCURS 7 TIMES.
       01  KJ-ERA1-V.
           05  FILLER          PIC 9(5) VALUE 38590.
           05  FILLER          PIC 9(5) VALUE 37349.
           05  FILLER          PIC 9(5) VALUE 36794.
           05  FILLER          PIC 9(5) VALUE 38333.
           05  FILLER          PIC 9(5) VALUE 38879.
       01  KJ-ERA1 REDEFINES KJ-ERA1-V.
           05  KJ-ERA1-C             PIC 9(5) OCCURS 5 TIMES.
       01  KJ-ERA2-V.
           05  FILLER          PIC 9(5) VALUE 36513.
           05  FILLER          PIC 9(5) VALUE 37043.
           05  FILLER          PIC 9(5) VALUE 39009.
           05  FILLER          PIC 9(5) VALUE 37036.
           05  FILLER          PIC 9(5) VALUE 39009.
       01  KJ-ERA2 REDEFINES KJ-ERA2-V.
           05  KJ-ERA2-C             PIC 9(5) OCCURS 5 TIMES.
       01  KS-SAT       PIC X(4)
           VALUE X"9379976A".
       01  KS-SAT-L     PIC 9(3) VALUE 4.
       01  KS-SUN       PIC X(4)
           VALUE X"93FA976A".
       01  KS-SUN-L     PIC 9(3) VALUE 4.
       01  KS-NEWYEAR   PIC X(8)
           VALUE X"944E9696944E8E6E".
       01  KS-NEWYEAR-L PIC 9(3) VALUE 8.
       01  KS-WEEKLY    PIC X(4)
           VALUE X"96888F54".
       01  KS-WEEKLY-L  PIC 9(3) VALUE 4.
       01  KS-YEARLY    PIC X(4)
           VALUE X"9688944E".
       01  KS-YEARLY-L  PIC 9(3) VALUE 4.
       01  KS-DATES     PIC X(6)
           VALUE X"8E7792E893FA".
       01  KS-DATES-L   PIC 9(3) VALUE 6.
       01  KS-DAI       PIC X(2)
           VALUE X"91E6".
       01  KS-DAI-L     PIC 9(3) VALUE 2.
       01  KS-LAST      PIC X(4)
           VALUE X"8DC58F49".
       01  KS-LAST-L    PIC 9(3) VALUE 4.
       01  KS-BACK      PIC X(10)
           VALUE X"8CE382EB82A982E791E6".
       01  KS-BACK-L    PIC 9(3) VALUE 10.
       01  KS-LEAP      PIC X(2)
           VALUE X"895B".
       01  KS-LEAP-L    PIC 9(3) VALUE 2.
       01  KS-YOBI      PIC X(4)
           VALUE X"976A93FA".
       01  KS-YOBI-L    PIC 9(3) VALUE 4.
       01  KS-WAVE      PIC X(2)
           VALUE X"8160".
       01  KS-WAVE-L    PIC 9(3) VALUE 2.
       01  KS-ERA-V.
           05  FILLER          PIC X(4)
               VALUE X"96BE8EA1".
           05  FILLER          PIC X(4)
               VALUE X"91E590B3".
           05  FILLER          PIC X(4)
               VALUE X"8FBA9861".
           05  FILLER          PIC X(4)
               VALUE X"95BD90AC".
           05  FILLER          PIC X(4)
               VALUE X"97DF9861".
       01  KS-ERA REDEFINES KS-ERA-V.
           05  KS-ERA-E             PIC X(4) OCCURS 5 TIMES.
       01  KS-ERA-LV.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
       01  KS-ERA-LT REDEFINES KS-ERA-LV.
           05  KS-ERA-LEN           PIC 9(2) OCCURS 5 TIMES.
       01  KS-STEM-V.
           05  FILLER          PIC X(2)
               VALUE X"8D62".
           05  FILLER          PIC X(2)
               VALUE X"89B3".
           05  FILLER          PIC X(2)
               VALUE X"95B8".
           05  FILLER          PIC X(2)
               VALUE X"929A".
           05  FILLER          PIC X(2)
               VALUE X"95E8".
           05  FILLER          PIC X(2)
               VALUE X"8CC8".
           05  FILLER          PIC X(2)
               VALUE X"8D4D".
           05  FILLER          PIC X(2)
               VALUE X"9068".
           05  FILLER          PIC X(2)
               VALUE X"9070".
           05  FILLER          PIC X(2)
               VALUE X"E1A1".
       01  KS-STEM REDEFINES KS-STEM-V.
           05  KS-STEM-E             PIC X(2) OCCURS 10 TIMES.
       01  KS-STEM-LV.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
       01  KS-STEM-LT REDEFINES KS-STEM-LV.
           05  KS-STEM-LEN           PIC 9(2) OCCURS 10 TIMES.
       01  KS-BRANCH-V.
           05  FILLER          PIC X(2)
               VALUE X"8E71".
           05  FILLER          PIC X(2)
               VALUE X"894E".
           05  FILLER          PIC X(2)
               VALUE X"93D0".
           05  FILLER          PIC X(2)
               VALUE X"894B".
           05  FILLER          PIC X(2)
               VALUE X"9243".
           05  FILLER          PIC X(2)
               VALUE X"96A4".
           05  FILLER          PIC X(2)
               VALUE X"8CDF".
           05  FILLER          PIC X(2)
               VALUE X"96A2".
           05  FILLER          PIC X(2)
               VALUE X"905C".
           05  FILLER          PIC X(2)
               VALUE X"93D1".
           05  FILLER          PIC X(2)
               VALUE X"9CFA".
           05  FILLER          PIC X(2)
               VALUE X"88E5".
       01  KS-BRANCH REDEFINES KS-BRANCH-V.
           05  KS-BRANCH-E             PIC X(2) OCCURS 12 TIMES.
       01  KS-BRANCH-LV.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
           05  FILLER          PIC 9(2) VALUE 2.
       01  KS-BRANCH-LT REDEFINES KS-BRANCH-LV.
           05  KS-BRANCH-LEN           PIC 9(2) OCCURS 12 TIMES.
       01  KS-TERM-V.
           05  FILLER          PIC X(4)
               VALUE X"8FAC8AA6".
           05  FILLER          PIC X(4)
               VALUE X"91E58AA6".
           05  FILLER          PIC X(4)
               VALUE X"97A78F74".
           05  FILLER          PIC X(4)
               VALUE X"894A9085".
           05  FILLER          PIC X(4)
               VALUE X"8C5BE5AD".
           05  FILLER          PIC X(4)
               VALUE X"8F7495AA".
           05  FILLER          PIC X(4)
               VALUE X"90B496BE".
           05  FILLER          PIC X(4)
               VALUE X"8D92894A".
           05  FILLER          PIC X(4)
               VALUE X"97A789C4".
           05  FILLER          PIC X(4)
               VALUE X"8FAC969E".
           05  FILLER          PIC X(4)
               VALUE X"E48A8EED".
           05  FILLER          PIC X(4)
               VALUE X"89C48E8A".
           05  FILLER          PIC X(4)
               VALUE X"8FAC8F8B".
           05  FILLER          PIC X(4)
               VALUE X"91E58F8B".
           05  FILLER          PIC X(4)
               VALUE X"97A78F48".
           05  FILLER          PIC X(4)
               VALUE X"8F888F8B".
           05  FILLER          PIC X(4)
               VALUE X"94929849".
           05  FILLER          PIC X(4)
               VALUE X"8F4895AA".
           05  FILLER          PIC X(4)
               VALUE X"8AA69849".
           05  FILLER          PIC X(4)
               VALUE X"919A8D7E".
           05  FILLER          PIC X(4)
               VALUE X"97A7937E".
           05  FILLER          PIC X(4)
               VALUE X"8FAC90E1".
           05  FILLER          PIC X(4)
               VALUE X"91E590E1".
           05  FILLER          PIC X(4)
               VALUE X"937E8E8A".
       01  KS-TERM REDEFINES KS-TERM-V.
           05  KS-TERM-E             PIC X(4) OCCURS 24 TIMES.
       01  KS-TERM-LV.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
       01  KS-TERM-LT REDEFINES KS-TERM-LV.
           05  KS-TERM-LEN           PIC 9(2) OCCURS 24 TIMES.
       01  KS-ROKU-V.
           05  FILLER          PIC X(4)
               VALUE X"91E588C0".
           05  FILLER          PIC X(4)
               VALUE X"90D48CFB".
           05  FILLER          PIC X(4)
               VALUE X"90E68F9F".
           05  FILLER          PIC X(4)
               VALUE X"974688F8".
           05  FILLER          PIC X(4)
               VALUE X"90E69589".
           05  FILLER          PIC X(4)
               VALUE X"95A796C5".
       01  KS-ROKU REDEFINES KS-ROKU-V.
           05  KS-ROKU-E             PIC X(4) OCCURS 6 TIMES.
       01  KS-ROKU-LV.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
       01  KS-ROKU-LT REDEFINES KS-ROKU-LV.
           05  KS-ROKU-LEN           PIC 9(2) OCCURS 6 TIMES.
       01  KS-MKAN-V.
           05  FILLER          PIC X(6)
               VALUE X"90B38C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"93F18C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8E4F8C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8E6C8C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8CDC8C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"985A8C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8EB58C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"94AA8C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8BE38C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8F5C8C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8F5C88EA8C8E".
           05  FILLER          PIC X(6)
               VALUE X"8F5C93F18C8E".
       01  KS-MKAN REDEFINES KS-MKAN-V.
           05  KS-MKAN-E             PIC X(6) OCCURS 12 TIMES.
       01  KS-MKAN-LV.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 6.
           05  FILLER          PIC 9(2) VALUE 6.
       01  KS-MKAN-LT REDEFINES KS-MKAN-LV.
           05  KS-MKAN-LEN           PIC 9(2) OCCURS 12 TIMES.
       01  KS-MWAF-V.
           05  FILLER          PIC X(6)
               VALUE X"96728C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"94408C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"96ED90B62020".
           05  FILLER          PIC X(6)
               VALUE X"894B8C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8E488C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"908596B38C8E".
           05  FILLER          PIC X(6)
               VALUE X"95B68C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"97748C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"92B78C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"905F96B38C8E".
           05  FILLER          PIC X(6)
               VALUE X"919A8C8E2020".
           05  FILLER          PIC X(6)
               VALUE X"8E7491962020".
       01  KS-MWAF REDEFINES KS-MWAF-V.
           05  KS-MWAF-E             PIC X(6) OCCURS 12 TIMES.
       01  KS-MWAF-LV.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 6.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 6.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 4.
       01  KS-MWAF-LT REDEFINES KS-MWAF-LV.
           05  KS-MWAF-LEN           PIC 9(2) OCCURS 12 TIMES.
       01  KS-ZASS-V.
           05  FILLER          PIC X(16)
               VALUE X"937E82CC9379977082CC93FC82E82020".
           05  FILLER          PIC X(16)
               VALUE X"90DF95AA202020202020202020202020".
           05  FILLER          PIC X(16)
               VALUE X"8F7482CC94DE8ADD82CC93FC82E82020".
           05  FILLER          PIC X(16)
               VALUE X"8F7482CC8ED093FA2020202020202020".
           05  FILLER          PIC X(16)
               VALUE X"8F7482CC94DE8ADD82CC96BE82AF2020".
           05  FILLER          PIC X(16)
               VALUE X"8F7482CC9379977082CC93FC82E82020".
           05  FILLER          PIC X(16)
               VALUE X"94AA8F5C94AA96E92020202020202020".
           05  FILLER          PIC X(16)
               VALUE X"93FC947E202020202020202020202020".
           05  FILLER          PIC X(16)
               VALUE X"94BC89C490B620202020202020202020".
           05  FILLER          PIC X(16)
               VALUE X"89C482CC9379977082CC93FC82E82020".
           05  FILLER          PIC X(16)
               VALUE X"93F195538F5C93FA2020202020202020".
           05  FILLER          PIC X(16)
               VALUE X"93F1955393F18F5C93FA202020202020".
           05  FILLER          PIC X(16)
               VALUE X"8F4882CC94DE8ADD82CC93FC82E82020".
           05  FILLER          PIC X(16)
               VALUE X"8F4882CC8ED093FA2020202020202020".
           05  FILLER          PIC X(16)
               VALUE X"8F4882CC94DE8ADD82CC96BE82AF2020".
           05  FILLER          PIC X(16)
               VALUE X"8F4882CC9379977082CC93FC82E82020".
       01  KS-ZASS REDEFINES KS-ZASS-V.
           05  KS-ZASS-E             PIC X(16) OCCURS 16 TIMES.
       01  KS-ZASS-LV.
           05  FILLER          PIC 9(2) VALUE 14.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 14.
           05  FILLER          PIC 9(2) VALUE 8.
           05  FILLER          PIC 9(2) VALUE 14.
           05  FILLER          PIC 9(2) VALUE 14.
           05  FILLER          PIC 9(2) VALUE 8.
           05  FILLER          PIC 9(2) VALUE 4.
           05  FILLER          PIC 9(2) VALUE 6.
           05  FILLER          PIC 9(2) VALUE 14.
           05  FILLER          PIC 9(2) VALUE 8.
           05  FILLER          PIC 9(2) VALUE 10.
           05  FILLER          PIC 9(2) VALUE 14.
           05  FILLER          PIC 9(2) VALUE 8.
           05  FILLER          PIC 9(2) VALUE 14.
           05  FILLER          PIC 9(2) VALUE 14.
       01  KS-ZASS-LT REDEFINES KS-ZASS-LV.
           05  KS-ZASS-LEN           PIC 9(2) OCCURS 16 TIMES.
       01  KJ-FW-V.
           05  FILLER          PIC 9(5) VALUE 33097.
           05  FILLER          PIC 9(3) VALUE 33.
           05  FILLER          PIC 9(5) VALUE 61180.
           05  FILLER          PIC 9(3) VALUE 34.
           05  FILLER          PIC 9(5) VALUE 33172.
           05  FILLER          PIC 9(3) VALUE 35.
           05  FILLER          PIC 9(5) VALUE 33168.
           05  FILLER          PIC 9(3) VALUE 36.
           05  FILLER          PIC 9(5) VALUE 33171.
           05  FILLER          PIC 9(3) VALUE 37.
           05  FILLER          PIC 9(5) VALUE 33173.
           05  FILLER          PIC 9(3) VALUE 38.
           05  FILLER          PIC 9(5) VALUE 61179.
           05  FILLER          PIC 9(3) VALUE 39.
           05  FILLER          PIC 9(5) VALUE 33129.
           05  FILLER          PIC 9(3) VALUE 40.
           05  FILLER          PIC 9(5) VALUE 33130.
           05  FILLER          PIC 9(3) VALUE 41.
           05  FILLER          PIC 9(5) VALUE 33174.
           05  FILLER          PIC 9(3) VALUE 42.
           05  FILLER          PIC 9(5) VALUE 33147.
           05  FILLER          PIC 9(3) VALUE 43.
           05  FILLER          PIC 9(5) VALUE 33091.
           05  FILLER          PIC 9(3) VALUE 44.
           05  FILLER          PIC 9(5) VALUE 33148.
           05  FILLER          PIC 9(3) VALUE 45.
           05  FILLER          PIC 9(5) VALUE 33092.
           05  FILLER          PIC 9(3) VALUE 46.
           05  FILLER          PIC 9(5) VALUE 33118.
           05  FILLER          PIC 9(3) VALUE 47.
           05  FILLER          PIC 9(5) VALUE 33359.
           05  FILLER          PIC 9(3) VALUE 48.
           05  FILLER          PIC 9(5) VALUE 33360.
           05  FILLER          PIC 9(3) VALUE 49.
           05  FILLER          PIC 9(5) VALUE 33361.
           05  FILLER          PIC 9(3) VALUE 50.
           05  FILLER          PIC 9(5) VALUE 33362.
           05  FILLER          PIC 9(3) VALUE 51.
           05  FILLER          PIC 9(5) VALUE 33363.
           05  FILLER          PIC 9(3) VALUE 52.
           05  FILLER          PIC 9(5) VALUE 33364.
           05  FILLER          PIC 9(3) VALUE 53.
           05  FILLER          PIC 9(5) VALUE 33365.
           05  FILLER          PIC 9(3) VALUE 54.
           05  FILLER          PIC 9(5) VALUE 33366.
           05  FILLER          PIC 9(3) VALUE 55.
           05  FILLER          PIC 9(5) VALUE 33367.
           05  FILLER          PIC 9(3) VALUE 56.
           05  FILLER          PIC 9(5) VALUE 33368.
           05  FILLER          PIC 9(3) VALUE 57.
           05  FILLER          PIC 9(5) VALUE 33094.
           05  FILLER          PIC 9(3) VALUE 58.
           05  FILLER          PIC 9(5) VALUE 33095.
           05  FILLER          PIC 9(3) VALUE 59.
           05  FILLER          PIC 9(5) VALUE 33155.
           05  FILLER          PIC 9(3) VALUE 60.
           05  FILLER          PIC 9(5) VALUE 33153.
           05  FILLER          PIC 9(3) VALUE 61.
           05  FILLER          PIC 9(5) VALUE 33156.
           05  FILLER          PIC 9(3) VALUE 62.
           05  FILLER          PIC 9(5) VALUE 33096.
           05  FILLER          PIC 9(3) VALUE 63.
           05  FILLER          PIC 9(5) VALUE 33175.
           05  FILLER          PIC 9(3) VALUE 64.
           05  FILLER          PIC 9(5) VALUE 33376.
           05  FILLER          PIC 9(3) VALUE 65.
           05  FILLER          PIC 9(5) VALUE 33377.
           05  FILLER          PIC 9(3) VALUE 66.
           05  FILLER          PIC 9(5) VALUE 33378.
           05  FILLER          PIC 9(3) VALUE 67.
           05  FILLER          PIC 9(5) VALUE 33379.
           05  FILLER          PIC 9(3) VALUE 68.
           05  FILLER          PIC 9(5) VALUE 33380.
           05  FILLER          PIC 9(3) VALUE 69.
           05  FILLER          PIC 9(5) VALUE 33381.
           05  FILLER          PIC 9(3) VALUE 70.
           05  FILLER          PIC 9(5) VALUE 33382.
           05  FILLER          PIC 9(3) VALUE 71.
           05  FILLER          PIC 9(5) VALUE 33383.
           05  FILLER          PIC 9(3) VALUE 72.
           05  FILLER          PIC 9(5) VALUE 33384.
           05  FILLER          PIC 9(3) VALUE 73.
           05  FILLER          PIC 9(5) VALUE 33385.
           05  FILLER          PIC 9(3) VALUE 74.
           05  FILLER          PIC 9(5) VALUE 33386.
           05  FILLER          PIC 9(3) VALUE 75.
           05  FILLER          PIC 9(5) VALUE 33387.
           05  FILLER          PIC 9(3) VALUE 76.
           05  FILLER          PIC 9(5) VALUE 33388.
           05  FILLER          PIC 9(3) VALUE 77.
           05  FILLER          PIC 9(5) VALUE 33389.
           05  FILLER          PIC 9(3) VALUE 78.
           05  FILLER          PIC 9(5) VALUE 33390.
           05  FILLER          PIC 9(3) VALUE 79.
           05  FILLER          PIC 9(5) VALUE 33391.
           05  FILLER          PIC 9(3) VALUE 80.
           05  FILLER          PIC 9(5) VALUE 33392.
           05  FILLER          PIC 9(3) VALUE 81.
           05  FILLER          PIC 9(5) VALUE 33393.
           05  FILLER          PIC 9(3) VALUE 82.
           05  FILLER          PIC 9(5) VALUE 33394.
           05  FILLER          PIC 9(3) VALUE 83.
           05  FILLER          PIC 9(5) VALUE 33395.
           05  FILLER          PIC 9(3) VALUE 84.
           05  FILLER          PIC 9(5) VALUE 33396.
           05  FILLER          PIC 9(3) VALUE 85.
           05  FILLER          PIC 9(5) VALUE 33397.
           05  FILLER          PIC 9(3) VALUE 86.
           05  FILLER          PIC 9(5) VALUE 33398.
           05  FILLER          PIC 9(3) VALUE 87.
           05  FILLER          PIC 9(5) VALUE 33399.
           05  FILLER          PIC 9(3) VALUE 88.
           05  FILLER          PIC 9(5) VALUE 33400.
           05  FILLER          PIC 9(3) VALUE 89.
           05  FILLER          PIC 9(5) VALUE 33401.
           05  FILLER          PIC 9(3) VALUE 90.
           05  FILLER          PIC 9(5) VALUE 33133.
           05  FILLER          PIC 9(3) VALUE 91.
           05  FILLER          PIC 9(5) VALUE 33119.
           05  FILLER          PIC 9(3) VALUE 92.
           05  FILLER          PIC 9(5) VALUE 33134.
           05  FILLER          PIC 9(3) VALUE 93.
           05  FILLER          PIC 9(5) VALUE 33103.
           05  FILLER          PIC 9(3) VALUE 94.
           05  FILLER          PIC 9(5) VALUE 33105.
           05  FILLER          PIC 9(3) VALUE 95.
           05  FILLER          PIC 9(5) VALUE 33101.
           05  FILLER          PIC 9(3) VALUE 96.
           05  FILLER          PIC 9(5) VALUE 33409.
           05  FILLER          PIC 9(3) VALUE 97.
           05  FILLER          PIC 9(5) VALUE 33410.
           05  FILLER          PIC 9(3) VALUE 98.
           05  FILLER          PIC 9(5) VALUE 33411.
           05  FILLER          PIC 9(3) VALUE 99.
           05  FILLER          PIC 9(5) VALUE 33412.
           05  FILLER          PIC 9(3) VALUE 100.
           05  FILLER          PIC 9(5) VALUE 33413.
           05  FILLER          PIC 9(3) VALUE 101.
           05  FILLER          PIC 9(5) VALUE 33414.
           05  FILLER          PIC 9(3) VALUE 102.
           05  FILLER          PIC 9(5) VALUE 33415.
           05  FILLER          PIC 9(3) VALUE 103.
           05  FILLER          PIC 9(5) VALUE 33416.
           05  FILLER          PIC 9(3) VALUE 104.
           05  FILLER          PIC 9(5) VALUE 33417.
           05  FILLER          PIC 9(3) VALUE 105.
           05  FILLER          PIC 9(5) VALUE 33418.
           05  FILLER          PIC 9(3) VALUE 106.
           05  FILLER          PIC 9(5) VALUE 33419.
           05  FILLER          PIC 9(3) VALUE 107.
           05  FILLER          PIC 9(5) VALUE 33420.
           05  FILLER          PIC 9(3) VALUE 108.
           05  FILLER          PIC 9(5) VALUE 33421.
           05  FILLER          PIC 9(3) VALUE 109.
           05  FILLER          PIC 9(5) VALUE 33422.
           05  FILLER          PIC 9(3) VALUE 110.
           05  FILLER          PIC 9(5) VALUE 33423.
           05  FILLER          PIC 9(3) VALUE 111.
           05  FILLER          PIC 9(5) VALUE 33424.
           05  FILLER          PIC 9(3) VALUE 112.
           05  FILLER          PIC 9(5) VALUE 33425.
           05  FILLER          PIC 9(3) VALUE 113.
           05  FILLER          PIC 9(5) VALUE 33426.
           05  FILLER          PIC 9(3) VALUE 114.
           05  FILLER          PIC 9(5) VALUE 33427.
           05  FILLER          PIC 9(3) VALUE 115.
           05  FILLER          PIC 9(5) VALUE 33428.
           05  FILLER          PIC 9(3) VALUE 116.
           05  FILLER          PIC 9(5) VALUE 33429.
           05  FILLER          PIC 9(3) VALUE 117.
           05  FILLER          PIC 9(5) VALUE 33430.
           05  FILLER          PIC 9(3) VALUE 118.
           05  FILLER          PIC 9(5) VALUE 33431.
           05  FILLER          PIC 9(3) VALUE 119.
           05  FILLER          PIC 9(5) VALUE 33432.
           05  FILLER          PIC 9(3) VALUE 120.
           05  FILLER          PIC 9(5) VALUE 33433.
           05  FILLER          PIC 9(3) VALUE 121.
           05  FILLER          PIC 9(5) VALUE 33434.
           05  FILLER          PIC 9(3) VALUE 122.
           05  FILLER          PIC 9(5) VALUE 33135.
           05  FILLER          PIC 9(3) VALUE 123.
           05  FILLER          PIC 9(5) VALUE 33122.
           05  FILLER          PIC 9(3) VALUE 124.
           05  FILLER          PIC 9(5) VALUE 33136.
           05  FILLER          PIC 9(3) VALUE 125.
           05  FILLER          PIC 9(5) VALUE 33120.
           05  FILLER          PIC 9(3) VALUE 126.
       01  KJ-FW REDEFINES KJ-FW-V.
           05  KJ-FW-ENT       OCCURS 94 TIMES.
               10  KJ-FW-C     PIC 9(5).
               10  KJ-FW-A     PIC 9(3).
       01  KJ-FW-N             PIC 9(3) VALUE 94.
       01  KJ-HV-V.
           05  FILLER          PIC X(5) VALUE X"E3818482A2".
           05  FILLER          PIC X(5) VALUE X"E3819382B1".
           05  FILLER          PIC X(5) VALUE X"E381A982C7".
           05  FILLER          PIC X(5) VALUE X"E381AE82CC".
           05  FILLER          PIC X(5) VALUE X"E381BF82DD".
           05  FILLER          PIC X(5) VALUE X"E3828282E0".
           05  FILLER          PIC X(5) VALUE X"E3828A82E8".
           05  FILLER          PIC X(5) VALUE X"E382B98358".
           05  FILLER          PIC X(5) VALUE X"E383848363".
           05  FILLER          PIC X(5) VALUE X"E3839D837C".
           05  FILLER          PIC X(5) VALUE X"E383BC815B".
           05  FILLER          PIC X(5) VALUE X"E4BABA906C".
           05  FILLER          PIC X(5) VALUE X"E4BC918B78".
           05  FILLER          PIC X(5) VALUE X"E4BD8D88CA".
           05  FILLER          PIC X(5) VALUE X"E4BD9391CC".
           05  FILLER          PIC X(5) VALUE X"E584808B56".
           05  FILLER          PIC X(5) VALUE X"E585838CB3".
           05  FILLER          PIC X(5) VALUE X"E5888695AA".
           05  FILLER          PIC X(5) VALUE X"E58AB4984A".
           05  FILLER          PIC X(5) VALUE X"E58BA48BCE".
           05  FILLER          PIC X(5) VALUE X"E58C9689BB".
           05  FILLER          PIC X(5) VALUE X"E58DB391A6".
           05  FILLER          PIC X(5) VALUE X"E5928C9861".
           05  FILLER          PIC X(5) VALUE X"E596AA9172".
           05  FILLER          PIC X(5) VALUE X"E59BBD8D91".
           05  FILLER          PIC X(5) VALUE X"E5A4A791E5".
           05  FILLER          PIC X(5) VALUE X"E5A4A99356".
           05  FILLER          PIC X(5) VALUE X"E5A99A8DA5".
           05  FILLER          PIC X(5) VALUE X"E5B1B18E52".
           05  FILLER          PIC X(5) VALUE X"E5BBBA8C9A".
           05  FILLER          PIC X(5) VALUE X"E5BFB5944F".
           05  FILLER          PIC X(5) VALUE X"E6849F8AB4".
           05  FILLER          PIC X(5) VALUE X"E686B28C9B".
           05  FILLER          PIC X(5) VALUE X"E6889090AC".
           05  FILLER          PIC X(5) VALUE X"E689B188B5".
           05  FILLER          PIC X(5) VALUE X"E695AC8C68".
           05  FILLER          PIC X(5) VALUE X"E6968795B6".
           05  FILLER          PIC X(5) VALUE X"E697A593FA".
           05  FILLER          PIC X(5) VALUE X"E698A58F74".
           05  FILLER          PIC X(5) VALUE X"E698AD8FBA".
           05  FILLER          PIC X(5) VALUE X"E6ADA390B3".
           05  FILLER          PIC X(5) VALUE X"E6AEBF9361".
           05  FILLER          PIC X(5) VALUE X"E6B3959640".
           05  FILLER          PIC X(5) VALUE X"E6B5B78A43".
           05  FILLER          PIC X(5) VALUE X"E7949F90B6".
           05  FILLER          PIC X(5) VALUE X"E79A878D63".
           05  FILLER          PIC X(5) VALUE X"E7A4BC97E7".
           05  FILLER          PIC X(5) VALUE X"E7A59D8F6A".
           05  FILLER          PIC X(5) VALUE X"E7A78B8F48".
           05  FILLER          PIC X(5) VALUE X"E7B5908C8B".
           05  FILLER          PIC X(5) VALUE X"E880819856".
           05  FILLER          PIC X(5) VALUE X"E882B288E7".
           05  FILLER          PIC X(5) VALUE X"E8A8988B4C".
           05  FILLER          PIC X(5) VALUE X"E8AA959261".
           05  FILLER          PIC X(5) VALUE X"E8AC9D8ED3".
           05  FILLER          PIC X(5) VALUE X"EFBC888169".
           05  FILLER          PIC X(5) VALUE X"EFBC89816A".
       01  KJ-HV REDEFINES KJ-HV-V.
           05  KJ-HV-ENT       OCCURS 57 TIMES.
               10  KJ-HV-U     PIC X(3).
               10  KJ-HV-S     PIC X(2).
       01  KJ-HV-N             PIC 9(3) VALUE 57.
