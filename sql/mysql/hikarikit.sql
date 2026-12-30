-- JP Hikari Kit SQL 版（MySQL 8.0 以上）
-- 含むモジュール: dates, text, number, money, nayose, dates_calc, dates_text, dates_calendar
-- sql/mysql/src/*.sql を順につないだもの（組み立てツールが作る）。
-- 使い方: mysql -u root -p --default-character-set=utf8mb4 < hikarikit.sql
-- （DELIMITER の行を含むので、mysql コマンドで流す。画面ツールは区切り文字の設定が要る）

-- ==== 00_schema.sql ====
-- JP Hikari Kit SQL 版（MySQL 8.0 以上）: データベースの作成
-- MariaDB は対象外（ストアド関数の書き方・JSON・文字コードの扱いが異なる）。
-- 文字は utf8mb4・照合順序は utf8mb4_0900_bin（全角・半角や大文字・小文字を区別して比べるため）。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
CREATE DATABASE IF NOT EXISTS hikarikit DEFAULT CHARACTER SET utf8mb4 DEFAULT COLLATE utf8mb4_0900_bin;

-- ==== 10_tables_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 日付の拡充（dates_calendar）の祝日の表
-- 1955〜2099 年の祝日（振替休日・国民の休日は「休日」）。中身は 93_data_dates_calendar.sql（tools/sql/gen_dates_ext.py の生成物）。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;

DROP TABLE IF EXISTS calendar_holiday;
CREATE TABLE calendar_holiday (
  hday  DATE NOT NULL PRIMARY KEY,
  hname VARCHAR(40) NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;

-- ==== 10_util.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 内部の補助関数（名前が _ で始まるものは内部用。直接は呼ばない）
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- 先頭の 1 文字のコードポイント（MySQL の ORD は UTF-8 のバイト列の値を返すので、UTF-32 経由で求める）
DROP FUNCTION IF EXISTS _ord$$
CREATE FUNCTION _ord(c TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF c IS NULL OR c = '' THEN RETURN NULL; END IF;
  RETURN CAST(CONV(HEX(CONVERT(LEFT(c, 1) USING utf32)), 16, 10) AS UNSIGNED);
END$$

-- コードポイント → 1 文字
DROP FUNCTION IF EXISTS _chr$$
CREATE FUNCTION _chr(cp INT) RETURNS VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CONVERT(CONVERT(UNHEX(LPAD(HEX(cp), 8, '0')) USING utf32) USING utf8mb4);
END$$

DELIMITER ;

-- ==== 20_data_nayose.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 埋め込みデータ（名寄せの表）
-- tools/sql/mysql_gen_nayose.py で生成。手で編集しない。
-- 元: tests/vectors/nayose_table_*.tsv（幅・互換 2100 件、旧字体・異体字 378 件、法人格 43 種、カナのゆれ 49 件）
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;

-- 互換の分解（COMPAT）: 1 文字 → 0 文字以上（分解し終わった形）
DROP TABLE IF EXISTS nayose_compat;
CREATE TABLE nayose_compat (
  ch VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL PRIMARY KEY,
  to_str VARCHAR(24) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO nayose_compat (ch, to_str) VALUES
(_utf8mb4 X'c2a0', _utf8mb4 X'20'),
(_utf8mb4 X'c2b2', _utf8mb4 X'32'),
(_utf8mb4 X'c2b3', _utf8mb4 X'33'),
(_utf8mb4 X'c2b9', _utf8mb4 X'31'),
(_utf8mb4 X'e28080', _utf8mb4 X'20'),
(_utf8mb4 X'e28081', _utf8mb4 X'20'),
(_utf8mb4 X'e28082', _utf8mb4 X'20'),
(_utf8mb4 X'e28083', _utf8mb4 X'20'),
(_utf8mb4 X'e28084', _utf8mb4 X'20'),
(_utf8mb4 X'e28085', _utf8mb4 X'20'),
(_utf8mb4 X'e28086', _utf8mb4 X'20'),
(_utf8mb4 X'e28088', _utf8mb4 X'20'),
(_utf8mb4 X'e28089', _utf8mb4 X'20'),
(_utf8mb4 X'e2808a', _utf8mb4 X'20'),
(_utf8mb4 X'e280a4', _utf8mb4 X'2e'),
(_utf8mb4 X'e280a5', _utf8mb4 X'2e2e'),
(_utf8mb4 X'e280a6', _utf8mb4 X'2e2e2e'),
(_utf8mb4 X'e280af', _utf8mb4 X'20'),
(_utf8mb4 X'e280bc', _utf8mb4 X'2121'),
(_utf8mb4 X'e28187', _utf8mb4 X'3f3f'),
(_utf8mb4 X'e28188', _utf8mb4 X'3f21'),
(_utf8mb4 X'e28189', _utf8mb4 X'213f'),
(_utf8mb4 X'e2819f', _utf8mb4 X'20'),
(_utf8mb4 X'e281b0', _utf8mb4 X'30'),
(_utf8mb4 X'e281b4', _utf8mb4 X'34'),
(_utf8mb4 X'e281b5', _utf8mb4 X'35'),
(_utf8mb4 X'e281b6', _utf8mb4 X'36'),
(_utf8mb4 X'e281b7', _utf8mb4 X'37'),
(_utf8mb4 X'e281b8', _utf8mb4 X'38'),
(_utf8mb4 X'e281b9', _utf8mb4 X'39'),
(_utf8mb4 X'e28280', _utf8mb4 X'30'),
(_utf8mb4 X'e28281', _utf8mb4 X'31'),
(_utf8mb4 X'e28282', _utf8mb4 X'32'),
(_utf8mb4 X'e28283', _utf8mb4 X'33'),
(_utf8mb4 X'e28284', _utf8mb4 X'34'),
(_utf8mb4 X'e28285', _utf8mb4 X'35'),
(_utf8mb4 X'e28286', _utf8mb4 X'36'),
(_utf8mb4 X'e28287', _utf8mb4 X'37'),
(_utf8mb4 X'e28288', _utf8mb4 X'38'),
(_utf8mb4 X'e28289', _utf8mb4 X'39'),
(_utf8mb4 X'e28480', _utf8mb4 X'612f63'),
(_utf8mb4 X'e28481', _utf8mb4 X'612f73'),
(_utf8mb4 X'e28483', _utf8mb4 X'c2b043'),
(_utf8mb4 X'e28485', _utf8mb4 X'632f6f'),
(_utf8mb4 X'e28486', _utf8mb4 X'632f75'),
(_utf8mb4 X'e28487', _utf8mb4 X'c690'),
(_utf8mb4 X'e28489', _utf8mb4 X'c2b046'),
(_utf8mb4 X'e28496', _utf8mb4 X'4e6f'),
(_utf8mb4 X'e284a1', _utf8mb4 X'54454c'),
(_utf8mb4 X'e284a6', _utf8mb4 X'cea9'),
(_utf8mb4 X'e284aa', _utf8mb4 X'4b'),
(_utf8mb4 X'e284ab', _utf8mb4 X'c385'),
(_utf8mb4 X'e284b5', _utf8mb4 X'd790'),
(_utf8mb4 X'e284b6', _utf8mb4 X'd791'),
(_utf8mb4 X'e284b7', _utf8mb4 X'd792'),
(_utf8mb4 X'e284b8', _utf8mb4 X'd793'),
(_utf8mb4 X'e284bb', _utf8mb4 X'464158'),
(_utf8mb4 X'e285a0', _utf8mb4 X'49'),
(_utf8mb4 X'e285a1', _utf8mb4 X'4949'),
(_utf8mb4 X'e285a2', _utf8mb4 X'494949'),
(_utf8mb4 X'e285a3', _utf8mb4 X'4956'),
(_utf8mb4 X'e285a4', _utf8mb4 X'56'),
(_utf8mb4 X'e285a5', _utf8mb4 X'5649'),
(_utf8mb4 X'e285a6', _utf8mb4 X'564949'),
(_utf8mb4 X'e285a7', _utf8mb4 X'56494949'),
(_utf8mb4 X'e285a8', _utf8mb4 X'4958'),
(_utf8mb4 X'e285a9', _utf8mb4 X'58'),
(_utf8mb4 X'e285aa', _utf8mb4 X'5849'),
(_utf8mb4 X'e285ab', _utf8mb4 X'584949'),
(_utf8mb4 X'e285ac', _utf8mb4 X'4c'),
(_utf8mb4 X'e285ad', _utf8mb4 X'43'),
(_utf8mb4 X'e285ae', _utf8mb4 X'44'),
(_utf8mb4 X'e285af', _utf8mb4 X'4d'),
(_utf8mb4 X'e285b0', _utf8mb4 X'69'),
(_utf8mb4 X'e285b1', _utf8mb4 X'6969'),
(_utf8mb4 X'e285b2', _utf8mb4 X'696969'),
(_utf8mb4 X'e285b3', _utf8mb4 X'6976'),
(_utf8mb4 X'e285b4', _utf8mb4 X'76'),
(_utf8mb4 X'e285b5', _utf8mb4 X'7669'),
(_utf8mb4 X'e285b6', _utf8mb4 X'766969'),
(_utf8mb4 X'e285b7', _utf8mb4 X'76696969'),
(_utf8mb4 X'e285b8', _utf8mb4 X'6978'),
(_utf8mb4 X'e285b9', _utf8mb4 X'78'),
(_utf8mb4 X'e285ba', _utf8mb4 X'7869'),
(_utf8mb4 X'e285bb', _utf8mb4 X'786969'),
(_utf8mb4 X'e285bc', _utf8mb4 X'6c'),
(_utf8mb4 X'e285bd', _utf8mb4 X'63'),
(_utf8mb4 X'e285be', _utf8mb4 X'64'),
(_utf8mb4 X'e285bf', _utf8mb4 X'6d'),
(_utf8mb4 X'e291a0', _utf8mb4 X'31'),
(_utf8mb4 X'e291a1', _utf8mb4 X'32'),
(_utf8mb4 X'e291a2', _utf8mb4 X'33'),
(_utf8mb4 X'e291a3', _utf8mb4 X'34'),
(_utf8mb4 X'e291a4', _utf8mb4 X'35'),
(_utf8mb4 X'e291a5', _utf8mb4 X'36'),
(_utf8mb4 X'e291a6', _utf8mb4 X'37'),
(_utf8mb4 X'e291a7', _utf8mb4 X'38'),
(_utf8mb4 X'e291a8', _utf8mb4 X'39'),
(_utf8mb4 X'e291a9', _utf8mb4 X'3130'),
(_utf8mb4 X'e291aa', _utf8mb4 X'3131'),
(_utf8mb4 X'e291ab', _utf8mb4 X'3132'),
(_utf8mb4 X'e291ac', _utf8mb4 X'3133'),
(_utf8mb4 X'e291ad', _utf8mb4 X'3134'),
(_utf8mb4 X'e291ae', _utf8mb4 X'3135'),
(_utf8mb4 X'e291af', _utf8mb4 X'3136'),
(_utf8mb4 X'e291b0', _utf8mb4 X'3137'),
(_utf8mb4 X'e291b1', _utf8mb4 X'3138'),
(_utf8mb4 X'e291b2', _utf8mb4 X'3139'),
(_utf8mb4 X'e291b3', _utf8mb4 X'3230'),
(_utf8mb4 X'e291b4', _utf8mb4 X'283129'),
(_utf8mb4 X'e291b5', _utf8mb4 X'283229'),
(_utf8mb4 X'e291b6', _utf8mb4 X'283329'),
(_utf8mb4 X'e291b7', _utf8mb4 X'283429'),
(_utf8mb4 X'e291b8', _utf8mb4 X'283529'),
(_utf8mb4 X'e291b9', _utf8mb4 X'283629'),
(_utf8mb4 X'e291ba', _utf8mb4 X'283729'),
(_utf8mb4 X'e291bb', _utf8mb4 X'283829'),
(_utf8mb4 X'e291bc', _utf8mb4 X'283929'),
(_utf8mb4 X'e291bd', _utf8mb4 X'28313029'),
(_utf8mb4 X'e291be', _utf8mb4 X'28313129'),
(_utf8mb4 X'e291bf', _utf8mb4 X'28313229'),
(_utf8mb4 X'e29280', _utf8mb4 X'28313329'),
(_utf8mb4 X'e29281', _utf8mb4 X'28313429'),
(_utf8mb4 X'e29282', _utf8mb4 X'28313529'),
(_utf8mb4 X'e29283', _utf8mb4 X'28313629'),
(_utf8mb4 X'e29284', _utf8mb4 X'28313729'),
(_utf8mb4 X'e29285', _utf8mb4 X'28313829'),
(_utf8mb4 X'e29286', _utf8mb4 X'28313929'),
(_utf8mb4 X'e29287', _utf8mb4 X'28323029'),
(_utf8mb4 X'e29288', _utf8mb4 X'312e'),
(_utf8mb4 X'e29289', _utf8mb4 X'322e'),
(_utf8mb4 X'e2928a', _utf8mb4 X'332e'),
(_utf8mb4 X'e2928b', _utf8mb4 X'342e'),
(_utf8mb4 X'e2928c', _utf8mb4 X'352e'),
(_utf8mb4 X'e2928d', _utf8mb4 X'362e'),
(_utf8mb4 X'e2928e', _utf8mb4 X'372e'),
(_utf8mb4 X'e2928f', _utf8mb4 X'382e'),
(_utf8mb4 X'e29290', _utf8mb4 X'392e'),
(_utf8mb4 X'e29291', _utf8mb4 X'31302e'),
(_utf8mb4 X'e29292', _utf8mb4 X'31312e'),
(_utf8mb4 X'e29293', _utf8mb4 X'31322e'),
(_utf8mb4 X'e29294', _utf8mb4 X'31332e'),
(_utf8mb4 X'e29295', _utf8mb4 X'31342e'),
(_utf8mb4 X'e29296', _utf8mb4 X'31352e'),
(_utf8mb4 X'e29297', _utf8mb4 X'31362e'),
(_utf8mb4 X'e29298', _utf8mb4 X'31372e'),
(_utf8mb4 X'e29299', _utf8mb4 X'31382e'),
(_utf8mb4 X'e2929a', _utf8mb4 X'31392e'),
(_utf8mb4 X'e2929b', _utf8mb4 X'32302e'),
(_utf8mb4 X'e2929c', _utf8mb4 X'286129'),
(_utf8mb4 X'e2929d', _utf8mb4 X'286229'),
(_utf8mb4 X'e2929e', _utf8mb4 X'286329'),
(_utf8mb4 X'e2929f', _utf8mb4 X'286429'),
(_utf8mb4 X'e292a0', _utf8mb4 X'286529'),
(_utf8mb4 X'e292a1', _utf8mb4 X'286629'),
(_utf8mb4 X'e292a2', _utf8mb4 X'286729'),
(_utf8mb4 X'e292a3', _utf8mb4 X'286829'),
(_utf8mb4 X'e292a4', _utf8mb4 X'286929'),
(_utf8mb4 X'e292a5', _utf8mb4 X'286a29'),
(_utf8mb4 X'e292a6', _utf8mb4 X'286b29'),
(_utf8mb4 X'e292a7', _utf8mb4 X'286c29'),
(_utf8mb4 X'e292a8', _utf8mb4 X'286d29'),
(_utf8mb4 X'e292a9', _utf8mb4 X'286e29'),
(_utf8mb4 X'e292aa', _utf8mb4 X'286f29'),
(_utf8mb4 X'e292ab', _utf8mb4 X'287029'),
(_utf8mb4 X'e292ac', _utf8mb4 X'287129'),
(_utf8mb4 X'e292ad', _utf8mb4 X'287229'),
(_utf8mb4 X'e292ae', _utf8mb4 X'287329'),
(_utf8mb4 X'e292af', _utf8mb4 X'287429'),
(_utf8mb4 X'e292b0', _utf8mb4 X'287529'),
(_utf8mb4 X'e292b1', _utf8mb4 X'287629'),
(_utf8mb4 X'e292b2', _utf8mb4 X'287729'),
(_utf8mb4 X'e292b3', _utf8mb4 X'287829'),
(_utf8mb4 X'e292b4', _utf8mb4 X'287929'),
(_utf8mb4 X'e292b5', _utf8mb4 X'287a29'),
(_utf8mb4 X'e292b6', _utf8mb4 X'41'),
(_utf8mb4 X'e292b7', _utf8mb4 X'42'),
(_utf8mb4 X'e292b8', _utf8mb4 X'43'),
(_utf8mb4 X'e292b9', _utf8mb4 X'44'),
(_utf8mb4 X'e292ba', _utf8mb4 X'45'),
(_utf8mb4 X'e292bb', _utf8mb4 X'46'),
(_utf8mb4 X'e292bc', _utf8mb4 X'47'),
(_utf8mb4 X'e292bd', _utf8mb4 X'48'),
(_utf8mb4 X'e292be', _utf8mb4 X'49'),
(_utf8mb4 X'e292bf', _utf8mb4 X'4a'),
(_utf8mb4 X'e29380', _utf8mb4 X'4b'),
(_utf8mb4 X'e29381', _utf8mb4 X'4c'),
(_utf8mb4 X'e29382', _utf8mb4 X'4d'),
(_utf8mb4 X'e29383', _utf8mb4 X'4e'),
(_utf8mb4 X'e29384', _utf8mb4 X'4f'),
(_utf8mb4 X'e29385', _utf8mb4 X'50'),
(_utf8mb4 X'e29386', _utf8mb4 X'51'),
(_utf8mb4 X'e29387', _utf8mb4 X'52'),
(_utf8mb4 X'e29388', _utf8mb4 X'53'),
(_utf8mb4 X'e29389', _utf8mb4 X'54'),
(_utf8mb4 X'e2938a', _utf8mb4 X'55'),
(_utf8mb4 X'e2938b', _utf8mb4 X'56'),
(_utf8mb4 X'e2938c', _utf8mb4 X'57'),
(_utf8mb4 X'e2938d', _utf8mb4 X'58'),
(_utf8mb4 X'e2938e', _utf8mb4 X'59'),
(_utf8mb4 X'e2938f', _utf8mb4 X'5a'),
(_utf8mb4 X'e29390', _utf8mb4 X'61'),
(_utf8mb4 X'e29391', _utf8mb4 X'62'),
(_utf8mb4 X'e29392', _utf8mb4 X'63'),
(_utf8mb4 X'e29393', _utf8mb4 X'64'),
(_utf8mb4 X'e29394', _utf8mb4 X'65'),
(_utf8mb4 X'e29395', _utf8mb4 X'66'),
(_utf8mb4 X'e29396', _utf8mb4 X'67'),
(_utf8mb4 X'e29397', _utf8mb4 X'68'),
(_utf8mb4 X'e29398', _utf8mb4 X'69'),
(_utf8mb4 X'e29399', _utf8mb4 X'6a'),
(_utf8mb4 X'e2939a', _utf8mb4 X'6b'),
(_utf8mb4 X'e2939b', _utf8mb4 X'6c'),
(_utf8mb4 X'e2939c', _utf8mb4 X'6d'),
(_utf8mb4 X'e2939d', _utf8mb4 X'6e'),
(_utf8mb4 X'e2939e', _utf8mb4 X'6f'),
(_utf8mb4 X'e2939f', _utf8mb4 X'70'),
(_utf8mb4 X'e293a0', _utf8mb4 X'71'),
(_utf8mb4 X'e293a1', _utf8mb4 X'72'),
(_utf8mb4 X'e293a2', _utf8mb4 X'73'),
(_utf8mb4 X'e293a3', _utf8mb4 X'74'),
(_utf8mb4 X'e293a4', _utf8mb4 X'75'),
(_utf8mb4 X'e293a5', _utf8mb4 X'76'),
(_utf8mb4 X'e293a6', _utf8mb4 X'77'),
(_utf8mb4 X'e293a7', _utf8mb4 X'78'),
(_utf8mb4 X'e293a8', _utf8mb4 X'79'),
(_utf8mb4 X'e293a9', _utf8mb4 X'7a'),
(_utf8mb4 X'e293aa', _utf8mb4 X'30'),
(_utf8mb4 X'e2ba9f', _utf8mb4 X'e6af8d'),
(_utf8mb4 X'e2bbb3', _utf8mb4 X'e9be9f'),
(_utf8mb4 X'e2bc80', _utf8mb4 X'e4b880'),
(_utf8mb4 X'e2bc81', _utf8mb4 X'e4b8a8'),
(_utf8mb4 X'e2bc82', _utf8mb4 X'e4b8b6'),
(_utf8mb4 X'e2bc83', _utf8mb4 X'e4b8bf'),
(_utf8mb4 X'e2bc84', _utf8mb4 X'e4b999'),
(_utf8mb4 X'e2bc85', _utf8mb4 X'e4ba85'),
(_utf8mb4 X'e2bc86', _utf8mb4 X'e4ba8c'),
(_utf8mb4 X'e2bc87', _utf8mb4 X'e4baa0'),
(_utf8mb4 X'e2bc88', _utf8mb4 X'e4baba'),
(_utf8mb4 X'e2bc89', _utf8mb4 X'e584bf'),
(_utf8mb4 X'e2bc8a', _utf8mb4 X'e585a5'),
(_utf8mb4 X'e2bc8b', _utf8mb4 X'e585ab'),
(_utf8mb4 X'e2bc8c', _utf8mb4 X'e58682'),
(_utf8mb4 X'e2bc8d', _utf8mb4 X'e58696'),
(_utf8mb4 X'e2bc8e', _utf8mb4 X'e586ab'),
(_utf8mb4 X'e2bc8f', _utf8mb4 X'e587a0'),
(_utf8mb4 X'e2bc90', _utf8mb4 X'e587b5'),
(_utf8mb4 X'e2bc91', _utf8mb4 X'e58880'),
(_utf8mb4 X'e2bc92', _utf8mb4 X'e58a9b'),
(_utf8mb4 X'e2bc93', _utf8mb4 X'e58bb9'),
(_utf8mb4 X'e2bc94', _utf8mb4 X'e58c95'),
(_utf8mb4 X'e2bc95', _utf8mb4 X'e58c9a'),
(_utf8mb4 X'e2bc96', _utf8mb4 X'e58cb8'),
(_utf8mb4 X'e2bc97', _utf8mb4 X'e58d81'),
(_utf8mb4 X'e2bc98', _utf8mb4 X'e58d9c'),
(_utf8mb4 X'e2bc99', _utf8mb4 X'e58da9'),
(_utf8mb4 X'e2bc9a', _utf8mb4 X'e58e82'),
(_utf8mb4 X'e2bc9b', _utf8mb4 X'e58eb6'),
(_utf8mb4 X'e2bc9c', _utf8mb4 X'e58f88'),
(_utf8mb4 X'e2bc9d', _utf8mb4 X'e58fa3'),
(_utf8mb4 X'e2bc9e', _utf8mb4 X'e59b97'),
(_utf8mb4 X'e2bc9f', _utf8mb4 X'e59c9f'),
(_utf8mb4 X'e2bca0', _utf8mb4 X'e5a3ab'),
(_utf8mb4 X'e2bca1', _utf8mb4 X'e5a482'),
(_utf8mb4 X'e2bca2', _utf8mb4 X'e5a48a'),
(_utf8mb4 X'e2bca3', _utf8mb4 X'e5a495'),
(_utf8mb4 X'e2bca4', _utf8mb4 X'e5a4a7'),
(_utf8mb4 X'e2bca5', _utf8mb4 X'e5a5b3'),
(_utf8mb4 X'e2bca6', _utf8mb4 X'e5ad90'),
(_utf8mb4 X'e2bca7', _utf8mb4 X'e5ae80'),
(_utf8mb4 X'e2bca8', _utf8mb4 X'e5afb8'),
(_utf8mb4 X'e2bca9', _utf8mb4 X'e5b08f'),
(_utf8mb4 X'e2bcaa', _utf8mb4 X'e5b0a2'),
(_utf8mb4 X'e2bcab', _utf8mb4 X'e5b0b8'),
(_utf8mb4 X'e2bcac', _utf8mb4 X'e5b1ae'),
(_utf8mb4 X'e2bcad', _utf8mb4 X'e5b1b1'),
(_utf8mb4 X'e2bcae', _utf8mb4 X'e5b79b'),
(_utf8mb4 X'e2bcaf', _utf8mb4 X'e5b7a5'),
(_utf8mb4 X'e2bcb0', _utf8mb4 X'e5b7b1'),
(_utf8mb4 X'e2bcb1', _utf8mb4 X'e5b7be'),
(_utf8mb4 X'e2bcb2', _utf8mb4 X'e5b9b2'),
(_utf8mb4 X'e2bcb3', _utf8mb4 X'e5b9ba'),
(_utf8mb4 X'e2bcb4', _utf8mb4 X'e5b9bf'),
(_utf8mb4 X'e2bcb5', _utf8mb4 X'e5bbb4'),
(_utf8mb4 X'e2bcb6', _utf8mb4 X'e5bbbe'),
(_utf8mb4 X'e2bcb7', _utf8mb4 X'e5bc8b'),
(_utf8mb4 X'e2bcb8', _utf8mb4 X'e5bc93'),
(_utf8mb4 X'e2bcb9', _utf8mb4 X'e5bd90'),
(_utf8mb4 X'e2bcba', _utf8mb4 X'e5bda1'),
(_utf8mb4 X'e2bcbb', _utf8mb4 X'e5bdb3'),
(_utf8mb4 X'e2bcbc', _utf8mb4 X'e5bf83'),
(_utf8mb4 X'e2bcbd', _utf8mb4 X'e68888'),
(_utf8mb4 X'e2bcbe', _utf8mb4 X'e688b6'),
(_utf8mb4 X'e2bcbf', _utf8mb4 X'e6898b'),
(_utf8mb4 X'e2bd80', _utf8mb4 X'e694af'),
(_utf8mb4 X'e2bd81', _utf8mb4 X'e694b4'),
(_utf8mb4 X'e2bd82', _utf8mb4 X'e69687'),
(_utf8mb4 X'e2bd83', _utf8mb4 X'e69697'),
(_utf8mb4 X'e2bd84', _utf8mb4 X'e696a4'),
(_utf8mb4 X'e2bd85', _utf8mb4 X'e696b9'),
(_utf8mb4 X'e2bd86', _utf8mb4 X'e697a0'),
(_utf8mb4 X'e2bd87', _utf8mb4 X'e697a5'),
(_utf8mb4 X'e2bd88', _utf8mb4 X'e69bb0'),
(_utf8mb4 X'e2bd89', _utf8mb4 X'e69c88'),
(_utf8mb4 X'e2bd8a', _utf8mb4 X'e69ca8'),
(_utf8mb4 X'e2bd8b', _utf8mb4 X'e6aca0'),
(_utf8mb4 X'e2bd8c', _utf8mb4 X'e6ada2'),
(_utf8mb4 X'e2bd8d', _utf8mb4 X'e6adb9'),
(_utf8mb4 X'e2bd8e', _utf8mb4 X'e6aeb3'),
(_utf8mb4 X'e2bd8f', _utf8mb4 X'e6af8b'),
(_utf8mb4 X'e2bd90', _utf8mb4 X'e6af94'),
(_utf8mb4 X'e2bd91', _utf8mb4 X'e6af9b'),
(_utf8mb4 X'e2bd92', _utf8mb4 X'e6b08f'),
(_utf8mb4 X'e2bd93', _utf8mb4 X'e6b094'),
(_utf8mb4 X'e2bd94', _utf8mb4 X'e6b0b4'),
(_utf8mb4 X'e2bd95', _utf8mb4 X'e781ab'),
(_utf8mb4 X'e2bd96', _utf8mb4 X'e788aa'),
(_utf8mb4 X'e2bd97', _utf8mb4 X'e788b6'),
(_utf8mb4 X'e2bd98', _utf8mb4 X'e788bb'),
(_utf8mb4 X'e2bd99', _utf8mb4 X'e788bf'),
(_utf8mb4 X'e2bd9a', _utf8mb4 X'e78987'),
(_utf8mb4 X'e2bd9b', _utf8mb4 X'e78999'),
(_utf8mb4 X'e2bd9c', _utf8mb4 X'e7899b'),
(_utf8mb4 X'e2bd9d', _utf8mb4 X'e78aac'),
(_utf8mb4 X'e2bd9e', _utf8mb4 X'e78e84'),
(_utf8mb4 X'e2bd9f', _utf8mb4 X'e78e89'),
(_utf8mb4 X'e2bda0', _utf8mb4 X'e7939c'),
(_utf8mb4 X'e2bda1', _utf8mb4 X'e793a6'),
(_utf8mb4 X'e2bda2', _utf8mb4 X'e79498'),
(_utf8mb4 X'e2bda3', _utf8mb4 X'e7949f'),
(_utf8mb4 X'e2bda4', _utf8mb4 X'e794a8'),
(_utf8mb4 X'e2bda5', _utf8mb4 X'e794b0'),
(_utf8mb4 X'e2bda6', _utf8mb4 X'e7968b'),
(_utf8mb4 X'e2bda7', _utf8mb4 X'e79692'),
(_utf8mb4 X'e2bda8', _utf8mb4 X'e799b6'),
(_utf8mb4 X'e2bda9', _utf8mb4 X'e799bd'),
(_utf8mb4 X'e2bdaa', _utf8mb4 X'e79aae'),
(_utf8mb4 X'e2bdab', _utf8mb4 X'e79abf'),
(_utf8mb4 X'e2bdac', _utf8mb4 X'e79bae'),
(_utf8mb4 X'e2bdad', _utf8mb4 X'e79f9b'),
(_utf8mb4 X'e2bdae', _utf8mb4 X'e79fa2'),
(_utf8mb4 X'e2bdaf', _utf8mb4 X'e79fb3'),
(_utf8mb4 X'e2bdb0', _utf8mb4 X'e7a4ba'),
(_utf8mb4 X'e2bdb1', _utf8mb4 X'e7a6b8'),
(_utf8mb4 X'e2bdb2', _utf8mb4 X'e7a6be'),
(_utf8mb4 X'e2bdb3', _utf8mb4 X'e7a9b4'),
(_utf8mb4 X'e2bdb4', _utf8mb4 X'e7ab8b'),
(_utf8mb4 X'e2bdb5', _utf8mb4 X'e7abb9'),
(_utf8mb4 X'e2bdb6', _utf8mb4 X'e7b1b3'),
(_utf8mb4 X'e2bdb7', _utf8mb4 X'e7b3b8'),
(_utf8mb4 X'e2bdb8', _utf8mb4 X'e7bcb6'),
(_utf8mb4 X'e2bdb9', _utf8mb4 X'e7bd91'),
(_utf8mb4 X'e2bdba', _utf8mb4 X'e7be8a'),
(_utf8mb4 X'e2bdbb', _utf8mb4 X'e7bebd'),
(_utf8mb4 X'e2bdbc', _utf8mb4 X'e88081'),
(_utf8mb4 X'e2bdbd', _utf8mb4 X'e8808c'),
(_utf8mb4 X'e2bdbe', _utf8mb4 X'e88092'),
(_utf8mb4 X'e2bdbf', _utf8mb4 X'e880b3'),
(_utf8mb4 X'e2be80', _utf8mb4 X'e881bf'),
(_utf8mb4 X'e2be81', _utf8mb4 X'e88289'),
(_utf8mb4 X'e2be82', _utf8mb4 X'e887a3'),
(_utf8mb4 X'e2be83', _utf8mb4 X'e887aa'),
(_utf8mb4 X'e2be84', _utf8mb4 X'e887b3'),
(_utf8mb4 X'e2be85', _utf8mb4 X'e887bc'),
(_utf8mb4 X'e2be86', _utf8mb4 X'e8888c'),
(_utf8mb4 X'e2be87', _utf8mb4 X'e8889b'),
(_utf8mb4 X'e2be88', _utf8mb4 X'e8889f'),
(_utf8mb4 X'e2be89', _utf8mb4 X'e889ae'),
(_utf8mb4 X'e2be8a', _utf8mb4 X'e889b2'),
(_utf8mb4 X'e2be8b', _utf8mb4 X'e889b8'),
(_utf8mb4 X'e2be8c', _utf8mb4 X'e8998d'),
(_utf8mb4 X'e2be8d', _utf8mb4 X'e899ab'),
(_utf8mb4 X'e2be8e', _utf8mb4 X'e8a180'),
(_utf8mb4 X'e2be8f', _utf8mb4 X'e8a18c'),
(_utf8mb4 X'e2be90', _utf8mb4 X'e8a1a3'),
(_utf8mb4 X'e2be91', _utf8mb4 X'e8a5be'),
(_utf8mb4 X'e2be92', _utf8mb4 X'e8a68b'),
(_utf8mb4 X'e2be93', _utf8mb4 X'e8a792'),
(_utf8mb4 X'e2be94', _utf8mb4 X'e8a880'),
(_utf8mb4 X'e2be95', _utf8mb4 X'e8b0b7'),
(_utf8mb4 X'e2be96', _utf8mb4 X'e8b186'),
(_utf8mb4 X'e2be97', _utf8mb4 X'e8b195'),
(_utf8mb4 X'e2be98', _utf8mb4 X'e8b1b8'),
(_utf8mb4 X'e2be99', _utf8mb4 X'e8b29d'),
(_utf8mb4 X'e2be9a', _utf8mb4 X'e8b5a4'),
(_utf8mb4 X'e2be9b', _utf8mb4 X'e8b5b0'),
(_utf8mb4 X'e2be9c', _utf8mb4 X'e8b6b3'),
(_utf8mb4 X'e2be9d', _utf8mb4 X'e8baab'),
(_utf8mb4 X'e2be9e', _utf8mb4 X'e8bb8a'),
(_utf8mb4 X'e2be9f', _utf8mb4 X'e8be9b'),
(_utf8mb4 X'e2bea0', _utf8mb4 X'e8beb0'),
(_utf8mb4 X'e2bea1', _utf8mb4 X'e8beb5'),
(_utf8mb4 X'e2bea2', _utf8mb4 X'e98291'),
(_utf8mb4 X'e2bea3', _utf8mb4 X'e98589'),
(_utf8mb4 X'e2bea4', _utf8mb4 X'e98786'),
(_utf8mb4 X'e2bea5', _utf8mb4 X'e9878c'),
(_utf8mb4 X'e2bea6', _utf8mb4 X'e98791'),
(_utf8mb4 X'e2bea7', _utf8mb4 X'e995b7'),
(_utf8mb4 X'e2bea8', _utf8mb4 X'e99680'),
(_utf8mb4 X'e2bea9', _utf8mb4 X'e9989c');
INSERT INTO nayose_compat (ch, to_str) VALUES
(_utf8mb4 X'e2beaa', _utf8mb4 X'e99ab6'),
(_utf8mb4 X'e2beab', _utf8mb4 X'e99ab9'),
(_utf8mb4 X'e2beac', _utf8mb4 X'e99ba8'),
(_utf8mb4 X'e2bead', _utf8mb4 X'e99d91'),
(_utf8mb4 X'e2beae', _utf8mb4 X'e99d9e'),
(_utf8mb4 X'e2beaf', _utf8mb4 X'e99da2'),
(_utf8mb4 X'e2beb0', _utf8mb4 X'e99da9'),
(_utf8mb4 X'e2beb1', _utf8mb4 X'e99f8b'),
(_utf8mb4 X'e2beb2', _utf8mb4 X'e99fad'),
(_utf8mb4 X'e2beb3', _utf8mb4 X'e99fb3'),
(_utf8mb4 X'e2beb4', _utf8mb4 X'e9a081'),
(_utf8mb4 X'e2beb5', _utf8mb4 X'e9a2a8'),
(_utf8mb4 X'e2beb6', _utf8mb4 X'e9a39b'),
(_utf8mb4 X'e2beb7', _utf8mb4 X'e9a39f'),
(_utf8mb4 X'e2beb8', _utf8mb4 X'e9a696'),
(_utf8mb4 X'e2beb9', _utf8mb4 X'e9a699'),
(_utf8mb4 X'e2beba', _utf8mb4 X'e9a6ac'),
(_utf8mb4 X'e2bebb', _utf8mb4 X'e9aaa8'),
(_utf8mb4 X'e2bebc', _utf8mb4 X'e9ab98'),
(_utf8mb4 X'e2bebd', _utf8mb4 X'e9ab9f'),
(_utf8mb4 X'e2bebe', _utf8mb4 X'e9aca5'),
(_utf8mb4 X'e2bebf', _utf8mb4 X'e9acaf'),
(_utf8mb4 X'e2bf80', _utf8mb4 X'e9acb2'),
(_utf8mb4 X'e2bf81', _utf8mb4 X'e9acbc'),
(_utf8mb4 X'e2bf82', _utf8mb4 X'e9ad9a'),
(_utf8mb4 X'e2bf83', _utf8mb4 X'e9b3a5'),
(_utf8mb4 X'e2bf84', _utf8mb4 X'e9b9b5'),
(_utf8mb4 X'e2bf85', _utf8mb4 X'e9b9bf'),
(_utf8mb4 X'e2bf86', _utf8mb4 X'e9baa5'),
(_utf8mb4 X'e2bf87', _utf8mb4 X'e9babb'),
(_utf8mb4 X'e2bf88', _utf8mb4 X'e9bb83'),
(_utf8mb4 X'e2bf89', _utf8mb4 X'e9bb8d'),
(_utf8mb4 X'e2bf8a', _utf8mb4 X'e9bb91'),
(_utf8mb4 X'e2bf8b', _utf8mb4 X'e9bbb9'),
(_utf8mb4 X'e2bf8c', _utf8mb4 X'e9bbbd'),
(_utf8mb4 X'e2bf8d', _utf8mb4 X'e9bc8e'),
(_utf8mb4 X'e2bf8e', _utf8mb4 X'e9bc93'),
(_utf8mb4 X'e2bf8f', _utf8mb4 X'e9bca0'),
(_utf8mb4 X'e2bf90', _utf8mb4 X'e9bcbb'),
(_utf8mb4 X'e2bf91', _utf8mb4 X'e9bd8a'),
(_utf8mb4 X'e2bf92', _utf8mb4 X'e9bd92'),
(_utf8mb4 X'e2bf93', _utf8mb4 X'e9be8d'),
(_utf8mb4 X'e2bf94', _utf8mb4 X'e9be9c'),
(_utf8mb4 X'e2bf95', _utf8mb4 X'e9bea0'),
(_utf8mb4 X'e380b6', _utf8mb4 X'e38092'),
(_utf8mb4 X'e380b8', _utf8mb4 X'e58d81'),
(_utf8mb4 X'e380b9', _utf8mb4 X'e58d84'),
(_utf8mb4 X'e380ba', _utf8mb4 X'e58d85'),
(_utf8mb4 X'e388a0', _utf8mb4 X'28e4b88029'),
(_utf8mb4 X'e388a1', _utf8mb4 X'28e4ba8c29'),
(_utf8mb4 X'e388a2', _utf8mb4 X'28e4b88929'),
(_utf8mb4 X'e388a3', _utf8mb4 X'28e59b9b29'),
(_utf8mb4 X'e388a4', _utf8mb4 X'28e4ba9429'),
(_utf8mb4 X'e388a5', _utf8mb4 X'28e585ad29'),
(_utf8mb4 X'e388a6', _utf8mb4 X'28e4b88329'),
(_utf8mb4 X'e388a7', _utf8mb4 X'28e585ab29'),
(_utf8mb4 X'e388a8', _utf8mb4 X'28e4b99d29'),
(_utf8mb4 X'e388a9', _utf8mb4 X'28e58d8129'),
(_utf8mb4 X'e388aa', _utf8mb4 X'28e69c8829'),
(_utf8mb4 X'e388ab', _utf8mb4 X'28e781ab29'),
(_utf8mb4 X'e388ac', _utf8mb4 X'28e6b0b429'),
(_utf8mb4 X'e388ad', _utf8mb4 X'28e69ca829'),
(_utf8mb4 X'e388ae', _utf8mb4 X'28e9879129'),
(_utf8mb4 X'e388af', _utf8mb4 X'28e59c9f29'),
(_utf8mb4 X'e388b0', _utf8mb4 X'28e697a529'),
(_utf8mb4 X'e388b1', _utf8mb4 X'28e6a0aa29'),
(_utf8mb4 X'e388b2', _utf8mb4 X'28e69c8929'),
(_utf8mb4 X'e388b3', _utf8mb4 X'28e7a4be29'),
(_utf8mb4 X'e388b4', _utf8mb4 X'28e5908d29'),
(_utf8mb4 X'e388b5', _utf8mb4 X'28e789b929'),
(_utf8mb4 X'e388b6', _utf8mb4 X'28e8b2a129'),
(_utf8mb4 X'e388b7', _utf8mb4 X'28e7a59d29'),
(_utf8mb4 X'e388b8', _utf8mb4 X'28e58ab429'),
(_utf8mb4 X'e388b9', _utf8mb4 X'28e4bba329'),
(_utf8mb4 X'e388ba', _utf8mb4 X'28e591bc29'),
(_utf8mb4 X'e388bb', _utf8mb4 X'28e5ada629'),
(_utf8mb4 X'e388bc', _utf8mb4 X'28e79ba329'),
(_utf8mb4 X'e388bd', _utf8mb4 X'28e4bc8129'),
(_utf8mb4 X'e388be', _utf8mb4 X'28e8b38729'),
(_utf8mb4 X'e388bf', _utf8mb4 X'28e58d9429'),
(_utf8mb4 X'e38980', _utf8mb4 X'28e7a5ad29'),
(_utf8mb4 X'e38981', _utf8mb4 X'28e4bc9129'),
(_utf8mb4 X'e38982', _utf8mb4 X'28e887aa29'),
(_utf8mb4 X'e38983', _utf8mb4 X'28e887b329'),
(_utf8mb4 X'e38984', _utf8mb4 X'e5958f'),
(_utf8mb4 X'e38985', _utf8mb4 X'e5b9bc'),
(_utf8mb4 X'e38986', _utf8mb4 X'e69687'),
(_utf8mb4 X'e38987', _utf8mb4 X'e7ae8f'),
(_utf8mb4 X'e38990', _utf8mb4 X'505445'),
(_utf8mb4 X'e38991', _utf8mb4 X'3231'),
(_utf8mb4 X'e38992', _utf8mb4 X'3232'),
(_utf8mb4 X'e38993', _utf8mb4 X'3233'),
(_utf8mb4 X'e38994', _utf8mb4 X'3234'),
(_utf8mb4 X'e38995', _utf8mb4 X'3235'),
(_utf8mb4 X'e38996', _utf8mb4 X'3236'),
(_utf8mb4 X'e38997', _utf8mb4 X'3237'),
(_utf8mb4 X'e38998', _utf8mb4 X'3238'),
(_utf8mb4 X'e38999', _utf8mb4 X'3239'),
(_utf8mb4 X'e3899a', _utf8mb4 X'3330'),
(_utf8mb4 X'e3899b', _utf8mb4 X'3331'),
(_utf8mb4 X'e3899c', _utf8mb4 X'3332'),
(_utf8mb4 X'e3899d', _utf8mb4 X'3333'),
(_utf8mb4 X'e3899e', _utf8mb4 X'3334'),
(_utf8mb4 X'e3899f', _utf8mb4 X'3335'),
(_utf8mb4 X'e38a80', _utf8mb4 X'e4b880'),
(_utf8mb4 X'e38a81', _utf8mb4 X'e4ba8c'),
(_utf8mb4 X'e38a82', _utf8mb4 X'e4b889'),
(_utf8mb4 X'e38a83', _utf8mb4 X'e59b9b'),
(_utf8mb4 X'e38a84', _utf8mb4 X'e4ba94'),
(_utf8mb4 X'e38a85', _utf8mb4 X'e585ad'),
(_utf8mb4 X'e38a86', _utf8mb4 X'e4b883'),
(_utf8mb4 X'e38a87', _utf8mb4 X'e585ab'),
(_utf8mb4 X'e38a88', _utf8mb4 X'e4b99d'),
(_utf8mb4 X'e38a89', _utf8mb4 X'e58d81'),
(_utf8mb4 X'e38a8a', _utf8mb4 X'e69c88'),
(_utf8mb4 X'e38a8b', _utf8mb4 X'e781ab'),
(_utf8mb4 X'e38a8c', _utf8mb4 X'e6b0b4'),
(_utf8mb4 X'e38a8d', _utf8mb4 X'e69ca8'),
(_utf8mb4 X'e38a8e', _utf8mb4 X'e98791'),
(_utf8mb4 X'e38a8f', _utf8mb4 X'e59c9f'),
(_utf8mb4 X'e38a90', _utf8mb4 X'e697a5'),
(_utf8mb4 X'e38a91', _utf8mb4 X'e6a0aa'),
(_utf8mb4 X'e38a92', _utf8mb4 X'e69c89'),
(_utf8mb4 X'e38a93', _utf8mb4 X'e7a4be'),
(_utf8mb4 X'e38a94', _utf8mb4 X'e5908d'),
(_utf8mb4 X'e38a95', _utf8mb4 X'e789b9'),
(_utf8mb4 X'e38a96', _utf8mb4 X'e8b2a1'),
(_utf8mb4 X'e38a97', _utf8mb4 X'e7a59d'),
(_utf8mb4 X'e38a98', _utf8mb4 X'e58ab4'),
(_utf8mb4 X'e38a99', _utf8mb4 X'e7a798'),
(_utf8mb4 X'e38a9a', _utf8mb4 X'e794b7'),
(_utf8mb4 X'e38a9b', _utf8mb4 X'e5a5b3'),
(_utf8mb4 X'e38a9c', _utf8mb4 X'e981a9'),
(_utf8mb4 X'e38a9d', _utf8mb4 X'e584aa'),
(_utf8mb4 X'e38a9e', _utf8mb4 X'e58db0'),
(_utf8mb4 X'e38a9f', _utf8mb4 X'e6b3a8'),
(_utf8mb4 X'e38aa0', _utf8mb4 X'e9a085'),
(_utf8mb4 X'e38aa1', _utf8mb4 X'e4bc91'),
(_utf8mb4 X'e38aa2', _utf8mb4 X'e58699'),
(_utf8mb4 X'e38aa3', _utf8mb4 X'e6ada3'),
(_utf8mb4 X'e38aa4', _utf8mb4 X'e4b88a'),
(_utf8mb4 X'e38aa5', _utf8mb4 X'e4b8ad'),
(_utf8mb4 X'e38aa6', _utf8mb4 X'e4b88b'),
(_utf8mb4 X'e38aa7', _utf8mb4 X'e5b7a6'),
(_utf8mb4 X'e38aa8', _utf8mb4 X'e58fb3'),
(_utf8mb4 X'e38aa9', _utf8mb4 X'e58cbb'),
(_utf8mb4 X'e38aaa', _utf8mb4 X'e5ae97'),
(_utf8mb4 X'e38aab', _utf8mb4 X'e5ada6'),
(_utf8mb4 X'e38aac', _utf8mb4 X'e79ba3'),
(_utf8mb4 X'e38aad', _utf8mb4 X'e4bc81'),
(_utf8mb4 X'e38aae', _utf8mb4 X'e8b387'),
(_utf8mb4 X'e38aaf', _utf8mb4 X'e58d94'),
(_utf8mb4 X'e38ab0', _utf8mb4 X'e5a49c'),
(_utf8mb4 X'e38ab1', _utf8mb4 X'3336'),
(_utf8mb4 X'e38ab2', _utf8mb4 X'3337'),
(_utf8mb4 X'e38ab3', _utf8mb4 X'3338'),
(_utf8mb4 X'e38ab4', _utf8mb4 X'3339'),
(_utf8mb4 X'e38ab5', _utf8mb4 X'3430'),
(_utf8mb4 X'e38ab6', _utf8mb4 X'3431'),
(_utf8mb4 X'e38ab7', _utf8mb4 X'3432'),
(_utf8mb4 X'e38ab8', _utf8mb4 X'3433'),
(_utf8mb4 X'e38ab9', _utf8mb4 X'3434'),
(_utf8mb4 X'e38aba', _utf8mb4 X'3435'),
(_utf8mb4 X'e38abb', _utf8mb4 X'3436'),
(_utf8mb4 X'e38abc', _utf8mb4 X'3437'),
(_utf8mb4 X'e38abd', _utf8mb4 X'3438'),
(_utf8mb4 X'e38abe', _utf8mb4 X'3439'),
(_utf8mb4 X'e38abf', _utf8mb4 X'3530'),
(_utf8mb4 X'e38b80', _utf8mb4 X'31e69c88'),
(_utf8mb4 X'e38b81', _utf8mb4 X'32e69c88'),
(_utf8mb4 X'e38b82', _utf8mb4 X'33e69c88'),
(_utf8mb4 X'e38b83', _utf8mb4 X'34e69c88'),
(_utf8mb4 X'e38b84', _utf8mb4 X'35e69c88'),
(_utf8mb4 X'e38b85', _utf8mb4 X'36e69c88'),
(_utf8mb4 X'e38b86', _utf8mb4 X'37e69c88'),
(_utf8mb4 X'e38b87', _utf8mb4 X'38e69c88'),
(_utf8mb4 X'e38b88', _utf8mb4 X'39e69c88'),
(_utf8mb4 X'e38b89', _utf8mb4 X'3130e69c88'),
(_utf8mb4 X'e38b8a', _utf8mb4 X'3131e69c88'),
(_utf8mb4 X'e38b8b', _utf8mb4 X'3132e69c88'),
(_utf8mb4 X'e38b8c', _utf8mb4 X'4867'),
(_utf8mb4 X'e38b8d', _utf8mb4 X'657267'),
(_utf8mb4 X'e38b8e', _utf8mb4 X'6556'),
(_utf8mb4 X'e38b8f', _utf8mb4 X'4c5444'),
(_utf8mb4 X'e38b90', _utf8mb4 X'e382a2'),
(_utf8mb4 X'e38b91', _utf8mb4 X'e382a4'),
(_utf8mb4 X'e38b92', _utf8mb4 X'e382a6'),
(_utf8mb4 X'e38b93', _utf8mb4 X'e382a8'),
(_utf8mb4 X'e38b94', _utf8mb4 X'e382aa'),
(_utf8mb4 X'e38b95', _utf8mb4 X'e382ab'),
(_utf8mb4 X'e38b96', _utf8mb4 X'e382ad'),
(_utf8mb4 X'e38b97', _utf8mb4 X'e382af'),
(_utf8mb4 X'e38b98', _utf8mb4 X'e382b1'),
(_utf8mb4 X'e38b99', _utf8mb4 X'e382b3'),
(_utf8mb4 X'e38b9a', _utf8mb4 X'e382b5'),
(_utf8mb4 X'e38b9b', _utf8mb4 X'e382b7'),
(_utf8mb4 X'e38b9c', _utf8mb4 X'e382b9'),
(_utf8mb4 X'e38b9d', _utf8mb4 X'e382bb'),
(_utf8mb4 X'e38b9e', _utf8mb4 X'e382bd'),
(_utf8mb4 X'e38b9f', _utf8mb4 X'e382bf'),
(_utf8mb4 X'e38ba0', _utf8mb4 X'e38381'),
(_utf8mb4 X'e38ba1', _utf8mb4 X'e38384'),
(_utf8mb4 X'e38ba2', _utf8mb4 X'e38386'),
(_utf8mb4 X'e38ba3', _utf8mb4 X'e38388'),
(_utf8mb4 X'e38ba4', _utf8mb4 X'e3838a'),
(_utf8mb4 X'e38ba5', _utf8mb4 X'e3838b'),
(_utf8mb4 X'e38ba6', _utf8mb4 X'e3838c'),
(_utf8mb4 X'e38ba7', _utf8mb4 X'e3838d'),
(_utf8mb4 X'e38ba8', _utf8mb4 X'e3838e'),
(_utf8mb4 X'e38ba9', _utf8mb4 X'e3838f'),
(_utf8mb4 X'e38baa', _utf8mb4 X'e38392'),
(_utf8mb4 X'e38bab', _utf8mb4 X'e38395'),
(_utf8mb4 X'e38bac', _utf8mb4 X'e38398'),
(_utf8mb4 X'e38bad', _utf8mb4 X'e3839b'),
(_utf8mb4 X'e38bae', _utf8mb4 X'e3839e'),
(_utf8mb4 X'e38baf', _utf8mb4 X'e3839f'),
(_utf8mb4 X'e38bb0', _utf8mb4 X'e383a0'),
(_utf8mb4 X'e38bb1', _utf8mb4 X'e383a1'),
(_utf8mb4 X'e38bb2', _utf8mb4 X'e383a2'),
(_utf8mb4 X'e38bb3', _utf8mb4 X'e383a4'),
(_utf8mb4 X'e38bb4', _utf8mb4 X'e383a6'),
(_utf8mb4 X'e38bb5', _utf8mb4 X'e383a8'),
(_utf8mb4 X'e38bb6', _utf8mb4 X'e383a9'),
(_utf8mb4 X'e38bb7', _utf8mb4 X'e383aa'),
(_utf8mb4 X'e38bb8', _utf8mb4 X'e383ab'),
(_utf8mb4 X'e38bb9', _utf8mb4 X'e383ac'),
(_utf8mb4 X'e38bba', _utf8mb4 X'e383ad'),
(_utf8mb4 X'e38bbb', _utf8mb4 X'e383af'),
(_utf8mb4 X'e38bbc', _utf8mb4 X'e383b0'),
(_utf8mb4 X'e38bbd', _utf8mb4 X'e383b1'),
(_utf8mb4 X'e38bbe', _utf8mb4 X'e383b2'),
(_utf8mb4 X'e38bbf', _utf8mb4 X'e4bba4e5928c'),
(_utf8mb4 X'e38c80', _utf8mb4 X'e382a2e38391e383bce38388'),
(_utf8mb4 X'e38c81', _utf8mb4 X'e382a2e383abe38395e382a1'),
(_utf8mb4 X'e38c82', _utf8mb4 X'e382a2e383b3e3839ae382a2'),
(_utf8mb4 X'e38c83', _utf8mb4 X'e382a2e383bce383ab'),
(_utf8mb4 X'e38c84', _utf8mb4 X'e382a4e3838be383b3e382b0'),
(_utf8mb4 X'e38c85', _utf8mb4 X'e382a4e383b3e38381'),
(_utf8mb4 X'e38c86', _utf8mb4 X'e382a6e382a9e383b3'),
(_utf8mb4 X'e38c87', _utf8mb4 X'e382a8e382b9e382afe383bce38389'),
(_utf8mb4 X'e38c88', _utf8mb4 X'e382a8e383bce382abe383bc'),
(_utf8mb4 X'e38c89', _utf8mb4 X'e382aae383b3e382b9'),
(_utf8mb4 X'e38c8a', _utf8mb4 X'e382aae383bce383a0'),
(_utf8mb4 X'e38c8b', _utf8mb4 X'e382abe382a4e383aa'),
(_utf8mb4 X'e38c8c', _utf8mb4 X'e382abe383a9e38383e38388'),
(_utf8mb4 X'e38c8d', _utf8mb4 X'e382abe383ade383aae383bc'),
(_utf8mb4 X'e38c8e', _utf8mb4 X'e382ace383ade383b3'),
(_utf8mb4 X'e38c8f', _utf8mb4 X'e382ace383b3e3839e'),
(_utf8mb4 X'e38c90', _utf8mb4 X'e382aee382ac'),
(_utf8mb4 X'e38c91', _utf8mb4 X'e382aee3838be383bc'),
(_utf8mb4 X'e38c92', _utf8mb4 X'e382ade383a5e383aae383bc'),
(_utf8mb4 X'e38c93', _utf8mb4 X'e382aee383abe38380e383bc'),
(_utf8mb4 X'e38c94', _utf8mb4 X'e382ade383ad'),
(_utf8mb4 X'e38c95', _utf8mb4 X'e382ade383ade382b0e383a9e383a0'),
(_utf8mb4 X'e38c96', _utf8mb4 X'e382ade383ade383a1e383bce38388e383ab'),
(_utf8mb4 X'e38c97', _utf8mb4 X'e382ade383ade383afe38383e38388'),
(_utf8mb4 X'e38c98', _utf8mb4 X'e382b0e383a9e383a0'),
(_utf8mb4 X'e38c99', _utf8mb4 X'e382b0e383a9e383a0e38388e383b3'),
(_utf8mb4 X'e38c9a', _utf8mb4 X'e382afe383abe382bce382a4e383ad'),
(_utf8mb4 X'e38c9b', _utf8mb4 X'e382afe383ade383bce3838d'),
(_utf8mb4 X'e38c9c', _utf8mb4 X'e382b1e383bce382b9'),
(_utf8mb4 X'e38c9d', _utf8mb4 X'e382b3e383abe3838a'),
(_utf8mb4 X'e38c9e', _utf8mb4 X'e382b3e383bce3839d'),
(_utf8mb4 X'e38c9f', _utf8mb4 X'e382b5e382a4e382afe383ab'),
(_utf8mb4 X'e38ca0', _utf8mb4 X'e382b5e383b3e38381e383bce383a0'),
(_utf8mb4 X'e38ca1', _utf8mb4 X'e382b7e383aae383b3e382b0'),
(_utf8mb4 X'e38ca2', _utf8mb4 X'e382bbe383b3e38381'),
(_utf8mb4 X'e38ca3', _utf8mb4 X'e382bbe383b3e38388'),
(_utf8mb4 X'e38ca4', _utf8mb4 X'e38380e383bce382b9'),
(_utf8mb4 X'e38ca5', _utf8mb4 X'e38387e382b7'),
(_utf8mb4 X'e38ca6', _utf8mb4 X'e38389e383ab'),
(_utf8mb4 X'e38ca7', _utf8mb4 X'e38388e383b3'),
(_utf8mb4 X'e38ca8', _utf8mb4 X'e3838ae3838e'),
(_utf8mb4 X'e38ca9', _utf8mb4 X'e3838ee38383e38388'),
(_utf8mb4 X'e38caa', _utf8mb4 X'e3838fe382a4e38384'),
(_utf8mb4 X'e38cab', _utf8mb4 X'e38391e383bce382bbe383b3e38388'),
(_utf8mb4 X'e38cac', _utf8mb4 X'e38391e383bce38384'),
(_utf8mb4 X'e38cad', _utf8mb4 X'e38390e383bce383ace383ab'),
(_utf8mb4 X'e38cae', _utf8mb4 X'e38394e382a2e382b9e38388e383ab'),
(_utf8mb4 X'e38caf', _utf8mb4 X'e38394e382afe383ab'),
(_utf8mb4 X'e38cb0', _utf8mb4 X'e38394e382b3'),
(_utf8mb4 X'e38cb1', _utf8mb4 X'e38393e383ab'),
(_utf8mb4 X'e38cb2', _utf8mb4 X'e38395e382a1e383a9e38383e38389'),
(_utf8mb4 X'e38cb3', _utf8mb4 X'e38395e382a3e383bce38388'),
(_utf8mb4 X'e38cb4', _utf8mb4 X'e38396e38383e382b7e382a7e383ab'),
(_utf8mb4 X'e38cb5', _utf8mb4 X'e38395e383a9e383b3'),
(_utf8mb4 X'e38cb6', _utf8mb4 X'e38398e382afe382bfe383bce383ab'),
(_utf8mb4 X'e38cb7', _utf8mb4 X'e3839ae382bd'),
(_utf8mb4 X'e38cb8', _utf8mb4 X'e3839ae3838be38392'),
(_utf8mb4 X'e38cb9', _utf8mb4 X'e38398e383abe38384'),
(_utf8mb4 X'e38cba', _utf8mb4 X'e3839ae383b3e382b9'),
(_utf8mb4 X'e38cbb', _utf8mb4 X'e3839ae383bce382b8'),
(_utf8mb4 X'e38cbc', _utf8mb4 X'e38399e383bce382bf'),
(_utf8mb4 X'e38cbd', _utf8mb4 X'e3839de382a4e383b3e38388'),
(_utf8mb4 X'e38cbe', _utf8mb4 X'e3839ce383abe38388'),
(_utf8mb4 X'e38cbf', _utf8mb4 X'e3839be383b3'),
(_utf8mb4 X'e38d80', _utf8mb4 X'e3839de383b3e38389'),
(_utf8mb4 X'e38d81', _utf8mb4 X'e3839be383bce383ab'),
(_utf8mb4 X'e38d82', _utf8mb4 X'e3839be383bce383b3'),
(_utf8mb4 X'e38d83', _utf8mb4 X'e3839ee382a4e382afe383ad'),
(_utf8mb4 X'e38d84', _utf8mb4 X'e3839ee382a4e383ab'),
(_utf8mb4 X'e38d85', _utf8mb4 X'e3839ee38383e3838f'),
(_utf8mb4 X'e38d86', _utf8mb4 X'e3839ee383abe382af'),
(_utf8mb4 X'e38d87', _utf8mb4 X'e3839ee383b3e382b7e383a7e383b3'),
(_utf8mb4 X'e38d88', _utf8mb4 X'e3839fe382afe383ade383b3'),
(_utf8mb4 X'e38d89', _utf8mb4 X'e3839fe383aa'),
(_utf8mb4 X'e38d8a', _utf8mb4 X'e3839fe383aae38390e383bce383ab'),
(_utf8mb4 X'e38d8b', _utf8mb4 X'e383a1e382ac'),
(_utf8mb4 X'e38d8c', _utf8mb4 X'e383a1e382ace38388e383b3'),
(_utf8mb4 X'e38d8d', _utf8mb4 X'e383a1e383bce38388e383ab'),
(_utf8mb4 X'e38d8e', _utf8mb4 X'e383a4e383bce38389'),
(_utf8mb4 X'e38d8f', _utf8mb4 X'e383a4e383bce383ab'),
(_utf8mb4 X'e38d90', _utf8mb4 X'e383a6e382a2e383b3'),
(_utf8mb4 X'e38d91', _utf8mb4 X'e383aae38383e38388e383ab'),
(_utf8mb4 X'e38d92', _utf8mb4 X'e383aae383a9'),
(_utf8mb4 X'e38d93', _utf8mb4 X'e383abe38394e383bc'),
(_utf8mb4 X'e38d94', _utf8mb4 X'e383abe383bce38396e383ab'),
(_utf8mb4 X'e38d95', _utf8mb4 X'e383ace383a0'),
(_utf8mb4 X'e38d96', _utf8mb4 X'e383ace383b3e38388e382b2e383b3'),
(_utf8mb4 X'e38d97', _utf8mb4 X'e383afe38383e38388'),
(_utf8mb4 X'e38d98', _utf8mb4 X'30e782b9'),
(_utf8mb4 X'e38d99', _utf8mb4 X'31e782b9'),
(_utf8mb4 X'e38d9a', _utf8mb4 X'32e782b9'),
(_utf8mb4 X'e38d9b', _utf8mb4 X'33e782b9'),
(_utf8mb4 X'e38d9c', _utf8mb4 X'34e782b9'),
(_utf8mb4 X'e38d9d', _utf8mb4 X'35e782b9'),
(_utf8mb4 X'e38d9e', _utf8mb4 X'36e782b9'),
(_utf8mb4 X'e38d9f', _utf8mb4 X'37e782b9'),
(_utf8mb4 X'e38da0', _utf8mb4 X'38e782b9'),
(_utf8mb4 X'e38da1', _utf8mb4 X'39e782b9'),
(_utf8mb4 X'e38da2', _utf8mb4 X'3130e782b9'),
(_utf8mb4 X'e38da3', _utf8mb4 X'3131e782b9'),
(_utf8mb4 X'e38da4', _utf8mb4 X'3132e782b9'),
(_utf8mb4 X'e38da5', _utf8mb4 X'3133e782b9'),
(_utf8mb4 X'e38da6', _utf8mb4 X'3134e782b9'),
(_utf8mb4 X'e38da7', _utf8mb4 X'3135e782b9'),
(_utf8mb4 X'e38da8', _utf8mb4 X'3136e782b9'),
(_utf8mb4 X'e38da9', _utf8mb4 X'3137e782b9'),
(_utf8mb4 X'e38daa', _utf8mb4 X'3138e782b9'),
(_utf8mb4 X'e38dab', _utf8mb4 X'3139e782b9'),
(_utf8mb4 X'e38dac', _utf8mb4 X'3230e782b9'),
(_utf8mb4 X'e38dad', _utf8mb4 X'3231e782b9'),
(_utf8mb4 X'e38dae', _utf8mb4 X'3232e782b9'),
(_utf8mb4 X'e38daf', _utf8mb4 X'3233e782b9'),
(_utf8mb4 X'e38db0', _utf8mb4 X'3234e782b9'),
(_utf8mb4 X'e38db1', _utf8mb4 X'685061'),
(_utf8mb4 X'e38db2', _utf8mb4 X'6461'),
(_utf8mb4 X'e38db3', _utf8mb4 X'4155'),
(_utf8mb4 X'e38db4', _utf8mb4 X'626172'),
(_utf8mb4 X'e38db5', _utf8mb4 X'6f56'),
(_utf8mb4 X'e38db6', _utf8mb4 X'7063'),
(_utf8mb4 X'e38db7', _utf8mb4 X'646d'),
(_utf8mb4 X'e38db8', _utf8mb4 X'646d32'),
(_utf8mb4 X'e38db9', _utf8mb4 X'646d33'),
(_utf8mb4 X'e38dba', _utf8mb4 X'4955'),
(_utf8mb4 X'e38dbb', _utf8mb4 X'e5b9b3e68890'),
(_utf8mb4 X'e38dbc', _utf8mb4 X'e698ade5928c'),
(_utf8mb4 X'e38dbd', _utf8mb4 X'e5a4a7e6ada3'),
(_utf8mb4 X'e38dbe', _utf8mb4 X'e6988ee6b2bb'),
(_utf8mb4 X'e38dbf', _utf8mb4 X'e6a0aae5bc8fe4bc9ae7a4be'),
(_utf8mb4 X'e38e80', _utf8mb4 X'7041'),
(_utf8mb4 X'e38e81', _utf8mb4 X'6e41'),
(_utf8mb4 X'e38e82', _utf8mb4 X'cebc41'),
(_utf8mb4 X'e38e83', _utf8mb4 X'6d41'),
(_utf8mb4 X'e38e84', _utf8mb4 X'6b41'),
(_utf8mb4 X'e38e85', _utf8mb4 X'4b42'),
(_utf8mb4 X'e38e86', _utf8mb4 X'4d42'),
(_utf8mb4 X'e38e87', _utf8mb4 X'4742'),
(_utf8mb4 X'e38e88', _utf8mb4 X'63616c'),
(_utf8mb4 X'e38e89', _utf8mb4 X'6b63616c'),
(_utf8mb4 X'e38e8a', _utf8mb4 X'7046'),
(_utf8mb4 X'e38e8b', _utf8mb4 X'6e46'),
(_utf8mb4 X'e38e8c', _utf8mb4 X'cebc46'),
(_utf8mb4 X'e38e8d', _utf8mb4 X'cebc67'),
(_utf8mb4 X'e38e8e', _utf8mb4 X'6d67'),
(_utf8mb4 X'e38e8f', _utf8mb4 X'6b67'),
(_utf8mb4 X'e38e90', _utf8mb4 X'487a'),
(_utf8mb4 X'e38e91', _utf8mb4 X'6b487a'),
(_utf8mb4 X'e38e92', _utf8mb4 X'4d487a'),
(_utf8mb4 X'e38e93', _utf8mb4 X'47487a'),
(_utf8mb4 X'e38e94', _utf8mb4 X'54487a'),
(_utf8mb4 X'e38e95', _utf8mb4 X'cebce28493'),
(_utf8mb4 X'e38e96', _utf8mb4 X'6de28493'),
(_utf8mb4 X'e38e97', _utf8mb4 X'64e28493'),
(_utf8mb4 X'e38e98', _utf8mb4 X'6be28493'),
(_utf8mb4 X'e38e99', _utf8mb4 X'666d'),
(_utf8mb4 X'e38e9a', _utf8mb4 X'6e6d'),
(_utf8mb4 X'e38e9b', _utf8mb4 X'cebc6d'),
(_utf8mb4 X'e38e9c', _utf8mb4 X'6d6d'),
(_utf8mb4 X'e38e9d', _utf8mb4 X'636d'),
(_utf8mb4 X'e38e9e', _utf8mb4 X'6b6d'),
(_utf8mb4 X'e38e9f', _utf8mb4 X'6d6d32'),
(_utf8mb4 X'e38ea0', _utf8mb4 X'636d32'),
(_utf8mb4 X'e38ea1', _utf8mb4 X'6d32'),
(_utf8mb4 X'e38ea2', _utf8mb4 X'6b6d32'),
(_utf8mb4 X'e38ea3', _utf8mb4 X'6d6d33'),
(_utf8mb4 X'e38ea4', _utf8mb4 X'636d33'),
(_utf8mb4 X'e38ea5', _utf8mb4 X'6d33'),
(_utf8mb4 X'e38ea6', _utf8mb4 X'6b6d33'),
(_utf8mb4 X'e38ea7', _utf8mb4 X'6de2889573');
INSERT INTO nayose_compat (ch, to_str) VALUES
(_utf8mb4 X'e38ea8', _utf8mb4 X'6de288957332'),
(_utf8mb4 X'e38ea9', _utf8mb4 X'5061'),
(_utf8mb4 X'e38eaa', _utf8mb4 X'6b5061'),
(_utf8mb4 X'e38eab', _utf8mb4 X'4d5061'),
(_utf8mb4 X'e38eac', _utf8mb4 X'475061'),
(_utf8mb4 X'e38ead', _utf8mb4 X'726164'),
(_utf8mb4 X'e38eae', _utf8mb4 X'726164e2889573'),
(_utf8mb4 X'e38eaf', _utf8mb4 X'726164e288957332'),
(_utf8mb4 X'e38eb0', _utf8mb4 X'7073'),
(_utf8mb4 X'e38eb1', _utf8mb4 X'6e73'),
(_utf8mb4 X'e38eb2', _utf8mb4 X'cebc73'),
(_utf8mb4 X'e38eb3', _utf8mb4 X'6d73'),
(_utf8mb4 X'e38eb4', _utf8mb4 X'7056'),
(_utf8mb4 X'e38eb5', _utf8mb4 X'6e56'),
(_utf8mb4 X'e38eb6', _utf8mb4 X'cebc56'),
(_utf8mb4 X'e38eb7', _utf8mb4 X'6d56'),
(_utf8mb4 X'e38eb8', _utf8mb4 X'6b56'),
(_utf8mb4 X'e38eb9', _utf8mb4 X'4d56'),
(_utf8mb4 X'e38eba', _utf8mb4 X'7057'),
(_utf8mb4 X'e38ebb', _utf8mb4 X'6e57'),
(_utf8mb4 X'e38ebc', _utf8mb4 X'cebc57'),
(_utf8mb4 X'e38ebd', _utf8mb4 X'6d57'),
(_utf8mb4 X'e38ebe', _utf8mb4 X'6b57'),
(_utf8mb4 X'e38ebf', _utf8mb4 X'4d57'),
(_utf8mb4 X'e38f80', _utf8mb4 X'6bcea9'),
(_utf8mb4 X'e38f81', _utf8mb4 X'4dcea9'),
(_utf8mb4 X'e38f82', _utf8mb4 X'612e6d2e'),
(_utf8mb4 X'e38f83', _utf8mb4 X'4271'),
(_utf8mb4 X'e38f84', _utf8mb4 X'6363'),
(_utf8mb4 X'e38f85', _utf8mb4 X'6364'),
(_utf8mb4 X'e38f86', _utf8mb4 X'43e288956b67'),
(_utf8mb4 X'e38f87', _utf8mb4 X'436f2e'),
(_utf8mb4 X'e38f88', _utf8mb4 X'6442'),
(_utf8mb4 X'e38f89', _utf8mb4 X'4779'),
(_utf8mb4 X'e38f8a', _utf8mb4 X'6861'),
(_utf8mb4 X'e38f8b', _utf8mb4 X'4850'),
(_utf8mb4 X'e38f8c', _utf8mb4 X'696e'),
(_utf8mb4 X'e38f8d', _utf8mb4 X'4b4b'),
(_utf8mb4 X'e38f8e', _utf8mb4 X'4b4d'),
(_utf8mb4 X'e38f8f', _utf8mb4 X'6b74'),
(_utf8mb4 X'e38f90', _utf8mb4 X'6c6d'),
(_utf8mb4 X'e38f91', _utf8mb4 X'6c6e'),
(_utf8mb4 X'e38f92', _utf8mb4 X'6c6f67'),
(_utf8mb4 X'e38f93', _utf8mb4 X'6c78'),
(_utf8mb4 X'e38f94', _utf8mb4 X'6d62'),
(_utf8mb4 X'e38f95', _utf8mb4 X'6d696c'),
(_utf8mb4 X'e38f96', _utf8mb4 X'6d6f6c'),
(_utf8mb4 X'e38f97', _utf8mb4 X'5048'),
(_utf8mb4 X'e38f98', _utf8mb4 X'702e6d2e'),
(_utf8mb4 X'e38f99', _utf8mb4 X'50504d'),
(_utf8mb4 X'e38f9a', _utf8mb4 X'5052'),
(_utf8mb4 X'e38f9b', _utf8mb4 X'7372'),
(_utf8mb4 X'e38f9c', _utf8mb4 X'5376'),
(_utf8mb4 X'e38f9d', _utf8mb4 X'5762'),
(_utf8mb4 X'e38f9e', _utf8mb4 X'56e288956d'),
(_utf8mb4 X'e38f9f', _utf8mb4 X'41e288956d'),
(_utf8mb4 X'e38fa0', _utf8mb4 X'31e697a5'),
(_utf8mb4 X'e38fa1', _utf8mb4 X'32e697a5'),
(_utf8mb4 X'e38fa2', _utf8mb4 X'33e697a5'),
(_utf8mb4 X'e38fa3', _utf8mb4 X'34e697a5'),
(_utf8mb4 X'e38fa4', _utf8mb4 X'35e697a5'),
(_utf8mb4 X'e38fa5', _utf8mb4 X'36e697a5'),
(_utf8mb4 X'e38fa6', _utf8mb4 X'37e697a5'),
(_utf8mb4 X'e38fa7', _utf8mb4 X'38e697a5'),
(_utf8mb4 X'e38fa8', _utf8mb4 X'39e697a5'),
(_utf8mb4 X'e38fa9', _utf8mb4 X'3130e697a5'),
(_utf8mb4 X'e38faa', _utf8mb4 X'3131e697a5'),
(_utf8mb4 X'e38fab', _utf8mb4 X'3132e697a5'),
(_utf8mb4 X'e38fac', _utf8mb4 X'3133e697a5'),
(_utf8mb4 X'e38fad', _utf8mb4 X'3134e697a5'),
(_utf8mb4 X'e38fae', _utf8mb4 X'3135e697a5'),
(_utf8mb4 X'e38faf', _utf8mb4 X'3136e697a5'),
(_utf8mb4 X'e38fb0', _utf8mb4 X'3137e697a5'),
(_utf8mb4 X'e38fb1', _utf8mb4 X'3138e697a5'),
(_utf8mb4 X'e38fb2', _utf8mb4 X'3139e697a5'),
(_utf8mb4 X'e38fb3', _utf8mb4 X'3230e697a5'),
(_utf8mb4 X'e38fb4', _utf8mb4 X'3231e697a5'),
(_utf8mb4 X'e38fb5', _utf8mb4 X'3232e697a5'),
(_utf8mb4 X'e38fb6', _utf8mb4 X'3233e697a5'),
(_utf8mb4 X'e38fb7', _utf8mb4 X'3234e697a5'),
(_utf8mb4 X'e38fb8', _utf8mb4 X'3235e697a5'),
(_utf8mb4 X'e38fb9', _utf8mb4 X'3236e697a5'),
(_utf8mb4 X'e38fba', _utf8mb4 X'3237e697a5'),
(_utf8mb4 X'e38fbb', _utf8mb4 X'3238e697a5'),
(_utf8mb4 X'e38fbc', _utf8mb4 X'3239e697a5'),
(_utf8mb4 X'e38fbd', _utf8mb4 X'3330e697a5'),
(_utf8mb4 X'e38fbe', _utf8mb4 X'3331e697a5'),
(_utf8mb4 X'e38fbf', _utf8mb4 X'67616c'),
(_utf8mb4 X'efa480', _utf8mb4 X'e8b188'),
(_utf8mb4 X'efa481', _utf8mb4 X'e69bb4'),
(_utf8mb4 X'efa482', _utf8mb4 X'e8bb8a'),
(_utf8mb4 X'efa483', _utf8mb4 X'e8b388'),
(_utf8mb4 X'efa484', _utf8mb4 X'e6bb91'),
(_utf8mb4 X'efa485', _utf8mb4 X'e4b8b2'),
(_utf8mb4 X'efa486', _utf8mb4 X'e58fa5'),
(_utf8mb4 X'efa487', _utf8mb4 X'e9be9c'),
(_utf8mb4 X'efa488', _utf8mb4 X'e9be9c'),
(_utf8mb4 X'efa489', _utf8mb4 X'e5a591'),
(_utf8mb4 X'efa48a', _utf8mb4 X'e98791'),
(_utf8mb4 X'efa48b', _utf8mb4 X'e59687'),
(_utf8mb4 X'efa48c', _utf8mb4 X'e5a588'),
(_utf8mb4 X'efa48d', _utf8mb4 X'e687b6'),
(_utf8mb4 X'efa48e', _utf8mb4 X'e799a9'),
(_utf8mb4 X'efa48f', _utf8mb4 X'e7be85'),
(_utf8mb4 X'efa490', _utf8mb4 X'e898bf'),
(_utf8mb4 X'efa491', _utf8mb4 X'e89eba'),
(_utf8mb4 X'efa492', _utf8mb4 X'e8a3b8'),
(_utf8mb4 X'efa493', _utf8mb4 X'e9828f'),
(_utf8mb4 X'efa494', _utf8mb4 X'e6a882'),
(_utf8mb4 X'efa495', _utf8mb4 X'e6b49b'),
(_utf8mb4 X'efa496', _utf8mb4 X'e78399'),
(_utf8mb4 X'efa497', _utf8mb4 X'e78f9e'),
(_utf8mb4 X'efa498', _utf8mb4 X'e890bd'),
(_utf8mb4 X'efa499', _utf8mb4 X'e985aa'),
(_utf8mb4 X'efa49a', _utf8mb4 X'e9a7b1'),
(_utf8mb4 X'efa49b', _utf8mb4 X'e4ba82'),
(_utf8mb4 X'efa49c', _utf8mb4 X'e58db5'),
(_utf8mb4 X'efa49d', _utf8mb4 X'e6ac84'),
(_utf8mb4 X'efa49e', _utf8mb4 X'e7889b'),
(_utf8mb4 X'efa49f', _utf8mb4 X'e898ad'),
(_utf8mb4 X'efa4a0', _utf8mb4 X'e9b89e'),
(_utf8mb4 X'efa4a1', _utf8mb4 X'e5b590'),
(_utf8mb4 X'efa4a2', _utf8mb4 X'e6bfab'),
(_utf8mb4 X'efa4a3', _utf8mb4 X'e8978d'),
(_utf8mb4 X'efa4a4', _utf8mb4 X'e8a5a4'),
(_utf8mb4 X'efa4a5', _utf8mb4 X'e68b89'),
(_utf8mb4 X'efa4a6', _utf8mb4 X'e88798'),
(_utf8mb4 X'efa4a7', _utf8mb4 X'e8a09f'),
(_utf8mb4 X'efa4a8', _utf8mb4 X'e5bb8a'),
(_utf8mb4 X'efa4a9', _utf8mb4 X'e69c97'),
(_utf8mb4 X'efa4aa', _utf8mb4 X'e6b5aa'),
(_utf8mb4 X'efa4ab', _utf8mb4 X'e78bbc'),
(_utf8mb4 X'efa4ac', _utf8mb4 X'e9838e'),
(_utf8mb4 X'efa4ad', _utf8mb4 X'e4be86'),
(_utf8mb4 X'efa4ae', _utf8mb4 X'e586b7'),
(_utf8mb4 X'efa4af', _utf8mb4 X'e58b9e'),
(_utf8mb4 X'efa4b0', _utf8mb4 X'e69384'),
(_utf8mb4 X'efa4b1', _utf8mb4 X'e6ab93'),
(_utf8mb4 X'efa4b2', _utf8mb4 X'e78890'),
(_utf8mb4 X'efa4b3', _utf8mb4 X'e79ba7'),
(_utf8mb4 X'efa4b4', _utf8mb4 X'e88081'),
(_utf8mb4 X'efa4b5', _utf8mb4 X'e89886'),
(_utf8mb4 X'efa4b6', _utf8mb4 X'e8999c'),
(_utf8mb4 X'efa4b7', _utf8mb4 X'e8b7af'),
(_utf8mb4 X'efa4b8', _utf8mb4 X'e99cb2'),
(_utf8mb4 X'efa4b9', _utf8mb4 X'e9adaf'),
(_utf8mb4 X'efa4ba', _utf8mb4 X'e9b7ba'),
(_utf8mb4 X'efa4bb', _utf8mb4 X'e7a28c'),
(_utf8mb4 X'efa4bc', _utf8mb4 X'e7a5bf'),
(_utf8mb4 X'efa4bd', _utf8mb4 X'e7b6a0'),
(_utf8mb4 X'efa4be', _utf8mb4 X'e88f89'),
(_utf8mb4 X'efa4bf', _utf8mb4 X'e98c84'),
(_utf8mb4 X'efa580', _utf8mb4 X'e9b9bf'),
(_utf8mb4 X'efa581', _utf8mb4 X'e8ab96'),
(_utf8mb4 X'efa582', _utf8mb4 X'e5a39f'),
(_utf8mb4 X'efa583', _utf8mb4 X'e5bc84'),
(_utf8mb4 X'efa584', _utf8mb4 X'e7b1a0'),
(_utf8mb4 X'efa585', _utf8mb4 X'e881be'),
(_utf8mb4 X'efa586', _utf8mb4 X'e789a2'),
(_utf8mb4 X'efa587', _utf8mb4 X'e7a38a'),
(_utf8mb4 X'efa588', _utf8mb4 X'e8b382'),
(_utf8mb4 X'efa589', _utf8mb4 X'e99bb7'),
(_utf8mb4 X'efa58a', _utf8mb4 X'e5a398'),
(_utf8mb4 X'efa58b', _utf8mb4 X'e5b1a2'),
(_utf8mb4 X'efa58c', _utf8mb4 X'e6a893'),
(_utf8mb4 X'efa58d', _utf8mb4 X'e6b79a'),
(_utf8mb4 X'efa58e', _utf8mb4 X'e6bc8f'),
(_utf8mb4 X'efa58f', _utf8mb4 X'e7b4af'),
(_utf8mb4 X'efa590', _utf8mb4 X'e7b8b7'),
(_utf8mb4 X'efa591', _utf8mb4 X'e9998b'),
(_utf8mb4 X'efa592', _utf8mb4 X'e58b92'),
(_utf8mb4 X'efa593', _utf8mb4 X'e8828b'),
(_utf8mb4 X'efa594', _utf8mb4 X'e5879c'),
(_utf8mb4 X'efa595', _utf8mb4 X'e5878c'),
(_utf8mb4 X'efa596', _utf8mb4 X'e7a89c'),
(_utf8mb4 X'efa597', _utf8mb4 X'e7b6be'),
(_utf8mb4 X'efa598', _utf8mb4 X'e88fb1'),
(_utf8mb4 X'efa599', _utf8mb4 X'e999b5'),
(_utf8mb4 X'efa59a', _utf8mb4 X'e8ae80'),
(_utf8mb4 X'efa59b', _utf8mb4 X'e68b8f'),
(_utf8mb4 X'efa59c', _utf8mb4 X'e6a882'),
(_utf8mb4 X'efa59d', _utf8mb4 X'e8abbe'),
(_utf8mb4 X'efa59e', _utf8mb4 X'e4b8b9'),
(_utf8mb4 X'efa59f', _utf8mb4 X'e5afa7'),
(_utf8mb4 X'efa5a0', _utf8mb4 X'e68092'),
(_utf8mb4 X'efa5a1', _utf8mb4 X'e78e87'),
(_utf8mb4 X'efa5a2', _utf8mb4 X'e795b0'),
(_utf8mb4 X'efa5a3', _utf8mb4 X'e58c97'),
(_utf8mb4 X'efa5a4', _utf8mb4 X'e7a3bb'),
(_utf8mb4 X'efa5a5', _utf8mb4 X'e4bebf'),
(_utf8mb4 X'efa5a6', _utf8mb4 X'e5bea9'),
(_utf8mb4 X'efa5a7', _utf8mb4 X'e4b88d'),
(_utf8mb4 X'efa5a8', _utf8mb4 X'e6b38c'),
(_utf8mb4 X'efa5a9', _utf8mb4 X'e695b8'),
(_utf8mb4 X'efa5aa', _utf8mb4 X'e7b4a2'),
(_utf8mb4 X'efa5ab', _utf8mb4 X'e58f83'),
(_utf8mb4 X'efa5ac', _utf8mb4 X'e5a19e'),
(_utf8mb4 X'efa5ad', _utf8mb4 X'e79c81'),
(_utf8mb4 X'efa5ae', _utf8mb4 X'e89189'),
(_utf8mb4 X'efa5af', _utf8mb4 X'e8aaaa'),
(_utf8mb4 X'efa5b0', _utf8mb4 X'e6aeba'),
(_utf8mb4 X'efa5b1', _utf8mb4 X'e8beb0'),
(_utf8mb4 X'efa5b2', _utf8mb4 X'e6b288'),
(_utf8mb4 X'efa5b3', _utf8mb4 X'e68bbe'),
(_utf8mb4 X'efa5b4', _utf8mb4 X'e88ba5'),
(_utf8mb4 X'efa5b5', _utf8mb4 X'e68ea0'),
(_utf8mb4 X'efa5b6', _utf8mb4 X'e795a5'),
(_utf8mb4 X'efa5b7', _utf8mb4 X'e4baae'),
(_utf8mb4 X'efa5b8', _utf8mb4 X'e585a9'),
(_utf8mb4 X'efa5b9', _utf8mb4 X'e58789'),
(_utf8mb4 X'efa5ba', _utf8mb4 X'e6a281'),
(_utf8mb4 X'efa5bb', _utf8mb4 X'e7b3a7'),
(_utf8mb4 X'efa5bc', _utf8mb4 X'e889af'),
(_utf8mb4 X'efa5bd', _utf8mb4 X'e8ab92'),
(_utf8mb4 X'efa5be', _utf8mb4 X'e9878f'),
(_utf8mb4 X'efa5bf', _utf8mb4 X'e58bb5'),
(_utf8mb4 X'efa680', _utf8mb4 X'e59182'),
(_utf8mb4 X'efa681', _utf8mb4 X'e5a5b3'),
(_utf8mb4 X'efa682', _utf8mb4 X'e5bbac'),
(_utf8mb4 X'efa683', _utf8mb4 X'e69785'),
(_utf8mb4 X'efa684', _utf8mb4 X'e6bfbe'),
(_utf8mb4 X'efa685', _utf8mb4 X'e7a4aa'),
(_utf8mb4 X'efa686', _utf8mb4 X'e996ad'),
(_utf8mb4 X'efa687', _utf8mb4 X'e9a9aa'),
(_utf8mb4 X'efa688', _utf8mb4 X'e9ba97'),
(_utf8mb4 X'efa689', _utf8mb4 X'e9bb8e'),
(_utf8mb4 X'efa68a', _utf8mb4 X'e58a9b'),
(_utf8mb4 X'efa68b', _utf8mb4 X'e69b86'),
(_utf8mb4 X'efa68c', _utf8mb4 X'e6adb7'),
(_utf8mb4 X'efa68d', _utf8mb4 X'e8bda2'),
(_utf8mb4 X'efa68e', _utf8mb4 X'e5b9b4'),
(_utf8mb4 X'efa68f', _utf8mb4 X'e68690'),
(_utf8mb4 X'efa690', _utf8mb4 X'e68880'),
(_utf8mb4 X'efa691', _utf8mb4 X'e6929a'),
(_utf8mb4 X'efa692', _utf8mb4 X'e6bca3'),
(_utf8mb4 X'efa693', _utf8mb4 X'e78589'),
(_utf8mb4 X'efa694', _utf8mb4 X'e79289'),
(_utf8mb4 X'efa695', _utf8mb4 X'e7a78a'),
(_utf8mb4 X'efa696', _utf8mb4 X'e7b7b4'),
(_utf8mb4 X'efa697', _utf8mb4 X'e881af'),
(_utf8mb4 X'efa698', _utf8mb4 X'e8bca6'),
(_utf8mb4 X'efa699', _utf8mb4 X'e893ae'),
(_utf8mb4 X'efa69a', _utf8mb4 X'e980a3'),
(_utf8mb4 X'efa69b', _utf8mb4 X'e98d8a'),
(_utf8mb4 X'efa69c', _utf8mb4 X'e58897'),
(_utf8mb4 X'efa69d', _utf8mb4 X'e58aa3'),
(_utf8mb4 X'efa69e', _utf8mb4 X'e592bd'),
(_utf8mb4 X'efa69f', _utf8mb4 X'e78388'),
(_utf8mb4 X'efa6a0', _utf8mb4 X'e8a382'),
(_utf8mb4 X'efa6a1', _utf8mb4 X'e8aaaa'),
(_utf8mb4 X'efa6a2', _utf8mb4 X'e5bb89'),
(_utf8mb4 X'efa6a3', _utf8mb4 X'e5bfb5'),
(_utf8mb4 X'efa6a4', _utf8mb4 X'e68dbb'),
(_utf8mb4 X'efa6a5', _utf8mb4 X'e6aeae'),
(_utf8mb4 X'efa6a6', _utf8mb4 X'e7b0be'),
(_utf8mb4 X'efa6a7', _utf8mb4 X'e78db5'),
(_utf8mb4 X'efa6a8', _utf8mb4 X'e4bba4'),
(_utf8mb4 X'efa6a9', _utf8mb4 X'e59bb9'),
(_utf8mb4 X'efa6aa', _utf8mb4 X'e5afa7'),
(_utf8mb4 X'efa6ab', _utf8mb4 X'e5b6ba'),
(_utf8mb4 X'efa6ac', _utf8mb4 X'e6809c'),
(_utf8mb4 X'efa6ad', _utf8mb4 X'e78eb2'),
(_utf8mb4 X'efa6ae', _utf8mb4 X'e791a9'),
(_utf8mb4 X'efa6af', _utf8mb4 X'e7be9a'),
(_utf8mb4 X'efa6b0', _utf8mb4 X'e88186'),
(_utf8mb4 X'efa6b1', _utf8mb4 X'e988b4'),
(_utf8mb4 X'efa6b2', _utf8mb4 X'e99bb6'),
(_utf8mb4 X'efa6b3', _utf8mb4 X'e99d88'),
(_utf8mb4 X'efa6b4', _utf8mb4 X'e9a098'),
(_utf8mb4 X'efa6b5', _utf8mb4 X'e4be8b'),
(_utf8mb4 X'efa6b6', _utf8mb4 X'e7a6ae'),
(_utf8mb4 X'efa6b7', _utf8mb4 X'e986b4'),
(_utf8mb4 X'efa6b8', _utf8mb4 X'e99ab8'),
(_utf8mb4 X'efa6b9', _utf8mb4 X'e683a1'),
(_utf8mb4 X'efa6ba', _utf8mb4 X'e4ba86'),
(_utf8mb4 X'efa6bb', _utf8mb4 X'e5839a'),
(_utf8mb4 X'efa6bc', _utf8mb4 X'e5afae'),
(_utf8mb4 X'efa6bd', _utf8mb4 X'e5b0bf'),
(_utf8mb4 X'efa6be', _utf8mb4 X'e69699'),
(_utf8mb4 X'efa6bf', _utf8mb4 X'e6a882'),
(_utf8mb4 X'efa780', _utf8mb4 X'e7878e'),
(_utf8mb4 X'efa781', _utf8mb4 X'e79982'),
(_utf8mb4 X'efa782', _utf8mb4 X'e893bc'),
(_utf8mb4 X'efa783', _utf8mb4 X'e981bc'),
(_utf8mb4 X'efa784', _utf8mb4 X'e9be8d'),
(_utf8mb4 X'efa785', _utf8mb4 X'e69a88'),
(_utf8mb4 X'efa786', _utf8mb4 X'e998ae'),
(_utf8mb4 X'efa787', _utf8mb4 X'e58a89'),
(_utf8mb4 X'efa788', _utf8mb4 X'e69dbb'),
(_utf8mb4 X'efa789', _utf8mb4 X'e69fb3'),
(_utf8mb4 X'efa78a', _utf8mb4 X'e6b581'),
(_utf8mb4 X'efa78b', _utf8mb4 X'e6ba9c'),
(_utf8mb4 X'efa78c', _utf8mb4 X'e79089'),
(_utf8mb4 X'efa78d', _utf8mb4 X'e79599'),
(_utf8mb4 X'efa78e', _utf8mb4 X'e7a1ab'),
(_utf8mb4 X'efa78f', _utf8mb4 X'e7b490'),
(_utf8mb4 X'efa790', _utf8mb4 X'e9a19e'),
(_utf8mb4 X'efa791', _utf8mb4 X'e585ad'),
(_utf8mb4 X'efa792', _utf8mb4 X'e688ae'),
(_utf8mb4 X'efa793', _utf8mb4 X'e999b8'),
(_utf8mb4 X'efa794', _utf8mb4 X'e580ab'),
(_utf8mb4 X'efa795', _utf8mb4 X'e5b499'),
(_utf8mb4 X'efa796', _utf8mb4 X'e6b7aa'),
(_utf8mb4 X'efa797', _utf8mb4 X'e8bcaa'),
(_utf8mb4 X'efa798', _utf8mb4 X'e5be8b'),
(_utf8mb4 X'efa799', _utf8mb4 X'e68584'),
(_utf8mb4 X'efa79a', _utf8mb4 X'e6a097'),
(_utf8mb4 X'efa79b', _utf8mb4 X'e78e87'),
(_utf8mb4 X'efa79c', _utf8mb4 X'e99a86'),
(_utf8mb4 X'efa79d', _utf8mb4 X'e588a9'),
(_utf8mb4 X'efa79e', _utf8mb4 X'e5908f'),
(_utf8mb4 X'efa79f', _utf8mb4 X'e5b1a5'),
(_utf8mb4 X'efa7a0', _utf8mb4 X'e69893'),
(_utf8mb4 X'efa7a1', _utf8mb4 X'e69d8e'),
(_utf8mb4 X'efa7a2', _utf8mb4 X'e6a2a8'),
(_utf8mb4 X'efa7a3', _utf8mb4 X'e6b3a5'),
(_utf8mb4 X'efa7a4', _utf8mb4 X'e79086'),
(_utf8mb4 X'efa7a5', _utf8mb4 X'e797a2'),
(_utf8mb4 X'efa7a6', _utf8mb4 X'e7bdb9'),
(_utf8mb4 X'efa7a7', _utf8mb4 X'e8a38f'),
(_utf8mb4 X'efa7a8', _utf8mb4 X'e8a3a1'),
(_utf8mb4 X'efa7a9', _utf8mb4 X'e9878c'),
(_utf8mb4 X'efa7aa', _utf8mb4 X'e99ba2'),
(_utf8mb4 X'efa7ab', _utf8mb4 X'e58cbf'),
(_utf8mb4 X'efa7ac', _utf8mb4 X'e6baba'),
(_utf8mb4 X'efa7ad', _utf8mb4 X'e5909d'),
(_utf8mb4 X'efa7ae', _utf8mb4 X'e78790'),
(_utf8mb4 X'efa7af', _utf8mb4 X'e79298'),
(_utf8mb4 X'efa7b0', _utf8mb4 X'e897ba'),
(_utf8mb4 X'efa7b1', _utf8mb4 X'e99aa3'),
(_utf8mb4 X'efa7b2', _utf8mb4 X'e9b197'),
(_utf8mb4 X'efa7b3', _utf8mb4 X'e9ba9f'),
(_utf8mb4 X'efa7b4', _utf8mb4 X'e69e97'),
(_utf8mb4 X'efa7b5', _utf8mb4 X'e6b78b'),
(_utf8mb4 X'efa7b6', _utf8mb4 X'e887a8'),
(_utf8mb4 X'efa7b7', _utf8mb4 X'e7ab8b'),
(_utf8mb4 X'efa7b8', _utf8mb4 X'e7aca0'),
(_utf8mb4 X'efa7b9', _utf8mb4 X'e7b292'),
(_utf8mb4 X'efa7ba', _utf8mb4 X'e78b80'),
(_utf8mb4 X'efa7bb', _utf8mb4 X'e78299'),
(_utf8mb4 X'efa7bc', _utf8mb4 X'e8ad98'),
(_utf8mb4 X'efa7bd', _utf8mb4 X'e4bb80'),
(_utf8mb4 X'efa7be', _utf8mb4 X'e88cb6'),
(_utf8mb4 X'efa7bf', _utf8mb4 X'e588ba'),
(_utf8mb4 X'efa880', _utf8mb4 X'e58887'),
(_utf8mb4 X'efa881', _utf8mb4 X'e5baa6'),
(_utf8mb4 X'efa882', _utf8mb4 X'e68b93'),
(_utf8mb4 X'efa883', _utf8mb4 X'e7b396'),
(_utf8mb4 X'efa884', _utf8mb4 X'e5ae85'),
(_utf8mb4 X'efa885', _utf8mb4 X'e6b49e'),
(_utf8mb4 X'efa886', _utf8mb4 X'e69ab4'),
(_utf8mb4 X'efa887', _utf8mb4 X'e8bcbb'),
(_utf8mb4 X'efa888', _utf8mb4 X'e8a18c'),
(_utf8mb4 X'efa889', _utf8mb4 X'e9998d'),
(_utf8mb4 X'efa88a', _utf8mb4 X'e8a68b'),
(_utf8mb4 X'efa88b', _utf8mb4 X'e5bb93'),
(_utf8mb4 X'efa88c', _utf8mb4 X'e58580'),
(_utf8mb4 X'efa88d', _utf8mb4 X'e59780'),
(_utf8mb4 X'efa890', _utf8mb4 X'e5a19a'),
(_utf8mb4 X'efa892', _utf8mb4 X'e699b4'),
(_utf8mb4 X'efa895', _utf8mb4 X'e5879e'),
(_utf8mb4 X'efa896', _utf8mb4 X'e78caa'),
(_utf8mb4 X'efa897', _utf8mb4 X'e79b8a'),
(_utf8mb4 X'efa898', _utf8mb4 X'e7a4bc'),
(_utf8mb4 X'efa899', _utf8mb4 X'e7a59e'),
(_utf8mb4 X'efa89a', _utf8mb4 X'e7a5a5'),
(_utf8mb4 X'efa89b', _utf8mb4 X'e7a68f'),
(_utf8mb4 X'efa89c', _utf8mb4 X'e99d96'),
(_utf8mb4 X'efa89d', _utf8mb4 X'e7b2be'),
(_utf8mb4 X'efa89e', _utf8mb4 X'e7bebd'),
(_utf8mb4 X'efa8a0', _utf8mb4 X'e89892'),
(_utf8mb4 X'efa8a2', _utf8mb4 X'e8abb8'),
(_utf8mb4 X'efa8a5', _utf8mb4 X'e980b8'),
(_utf8mb4 X'efa8a6', _utf8mb4 X'e983bd'),
(_utf8mb4 X'efa8aa', _utf8mb4 X'e9a3af'),
(_utf8mb4 X'efa8ab', _utf8mb4 X'e9a3bc'),
(_utf8mb4 X'efa8ac', _utf8mb4 X'e9a4a8'),
(_utf8mb4 X'efa8ad', _utf8mb4 X'e9b6b4'),
(_utf8mb4 X'efa8ae', _utf8mb4 X'e9839e'),
(_utf8mb4 X'efa8af', _utf8mb4 X'e99ab7'),
(_utf8mb4 X'efa8b0', _utf8mb4 X'e4beae'),
(_utf8mb4 X'efa8b1', _utf8mb4 X'e583a7'),
(_utf8mb4 X'efa8b2', _utf8mb4 X'e5858d'),
(_utf8mb4 X'efa8b3', _utf8mb4 X'e58b89'),
(_utf8mb4 X'efa8b4', _utf8mb4 X'e58ba4'),
(_utf8mb4 X'efa8b5', _utf8mb4 X'e58d91'),
(_utf8mb4 X'efa8b6', _utf8mb4 X'e5969d'),
(_utf8mb4 X'efa8b7', _utf8mb4 X'e59886'),
(_utf8mb4 X'efa8b8', _utf8mb4 X'e599a8'),
(_utf8mb4 X'efa8b9', _utf8mb4 X'e5a180'),
(_utf8mb4 X'efa8ba', _utf8mb4 X'e5a2a8'),
(_utf8mb4 X'efa8bb', _utf8mb4 X'e5b1a4'),
(_utf8mb4 X'efa8bc', _utf8mb4 X'e5b1ae'),
(_utf8mb4 X'efa8bd', _utf8mb4 X'e68294'),
(_utf8mb4 X'efa8be', _utf8mb4 X'e685a8'),
(_utf8mb4 X'efa8bf', _utf8mb4 X'e6868e'),
(_utf8mb4 X'efa980', _utf8mb4 X'e687b2'),
(_utf8mb4 X'efa981', _utf8mb4 X'e6958f'),
(_utf8mb4 X'efa982', _utf8mb4 X'e697a2'),
(_utf8mb4 X'efa983', _utf8mb4 X'e69a91');
INSERT INTO nayose_compat (ch, to_str) VALUES
(_utf8mb4 X'efa984', _utf8mb4 X'e6a285'),
(_utf8mb4 X'efa985', _utf8mb4 X'e6b5b7'),
(_utf8mb4 X'efa986', _utf8mb4 X'e6b89a'),
(_utf8mb4 X'efa987', _utf8mb4 X'e6bca2'),
(_utf8mb4 X'efa988', _utf8mb4 X'e785ae'),
(_utf8mb4 X'efa989', _utf8mb4 X'e788ab'),
(_utf8mb4 X'efa98a', _utf8mb4 X'e790a2'),
(_utf8mb4 X'efa98b', _utf8mb4 X'e7a291'),
(_utf8mb4 X'efa98c', _utf8mb4 X'e7a4be'),
(_utf8mb4 X'efa98d', _utf8mb4 X'e7a589'),
(_utf8mb4 X'efa98e', _utf8mb4 X'e7a588'),
(_utf8mb4 X'efa98f', _utf8mb4 X'e7a590'),
(_utf8mb4 X'efa990', _utf8mb4 X'e7a596'),
(_utf8mb4 X'efa991', _utf8mb4 X'e7a59d'),
(_utf8mb4 X'efa992', _utf8mb4 X'e7a68d'),
(_utf8mb4 X'efa993', _utf8mb4 X'e7a68e'),
(_utf8mb4 X'efa994', _utf8mb4 X'e7a980'),
(_utf8mb4 X'efa995', _utf8mb4 X'e7aa81'),
(_utf8mb4 X'efa996', _utf8mb4 X'e7af80'),
(_utf8mb4 X'efa997', _utf8mb4 X'e7b7b4'),
(_utf8mb4 X'efa998', _utf8mb4 X'e7b889'),
(_utf8mb4 X'efa999', _utf8mb4 X'e7b981'),
(_utf8mb4 X'efa99a', _utf8mb4 X'e7bdb2'),
(_utf8mb4 X'efa99b', _utf8mb4 X'e88085'),
(_utf8mb4 X'efa99c', _utf8mb4 X'e887ad'),
(_utf8mb4 X'efa99d', _utf8mb4 X'e889b9'),
(_utf8mb4 X'efa99e', _utf8mb4 X'e889b9'),
(_utf8mb4 X'efa99f', _utf8mb4 X'e89197'),
(_utf8mb4 X'efa9a0', _utf8mb4 X'e8a490'),
(_utf8mb4 X'efa9a1', _utf8mb4 X'e8a696'),
(_utf8mb4 X'efa9a2', _utf8mb4 X'e8ac81'),
(_utf8mb4 X'efa9a3', _utf8mb4 X'e8acb9'),
(_utf8mb4 X'efa9a4', _utf8mb4 X'e8b393'),
(_utf8mb4 X'efa9a5', _utf8mb4 X'e8b488'),
(_utf8mb4 X'efa9a6', _utf8mb4 X'e8beb6'),
(_utf8mb4 X'efa9a7', _utf8mb4 X'e980b8'),
(_utf8mb4 X'efa9a8', _utf8mb4 X'e99ba3'),
(_utf8mb4 X'efa9a9', _utf8mb4 X'e99fbf'),
(_utf8mb4 X'efa9aa', _utf8mb4 X'e9a0bb'),
(_utf8mb4 X'efa9ab', _utf8mb4 X'e681b5'),
(_utf8mb4 X'efa9ac', _utf8mb4 X'f0a48bae'),
(_utf8mb4 X'efa9ad', _utf8mb4 X'e88898'),
(_utf8mb4 X'efa9b0', _utf8mb4 X'e4b8a6'),
(_utf8mb4 X'efa9b1', _utf8mb4 X'e586b5'),
(_utf8mb4 X'efa9b2', _utf8mb4 X'e585a8'),
(_utf8mb4 X'efa9b3', _utf8mb4 X'e4be80'),
(_utf8mb4 X'efa9b4', _utf8mb4 X'e58585'),
(_utf8mb4 X'efa9b5', _utf8mb4 X'e58680'),
(_utf8mb4 X'efa9b6', _utf8mb4 X'e58b87'),
(_utf8mb4 X'efa9b7', _utf8mb4 X'e58bba'),
(_utf8mb4 X'efa9b8', _utf8mb4 X'e5969d'),
(_utf8mb4 X'efa9b9', _utf8mb4 X'e59595'),
(_utf8mb4 X'efa9ba', _utf8mb4 X'e59699'),
(_utf8mb4 X'efa9bb', _utf8mb4 X'e597a2'),
(_utf8mb4 X'efa9bc', _utf8mb4 X'e5a19a'),
(_utf8mb4 X'efa9bd', _utf8mb4 X'e5a2b3'),
(_utf8mb4 X'efa9be', _utf8mb4 X'e5a584'),
(_utf8mb4 X'efa9bf', _utf8mb4 X'e5a594'),
(_utf8mb4 X'efaa80', _utf8mb4 X'e5a9a2'),
(_utf8mb4 X'efaa81', _utf8mb4 X'e5aca8'),
(_utf8mb4 X'efaa82', _utf8mb4 X'e5bb92'),
(_utf8mb4 X'efaa83', _utf8mb4 X'e5bb99'),
(_utf8mb4 X'efaa84', _utf8mb4 X'e5bda9'),
(_utf8mb4 X'efaa85', _utf8mb4 X'e5bead'),
(_utf8mb4 X'efaa86', _utf8mb4 X'e68398'),
(_utf8mb4 X'efaa87', _utf8mb4 X'e6858e'),
(_utf8mb4 X'efaa88', _utf8mb4 X'e68488'),
(_utf8mb4 X'efaa89', _utf8mb4 X'e6868e'),
(_utf8mb4 X'efaa8a', _utf8mb4 X'e685a0'),
(_utf8mb4 X'efaa8b', _utf8mb4 X'e687b2'),
(_utf8mb4 X'efaa8c', _utf8mb4 X'e688b4'),
(_utf8mb4 X'efaa8d', _utf8mb4 X'e68f84'),
(_utf8mb4 X'efaa8e', _utf8mb4 X'e6909c'),
(_utf8mb4 X'efaa8f', _utf8mb4 X'e69192'),
(_utf8mb4 X'efaa90', _utf8mb4 X'e69596'),
(_utf8mb4 X'efaa91', _utf8mb4 X'e699b4'),
(_utf8mb4 X'efaa92', _utf8mb4 X'e69c97'),
(_utf8mb4 X'efaa93', _utf8mb4 X'e69c9b'),
(_utf8mb4 X'efaa94', _utf8mb4 X'e69d96'),
(_utf8mb4 X'efaa95', _utf8mb4 X'e6adb9'),
(_utf8mb4 X'efaa96', _utf8mb4 X'e6aeba'),
(_utf8mb4 X'efaa97', _utf8mb4 X'e6b581'),
(_utf8mb4 X'efaa98', _utf8mb4 X'e6bb9b'),
(_utf8mb4 X'efaa99', _utf8mb4 X'e6bb8b'),
(_utf8mb4 X'efaa9a', _utf8mb4 X'e6bca2'),
(_utf8mb4 X'efaa9b', _utf8mb4 X'e7809e'),
(_utf8mb4 X'efaa9c', _utf8mb4 X'e785ae'),
(_utf8mb4 X'efaa9d', _utf8mb4 X'e79ea7'),
(_utf8mb4 X'efaa9e', _utf8mb4 X'e788b5'),
(_utf8mb4 X'efaa9f', _utf8mb4 X'e78aaf'),
(_utf8mb4 X'efaaa0', _utf8mb4 X'e78caa'),
(_utf8mb4 X'efaaa1', _utf8mb4 X'e791b1'),
(_utf8mb4 X'efaaa2', _utf8mb4 X'e79486'),
(_utf8mb4 X'efaaa3', _utf8mb4 X'e794bb'),
(_utf8mb4 X'efaaa4', _utf8mb4 X'e7989d'),
(_utf8mb4 X'efaaa5', _utf8mb4 X'e7989f'),
(_utf8mb4 X'efaaa6', _utf8mb4 X'e79b8a'),
(_utf8mb4 X'efaaa7', _utf8mb4 X'e79b9b'),
(_utf8mb4 X'efaaa8', _utf8mb4 X'e79bb4'),
(_utf8mb4 X'efaaa9', _utf8mb4 X'e79d8a'),
(_utf8mb4 X'efaaaa', _utf8mb4 X'e79d80'),
(_utf8mb4 X'efaaab', _utf8mb4 X'e7a38c'),
(_utf8mb4 X'efaaac', _utf8mb4 X'e7aab1'),
(_utf8mb4 X'efaaad', _utf8mb4 X'e7af80'),
(_utf8mb4 X'efaaae', _utf8mb4 X'e7b1bb'),
(_utf8mb4 X'efaaaf', _utf8mb4 X'e7b59b'),
(_utf8mb4 X'efaab0', _utf8mb4 X'e7b7b4'),
(_utf8mb4 X'efaab1', _utf8mb4 X'e7bcbe'),
(_utf8mb4 X'efaab2', _utf8mb4 X'e88085'),
(_utf8mb4 X'efaab3', _utf8mb4 X'e88d92'),
(_utf8mb4 X'efaab4', _utf8mb4 X'e88faf'),
(_utf8mb4 X'efaab5', _utf8mb4 X'e89db9'),
(_utf8mb4 X'efaab6', _utf8mb4 X'e8a581'),
(_utf8mb4 X'efaab7', _utf8mb4 X'e8a686'),
(_utf8mb4 X'efaab8', _utf8mb4 X'e8a696'),
(_utf8mb4 X'efaab9', _utf8mb4 X'e8aabf'),
(_utf8mb4 X'efaaba', _utf8mb4 X'e8abb8'),
(_utf8mb4 X'efaabb', _utf8mb4 X'e8ab8b'),
(_utf8mb4 X'efaabc', _utf8mb4 X'e8ac81'),
(_utf8mb4 X'efaabd', _utf8mb4 X'e8abbe'),
(_utf8mb4 X'efaabe', _utf8mb4 X'e8abad'),
(_utf8mb4 X'efaabf', _utf8mb4 X'e8acb9'),
(_utf8mb4 X'efab80', _utf8mb4 X'e8ae8a'),
(_utf8mb4 X'efab81', _utf8mb4 X'e8b488'),
(_utf8mb4 X'efab82', _utf8mb4 X'e8bcb8'),
(_utf8mb4 X'efab83', _utf8mb4 X'e981b2'),
(_utf8mb4 X'efab84', _utf8mb4 X'e98699'),
(_utf8mb4 X'efab85', _utf8mb4 X'e989b6'),
(_utf8mb4 X'efab86', _utf8mb4 X'e999bc'),
(_utf8mb4 X'efab87', _utf8mb4 X'e99ba3'),
(_utf8mb4 X'efab88', _utf8mb4 X'e99d96'),
(_utf8mb4 X'efab89', _utf8mb4 X'e99f9b'),
(_utf8mb4 X'efab8a', _utf8mb4 X'e99fbf'),
(_utf8mb4 X'efab8b', _utf8mb4 X'e9a08b'),
(_utf8mb4 X'efab8c', _utf8mb4 X'e9a0bb'),
(_utf8mb4 X'efab8d', _utf8mb4 X'e9ac92'),
(_utf8mb4 X'efab8e', _utf8mb4 X'e9be9c'),
(_utf8mb4 X'efab8f', _utf8mb4 X'f0a2a18a'),
(_utf8mb4 X'efab90', _utf8mb4 X'f0a2a184'),
(_utf8mb4 X'efab91', _utf8mb4 X'f0a38f95'),
(_utf8mb4 X'efab92', _utf8mb4 X'e3ae9d'),
(_utf8mb4 X'efab93', _utf8mb4 X'e48098'),
(_utf8mb4 X'efab94', _utf8mb4 X'e480b9'),
(_utf8mb4 X'efab95', _utf8mb4 X'f0a58989'),
(_utf8mb4 X'efab96', _utf8mb4 X'f0a5b390'),
(_utf8mb4 X'efab97', _utf8mb4 X'f0a7bb93'),
(_utf8mb4 X'efab98', _utf8mb4 X'e9bd83'),
(_utf8mb4 X'efab99', _utf8mb4 X'e9be8e'),
(_utf8mb4 X'efac80', _utf8mb4 X'6666'),
(_utf8mb4 X'efac81', _utf8mb4 X'6669'),
(_utf8mb4 X'efac82', _utf8mb4 X'666c'),
(_utf8mb4 X'efac83', _utf8mb4 X'666669'),
(_utf8mb4 X'efac84', _utf8mb4 X'66666c'),
(_utf8mb4 X'efac85', _utf8mb4 X'c5bf74'),
(_utf8mb4 X'efac86', _utf8mb4 X'7374'),
(_utf8mb4 X'f0afa080', _utf8mb4 X'e4b8bd'),
(_utf8mb4 X'f0afa081', _utf8mb4 X'e4b8b8'),
(_utf8mb4 X'f0afa082', _utf8mb4 X'e4b981'),
(_utf8mb4 X'f0afa083', _utf8mb4 X'f0a084a2'),
(_utf8mb4 X'f0afa084', _utf8mb4 X'e4bda0'),
(_utf8mb4 X'f0afa085', _utf8mb4 X'e4beae'),
(_utf8mb4 X'f0afa086', _utf8mb4 X'e4bebb'),
(_utf8mb4 X'f0afa087', _utf8mb4 X'e58082'),
(_utf8mb4 X'f0afa088', _utf8mb4 X'e581ba'),
(_utf8mb4 X'f0afa089', _utf8mb4 X'e58299'),
(_utf8mb4 X'f0afa08a', _utf8mb4 X'e583a7'),
(_utf8mb4 X'f0afa08b', _utf8mb4 X'e5838f'),
(_utf8mb4 X'f0afa08c', _utf8mb4 X'e3929e'),
(_utf8mb4 X'f0afa08d', _utf8mb4 X'f0a098ba'),
(_utf8mb4 X'f0afa08e', _utf8mb4 X'e5858d'),
(_utf8mb4 X'f0afa08f', _utf8mb4 X'e58594'),
(_utf8mb4 X'f0afa090', _utf8mb4 X'e585a4'),
(_utf8mb4 X'f0afa091', _utf8mb4 X'e585b7'),
(_utf8mb4 X'f0afa092', _utf8mb4 X'f0a0949c'),
(_utf8mb4 X'f0afa093', _utf8mb4 X'e392b9'),
(_utf8mb4 X'f0afa094', _utf8mb4 X'e585a7'),
(_utf8mb4 X'f0afa095', _utf8mb4 X'e5868d'),
(_utf8mb4 X'f0afa096', _utf8mb4 X'f0a0958b'),
(_utf8mb4 X'f0afa097', _utf8mb4 X'e58697'),
(_utf8mb4 X'f0afa098', _utf8mb4 X'e586a4'),
(_utf8mb4 X'f0afa099', _utf8mb4 X'e4bb8c'),
(_utf8mb4 X'f0afa09a', _utf8mb4 X'e586ac'),
(_utf8mb4 X'f0afa09b', _utf8mb4 X'e586b5'),
(_utf8mb4 X'f0afa09c', _utf8mb4 X'f0a9879f'),
(_utf8mb4 X'f0afa09d', _utf8mb4 X'e587b5'),
(_utf8mb4 X'f0afa09e', _utf8mb4 X'e58883'),
(_utf8mb4 X'f0afa09f', _utf8mb4 X'e3939f'),
(_utf8mb4 X'f0afa0a0', _utf8mb4 X'e588bb'),
(_utf8mb4 X'f0afa0a1', _utf8mb4 X'e58986'),
(_utf8mb4 X'f0afa0a2', _utf8mb4 X'e589b2'),
(_utf8mb4 X'f0afa0a3', _utf8mb4 X'e589b7'),
(_utf8mb4 X'f0afa0a4', _utf8mb4 X'e39495'),
(_utf8mb4 X'f0afa0a5', _utf8mb4 X'e58b87'),
(_utf8mb4 X'f0afa0a6', _utf8mb4 X'e58b89'),
(_utf8mb4 X'f0afa0a7', _utf8mb4 X'e58ba4'),
(_utf8mb4 X'f0afa0a8', _utf8mb4 X'e58bba'),
(_utf8mb4 X'f0afa0a9', _utf8mb4 X'e58c85'),
(_utf8mb4 X'f0afa0aa', _utf8mb4 X'e58c86'),
(_utf8mb4 X'f0afa0ab', _utf8mb4 X'e58c97'),
(_utf8mb4 X'f0afa0ac', _utf8mb4 X'e58d89'),
(_utf8mb4 X'f0afa0ad', _utf8mb4 X'e58d91'),
(_utf8mb4 X'f0afa0ae', _utf8mb4 X'e58d9a'),
(_utf8mb4 X'f0afa0af', _utf8mb4 X'e58db3'),
(_utf8mb4 X'f0afa0b0', _utf8mb4 X'e58dbd'),
(_utf8mb4 X'f0afa0b1', _utf8mb4 X'e58dbf'),
(_utf8mb4 X'f0afa0b2', _utf8mb4 X'e58dbf'),
(_utf8mb4 X'f0afa0b3', _utf8mb4 X'e58dbf'),
(_utf8mb4 X'f0afa0b4', _utf8mb4 X'f0a0a8ac'),
(_utf8mb4 X'f0afa0b5', _utf8mb4 X'e781b0'),
(_utf8mb4 X'f0afa0b6', _utf8mb4 X'e58f8a'),
(_utf8mb4 X'f0afa0b7', _utf8mb4 X'e58f9f'),
(_utf8mb4 X'f0afa0b8', _utf8mb4 X'f0a0ada3'),
(_utf8mb4 X'f0afa0b9', _utf8mb4 X'e58fab'),
(_utf8mb4 X'f0afa0ba', _utf8mb4 X'e58fb1'),
(_utf8mb4 X'f0afa0bb', _utf8mb4 X'e59086'),
(_utf8mb4 X'f0afa0bc', _utf8mb4 X'e5929e'),
(_utf8mb4 X'f0afa0bd', _utf8mb4 X'e590b8'),
(_utf8mb4 X'f0afa0be', _utf8mb4 X'e59188'),
(_utf8mb4 X'f0afa0bf', _utf8mb4 X'e591a8'),
(_utf8mb4 X'f0afa180', _utf8mb4 X'e592a2'),
(_utf8mb4 X'f0afa181', _utf8mb4 X'e593b6'),
(_utf8mb4 X'f0afa182', _utf8mb4 X'e59490'),
(_utf8mb4 X'f0afa183', _utf8mb4 X'e59593'),
(_utf8mb4 X'f0afa184', _utf8mb4 X'e595a3'),
(_utf8mb4 X'f0afa185', _utf8mb4 X'e59684'),
(_utf8mb4 X'f0afa186', _utf8mb4 X'e59684'),
(_utf8mb4 X'f0afa187', _utf8mb4 X'e59699'),
(_utf8mb4 X'f0afa188', _utf8mb4 X'e596ab'),
(_utf8mb4 X'f0afa189', _utf8mb4 X'e596b3'),
(_utf8mb4 X'f0afa18a', _utf8mb4 X'e59782'),
(_utf8mb4 X'f0afa18b', _utf8mb4 X'e59c96'),
(_utf8mb4 X'f0afa18c', _utf8mb4 X'e59886'),
(_utf8mb4 X'f0afa18d', _utf8mb4 X'e59c97'),
(_utf8mb4 X'f0afa18e', _utf8mb4 X'e59991'),
(_utf8mb4 X'f0afa18f', _utf8mb4 X'e599b4'),
(_utf8mb4 X'f0afa190', _utf8mb4 X'e58887'),
(_utf8mb4 X'f0afa191', _utf8mb4 X'e5a3ae'),
(_utf8mb4 X'f0afa192', _utf8mb4 X'e59f8e'),
(_utf8mb4 X'f0afa193', _utf8mb4 X'e59fb4'),
(_utf8mb4 X'f0afa194', _utf8mb4 X'e5a08d'),
(_utf8mb4 X'f0afa195', _utf8mb4 X'e59e8b'),
(_utf8mb4 X'f0afa196', _utf8mb4 X'e5a0b2'),
(_utf8mb4 X'f0afa197', _utf8mb4 X'e5a0b1'),
(_utf8mb4 X'f0afa198', _utf8mb4 X'e5a2ac'),
(_utf8mb4 X'f0afa199', _utf8mb4 X'f0a193a4'),
(_utf8mb4 X'f0afa19a', _utf8mb4 X'e5a3b2'),
(_utf8mb4 X'f0afa19b', _utf8mb4 X'e5a3b7'),
(_utf8mb4 X'f0afa19c', _utf8mb4 X'e5a486'),
(_utf8mb4 X'f0afa19d', _utf8mb4 X'e5a49a'),
(_utf8mb4 X'f0afa19e', _utf8mb4 X'e5a4a2'),
(_utf8mb4 X'f0afa19f', _utf8mb4 X'e5a5a2'),
(_utf8mb4 X'f0afa1a0', _utf8mb4 X'f0a19aa8'),
(_utf8mb4 X'f0afa1a1', _utf8mb4 X'f0a19baa'),
(_utf8mb4 X'f0afa1a2', _utf8mb4 X'e5a7ac'),
(_utf8mb4 X'f0afa1a3', _utf8mb4 X'e5a89b'),
(_utf8mb4 X'f0afa1a4', _utf8mb4 X'e5a8a7'),
(_utf8mb4 X'f0afa1a5', _utf8mb4 X'e5a798'),
(_utf8mb4 X'f0afa1a6', _utf8mb4 X'e5a9a6'),
(_utf8mb4 X'f0afa1a7', _utf8mb4 X'e39bae'),
(_utf8mb4 X'f0afa1a8', _utf8mb4 X'e39bbc'),
(_utf8mb4 X'f0afa1a9', _utf8mb4 X'e5ac88'),
(_utf8mb4 X'f0afa1aa', _utf8mb4 X'e5acbe'),
(_utf8mb4 X'f0afa1ab', _utf8mb4 X'e5acbe'),
(_utf8mb4 X'f0afa1ac', _utf8mb4 X'f0a1a788'),
(_utf8mb4 X'f0afa1ad', _utf8mb4 X'e5af83'),
(_utf8mb4 X'f0afa1ae', _utf8mb4 X'e5af98'),
(_utf8mb4 X'f0afa1af', _utf8mb4 X'e5afa7'),
(_utf8mb4 X'f0afa1b0', _utf8mb4 X'e5afb3'),
(_utf8mb4 X'f0afa1b1', _utf8mb4 X'f0a1ac98'),
(_utf8mb4 X'f0afa1b2', _utf8mb4 X'e5afbf'),
(_utf8mb4 X'f0afa1b3', _utf8mb4 X'e5b086'),
(_utf8mb4 X'f0afa1b4', _utf8mb4 X'e5bd93'),
(_utf8mb4 X'f0afa1b5', _utf8mb4 X'e5b0a2'),
(_utf8mb4 X'f0afa1b6', _utf8mb4 X'e39e81'),
(_utf8mb4 X'f0afa1b7', _utf8mb4 X'e5b1a0'),
(_utf8mb4 X'f0afa1b8', _utf8mb4 X'e5b1ae'),
(_utf8mb4 X'f0afa1b9', _utf8mb4 X'e5b380'),
(_utf8mb4 X'f0afa1ba', _utf8mb4 X'e5b28d'),
(_utf8mb4 X'f0afa1bb', _utf8mb4 X'f0a1b7a4'),
(_utf8mb4 X'f0afa1bc', _utf8mb4 X'e5b583'),
(_utf8mb4 X'f0afa1bd', _utf8mb4 X'f0a1b7a6'),
(_utf8mb4 X'f0afa1be', _utf8mb4 X'e5b5ae'),
(_utf8mb4 X'f0afa1bf', _utf8mb4 X'e5b5ab'),
(_utf8mb4 X'f0afa280', _utf8mb4 X'e5b5bc'),
(_utf8mb4 X'f0afa281', _utf8mb4 X'e5b7a1'),
(_utf8mb4 X'f0afa282', _utf8mb4 X'e5b7a2'),
(_utf8mb4 X'f0afa283', _utf8mb4 X'e3a0af'),
(_utf8mb4 X'f0afa284', _utf8mb4 X'e5b7bd'),
(_utf8mb4 X'f0afa285', _utf8mb4 X'e5b8a8'),
(_utf8mb4 X'f0afa286', _utf8mb4 X'e5b8bd'),
(_utf8mb4 X'f0afa287', _utf8mb4 X'e5b9a9'),
(_utf8mb4 X'f0afa288', _utf8mb4 X'e3a1a2'),
(_utf8mb4 X'f0afa289', _utf8mb4 X'f0a28683'),
(_utf8mb4 X'f0afa28a', _utf8mb4 X'e3a1bc'),
(_utf8mb4 X'f0afa28b', _utf8mb4 X'e5bab0'),
(_utf8mb4 X'f0afa28c', _utf8mb4 X'e5bab3'),
(_utf8mb4 X'f0afa28d', _utf8mb4 X'e5bab6'),
(_utf8mb4 X'f0afa28e', _utf8mb4 X'e5bb8a'),
(_utf8mb4 X'f0afa28f', _utf8mb4 X'f0aa8e92'),
(_utf8mb4 X'f0afa290', _utf8mb4 X'e5bbbe'),
(_utf8mb4 X'f0afa291', _utf8mb4 X'f0a28cb1'),
(_utf8mb4 X'f0afa292', _utf8mb4 X'f0a28cb1'),
(_utf8mb4 X'f0afa293', _utf8mb4 X'e88881'),
(_utf8mb4 X'f0afa294', _utf8mb4 X'e5bca2'),
(_utf8mb4 X'f0afa295', _utf8mb4 X'e5bca2'),
(_utf8mb4 X'f0afa296', _utf8mb4 X'e3a387'),
(_utf8mb4 X'f0afa297', _utf8mb4 X'f0a38ab8'),
(_utf8mb4 X'f0afa298', _utf8mb4 X'f0a6879a'),
(_utf8mb4 X'f0afa299', _utf8mb4 X'e5bda2'),
(_utf8mb4 X'f0afa29a', _utf8mb4 X'e5bdab'),
(_utf8mb4 X'f0afa29b', _utf8mb4 X'e3a3a3'),
(_utf8mb4 X'f0afa29c', _utf8mb4 X'e5be9a'),
(_utf8mb4 X'f0afa29d', _utf8mb4 X'e5bf8d'),
(_utf8mb4 X'f0afa29e', _utf8mb4 X'e5bf97'),
(_utf8mb4 X'f0afa29f', _utf8mb4 X'e5bfb9'),
(_utf8mb4 X'f0afa2a0', _utf8mb4 X'e68281'),
(_utf8mb4 X'f0afa2a1', _utf8mb4 X'e3a4ba'),
(_utf8mb4 X'f0afa2a2', _utf8mb4 X'e3a49c'),
(_utf8mb4 X'f0afa2a3', _utf8mb4 X'e68294'),
(_utf8mb4 X'f0afa2a4', _utf8mb4 X'f0a29b94'),
(_utf8mb4 X'f0afa2a5', _utf8mb4 X'e68387'),
(_utf8mb4 X'f0afa2a6', _utf8mb4 X'e68588'),
(_utf8mb4 X'f0afa2a7', _utf8mb4 X'e6858c'),
(_utf8mb4 X'f0afa2a8', _utf8mb4 X'e6858e'),
(_utf8mb4 X'f0afa2a9', _utf8mb4 X'e6858c'),
(_utf8mb4 X'f0afa2aa', _utf8mb4 X'e685ba'),
(_utf8mb4 X'f0afa2ab', _utf8mb4 X'e6868e'),
(_utf8mb4 X'f0afa2ac', _utf8mb4 X'e686b2'),
(_utf8mb4 X'f0afa2ad', _utf8mb4 X'e686a4'),
(_utf8mb4 X'f0afa2ae', _utf8mb4 X'e686af'),
(_utf8mb4 X'f0afa2af', _utf8mb4 X'e6879e'),
(_utf8mb4 X'f0afa2b0', _utf8mb4 X'e687b2'),
(_utf8mb4 X'f0afa2b1', _utf8mb4 X'e687b6'),
(_utf8mb4 X'f0afa2b2', _utf8mb4 X'e68890'),
(_utf8mb4 X'f0afa2b3', _utf8mb4 X'e6889b'),
(_utf8mb4 X'f0afa2b4', _utf8mb4 X'e6899d'),
(_utf8mb4 X'f0afa2b5', _utf8mb4 X'e68ab1'),
(_utf8mb4 X'f0afa2b6', _utf8mb4 X'e68b94'),
(_utf8mb4 X'f0afa2b7', _utf8mb4 X'e68d90'),
(_utf8mb4 X'f0afa2b8', _utf8mb4 X'f0a2ac8c'),
(_utf8mb4 X'f0afa2b9', _utf8mb4 X'e68cbd'),
(_utf8mb4 X'f0afa2ba', _utf8mb4 X'e68bbc'),
(_utf8mb4 X'f0afa2bb', _utf8mb4 X'e68da8'),
(_utf8mb4 X'f0afa2bc', _utf8mb4 X'e68e83'),
(_utf8mb4 X'f0afa2bd', _utf8mb4 X'e68fa4'),
(_utf8mb4 X'f0afa2be', _utf8mb4 X'f0a2afb1'),
(_utf8mb4 X'f0afa2bf', _utf8mb4 X'e690a2'),
(_utf8mb4 X'f0afa380', _utf8mb4 X'e68f85'),
(_utf8mb4 X'f0afa381', _utf8mb4 X'e68ea9'),
(_utf8mb4 X'f0afa382', _utf8mb4 X'e3a8ae'),
(_utf8mb4 X'f0afa383', _utf8mb4 X'e691a9'),
(_utf8mb4 X'f0afa384', _utf8mb4 X'e691be'),
(_utf8mb4 X'f0afa385', _utf8mb4 X'e6929d'),
(_utf8mb4 X'f0afa386', _utf8mb4 X'e691b7'),
(_utf8mb4 X'f0afa387', _utf8mb4 X'e3a9ac'),
(_utf8mb4 X'f0afa388', _utf8mb4 X'e6958f'),
(_utf8mb4 X'f0afa389', _utf8mb4 X'e695ac'),
(_utf8mb4 X'f0afa38a', _utf8mb4 X'f0a3808a'),
(_utf8mb4 X'f0afa38b', _utf8mb4 X'e697a3'),
(_utf8mb4 X'f0afa38c', _utf8mb4 X'e69bb8'),
(_utf8mb4 X'f0afa38d', _utf8mb4 X'e69989'),
(_utf8mb4 X'f0afa38e', _utf8mb4 X'e3ac99'),
(_utf8mb4 X'f0afa38f', _utf8mb4 X'e69a91'),
(_utf8mb4 X'f0afa390', _utf8mb4 X'e3ac88'),
(_utf8mb4 X'f0afa391', _utf8mb4 X'e3aba4'),
(_utf8mb4 X'f0afa392', _utf8mb4 X'e58692'),
(_utf8mb4 X'f0afa393', _utf8mb4 X'e58695'),
(_utf8mb4 X'f0afa394', _utf8mb4 X'e69c80'),
(_utf8mb4 X'f0afa395', _utf8mb4 X'e69a9c'),
(_utf8mb4 X'f0afa396', _utf8mb4 X'e882ad'),
(_utf8mb4 X'f0afa397', _utf8mb4 X'e48f99'),
(_utf8mb4 X'f0afa398', _utf8mb4 X'e69c97'),
(_utf8mb4 X'f0afa399', _utf8mb4 X'e69c9b'),
(_utf8mb4 X'f0afa39a', _utf8mb4 X'e69ca1'),
(_utf8mb4 X'f0afa39b', _utf8mb4 X'e69d9e'),
(_utf8mb4 X'f0afa39c', _utf8mb4 X'e69d93'),
(_utf8mb4 X'f0afa39d', _utf8mb4 X'f0a38f83'),
(_utf8mb4 X'f0afa39e', _utf8mb4 X'e3ad89'),
(_utf8mb4 X'f0afa39f', _utf8mb4 X'e69fba'),
(_utf8mb4 X'f0afa3a0', _utf8mb4 X'e69e85'),
(_utf8mb4 X'f0afa3a1', _utf8mb4 X'e6a192'),
(_utf8mb4 X'f0afa3a2', _utf8mb4 X'e6a285'),
(_utf8mb4 X'f0afa3a3', _utf8mb4 X'f0a391ad'),
(_utf8mb4 X'f0afa3a4', _utf8mb4 X'e6a28e'),
(_utf8mb4 X'f0afa3a5', _utf8mb4 X'e6a09f'),
(_utf8mb4 X'f0afa3a6', _utf8mb4 X'e6a494'),
(_utf8mb4 X'f0afa3a7', _utf8mb4 X'e3ae9d'),
(_utf8mb4 X'f0afa3a8', _utf8mb4 X'e6a582'),
(_utf8mb4 X'f0afa3a9', _utf8mb4 X'e6a6a3'),
(_utf8mb4 X'f0afa3aa', _utf8mb4 X'e6a7aa'),
(_utf8mb4 X'f0afa3ab', _utf8mb4 X'e6aaa8'),
(_utf8mb4 X'f0afa3ac', _utf8mb4 X'f0a39aa3'),
(_utf8mb4 X'f0afa3ad', _utf8mb4 X'e6ab9b'),
(_utf8mb4 X'f0afa3ae', _utf8mb4 X'e3b098'),
(_utf8mb4 X'f0afa3af', _utf8mb4 X'e6aca1'),
(_utf8mb4 X'f0afa3b0', _utf8mb4 X'f0a3a2a7'),
(_utf8mb4 X'f0afa3b1', _utf8mb4 X'e6ad94'),
(_utf8mb4 X'f0afa3b2', _utf8mb4 X'e3b18e'),
(_utf8mb4 X'f0afa3b3', _utf8mb4 X'e6adb2'),
(_utf8mb4 X'f0afa3b4', _utf8mb4 X'e6ae9f');
INSERT INTO nayose_compat (ch, to_str) VALUES
(_utf8mb4 X'f0afa3b5', _utf8mb4 X'e6aeba'),
(_utf8mb4 X'f0afa3b6', _utf8mb4 X'e6aebb'),
(_utf8mb4 X'f0afa3b7', _utf8mb4 X'f0a3aa8d'),
(_utf8mb4 X'f0afa3b8', _utf8mb4 X'f0a1b48b'),
(_utf8mb4 X'f0afa3b9', _utf8mb4 X'f0a3abba'),
(_utf8mb4 X'f0afa3ba', _utf8mb4 X'e6b18e'),
(_utf8mb4 X'f0afa3bb', _utf8mb4 X'f0a3b2bc'),
(_utf8mb4 X'f0afa3bc', _utf8mb4 X'e6b2bf'),
(_utf8mb4 X'f0afa3bd', _utf8mb4 X'e6b38d'),
(_utf8mb4 X'f0afa3be', _utf8mb4 X'e6b1a7'),
(_utf8mb4 X'f0afa3bf', _utf8mb4 X'e6b496'),
(_utf8mb4 X'f0afa480', _utf8mb4 X'e6b4be'),
(_utf8mb4 X'f0afa481', _utf8mb4 X'e6b5b7'),
(_utf8mb4 X'f0afa482', _utf8mb4 X'e6b581'),
(_utf8mb4 X'f0afa483', _utf8mb4 X'e6b5a9'),
(_utf8mb4 X'f0afa484', _utf8mb4 X'e6b5b8'),
(_utf8mb4 X'f0afa485', _utf8mb4 X'e6b685'),
(_utf8mb4 X'f0afa486', _utf8mb4 X'f0a3b49e'),
(_utf8mb4 X'f0afa487', _utf8mb4 X'e6b4b4'),
(_utf8mb4 X'f0afa488', _utf8mb4 X'e6b8af'),
(_utf8mb4 X'f0afa489', _utf8mb4 X'e6b9ae'),
(_utf8mb4 X'f0afa48a', _utf8mb4 X'e3b4b3'),
(_utf8mb4 X'f0afa48b', _utf8mb4 X'e6bb8b'),
(_utf8mb4 X'f0afa48c', _utf8mb4 X'e6bb87'),
(_utf8mb4 X'f0afa48d', _utf8mb4 X'f0a3bb91'),
(_utf8mb4 X'f0afa48e', _utf8mb4 X'e6b7b9'),
(_utf8mb4 X'f0afa48f', _utf8mb4 X'e6bdae'),
(_utf8mb4 X'f0afa490', _utf8mb4 X'f0a3bd9e'),
(_utf8mb4 X'f0afa491', _utf8mb4 X'f0a3be8e'),
(_utf8mb4 X'f0afa492', _utf8mb4 X'e6bf86'),
(_utf8mb4 X'f0afa493', _utf8mb4 X'e780b9'),
(_utf8mb4 X'f0afa494', _utf8mb4 X'e7809e'),
(_utf8mb4 X'f0afa495', _utf8mb4 X'e7809b'),
(_utf8mb4 X'f0afa496', _utf8mb4 X'e3b696'),
(_utf8mb4 X'f0afa497', _utf8mb4 X'e7818a'),
(_utf8mb4 X'f0afa498', _utf8mb4 X'e781bd'),
(_utf8mb4 X'f0afa499', _utf8mb4 X'e781b7'),
(_utf8mb4 X'f0afa49a', _utf8mb4 X'e782ad'),
(_utf8mb4 X'f0afa49b', _utf8mb4 X'f0a094a5'),
(_utf8mb4 X'f0afa49c', _utf8mb4 X'e78585'),
(_utf8mb4 X'f0afa49d', _utf8mb4 X'f0a489a3'),
(_utf8mb4 X'f0afa49e', _utf8mb4 X'e7869c'),
(_utf8mb4 X'f0afa49f', _utf8mb4 X'f0a48eab'),
(_utf8mb4 X'f0afa4a0', _utf8mb4 X'e788a8'),
(_utf8mb4 X'f0afa4a1', _utf8mb4 X'e788b5'),
(_utf8mb4 X'f0afa4a2', _utf8mb4 X'e78990'),
(_utf8mb4 X'f0afa4a3', _utf8mb4 X'f0a49888'),
(_utf8mb4 X'f0afa4a4', _utf8mb4 X'e78a80'),
(_utf8mb4 X'f0afa4a5', _utf8mb4 X'e78a95'),
(_utf8mb4 X'f0afa4a6', _utf8mb4 X'f0a49cb5'),
(_utf8mb4 X'f0afa4a7', _utf8mb4 X'f0a4a094'),
(_utf8mb4 X'f0afa4a8', _utf8mb4 X'e78dba'),
(_utf8mb4 X'f0afa4a9', _utf8mb4 X'e78e8b'),
(_utf8mb4 X'f0afa4aa', _utf8mb4 X'e3baac'),
(_utf8mb4 X'f0afa4ab', _utf8mb4 X'e78ea5'),
(_utf8mb4 X'f0afa4ac', _utf8mb4 X'e3bab8'),
(_utf8mb4 X'f0afa4ad', _utf8mb4 X'e3bab8'),
(_utf8mb4 X'f0afa4ae', _utf8mb4 X'e79187'),
(_utf8mb4 X'f0afa4af', _utf8mb4 X'e7919c'),
(_utf8mb4 X'f0afa4b0', _utf8mb4 X'e791b1'),
(_utf8mb4 X'f0afa4b1', _utf8mb4 X'e79285'),
(_utf8mb4 X'f0afa4b2', _utf8mb4 X'e7938a'),
(_utf8mb4 X'f0afa4b3', _utf8mb4 X'e3bc9b'),
(_utf8mb4 X'f0afa4b4', _utf8mb4 X'e794a4'),
(_utf8mb4 X'f0afa4b5', _utf8mb4 X'f0a4b0b6'),
(_utf8mb4 X'f0afa4b6', _utf8mb4 X'e794be'),
(_utf8mb4 X'f0afa4b7', _utf8mb4 X'f0a4b292'),
(_utf8mb4 X'f0afa4b8', _utf8mb4 X'e795b0'),
(_utf8mb4 X'f0afa4b9', _utf8mb4 X'f0a2869f'),
(_utf8mb4 X'f0afa4ba', _utf8mb4 X'e79890'),
(_utf8mb4 X'f0afa4bb', _utf8mb4 X'f0a4bea1'),
(_utf8mb4 X'f0afa4bc', _utf8mb4 X'f0a4beb8'),
(_utf8mb4 X'f0afa4bd', _utf8mb4 X'f0a58184'),
(_utf8mb4 X'f0afa4be', _utf8mb4 X'e3bfbc'),
(_utf8mb4 X'f0afa4bf', _utf8mb4 X'e48088'),
(_utf8mb4 X'f0afa580', _utf8mb4 X'e79bb4'),
(_utf8mb4 X'f0afa581', _utf8mb4 X'f0a583b3'),
(_utf8mb4 X'f0afa582', _utf8mb4 X'f0a583b2'),
(_utf8mb4 X'f0afa583', _utf8mb4 X'f0a58499'),
(_utf8mb4 X'f0afa584', _utf8mb4 X'f0a584b3'),
(_utf8mb4 X'f0afa585', _utf8mb4 X'e79c9e'),
(_utf8mb4 X'f0afa586', _utf8mb4 X'e79c9f'),
(_utf8mb4 X'f0afa587', _utf8mb4 X'e79c9f'),
(_utf8mb4 X'f0afa588', _utf8mb4 X'e79d8a'),
(_utf8mb4 X'f0afa589', _utf8mb4 X'e480b9'),
(_utf8mb4 X'f0afa58a', _utf8mb4 X'e79e8b'),
(_utf8mb4 X'f0afa58b', _utf8mb4 X'e48186'),
(_utf8mb4 X'f0afa58c', _utf8mb4 X'e48296'),
(_utf8mb4 X'f0afa58d', _utf8mb4 X'f0a5909d'),
(_utf8mb4 X'f0afa58e', _utf8mb4 X'e7a18e'),
(_utf8mb4 X'f0afa58f', _utf8mb4 X'e7a28c'),
(_utf8mb4 X'f0afa590', _utf8mb4 X'e7a38c'),
(_utf8mb4 X'f0afa591', _utf8mb4 X'e483a3'),
(_utf8mb4 X'f0afa592', _utf8mb4 X'f0a598a6'),
(_utf8mb4 X'f0afa593', _utf8mb4 X'e7a596'),
(_utf8mb4 X'f0afa594', _utf8mb4 X'f0a59a9a'),
(_utf8mb4 X'f0afa595', _utf8mb4 X'f0a59b85'),
(_utf8mb4 X'f0afa596', _utf8mb4 X'e7a68f'),
(_utf8mb4 X'f0afa597', _utf8mb4 X'e7a7ab'),
(_utf8mb4 X'f0afa598', _utf8mb4 X'e484af'),
(_utf8mb4 X'f0afa599', _utf8mb4 X'e7a980'),
(_utf8mb4 X'f0afa59a', _utf8mb4 X'e7a98a'),
(_utf8mb4 X'f0afa59b', _utf8mb4 X'e7a98f'),
(_utf8mb4 X'f0afa59c', _utf8mb4 X'f0a5a5bc'),
(_utf8mb4 X'f0afa59d', _utf8mb4 X'f0a5aaa7'),
(_utf8mb4 X'f0afa59e', _utf8mb4 X'f0a5aaa7'),
(_utf8mb4 X'f0afa59f', _utf8mb4 X'e7abae'),
(_utf8mb4 X'f0afa5a0', _utf8mb4 X'e48882'),
(_utf8mb4 X'f0afa5a1', _utf8mb4 X'f0a5aeab'),
(_utf8mb4 X'f0afa5a2', _utf8mb4 X'e7af86'),
(_utf8mb4 X'f0afa5a3', _utf8mb4 X'e7af89'),
(_utf8mb4 X'f0afa5a4', _utf8mb4 X'e488a7'),
(_utf8mb4 X'f0afa5a5', _utf8mb4 X'f0a5b280'),
(_utf8mb4 X'f0afa5a6', _utf8mb4 X'e7b392'),
(_utf8mb4 X'f0afa5a7', _utf8mb4 X'e48aa0'),
(_utf8mb4 X'f0afa5a8', _utf8mb4 X'e7b3a8'),
(_utf8mb4 X'f0afa5a9', _utf8mb4 X'e7b3a3'),
(_utf8mb4 X'f0afa5aa', _utf8mb4 X'e7b480'),
(_utf8mb4 X'f0afa5ab', _utf8mb4 X'f0a5be86'),
(_utf8mb4 X'f0afa5ac', _utf8mb4 X'e7b5a3'),
(_utf8mb4 X'f0afa5ad', _utf8mb4 X'e48c81'),
(_utf8mb4 X'f0afa5ae', _utf8mb4 X'e7b787'),
(_utf8mb4 X'f0afa5af', _utf8mb4 X'e7b882'),
(_utf8mb4 X'f0afa5b0', _utf8mb4 X'e7b985'),
(_utf8mb4 X'f0afa5b1', _utf8mb4 X'e48cb4'),
(_utf8mb4 X'f0afa5b2', _utf8mb4 X'f0a688a8'),
(_utf8mb4 X'f0afa5b3', _utf8mb4 X'f0a68987'),
(_utf8mb4 X'f0afa5b4', _utf8mb4 X'e48d99'),
(_utf8mb4 X'f0afa5b5', _utf8mb4 X'f0a68b99'),
(_utf8mb4 X'f0afa5b6', _utf8mb4 X'e7bdba'),
(_utf8mb4 X'f0afa5b7', _utf8mb4 X'f0a68cbe'),
(_utf8mb4 X'f0afa5b8', _utf8mb4 X'e7be95'),
(_utf8mb4 X'f0afa5b9', _utf8mb4 X'e7bfba'),
(_utf8mb4 X'f0afa5ba', _utf8mb4 X'e88085'),
(_utf8mb4 X'f0afa5bb', _utf8mb4 X'f0a6939a'),
(_utf8mb4 X'f0afa5bc', _utf8mb4 X'f0a694a3'),
(_utf8mb4 X'f0afa5bd', _utf8mb4 X'e881a0'),
(_utf8mb4 X'f0afa5be', _utf8mb4 X'f0a696a8'),
(_utf8mb4 X'f0afa5bf', _utf8mb4 X'e881b0'),
(_utf8mb4 X'f0afa680', _utf8mb4 X'f0a38d9f'),
(_utf8mb4 X'f0afa681', _utf8mb4 X'e48f95'),
(_utf8mb4 X'f0afa682', _utf8mb4 X'e882b2'),
(_utf8mb4 X'f0afa683', _utf8mb4 X'e88483'),
(_utf8mb4 X'f0afa684', _utf8mb4 X'e4908b'),
(_utf8mb4 X'f0afa685', _utf8mb4 X'e884be'),
(_utf8mb4 X'f0afa686', _utf8mb4 X'e5aab5'),
(_utf8mb4 X'f0afa687', _utf8mb4 X'f0a69ea7'),
(_utf8mb4 X'f0afa688', _utf8mb4 X'f0a69eb5'),
(_utf8mb4 X'f0afa689', _utf8mb4 X'f0a38e93'),
(_utf8mb4 X'f0afa68a', _utf8mb4 X'f0a38e9c'),
(_utf8mb4 X'f0afa68b', _utf8mb4 X'e88881'),
(_utf8mb4 X'f0afa68c', _utf8mb4 X'e88884'),
(_utf8mb4 X'f0afa68d', _utf8mb4 X'e8be9e'),
(_utf8mb4 X'f0afa68e', _utf8mb4 X'e491ab'),
(_utf8mb4 X'f0afa68f', _utf8mb4 X'e88a91'),
(_utf8mb4 X'f0afa690', _utf8mb4 X'e88a8b'),
(_utf8mb4 X'f0afa691', _utf8mb4 X'e88a9d'),
(_utf8mb4 X'f0afa692', _utf8mb4 X'e58ab3'),
(_utf8mb4 X'f0afa693', _utf8mb4 X'e88ab1'),
(_utf8mb4 X'f0afa694', _utf8mb4 X'e88ab3'),
(_utf8mb4 X'f0afa695', _utf8mb4 X'e88abd'),
(_utf8mb4 X'f0afa696', _utf8mb4 X'e88ba6'),
(_utf8mb4 X'f0afa697', _utf8mb4 X'f0a6acbc'),
(_utf8mb4 X'f0afa698', _utf8mb4 X'e88ba5'),
(_utf8mb4 X'f0afa699', _utf8mb4 X'e88c9d'),
(_utf8mb4 X'f0afa69a', _utf8mb4 X'e88da3'),
(_utf8mb4 X'f0afa69b', _utf8mb4 X'e88ead'),
(_utf8mb4 X'f0afa69c', _utf8mb4 X'e88ca3'),
(_utf8mb4 X'f0afa69d', _utf8mb4 X'e88ebd'),
(_utf8mb4 X'f0afa69e', _utf8mb4 X'e88fa7'),
(_utf8mb4 X'f0afa69f', _utf8mb4 X'e89197'),
(_utf8mb4 X'f0afa6a0', _utf8mb4 X'e88d93'),
(_utf8mb4 X'f0afa6a1', _utf8mb4 X'e88f8a'),
(_utf8mb4 X'f0afa6a2', _utf8mb4 X'e88f8c'),
(_utf8mb4 X'f0afa6a3', _utf8mb4 X'e88f9c'),
(_utf8mb4 X'f0afa6a4', _utf8mb4 X'f0a6b0b6'),
(_utf8mb4 X'f0afa6a5', _utf8mb4 X'f0a6b5ab'),
(_utf8mb4 X'f0afa6a6', _utf8mb4 X'f0a6b395'),
(_utf8mb4 X'f0afa6a7', _utf8mb4 X'e494ab'),
(_utf8mb4 X'f0afa6a8', _utf8mb4 X'e893b1'),
(_utf8mb4 X'f0afa6a9', _utf8mb4 X'e893b3'),
(_utf8mb4 X'f0afa6aa', _utf8mb4 X'e89496'),
(_utf8mb4 X'f0afa6ab', _utf8mb4 X'f0a78f8a'),
(_utf8mb4 X'f0afa6ac', _utf8mb4 X'e895a4'),
(_utf8mb4 X'f0afa6ad', _utf8mb4 X'f0a6bcac'),
(_utf8mb4 X'f0afa6ae', _utf8mb4 X'e4959d'),
(_utf8mb4 X'f0afa6af', _utf8mb4 X'e495a1'),
(_utf8mb4 X'f0afa6b0', _utf8mb4 X'f0a6beb1'),
(_utf8mb4 X'f0afa6b1', _utf8mb4 X'f0a78392'),
(_utf8mb4 X'f0afa6b2', _utf8mb4 X'e495ab'),
(_utf8mb4 X'f0afa6b3', _utf8mb4 X'e89990'),
(_utf8mb4 X'f0afa6b4', _utf8mb4 X'e8999c'),
(_utf8mb4 X'f0afa6b5', _utf8mb4 X'e899a7'),
(_utf8mb4 X'f0afa6b6', _utf8mb4 X'e899a9'),
(_utf8mb4 X'f0afa6b7', _utf8mb4 X'e89aa9'),
(_utf8mb4 X'f0afa6b8', _utf8mb4 X'e89a88'),
(_utf8mb4 X'f0afa6b9', _utf8mb4 X'e89c8e'),
(_utf8mb4 X'f0afa6ba', _utf8mb4 X'e89ba2'),
(_utf8mb4 X'f0afa6bb', _utf8mb4 X'e89db9'),
(_utf8mb4 X'f0afa6bc', _utf8mb4 X'e89ca8'),
(_utf8mb4 X'f0afa6bd', _utf8mb4 X'e89dab'),
(_utf8mb4 X'f0afa6be', _utf8mb4 X'e89e86'),
(_utf8mb4 X'f0afa6bf', _utf8mb4 X'e49797'),
(_utf8mb4 X'f0afa780', _utf8mb4 X'e89fa1'),
(_utf8mb4 X'f0afa781', _utf8mb4 X'e8a081'),
(_utf8mb4 X'f0afa782', _utf8mb4 X'e497b9'),
(_utf8mb4 X'f0afa783', _utf8mb4 X'e8a1a0'),
(_utf8mb4 X'f0afa784', _utf8mb4 X'e8a1a3'),
(_utf8mb4 X'f0afa785', _utf8mb4 X'f0a799a7'),
(_utf8mb4 X'f0afa786', _utf8mb4 X'e8a397'),
(_utf8mb4 X'f0afa787', _utf8mb4 X'e8a39e'),
(_utf8mb4 X'f0afa788', _utf8mb4 X'e498b5'),
(_utf8mb4 X'f0afa789', _utf8mb4 X'e8a3ba'),
(_utf8mb4 X'f0afa78a', _utf8mb4 X'e392bb'),
(_utf8mb4 X'f0afa78b', _utf8mb4 X'f0a7a2ae'),
(_utf8mb4 X'f0afa78c', _utf8mb4 X'f0a7a5a6'),
(_utf8mb4 X'f0afa78d', _utf8mb4 X'e49abe'),
(_utf8mb4 X'f0afa78e', _utf8mb4 X'e49b87'),
(_utf8mb4 X'f0afa78f', _utf8mb4 X'e8aaa0'),
(_utf8mb4 X'f0afa790', _utf8mb4 X'e8abad'),
(_utf8mb4 X'f0afa791', _utf8mb4 X'e8ae8a'),
(_utf8mb4 X'f0afa792', _utf8mb4 X'e8b195'),
(_utf8mb4 X'f0afa793', _utf8mb4 X'f0a7b2a8'),
(_utf8mb4 X'f0afa794', _utf8mb4 X'e8b2ab'),
(_utf8mb4 X'f0afa795', _utf8mb4 X'e8b381'),
(_utf8mb4 X'f0afa796', _utf8mb4 X'e8b49b'),
(_utf8mb4 X'f0afa797', _utf8mb4 X'e8b5b7'),
(_utf8mb4 X'f0afa798', _utf8mb4 X'f0a7bcaf'),
(_utf8mb4 X'f0afa799', _utf8mb4 X'f0a0a084'),
(_utf8mb4 X'f0afa79a', _utf8mb4 X'e8b78b'),
(_utf8mb4 X'f0afa79b', _utf8mb4 X'e8b6bc'),
(_utf8mb4 X'f0afa79c', _utf8mb4 X'e8b7b0'),
(_utf8mb4 X'f0afa79d', _utf8mb4 X'f0a0a39e'),
(_utf8mb4 X'f0afa79e', _utf8mb4 X'e8bb94'),
(_utf8mb4 X'f0afa79f', _utf8mb4 X'e8bcb8'),
(_utf8mb4 X'f0afa7a0', _utf8mb4 X'f0a89792'),
(_utf8mb4 X'f0afa7a1', _utf8mb4 X'f0a897ad'),
(_utf8mb4 X'f0afa7a2', _utf8mb4 X'e98294'),
(_utf8mb4 X'f0afa7a3', _utf8mb4 X'e983b1'),
(_utf8mb4 X'f0afa7a4', _utf8mb4 X'e98491'),
(_utf8mb4 X'f0afa7a5', _utf8mb4 X'f0a89cae'),
(_utf8mb4 X'f0afa7a6', _utf8mb4 X'e9849b'),
(_utf8mb4 X'f0afa7a7', _utf8mb4 X'e988b8'),
(_utf8mb4 X'f0afa7a8', _utf8mb4 X'e98b97'),
(_utf8mb4 X'f0afa7a9', _utf8mb4 X'e98b98'),
(_utf8mb4 X'f0afa7aa', _utf8mb4 X'e989bc'),
(_utf8mb4 X'f0afa7ab', _utf8mb4 X'e98fb9'),
(_utf8mb4 X'f0afa7ac', _utf8mb4 X'e99095'),
(_utf8mb4 X'f0afa7ad', _utf8mb4 X'f0a8afba'),
(_utf8mb4 X'f0afa7ae', _utf8mb4 X'e9968b'),
(_utf8mb4 X'f0afa7af', _utf8mb4 X'e4a695'),
(_utf8mb4 X'f0afa7b0', _utf8mb4 X'e996b7'),
(_utf8mb4 X'f0afa7b1', _utf8mb4 X'f0a8b5b7'),
(_utf8mb4 X'f0afa7b2', _utf8mb4 X'e4a7a6'),
(_utf8mb4 X'f0afa7b3', _utf8mb4 X'e99b83'),
(_utf8mb4 X'f0afa7b4', _utf8mb4 X'e5b6b2'),
(_utf8mb4 X'f0afa7b5', _utf8mb4 X'e99ca3'),
(_utf8mb4 X'f0afa7b6', _utf8mb4 X'f0a98585'),
(_utf8mb4 X'f0afa7b7', _utf8mb4 X'f0a9889a'),
(_utf8mb4 X'f0afa7b8', _utf8mb4 X'e4a9ae'),
(_utf8mb4 X'f0afa7b9', _utf8mb4 X'e4a9b6'),
(_utf8mb4 X'f0afa7ba', _utf8mb4 X'e99fa0'),
(_utf8mb4 X'f0afa7bb', _utf8mb4 X'f0a9908a'),
(_utf8mb4 X'f0afa7bc', _utf8mb4 X'e4aab2'),
(_utf8mb4 X'f0afa7bd', _utf8mb4 X'f0a99296'),
(_utf8mb4 X'f0afa7be', _utf8mb4 X'e9a08b'),
(_utf8mb4 X'f0afa7bf', _utf8mb4 X'e9a08b'),
(_utf8mb4 X'f0afa880', _utf8mb4 X'e9a0a9'),
(_utf8mb4 X'f0afa881', _utf8mb4 X'f0a996b6'),
(_utf8mb4 X'f0afa882', _utf8mb4 X'e9a3a2'),
(_utf8mb4 X'f0afa883', _utf8mb4 X'e4acb3'),
(_utf8mb4 X'f0afa884', _utf8mb4 X'e9a4a9'),
(_utf8mb4 X'f0afa885', _utf8mb4 X'e9a6a7'),
(_utf8mb4 X'f0afa886', _utf8mb4 X'e9a782'),
(_utf8mb4 X'f0afa887', _utf8mb4 X'e9a7be'),
(_utf8mb4 X'f0afa888', _utf8mb4 X'e4af8e'),
(_utf8mb4 X'f0afa889', _utf8mb4 X'f0a9acb0'),
(_utf8mb4 X'f0afa88a', _utf8mb4 X'e9ac92'),
(_utf8mb4 X'f0afa88b', _utf8mb4 X'e9b180'),
(_utf8mb4 X'f0afa88c', _utf8mb4 X'e9b3bd'),
(_utf8mb4 X'f0afa88d', _utf8mb4 X'e4b38e'),
(_utf8mb4 X'f0afa88e', _utf8mb4 X'e4b3ad'),
(_utf8mb4 X'f0afa88f', _utf8mb4 X'e9b5a7'),
(_utf8mb4 X'f0afa890', _utf8mb4 X'f0aa838e'),
(_utf8mb4 X'f0afa891', _utf8mb4 X'e4b3b8'),
(_utf8mb4 X'f0afa892', _utf8mb4 X'f0aa8485'),
(_utf8mb4 X'f0afa893', _utf8mb4 X'f0aa888e'),
(_utf8mb4 X'f0afa894', _utf8mb4 X'f0aa8a91'),
(_utf8mb4 X'f0afa895', _utf8mb4 X'e9babb'),
(_utf8mb4 X'f0afa896', _utf8mb4 X'e4b596'),
(_utf8mb4 X'f0afa897', _utf8mb4 X'e9bbb9'),
(_utf8mb4 X'f0afa898', _utf8mb4 X'e9bbbe'),
(_utf8mb4 X'f0afa899', _utf8mb4 X'e9bc85'),
(_utf8mb4 X'f0afa89a', _utf8mb4 X'e9bc8f'),
(_utf8mb4 X'f0afa89b', _utf8mb4 X'e9bc96'),
(_utf8mb4 X'f0afa89c', _utf8mb4 X'e9bcbb'),
(_utf8mb4 X'f0afa89d', _utf8mb4 X'f0aa9880');

-- 幅（WIDTH）: 全角の英数字・記号 ⇔ 半角、半角カナ・記号 → 全角（1 文字 → 1 文字）。半角の濁点・半濁点は ゛ ゜
DROP TABLE IF EXISTS nayose_width;
CREATE TABLE nayose_width (
  ch VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL PRIMARY KEY,
  to_ch VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO nayose_width (ch, to_ch) VALUES
(_utf8mb4 X'efbc81', _utf8mb4 X'21'),
(_utf8mb4 X'efbc82', _utf8mb4 X'22'),
(_utf8mb4 X'efbc83', _utf8mb4 X'23'),
(_utf8mb4 X'efbc84', _utf8mb4 X'24'),
(_utf8mb4 X'efbc85', _utf8mb4 X'25'),
(_utf8mb4 X'efbc86', _utf8mb4 X'26'),
(_utf8mb4 X'efbc87', _utf8mb4 X'27'),
(_utf8mb4 X'efbc88', _utf8mb4 X'28'),
(_utf8mb4 X'efbc89', _utf8mb4 X'29'),
(_utf8mb4 X'efbc8a', _utf8mb4 X'2a'),
(_utf8mb4 X'efbc8b', _utf8mb4 X'2b'),
(_utf8mb4 X'efbc8c', _utf8mb4 X'2c'),
(_utf8mb4 X'efbc8d', _utf8mb4 X'2d'),
(_utf8mb4 X'efbc8e', _utf8mb4 X'2e'),
(_utf8mb4 X'efbc8f', _utf8mb4 X'2f'),
(_utf8mb4 X'efbc90', _utf8mb4 X'30'),
(_utf8mb4 X'efbc91', _utf8mb4 X'31'),
(_utf8mb4 X'efbc92', _utf8mb4 X'32'),
(_utf8mb4 X'efbc93', _utf8mb4 X'33'),
(_utf8mb4 X'efbc94', _utf8mb4 X'34'),
(_utf8mb4 X'efbc95', _utf8mb4 X'35'),
(_utf8mb4 X'efbc96', _utf8mb4 X'36'),
(_utf8mb4 X'efbc97', _utf8mb4 X'37'),
(_utf8mb4 X'efbc98', _utf8mb4 X'38'),
(_utf8mb4 X'efbc99', _utf8mb4 X'39'),
(_utf8mb4 X'efbc9a', _utf8mb4 X'3a'),
(_utf8mb4 X'efbc9b', _utf8mb4 X'3b'),
(_utf8mb4 X'efbc9c', _utf8mb4 X'3c'),
(_utf8mb4 X'efbc9d', _utf8mb4 X'3d'),
(_utf8mb4 X'efbc9e', _utf8mb4 X'3e'),
(_utf8mb4 X'efbc9f', _utf8mb4 X'3f'),
(_utf8mb4 X'efbca0', _utf8mb4 X'40'),
(_utf8mb4 X'efbca1', _utf8mb4 X'41'),
(_utf8mb4 X'efbca2', _utf8mb4 X'42'),
(_utf8mb4 X'efbca3', _utf8mb4 X'43'),
(_utf8mb4 X'efbca4', _utf8mb4 X'44'),
(_utf8mb4 X'efbca5', _utf8mb4 X'45'),
(_utf8mb4 X'efbca6', _utf8mb4 X'46'),
(_utf8mb4 X'efbca7', _utf8mb4 X'47'),
(_utf8mb4 X'efbca8', _utf8mb4 X'48'),
(_utf8mb4 X'efbca9', _utf8mb4 X'49'),
(_utf8mb4 X'efbcaa', _utf8mb4 X'4a'),
(_utf8mb4 X'efbcab', _utf8mb4 X'4b'),
(_utf8mb4 X'efbcac', _utf8mb4 X'4c'),
(_utf8mb4 X'efbcad', _utf8mb4 X'4d'),
(_utf8mb4 X'efbcae', _utf8mb4 X'4e'),
(_utf8mb4 X'efbcaf', _utf8mb4 X'4f'),
(_utf8mb4 X'efbcb0', _utf8mb4 X'50'),
(_utf8mb4 X'efbcb1', _utf8mb4 X'51'),
(_utf8mb4 X'efbcb2', _utf8mb4 X'52'),
(_utf8mb4 X'efbcb3', _utf8mb4 X'53'),
(_utf8mb4 X'efbcb4', _utf8mb4 X'54'),
(_utf8mb4 X'efbcb5', _utf8mb4 X'55'),
(_utf8mb4 X'efbcb6', _utf8mb4 X'56'),
(_utf8mb4 X'efbcb7', _utf8mb4 X'57'),
(_utf8mb4 X'efbcb8', _utf8mb4 X'58'),
(_utf8mb4 X'efbcb9', _utf8mb4 X'59'),
(_utf8mb4 X'efbcba', _utf8mb4 X'5a'),
(_utf8mb4 X'efbcbb', _utf8mb4 X'5b'),
(_utf8mb4 X'efbcbc', _utf8mb4 X'5c'),
(_utf8mb4 X'efbcbd', _utf8mb4 X'5d'),
(_utf8mb4 X'efbcbe', _utf8mb4 X'5e'),
(_utf8mb4 X'efbcbf', _utf8mb4 X'5f'),
(_utf8mb4 X'efbd80', _utf8mb4 X'60'),
(_utf8mb4 X'efbd81', _utf8mb4 X'61'),
(_utf8mb4 X'efbd82', _utf8mb4 X'62'),
(_utf8mb4 X'efbd83', _utf8mb4 X'63'),
(_utf8mb4 X'efbd84', _utf8mb4 X'64'),
(_utf8mb4 X'efbd85', _utf8mb4 X'65'),
(_utf8mb4 X'efbd86', _utf8mb4 X'66'),
(_utf8mb4 X'efbd87', _utf8mb4 X'67'),
(_utf8mb4 X'efbd88', _utf8mb4 X'68'),
(_utf8mb4 X'efbd89', _utf8mb4 X'69'),
(_utf8mb4 X'efbd8a', _utf8mb4 X'6a'),
(_utf8mb4 X'efbd8b', _utf8mb4 X'6b'),
(_utf8mb4 X'efbd8c', _utf8mb4 X'6c'),
(_utf8mb4 X'efbd8d', _utf8mb4 X'6d'),
(_utf8mb4 X'efbd8e', _utf8mb4 X'6e'),
(_utf8mb4 X'efbd8f', _utf8mb4 X'6f'),
(_utf8mb4 X'efbd90', _utf8mb4 X'70'),
(_utf8mb4 X'efbd91', _utf8mb4 X'71'),
(_utf8mb4 X'efbd92', _utf8mb4 X'72'),
(_utf8mb4 X'efbd93', _utf8mb4 X'73'),
(_utf8mb4 X'efbd94', _utf8mb4 X'74'),
(_utf8mb4 X'efbd95', _utf8mb4 X'75'),
(_utf8mb4 X'efbd96', _utf8mb4 X'76'),
(_utf8mb4 X'efbd97', _utf8mb4 X'77'),
(_utf8mb4 X'efbd98', _utf8mb4 X'78'),
(_utf8mb4 X'efbd99', _utf8mb4 X'79'),
(_utf8mb4 X'efbd9a', _utf8mb4 X'7a'),
(_utf8mb4 X'efbd9b', _utf8mb4 X'7b'),
(_utf8mb4 X'efbd9c', _utf8mb4 X'7c'),
(_utf8mb4 X'efbd9d', _utf8mb4 X'7d'),
(_utf8mb4 X'efbd9e', _utf8mb4 X'7e'),
(_utf8mb4 X'efbfa0', _utf8mb4 X'c2a2'),
(_utf8mb4 X'efbfa1', _utf8mb4 X'c2a3'),
(_utf8mb4 X'efbfa2', _utf8mb4 X'c2ac'),
(_utf8mb4 X'efbfa3', _utf8mb4 X'c2af'),
(_utf8mb4 X'efbfa4', _utf8mb4 X'c2a6'),
(_utf8mb4 X'efbfa5', _utf8mb4 X'c2a5'),
(_utf8mb4 X'efbfa6', _utf8mb4 X'e282a9'),
(_utf8mb4 X'e38080', _utf8mb4 X'20'),
(_utf8mb4 X'efbda1', _utf8mb4 X'e38082'),
(_utf8mb4 X'efbda2', _utf8mb4 X'e3808c'),
(_utf8mb4 X'efbda3', _utf8mb4 X'e3808d'),
(_utf8mb4 X'efbda4', _utf8mb4 X'e38081'),
(_utf8mb4 X'efbda5', _utf8mb4 X'e383bb'),
(_utf8mb4 X'efbda6', _utf8mb4 X'e383b2'),
(_utf8mb4 X'efbda7', _utf8mb4 X'e382a1'),
(_utf8mb4 X'efbda8', _utf8mb4 X'e382a3'),
(_utf8mb4 X'efbda9', _utf8mb4 X'e382a5'),
(_utf8mb4 X'efbdaa', _utf8mb4 X'e382a7'),
(_utf8mb4 X'efbdab', _utf8mb4 X'e382a9'),
(_utf8mb4 X'efbdac', _utf8mb4 X'e383a3'),
(_utf8mb4 X'efbdad', _utf8mb4 X'e383a5'),
(_utf8mb4 X'efbdae', _utf8mb4 X'e383a7'),
(_utf8mb4 X'efbdaf', _utf8mb4 X'e38383'),
(_utf8mb4 X'efbdb0', _utf8mb4 X'e383bc'),
(_utf8mb4 X'efbdb1', _utf8mb4 X'e382a2'),
(_utf8mb4 X'efbdb2', _utf8mb4 X'e382a4'),
(_utf8mb4 X'efbdb3', _utf8mb4 X'e382a6'),
(_utf8mb4 X'efbdb4', _utf8mb4 X'e382a8'),
(_utf8mb4 X'efbdb5', _utf8mb4 X'e382aa'),
(_utf8mb4 X'efbdb6', _utf8mb4 X'e382ab'),
(_utf8mb4 X'efbdb7', _utf8mb4 X'e382ad'),
(_utf8mb4 X'efbdb8', _utf8mb4 X'e382af'),
(_utf8mb4 X'efbdb9', _utf8mb4 X'e382b1'),
(_utf8mb4 X'efbdba', _utf8mb4 X'e382b3'),
(_utf8mb4 X'efbdbb', _utf8mb4 X'e382b5'),
(_utf8mb4 X'efbdbc', _utf8mb4 X'e382b7'),
(_utf8mb4 X'efbdbd', _utf8mb4 X'e382b9'),
(_utf8mb4 X'efbdbe', _utf8mb4 X'e382bb'),
(_utf8mb4 X'efbdbf', _utf8mb4 X'e382bd'),
(_utf8mb4 X'efbe80', _utf8mb4 X'e382bf'),
(_utf8mb4 X'efbe81', _utf8mb4 X'e38381'),
(_utf8mb4 X'efbe82', _utf8mb4 X'e38384'),
(_utf8mb4 X'efbe83', _utf8mb4 X'e38386'),
(_utf8mb4 X'efbe84', _utf8mb4 X'e38388'),
(_utf8mb4 X'efbe85', _utf8mb4 X'e3838a'),
(_utf8mb4 X'efbe86', _utf8mb4 X'e3838b'),
(_utf8mb4 X'efbe87', _utf8mb4 X'e3838c'),
(_utf8mb4 X'efbe88', _utf8mb4 X'e3838d'),
(_utf8mb4 X'efbe89', _utf8mb4 X'e3838e'),
(_utf8mb4 X'efbe8a', _utf8mb4 X'e3838f'),
(_utf8mb4 X'efbe8b', _utf8mb4 X'e38392'),
(_utf8mb4 X'efbe8c', _utf8mb4 X'e38395'),
(_utf8mb4 X'efbe8d', _utf8mb4 X'e38398'),
(_utf8mb4 X'efbe8e', _utf8mb4 X'e3839b'),
(_utf8mb4 X'efbe8f', _utf8mb4 X'e3839e'),
(_utf8mb4 X'efbe90', _utf8mb4 X'e3839f'),
(_utf8mb4 X'efbe91', _utf8mb4 X'e383a0'),
(_utf8mb4 X'efbe92', _utf8mb4 X'e383a1'),
(_utf8mb4 X'efbe93', _utf8mb4 X'e383a2'),
(_utf8mb4 X'efbe94', _utf8mb4 X'e383a4'),
(_utf8mb4 X'efbe95', _utf8mb4 X'e383a6'),
(_utf8mb4 X'efbe96', _utf8mb4 X'e383a8'),
(_utf8mb4 X'efbe97', _utf8mb4 X'e383a9'),
(_utf8mb4 X'efbe98', _utf8mb4 X'e383aa'),
(_utf8mb4 X'efbe99', _utf8mb4 X'e383ab'),
(_utf8mb4 X'efbe9a', _utf8mb4 X'e383ac'),
(_utf8mb4 X'efbe9b', _utf8mb4 X'e383ad'),
(_utf8mb4 X'efbe9c', _utf8mb4 X'e383af'),
(_utf8mb4 X'efbe9d', _utf8mb4 X'e383b3'),
(_utf8mb4 X'efbe9e', _utf8mb4 X'e3829b'),
(_utf8mb4 X'efbe9f', _utf8mb4 X'e3829c'),
(_utf8mb4 X'efbfa8', _utf8mb4 X'e29482'),
(_utf8mb4 X'efbfa9', _utf8mb4 X'e28690'),
(_utf8mb4 X'efbfaa', _utf8mb4 X'e28691'),
(_utf8mb4 X'efbfab', _utf8mb4 X'e28692'),
(_utf8mb4 X'efbfac', _utf8mb4 X'e28693'),
(_utf8mb4 X'efbfad', _utf8mb4 X'e296a0'),
(_utf8mb4 X'efbfae', _utf8mb4 X'e2978b');

-- 濁点・半濁点の合成（WIDTH）: 基本の字 + 結合用の濁点（U+3099）か半濁点（U+309A） → 1 文字
DROP TABLE IF EXISTS nayose_compose;
CREATE TABLE nayose_compose (
  base VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL,
  mark VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL,
  composed VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL,
  PRIMARY KEY (base, mark)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO nayose_compose (base, mark, composed) VALUES
(_utf8mb4 X'e382ab', _utf8mb4 X'e38299', _utf8mb4 X'e382ac'),
(_utf8mb4 X'e382ad', _utf8mb4 X'e38299', _utf8mb4 X'e382ae'),
(_utf8mb4 X'e382af', _utf8mb4 X'e38299', _utf8mb4 X'e382b0'),
(_utf8mb4 X'e382b1', _utf8mb4 X'e38299', _utf8mb4 X'e382b2'),
(_utf8mb4 X'e382b3', _utf8mb4 X'e38299', _utf8mb4 X'e382b4'),
(_utf8mb4 X'e382b5', _utf8mb4 X'e38299', _utf8mb4 X'e382b6'),
(_utf8mb4 X'e382b7', _utf8mb4 X'e38299', _utf8mb4 X'e382b8'),
(_utf8mb4 X'e382b9', _utf8mb4 X'e38299', _utf8mb4 X'e382ba'),
(_utf8mb4 X'e382bb', _utf8mb4 X'e38299', _utf8mb4 X'e382bc'),
(_utf8mb4 X'e382bd', _utf8mb4 X'e38299', _utf8mb4 X'e382be'),
(_utf8mb4 X'e382bf', _utf8mb4 X'e38299', _utf8mb4 X'e38380'),
(_utf8mb4 X'e38381', _utf8mb4 X'e38299', _utf8mb4 X'e38382'),
(_utf8mb4 X'e38384', _utf8mb4 X'e38299', _utf8mb4 X'e38385'),
(_utf8mb4 X'e38386', _utf8mb4 X'e38299', _utf8mb4 X'e38387'),
(_utf8mb4 X'e38388', _utf8mb4 X'e38299', _utf8mb4 X'e38389'),
(_utf8mb4 X'e3838f', _utf8mb4 X'e38299', _utf8mb4 X'e38390'),
(_utf8mb4 X'e3838f', _utf8mb4 X'e3829a', _utf8mb4 X'e38391'),
(_utf8mb4 X'e38392', _utf8mb4 X'e38299', _utf8mb4 X'e38393'),
(_utf8mb4 X'e38392', _utf8mb4 X'e3829a', _utf8mb4 X'e38394'),
(_utf8mb4 X'e38395', _utf8mb4 X'e38299', _utf8mb4 X'e38396'),
(_utf8mb4 X'e38395', _utf8mb4 X'e3829a', _utf8mb4 X'e38397'),
(_utf8mb4 X'e38398', _utf8mb4 X'e38299', _utf8mb4 X'e38399'),
(_utf8mb4 X'e38398', _utf8mb4 X'e3829a', _utf8mb4 X'e3839a'),
(_utf8mb4 X'e3839b', _utf8mb4 X'e38299', _utf8mb4 X'e3839c'),
(_utf8mb4 X'e3839b', _utf8mb4 X'e3829a', _utf8mb4 X'e3839d'),
(_utf8mb4 X'e382a6', _utf8mb4 X'e38299', _utf8mb4 X'e383b4'),
(_utf8mb4 X'e383af', _utf8mb4 X'e38299', _utf8mb4 X'e383b7'),
(_utf8mb4 X'e383b0', _utf8mb4 X'e38299', _utf8mb4 X'e383b8'),
(_utf8mb4 X'e383b1', _utf8mb4 X'e38299', _utf8mb4 X'e383b9'),
(_utf8mb4 X'e383b2', _utf8mb4 X'e38299', _utf8mb4 X'e383ba'),
(_utf8mb4 X'e383bd', _utf8mb4 X'e38299', _utf8mb4 X'e383be');

-- 旧字体・異体字 → 標準の字（KANJI）
DROP TABLE IF EXISTS nayose_kanji;
CREATE TABLE nayose_kanji (
  ch VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL PRIMARY KEY,
  to_ch VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO nayose_kanji (ch, to_ch) VALUES
(_utf8mb4 X'e4ba9e', _utf8mb4 X'e4ba9c'),
(_utf8mb4 X'e683a1', _utf8mb4 X'e682aa'),
(_utf8mb4 X'e5a393', _utf8mb4 X'e59ca7'),
(_utf8mb4 X'e59c8d', _utf8mb4 X'e59bb2'),
(_utf8mb4 X'e986ab', _utf8mb4 X'e58cbb'),
(_utf8mb4 X'e788b2', _utf8mb4 X'e782ba'),
(_utf8mb4 X'e5a3b9', _utf8mb4 X'e5a3b1'),
(_utf8mb4 X'efa9a7', _utf8mb4 X'e980b8'),
(_utf8mb4 X'e99ab1', _utf8mb4 X'e99aa0'),
(_utf8mb4 X'e6a6ae', _utf8mb4 X'e6a084'),
(_utf8mb4 X'e7879f', _utf8mb4 X'e596b6'),
(_utf8mb4 X'e8a19e', _utf8mb4 X'e8a19b'),
(_utf8mb4 X'e9a99b', _utf8mb4 X'e9a785'),
(_utf8mb4 X'efa9a2', _utf8mb4 X'e8ac81'),
(_utf8mb4 X'e59c93', _utf8mb4 X'e58686'),
(_utf8mb4 X'e9b9bd', _utf8mb4 X'e5a1a9'),
(_utf8mb4 X'e7b7a3', _utf8mb4 X'e7b881'),
(_utf8mb4 X'e889b7', _utf8mb4 X'e889b6'),
(_utf8mb4 X'e68789', _utf8mb4 X'e5bf9c'),
(_utf8mb4 X'e6ad90', _utf8mb4 X'e6aca7'),
(_utf8mb4 X'e6af86', _utf8mb4 X'e6aeb4'),
(_utf8mb4 X'e6abbb', _utf8mb4 X'e6a19c'),
(_utf8mb4 X'e5a5a7', _utf8mb4 X'e5a5a5'),
(_utf8mb4 X'e6a9ab', _utf8mb4 X'e6a8aa'),
(_utf8mb4 X'e6baab', _utf8mb4 X'e6b8a9'),
(_utf8mb4 X'e7a9a9', _utf8mb4 X'e7a98f'),
(_utf8mb4 X'e58187', _utf8mb4 X'e4bbae'),
(_utf8mb4 X'e583b9', _utf8mb4 X'e4bea1'),
(_utf8mb4 X'efa992', _utf8mb4 X'e7a68d'),
(_utf8mb4 X'e795ab', _utf8mb4 X'e794bb'),
(_utf8mb4 X'e69c83', _utf8mb4 X'e4bc9a'),
(_utf8mb4 X'efa8bd', _utf8mb4 X'e68294'),
(_utf8mb4 X'efa985', _utf8mb4 X'e6b5b7'),
(_utf8mb4 X'e7b9aa', _utf8mb4 X'e7b5b5'),
(_utf8mb4 X'e5a39e', _utf8mb4 X'e5a38a'),
(_utf8mb4 X'e687b7', _utf8mb4 X'e68790'),
(_utf8mb4 X'efa8be', _utf8mb4 X'e685a8'),
(_utf8mb4 X'e6a7aa', _utf8mb4 X'e6a682'),
(_utf8mb4 X'e693b4', _utf8mb4 X'e68ba1'),
(_utf8mb4 X'e6aebc', _utf8mb4 X'e6aebb'),
(_utf8mb4 X'e8a6ba', _utf8mb4 X'e8a69a'),
(_utf8mb4 X'e5adb8', _utf8mb4 X'e5ada6'),
(_utf8mb4 X'e5b6bd', _utf8mb4 X'e5b2b3'),
(_utf8mb4 X'e6a882', _utf8mb4 X'e6a5bd'),
(_utf8mb4 X'efa8b6', _utf8mb4 X'e5969d'),
(_utf8mb4 X'e6b8b4', _utf8mb4 X'e6b887'),
(_utf8mb4 X'efa9a0', _utf8mb4 X'e8a490'),
(_utf8mb4 X'e7bd90', _utf8mb4 X'e7bcb6'),
(_utf8mb4 X'e58db7', _utf8mb4 X'e5b7bb'),
(_utf8mb4 X'e999b7', _utf8mb4 X'e999a5'),
(_utf8mb4 X'e58bb8', _utf8mb4 X'e58ba7'),
(_utf8mb4 X'e5afac', _utf8mb4 X'e5af9b'),
(_utf8mb4 X'efa987', _utf8mb4 X'e6bca2'),
(_utf8mb4 X'e9979c', _utf8mb4 X'e996a2'),
(_utf8mb4 X'e6ada1', _utf8mb4 X'e6ad93'),
(_utf8mb4 X'e8a780', _utf8mb4 X'e8a6b3'),
(_utf8mb4 X'e6b0a3', _utf8mb4 X'e6b097'),
(_utf8mb4 X'efa98e', _utf8mb4 X'e7a588'),
(_utf8mb4 X'efa982', _utf8mb4 X'e697a2'),
(_utf8mb4 X'e6adb8', _utf8mb4 X'e5b8b0'),
(_utf8mb4 X'efa8b8', _utf8mb4 X'e599a8'),
(_utf8mb4 X'e5839e', _utf8mb4 X'e581bd'),
(_utf8mb4 X'e688b2', _utf8mb4 X'e688af'),
(_utf8mb4 X'e78aa7', _utf8mb4 X'e78aa0'),
(_utf8mb4 X'e8888a', _utf8mb4 X'e697a7'),
(_utf8mb4 X'e6939a', _utf8mb4 X'e68ba0'),
(_utf8mb4 X'e693a7', _utf8mb4 X'e68c99'),
(_utf8mb4 X'e8999b', _utf8mb4 X'e8999a'),
(_utf8mb4 X'e5b3bd', _utf8mb4 X'e5b3a1'),
(_utf8mb4 X'e68cbe', _utf8mb4 X'e68c9f'),
(_utf8mb4 X'e78bb9', _utf8mb4 X'e78bad'),
(_utf8mb4 X'e98495', _utf8mb4 X'e983b7'),
(_utf8mb4 X'efa9a9', _utf8mb4 X'e99fbf'),
(_utf8mb4 X'e69b89', _utf8mb4 X'e69a81'),
(_utf8mb4 X'efa8b4', _utf8mb4 X'e58ba4'),
(_utf8mb4 X'efa9a3', _utf8mb4 X'e8acb9'),
(_utf8mb4 X'e58d80', _utf8mb4 X'e58cba'),
(_utf8mb4 X'e9a985', _utf8mb4 X'e9a786'),
(_utf8mb4 X'e58bb3', _utf8mb4 X'e58bb2'),
(_utf8mb4 X'e896b0', _utf8mb4 X'e896ab'),
(_utf8mb4 X'e5be91', _utf8mb4 X'e5be84'),
(_utf8mb4 X'e88e96', _utf8mb4 X'e88c8e'),
(_utf8mb4 X'e683a0', _utf8mb4 X'e681b5'),
(_utf8mb4 X'e68fad', _utf8mb4 X'e68eb2'),
(_utf8mb4 X'e6baaa', _utf8mb4 X'e6b893'),
(_utf8mb4 X'e7b693', _utf8mb4 X'e7b58c'),
(_utf8mb4 X'e89ea2', _utf8mb4 X'e89b8d'),
(_utf8mb4 X'e8bc95', _utf8mb4 X'e8bbbd'),
(_utf8mb4 X'e7b9bc', _utf8mb4 X'e7b699'),
(_utf8mb4 X'e9b784', _utf8mb4 X'e9b68f'),
(_utf8mb4 X'e8979d', _utf8mb4 X'e88ab8'),
(_utf8mb4 X'e6938a', _utf8mb4 X'e69283'),
(_utf8mb4 X'e7bcba', _utf8mb4 X'e6aca0'),
(_utf8mb4 X'e7a18f', _utf8mb4 X'e7a094'),
(_utf8mb4 X'e7b8a3', _utf8mb4 X'e79c8c'),
(_utf8mb4 X'e58489', _utf8mb4 X'e580b9'),
(_utf8mb4 X'e58a8d', _utf8mb4 X'e589a3'),
(_utf8mb4 X'e99aaa', _utf8mb4 X'e999ba'),
(_utf8mb4 X'e59c88', _utf8mb4 X'e59c8f'),
(_utf8mb4 X'e6aaa2', _utf8mb4 X'e6a49c'),
(_utf8mb4 X'e78dbb', _utf8mb4 X'e78cae'),
(_utf8mb4 X'e6ac8a', _utf8mb4 X'e6a8a9'),
(_utf8mb4 X'e9a1af', _utf8mb4 X'e9a195'),
(_utf8mb4 X'e9a997', _utf8mb4 X'e9a893'),
(_utf8mb4 X'e59ab4', _utf8mb4 X'e58eb3'),
(_utf8mb4 X'e5bba3', _utf8mb4 X'e5ba83'),
(_utf8mb4 X'e69588', _utf8mb4 X'e58ab9'),
(_utf8mb4 X'e68186', _utf8mb4 X'e68192'),
(_utf8mb4 X'e9bb83', _utf8mb4 X'e9bb84'),
(_utf8mb4 X'e9919b', _utf8mb4 X'e989b1'),
(_utf8mb4 X'e8999f', _utf8mb4 X'e58fb7'),
(_utf8mb4 X'e59c8b', _utf8mb4 X'e59bbd'),
(_utf8mb4 X'e9bb91', _utf8mb4 X'e9bb92'),
(_utf8mb4 X'efa994', _utf8mb4 X'e7a980'),
(_utf8mb4 X'e7a28e', _utf8mb4 X'e7a095'),
(_utf8mb4 X'e6bf9f', _utf8mb4 X'e6b888'),
(_utf8mb4 X'e9bd8b', _utf8mb4 X'e6968e'),
(_utf8mb4 X'e58a91', _utf8mb4 X'e589a4'),
(_utf8mb4 X'efa5b0', _utf8mb4 X'e6aeba'),
(_utf8mb4 X'e99b9c', _utf8mb4 X'e99b91'),
(_utf8mb4 X'e58f83', _utf8mb4 X'e58f82'),
(_utf8mb4 X'e6a3a7', _utf8mb4 X'e6a19f'),
(_utf8mb4 X'e8a0b6', _utf8mb4 X'e89a95'),
(_utf8mb4 X'e68598', _utf8mb4 X'e683a8'),
(_utf8mb4 X'e8b48a', _utf8mb4 X'e8b39b'),
(_utf8mb4 X'e6ae98', _utf8mb4 X'e6ae8b'),
(_utf8mb4 X'e7b5b2', _utf8mb4 X'e7b3b8'),
(_utf8mb4 X'efa98d', _utf8mb4 X'e7a589'),
(_utf8mb4 X'efa9a1', _utf8mb4 X'e8a696'),
(_utf8mb4 X'e9bd92', _utf8mb4 X'e6adaf'),
(_utf8mb4 X'e58592', _utf8mb4 X'e58590'),
(_utf8mb4 X'e8bead', _utf8mb4 X'e8be9e'),
(_utf8mb4 X'e6bf95', _utf8mb4 X'e6b9bf'),
(_utf8mb4 X'e5afa6', _utf8mb4 X'e5ae9f'),
(_utf8mb4 X'e5afab', _utf8mb4 X'e58699'),
(_utf8mb4 X'efa98c', _utf8mb4 X'e7a4be'),
(_utf8mb4 X'efa99b', _utf8mb4 X'e88085'),
(_utf8mb4 X'efa988', _utf8mb4 X'e785ae'),
(_utf8mb4 X'e9878b', _utf8mb4 X'e98788'),
(_utf8mb4 X'e5a3bd', _utf8mb4 X'e5afbf'),
(_utf8mb4 X'e694b6', _utf8mb4 X'e58f8e'),
(_utf8mb4 X'efa99c', _utf8mb4 X'e887ad'),
(_utf8mb4 X'e5be9e', _utf8mb4 X'e5be93'),
(_utf8mb4 X'e6be81', _utf8mb4 X'e6b88b'),
(_utf8mb4 X'e78db8', _utf8mb4 X'e78da3'),
(_utf8mb4 X'e7b8b1', _utf8mb4 X'e7b8a6'),
(_utf8mb4 X'efa991', _utf8mb4 X'e7a59d'),
(_utf8mb4 X'e88285', _utf8mb4 X'e7b29b'),
(_utf8mb4 X'e89995', _utf8mb4 X'e587a6'),
(_utf8mb4 X'efa983', _utf8mb4 X'e69a91'),
(_utf8mb4 X'efa99a', _utf8mb4 X'e7bdb2'),
(_utf8mb4 X'e7b796', _utf8mb4 X'e7b792'),
(_utf8mb4 X'efa8a2', _utf8mb4 X'e8abb8'),
(_utf8mb4 X'e6958d', _utf8mb4 X'e58f99'),
(_utf8mb4 X'e5b087', _utf8mb4 X'e5b086'),
(_utf8mb4 X'efa89a', _utf8mb4 X'e7a5a5'),
(_utf8mb4 X'e7a8b1', _utf8mb4 X'e7a7b0'),
(_utf8mb4 X'e6b689', _utf8mb4 X'e6b889'),
(_utf8mb4 X'e78792', _utf8mb4 X'e784bc'),
(_utf8mb4 X'e8ad89', _utf8mb4 X'e8a8bc'),
(_utf8mb4 X'e5a5ac', _utf8mb4 X'e5a5a8'),
(_utf8mb4 X'e6a29d', _utf8mb4 X'e69da1'),
(_utf8mb4 X'e78b80', _utf8mb4 X'e78ab6'),
(_utf8mb4 X'e4b998', _utf8mb4 X'e4b997'),
(_utf8mb4 X'e6b7a8', _utf8mb4 X'e6b584'),
(_utf8mb4 X'e589a9', _utf8mb4 X'e589b0'),
(_utf8mb4 X'e7968a', _utf8mb4 X'e795b3'),
(_utf8mb4 X'e7b9a9', _utf8mb4 X'e7b884'),
(_utf8mb4 X'e5a3a4', _utf8mb4 X'e5a38c'),
(_utf8mb4 X'e5ad83', _utf8mb4 X'e5aca2'),
(_utf8mb4 X'e8ae93', _utf8mb4 X'e8adb2'),
(_utf8mb4 X'e98780', _utf8mb4 X'e986b8'),
(_utf8mb4 X'e8a7b8', _utf8mb4 X'e8a7a6'),
(_utf8mb4 X'e59b91', _utf8mb4 X'e598b1'),
(_utf8mb4 X'efa899', _utf8mb4 X'e7a59e'),
(_utf8mb4 X'e79c9e', _utf8mb4 X'e79c9f'),
(_utf8mb4 X'e5afa2', _utf8mb4 X'e5af9d'),
(_utf8mb4 X'e684bc', _utf8mb4 X'e6858e'),
(_utf8mb4 X'e79ba1', _utf8mb4 X'e5b0bd'),
(_utf8mb4 X'e59c96', _utf8mb4 X'e59bb3'),
(_utf8mb4 X'e7b2b9', _utf8mb4 X'e7b28b'),
(_utf8mb4 X'e98689', _utf8mb4 X'e98594'),
(_utf8mb4 X'e7a997', _utf8mb4 X'e7a982'),
(_utf8mb4 X'e99aa8', _utf8mb4 X'e99a8f'),
(_utf8mb4 X'e9ab93', _utf8mb4 X'e9ab84'),
(_utf8mb4 X'e6a89e', _utf8mb4 X'e69ea2'),
(_utf8mb4 X'e695b8', _utf8mb4 X'e695b0'),
(_utf8mb4 X'e780a8', _utf8mb4 X'e780ac'),
(_utf8mb4 X'e881b2', _utf8mb4 X'e5a3b0'),
(_utf8mb4 X'e9bd8a', _utf8mb4 X'e69689'),
(_utf8mb4 X'e99d9c', _utf8mb4 X'e99d99'),
(_utf8mb4 X'e7ab8a', _utf8mb4 X'e7aa83'),
(_utf8mb4 X'e6949d', _utf8mb4 X'e69182'),
(_utf8mb4 X'efa996', _utf8mb4 X'e7af80'),
(_utf8mb4 X'e5b088', _utf8mb4 X'e5b082'),
(_utf8mb4 X'e6b7ba', _utf8mb4 X'e6b585'),
(_utf8mb4 X'e688b0', _utf8mb4 X'e688a6'),
(_utf8mb4 X'e8b890', _utf8mb4 X'e8b7b5'),
(_utf8mb4 X'e98ca2', _utf8mb4 X'e98aad'),
(_utf8mb4 X'e6bd9b', _utf8mb4 X'e6bd9c'),
(_utf8mb4 X'e7ba96', _utf8mb4 X'e7b98a'),
(_utf8mb4 X'e7a6aa', _utf8mb4 X'e7a685'),
(_utf8mb4 X'efa990', _utf8mb4 X'e7a596'),
(_utf8mb4 X'e99b99', _utf8mb4 X'e58f8c'),
(_utf8mb4 X'e5a3af', _utf8mb4 X'e5a3ae'),
(_utf8mb4 X'e788ad', _utf8mb4 X'e4ba89'),
(_utf8mb4 X'e88e8a', _utf8mb4 X'e88d98'),
(_utf8mb4 X'e6909c', _utf8mb4 X'e68d9c'),
(_utf8mb4 X'e68f92', _utf8mb4 X'e68cbf'),
(_utf8mb4 X'e5b7a2', _utf8mb4 X'e5b7a3'),
(_utf8mb4 X'e69bbe', _utf8mb4 X'e69bbd'),
(_utf8mb4 X'e798a6', _utf8mb4 X'e797a9'),
(_utf8mb4 X'e8a39d', _utf8mb4 X'e8a385'),
(_utf8mb4 X'efa8b1', _utf8mb4 X'e583a7'),
(_utf8mb4 X'efa8bb', _utf8mb4 X'e5b1a4'),
(_utf8mb4 X'e7b8bd', _utf8mb4 X'e7b78f'),
(_utf8mb4 X'e9a8b7', _utf8mb4 X'e9a892'),
(_utf8mb4 X'e5a29e', _utf8mb4 X'e5a297'),
(_utf8mb4 X'efa8bf', _utf8mb4 X'e6868e'),
(_utf8mb4 X'e8978f', _utf8mb4 X'e894b5'),
(_utf8mb4 X'efa9a5', _utf8mb4 X'e8b488'),
(_utf8mb4 X'e8879f', _utf8mb4 X'e88793'),
(_utf8mb4 X'e58dbd', _utf8mb4 X'e58db3'),
(_utf8mb4 X'e5b1ac', _utf8mb4 X'e5b19e'),
(_utf8mb4 X'e7ba8c', _utf8mb4 X'e7b69a'),
(_utf8mb4 X'e5a2ae', _utf8mb4 X'e5a095'),
(_utf8mb4 X'e5b08d', _utf8mb4 X'e5afbe'),
(_utf8mb4 X'e9ab94', _utf8mb4 X'e4bd93'),
(_utf8mb4 X'e5b8b6', _utf8mb4 X'e5b8af'),
(_utf8mb4 X'e6bbaf', _utf8mb4 X'e6bb9e'),
(_utf8mb4 X'e887ba', _utf8mb4 X'e58fb0'),
(_utf8mb4 X'e780a7', _utf8mb4 X'e6bb9d'),
(_utf8mb4 X'e69387', _utf8mb4 X'e68a9e'),
(_utf8mb4 X'e6bea4', _utf8mb4 X'e6b2a2'),
(_utf8mb4 X'e69394', _utf8mb4 X'e68b85'),
(_utf8mb4 X'e596ae', _utf8mb4 X'e58d98'),
(_utf8mb4 X'e886bd', _utf8mb4 X'e88386'),
(_utf8mb4 X'efa8b7', _utf8mb4 X'e59886'),
(_utf8mb4 X'e59c98', _utf8mb4 X'e59ba3'),
(_utf8mb4 X'e696b7', _utf8mb4 X'e696ad'),
(_utf8mb4 X'e5bd88', _utf8mb4 X'e5bcbe'),
(_utf8mb4 X'e981b2', _utf8mb4 X'e98185'),
(_utf8mb4 X'e799a1', _utf8mb4 X'e797b4'),
(_utf8mb4 X'e89fb2', _utf8mb4 X'e899ab'),
(_utf8mb4 X'e6999d', _utf8mb4 X'e698bc'),
(_utf8mb4 X'e99184', _utf8mb4 X'e98bb3'),
(_utf8mb4 X'efa99f', _utf8mb4 X'e89197'),
(_utf8mb4 X'e5bbb3', _utf8mb4 X'e5ba81'),
(_utf8mb4 X'e5beb5', _utf8mb4 X'e5beb4'),
(_utf8mb4 X'e881bd', _utf8mb4 X'e881b4'),
(_utf8mb4 X'efa980', _utf8mb4 X'e687b2'),
(_utf8mb4 X'e69595', _utf8mb4 X'e58b85'),
(_utf8mb4 X'e98ead', _utf8mb4 X'e98eae'),
(_utf8mb4 X'efa890', _utf8mb4 X'e5a19a'),
(_utf8mb4 X'e9819e', _utf8mb4 X'e98093'),
(_utf8mb4 X'e990b5', _utf8mb4 X'e98984'),
(_utf8mb4 X'e9bb9e', _utf8mb4 X'e782b9'),
(_utf8mb4 X'e8bd89', _utf8mb4 X'e8bba2'),
(_utf8mb4 X'e582b3', _utf8mb4 X'e4bc9d'),
(_utf8mb4 X'efa8a6', _utf8mb4 X'e983bd'),
(_utf8mb4 X'e78788', _utf8mb4 X'e781af'),
(_utf8mb4 X'e795b6', _utf8mb4 X'e5bd93'),
(_utf8mb4 X'e9bba8', _utf8mb4 X'e5859a'),
(_utf8mb4 X'e79b9c', _utf8mb4 X'e79b97'),
(_utf8mb4 X'e7a8bb', _utf8mb4 X'e7a8b2'),
(_utf8mb4 X'e9acad', _utf8mb4 X'e99798'),
(_utf8mb4 X'e5beb7', _utf8mb4 X'e5beb3'),
(_utf8mb4 X'e78da8', _utf8mb4 X'e78bac'),
(_utf8mb4 X'e8ae80', _utf8mb4 X'e8aaad'),
(_utf8mb4 X'efa995', _utf8mb4 X'e7aa81'),
(_utf8mb4 X'e5b186', _utf8mb4 X'e5b18a'),
(_utf8mb4 X'efa9a8', _utf8mb4 X'e99ba3'),
(_utf8mb4 X'e8b2b3', _utf8mb4 X'e5bc90'),
(_utf8mb4 X'e683b1', _utf8mb4 X'e682a9'),
(_utf8mb4 X'e885a6', _utf8mb4 X'e884b3'),
(_utf8mb4 X'e99cb8', _utf8mb4 X'e8a687'),
(_utf8mb4 X'e68b9c', _utf8mb4 X'e68b9d'),
(_utf8mb4 X'e5bba2', _utf8mb4 X'e5bb83'),
(_utf8mb4 X'e8b3a3', _utf8mb4 X'e5a3b2'),
(_utf8mb4 X'efa984', _utf8mb4 X'e6a285'),
(_utf8mb4 X'e9baa5', _utf8mb4 X'e9baa6'),
(_utf8mb4 X'e799bc', _utf8mb4 X'e799ba'),
(_utf8mb4 X'e9abae', _utf8mb4 X'e9abaa'),
(_utf8mb4 X'e68b94', _utf8mb4 X'e68a9c'),
(_utf8mb4 X'efa999', _utf8mb4 X'e7b981'),
(_utf8mb4 X'e6999a', _utf8mb4 X'e699a9'),
(_utf8mb4 X'e8a0bb', _utf8mb4 X'e89bae'),
(_utf8mb4 X'efa8b5', _utf8mb4 X'e58d91'),
(_utf8mb4 X'e7a595', _utf8mb4 X'e7a798'),
(_utf8mb4 X'efa98b', _utf8mb4 X'e7a291'),
(_utf8mb4 X'e6bfb1', _utf8mb4 X'e6b59c'),
(_utf8mb4 X'efa9a4', _utf8mb4 X'e8b393'),
(_utf8mb4 X'efa9aa', _utf8mb4 X'e9a0bb'),
(_utf8mb4 X'efa981', _utf8mb4 X'e6958f'),
(_utf8mb4 X'e79481', _utf8mb4 X'e793b6'),
(_utf8mb4 X'efa8b0', _utf8mb4 X'e4beae'),
(_utf8mb4 X'efa89b', _utf8mb4 X'e7a68f'),
(_utf8mb4 X'e68b82', _utf8mb4 X'e68995'),
(_utf8mb4 X'e4bd9b', _utf8mb4 X'e4bb8f'),
(_utf8mb4 X'e58082', _utf8mb4 X'e4bdb5'),
(_utf8mb4 X'e7ab9d', _utf8mb4 X'e4b8a6'),
(_utf8mb4 X'efa8b9', _utf8mb4 X'e5a180'),
(_utf8mb4 X'e9828a', _utf8mb4 X'e8beba'),
(_utf8mb4 X'e8ae8a', _utf8mb4 X'e5a489'),
(_utf8mb4 X'efa8b3', _utf8mb4 X'e58b89'),
(_utf8mb4 X'e6ada5', _utf8mb4 X'e6ada9'),
(_utf8mb4 X'e5afb6', _utf8mb4 X'e5ae9d'),
(_utf8mb4 X'e8b190', _utf8mb4 X'e8b18a'),
(_utf8mb4 X'e8a583', _utf8mb4 X'e8a492'),
(_utf8mb4 X'efa8ba', _utf8mb4 X'e5a2a8'),
(_utf8mb4 X'e9a39c', _utf8mb4 X'e7bfbb'),
(_utf8mb4 X'e6af8f', _utf8mb4 X'e6af8e'),
(_utf8mb4 X'e890ac', _utf8mb4 X'e4b887'),
(_utf8mb4 X'e6bbbf', _utf8mb4 X'e6ba80'),
(_utf8mb4 X'efa8b2', _utf8mb4 X'e5858d'),
(_utf8mb4 X'e9bab5', _utf8mb4 X'e9baba'),
(_utf8mb4 X'e9bb98', _utf8mb4 X'e9bb99'),
(_utf8mb4 X'e5bd8c', _utf8mb4 X'e5bca5'),
(_utf8mb4 X'e8adaf', _utf8mb4 X'e8a8b3'),
(_utf8mb4 X'e897a5', _utf8mb4 X'e896ac'),
(_utf8mb4 X'e88887', _utf8mb4 X'e4b88e'),
(_utf8mb4 X'e8b1ab', _utf8mb4 X'e4ba88'),
(_utf8mb4 X'e9a498', _utf8mb4 X'e4bd99'),
(_utf8mb4 X'e8adbd', _utf8mb4 X'e8aa89'),
(_utf8mb4 X'e69096', _utf8mb4 X'e68fba'),
(_utf8mb4 X'e6a8a3', _utf8mb4 X'e6a798'),
(_utf8mb4 X'e8aca0', _utf8mb4 X'e8aca1'),
(_utf8mb4 X'e4be86', _utf8mb4 X'e69da5'),
(_utf8mb4 X'e8b3b4', _utf8mb4 X'e9a0bc'),
(_utf8mb4 X'e4ba82', _utf8mb4 X'e4b9b1'),
(_utf8mb4 X'e8a6bd', _utf8mb4 X'e8a6a7'),
(_utf8mb4 X'efa49d', _utf8mb4 X'e6ac84'),
(_utf8mb4 X'e9be8d', _utf8mb4 X'e7ab9c'),
(_utf8mb4 X'efa79c', _utf8mb4 X'e99a86'),
(_utf8mb4 X'efa4b6', _utf8mb4 X'e8999c'),
(_utf8mb4 X'e585a9', _utf8mb4 X'e4b8a1'),
(_utf8mb4 X'e78db5', _utf8mb4 X'e78c9f'),
(_utf8mb4 X'e7b6a0', _utf8mb4 X'e7b791'),
(_utf8mb4 X'e6b79a', _utf8mb4 X'e6b699'),
(_utf8mb4 X'e5a398', _utf8mb4 X'e5a181'),
(_utf8mb4 X'efa790', _utf8mb4 X'e9a19e'),
(_utf8mb4 X'e7a6ae', _utf8mb4 X'e7a4bc'),
(_utf8mb4 X'e58bb5', _utf8mb4 X'e58ab1'),
(_utf8mb4 X'e688be', _utf8mb4 X'e688bb'),
(_utf8mb4 X'e99d88', _utf8mb4 X'e99c8a'),
(_utf8mb4 X'e9bda1', _utf8mb4 X'e9bda2'),
(_utf8mb4 X'e69b86', _utf8mb4 X'e69aa6'),
(_utf8mb4 X'e6adb7', _utf8mb4 X'e6adb4'),
(_utf8mb4 X'e68880', _utf8mb4 X'e6818b'),
(_utf8mb4 X'efa997', _utf8mb4 X'e7b7b4'),
(_utf8mb4 X'e98d8a', _utf8mb4 X'e98cac'),
(_utf8mb4 X'e78890', _utf8mb4 X'e78289'),
(_utf8mb4 X'e58b9e', _utf8mb4 X'e58ab4'),
(_utf8mb4 X'e9839e', _utf8mb4 X'e9838e'),
(_utf8mb4 X'efa4a9', _utf8mb4 X'e69c97'),
(_utf8mb4 X'efa4a8', _utf8mb4 X'e5bb8a'),
(_utf8mb4 X'e6a893', _utf8mb4 X'e6a5bc'),
(_utf8mb4 X'e98c84', _utf8mb4 X'e98cb2'),
(_utf8mb4 X'e781a3', _utf8mb4 X'e6b9be'),
(_utf8mb4 X'e9be9c', _utf8mb4 X'e4ba80'),
(_utf8mb4 X'e78d8e', _utf8mb4 X'e5a5a8'),
(_utf8mb4 X'e89697', _utf8mb4 X'e59c92'),
(_utf8mb4 X'e59f9c', _utf8mb4 X'e9878e'),
(_utf8mb4 X'e79b83', _utf8mb4 X'e69daf'),
(_utf8mb4 X'e586a8', _utf8mb4 X'e5af8c'),
(_utf8mb4 X'e5b68b', _utf8mb4 X'e5b3b6'),
(_utf8mb4 X'e5b3af', _utf8mb4 X'e5b3b0'),
(_utf8mb4 X'e9ab99', _utf8mb4 X'e9ab98'),
(_utf8mb4 X'efa891', _utf8mb4 X'e5b48e'),
(_utf8mb4 X'e5b59c', _utf8mb4 X'e5b48e'),
(_utf8mb4 X'e98289', _utf8mb4 X'e8beba'),
(_utf8mb4 X'e6bfb5', _utf8mb4 X'e6b59c'),
(_utf8mb4 X'e5b68c', _utf8mb4 X'e5b3b6'),
(_utf8mb4 X'e6a081', _utf8mb4 X'e69fb3'),
(_utf8mb4 X'e88898', _utf8mb4 X'e9a4a8'),
(_utf8mb4 X'e9b797', _utf8mb4 X'e9b48e'),
(_utf8mb4 X'f0a0aeb7', _utf8mb4 X'e59089'),
(_utf8mb4 X'e5bda5', _utf8mb4 X'e5bda6');

-- カナのゆれ（KANA_LOOSE）: first → small → voice の順の置き換えを 1 回にまとめたもの。ひらがなも同じ規則（ひらがなのまま）。
-- 長音 ー と ゛゜（U+3099〜309C）を取り除くのは関数の側。変わらない字は載せない
DROP TABLE IF EXISTS nayose_kana_loose;
CREATE TABLE nayose_kana_loose (
  ch VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL PRIMARY KEY,
  to_ch VARCHAR(4) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO nayose_kana_loose (ch, to_ch) VALUES
(_utf8mb4 X'e38181', _utf8mb4 X'e38182'),
(_utf8mb4 X'e38183', _utf8mb4 X'e38184'),
(_utf8mb4 X'e38185', _utf8mb4 X'e38186'),
(_utf8mb4 X'e38187', _utf8mb4 X'e38188'),
(_utf8mb4 X'e38189', _utf8mb4 X'e3818a'),
(_utf8mb4 X'e3818c', _utf8mb4 X'e3818b'),
(_utf8mb4 X'e3818e', _utf8mb4 X'e3818d'),
(_utf8mb4 X'e38190', _utf8mb4 X'e3818f'),
(_utf8mb4 X'e38192', _utf8mb4 X'e38191'),
(_utf8mb4 X'e38194', _utf8mb4 X'e38193'),
(_utf8mb4 X'e38196', _utf8mb4 X'e38195'),
(_utf8mb4 X'e38198', _utf8mb4 X'e38197'),
(_utf8mb4 X'e3819a', _utf8mb4 X'e38199'),
(_utf8mb4 X'e3819c', _utf8mb4 X'e3819b'),
(_utf8mb4 X'e3819e', _utf8mb4 X'e3819d'),
(_utf8mb4 X'e381a0', _utf8mb4 X'e3819f'),
(_utf8mb4 X'e381a2', _utf8mb4 X'e38197'),
(_utf8mb4 X'e381a3', _utf8mb4 X'e381a4'),
(_utf8mb4 X'e381a5', _utf8mb4 X'e38199'),
(_utf8mb4 X'e381a7', _utf8mb4 X'e381a6'),
(_utf8mb4 X'e381a9', _utf8mb4 X'e381a8'),
(_utf8mb4 X'e381b0', _utf8mb4 X'e381af'),
(_utf8mb4 X'e381b1', _utf8mb4 X'e381af'),
(_utf8mb4 X'e381b3', _utf8mb4 X'e381b2'),
(_utf8mb4 X'e381b4', _utf8mb4 X'e381b2'),
(_utf8mb4 X'e381b6', _utf8mb4 X'e381b5'),
(_utf8mb4 X'e381b7', _utf8mb4 X'e381b5'),
(_utf8mb4 X'e381b9', _utf8mb4 X'e381b8'),
(_utf8mb4 X'e381ba', _utf8mb4 X'e381b8'),
(_utf8mb4 X'e381bc', _utf8mb4 X'e381bb'),
(_utf8mb4 X'e381bd', _utf8mb4 X'e381bb'),
(_utf8mb4 X'e38283', _utf8mb4 X'e38284'),
(_utf8mb4 X'e38285', _utf8mb4 X'e38286'),
(_utf8mb4 X'e38287', _utf8mb4 X'e38288'),
(_utf8mb4 X'e3828e', _utf8mb4 X'e3828f'),
(_utf8mb4 X'e38290', _utf8mb4 X'e38184'),
(_utf8mb4 X'e38291', _utf8mb4 X'e38188'),
(_utf8mb4 X'e38292', _utf8mb4 X'e3818a'),
(_utf8mb4 X'e38294', _utf8mb4 X'e381b5'),
(_utf8mb4 X'e38295', _utf8mb4 X'e3818b'),
(_utf8mb4 X'e38296', _utf8mb4 X'e38191'),
(_utf8mb4 X'e3829e', _utf8mb4 X'e3829d'),
(_utf8mb4 X'e382a1', _utf8mb4 X'e382a2'),
(_utf8mb4 X'e382a3', _utf8mb4 X'e382a4'),
(_utf8mb4 X'e382a5', _utf8mb4 X'e382a6'),
(_utf8mb4 X'e382a7', _utf8mb4 X'e382a8'),
(_utf8mb4 X'e382a9', _utf8mb4 X'e382aa'),
(_utf8mb4 X'e382ac', _utf8mb4 X'e382ab'),
(_utf8mb4 X'e382ae', _utf8mb4 X'e382ad'),
(_utf8mb4 X'e382b0', _utf8mb4 X'e382af'),
(_utf8mb4 X'e382b2', _utf8mb4 X'e382b1'),
(_utf8mb4 X'e382b4', _utf8mb4 X'e382b3'),
(_utf8mb4 X'e382b6', _utf8mb4 X'e382b5'),
(_utf8mb4 X'e382b8', _utf8mb4 X'e382b7'),
(_utf8mb4 X'e382ba', _utf8mb4 X'e382b9'),
(_utf8mb4 X'e382bc', _utf8mb4 X'e382bb'),
(_utf8mb4 X'e382be', _utf8mb4 X'e382bd'),
(_utf8mb4 X'e38380', _utf8mb4 X'e382bf'),
(_utf8mb4 X'e38382', _utf8mb4 X'e382b7'),
(_utf8mb4 X'e38383', _utf8mb4 X'e38384'),
(_utf8mb4 X'e38385', _utf8mb4 X'e382b9'),
(_utf8mb4 X'e38387', _utf8mb4 X'e38386'),
(_utf8mb4 X'e38389', _utf8mb4 X'e38388'),
(_utf8mb4 X'e38390', _utf8mb4 X'e3838f'),
(_utf8mb4 X'e38391', _utf8mb4 X'e3838f'),
(_utf8mb4 X'e38393', _utf8mb4 X'e38392'),
(_utf8mb4 X'e38394', _utf8mb4 X'e38392'),
(_utf8mb4 X'e38396', _utf8mb4 X'e38395'),
(_utf8mb4 X'e38397', _utf8mb4 X'e38395'),
(_utf8mb4 X'e38399', _utf8mb4 X'e38398'),
(_utf8mb4 X'e3839a', _utf8mb4 X'e38398'),
(_utf8mb4 X'e3839c', _utf8mb4 X'e3839b'),
(_utf8mb4 X'e3839d', _utf8mb4 X'e3839b'),
(_utf8mb4 X'e383a3', _utf8mb4 X'e383a4'),
(_utf8mb4 X'e383a5', _utf8mb4 X'e383a6'),
(_utf8mb4 X'e383a7', _utf8mb4 X'e383a8'),
(_utf8mb4 X'e383ae', _utf8mb4 X'e383af'),
(_utf8mb4 X'e383b0', _utf8mb4 X'e382a4'),
(_utf8mb4 X'e383b1', _utf8mb4 X'e382a8'),
(_utf8mb4 X'e383b2', _utf8mb4 X'e382aa'),
(_utf8mb4 X'e383b4', _utf8mb4 X'e38395'),
(_utf8mb4 X'e383b5', _utf8mb4 X'e382ab'),
(_utf8mb4 X'e383b6', _utf8mb4 X'e382b1'),
(_utf8mb4 X'e383b7', _utf8mb4 X'e3838f'),
(_utf8mb4 X'e383b8', _utf8mb4 X'e38392'),
(_utf8mb4 X'e383b9', _utf8mb4 X'e38398'),
(_utf8mb4 X'e383ba', _utf8mb4 X'e3839b'),
(_utf8mb4 X'e383be', _utf8mb4 X'e383bd');

-- 法人格の種類と正式名
DROP TABLE IF EXISTS nayose_corp;
CREATE TABLE nayose_corp (
  id TINYINT UNSIGNED NOT NULL PRIMARY KEY,
  formal VARCHAR(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO nayose_corp (id, formal) VALUES
(1, _utf8mb4 X'e6a0aae5bc8fe4bc9ae7a4be'),
(2, _utf8mb4 X'e69c89e99990e4bc9ae7a4be'),
(3, _utf8mb4 X'e59088e5908de4bc9ae7a4be'),
(4, _utf8mb4 X'e59088e8b387e4bc9ae7a4be'),
(5, _utf8mb4 X'e59088e5908ce4bc9ae7a4be'),
(6, _utf8mb4 X'e79bb8e4ba92e4bc9ae7a4be'),
(7, _utf8mb4 X'e7a4bee59ba3e6b395e4baba'),
(8, _utf8mb4 X'e8b2a1e59ba3e6b395e4baba'),
(9, _utf8mb4 X'e4b880e888ace7a4bee59ba3e6b395e4baba'),
(10, _utf8mb4 X'e4b880e888ace8b2a1e59ba3e6b395e4baba'),
(11, _utf8mb4 X'e585ace79b8ae7a4bee59ba3e6b395e4baba'),
(12, _utf8mb4 X'e585ace79b8ae8b2a1e59ba3e6b395e4baba'),
(13, _utf8mb4 X'e789b9e5ae9ae99d9ee596b6e588a9e6b4bbe58b95e6b395e4baba'),
(14, _utf8mb4 X'e58cbbe79982e6b395e4baba'),
(15, _utf8mb4 X'e58cbbe79982e6b395e4babae7a4bee59ba3'),
(16, _utf8mb4 X'e58cbbe79982e6b395e4babae8b2a1e59ba3'),
(17, _utf8mb4 X'e7a4bee4bc9ae58cbbe79982e6b395e4baba'),
(18, _utf8mb4 X'e7a4bee4bc9ae7a68fe7a589e6b395e4baba'),
(19, _utf8mb4 X'e5ada6e6a0a1e6b395e4baba'),
(20, _utf8mb4 X'e5ae97e69599e6b395e4baba'),
(21, _utf8mb4 X'e69bb4e7949fe4bf9de8adb7e6b395e4baba'),
(22, _utf8mb4 X'e78bace7ab8be8a18ce694bfe6b395e4baba'),
(23, _utf8mb4 X'e59cb0e696b9e78bace7ab8be8a18ce694bfe6b395e4baba'),
(24, _utf8mb4 X'e4b8ade69c9fe79baee6a899e7aea1e79086e6b395e4baba'),
(25, _utf8mb4 X'e59bbde7ab8be7a094e7a9b6e9968be799bae6b395e4baba'),
(26, _utf8mb4 X'e8a18ce694bfe59fb7e8a18ce6b395e4baba'),
(27, _utf8mb4 X'e59bbde7ab8be5a4a7e5ada6e6b395e4baba'),
(28, _utf8mb4 X'e585ace7ab8be5a4a7e5ada6e6b395e4baba'),
(29, _utf8mb4 X'e5bc81e8adb7e5a3abe6b395e4baba'),
(30, _utf8mb4 X'e8a18ce694bfe69bb8e5a3abe6b395e4baba'),
(31, _utf8mb4 X'e58fb8e6b395e69bb8e5a3abe6b395e4baba'),
(32, _utf8mb4 X'e7a88ee79086e5a3abe6b395e4baba'),
(33, _utf8mb4 X'e7a4bee4bc9ae4bf9de999bae58ab4e58b99e5a3abe6b395e4baba'),
(34, _utf8mb4 X'e8beb2e4ba8be7b584e59088e6b395e4baba'),
(35, _utf8mb4 X'e7aea1e79086e7b584e59088e6b395e4baba'),
(36, _utf8mb4 X'e69c89e99990e8b2ace4bbbbe4b8ade99693e6b395e4baba'),
(37, _utf8mb4 X'e784a1e99990e8b2ace4bbbbe4b8ade99693e6b395e4baba'),
(38, _utf8mb4 X'e69c89e99990e8b2ace4bbbbe4ba8be6a5ade7b584e59088'),
(39, _utf8mb4 X'e58d94e5908ce7b584e59088'),
(40, _utf8mb4 X'e8beb2e6a5ade58d94e5908ce7b584e59088'),
(41, _utf8mb4 X'e6bc81e6a5ade58d94e5908ce7b584e59088'),
(42, _utf8mb4 X'e7949fe6b4bbe58d94e5908ce7b584e59088'),
(43, _utf8mb4 X'e4bfa1e794a8e98791e5baab');

-- 法人格の検出に使う形（COMPAT・WIDTH・KANJI をかけたもの）。pos: A=前にも後ろにも付く F=前だけ（全銀の カ)）B=後ろだけ（全銀の (カ）。len は文字数
DROP TABLE IF EXISTS nayose_corp_variant;
CREATE TABLE nayose_corp_variant (
  txt VARCHAR(24) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_bin NOT NULL,
  id TINYINT UNSIGNED NOT NULL,
  pos CHAR(1) NOT NULL,
  len TINYINT UNSIGNED NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO nayose_corp_variant (txt, id, pos, len) VALUES
(_utf8mb4 X'e6a0aae5bc8fe4bc9ae7a4be', 1, 'A', 4),
(_utf8mb4 X'28e6a0aa29', 1, 'A', 3),
(_utf8mb4 X'e382ab29', 1, 'F', 2),
(_utf8mb4 X'28e382ab', 1, 'B', 2),
(_utf8mb4 X'e69c89e99990e4bc9ae7a4be', 2, 'A', 4),
(_utf8mb4 X'28e69c8929', 2, 'A', 3),
(_utf8mb4 X'e383a629', 2, 'F', 2),
(_utf8mb4 X'28e383a6', 2, 'B', 2),
(_utf8mb4 X'e59088e5908de4bc9ae7a4be', 3, 'A', 4),
(_utf8mb4 X'28e5908d29', 3, 'A', 3),
(_utf8mb4 X'e383a129', 3, 'F', 2),
(_utf8mb4 X'28e383a1', 3, 'B', 2),
(_utf8mb4 X'e59088e8b387e4bc9ae7a4be', 4, 'A', 4),
(_utf8mb4 X'28e8b38729', 4, 'A', 3),
(_utf8mb4 X'e382b729', 4, 'F', 2),
(_utf8mb4 X'28e382b7', 4, 'B', 2),
(_utf8mb4 X'e59088e5908ce4bc9ae7a4be', 5, 'A', 4),
(_utf8mb4 X'28e5908c29', 5, 'A', 3),
(_utf8mb4 X'e3838929', 5, 'F', 2),
(_utf8mb4 X'28e38389', 5, 'B', 2),
(_utf8mb4 X'e79bb8e4ba92e4bc9ae7a4be', 6, 'A', 4),
(_utf8mb4 X'28e79bb829', 6, 'A', 3),
(_utf8mb4 X'e382bd29', 6, 'F', 2),
(_utf8mb4 X'28e382bd', 6, 'B', 2),
(_utf8mb4 X'e7a4bee59ba3e6b395e4baba', 7, 'A', 4),
(_utf8mb4 X'28e7a4be29', 7, 'A', 3),
(_utf8mb4 X'e382b7e383a429', 7, 'F', 3),
(_utf8mb4 X'28e382b7e383a4', 7, 'B', 3),
(_utf8mb4 X'e8b2a1e59ba3e6b395e4baba', 8, 'A', 4),
(_utf8mb4 X'28e8b2a129', 8, 'A', 3),
(_utf8mb4 X'e382b6e382a429', 8, 'F', 3),
(_utf8mb4 X'28e382b6e382a4', 8, 'B', 3),
(_utf8mb4 X'e4b880e888ace7a4bee59ba3e6b395e4baba', 9, 'A', 6),
(_utf8mb4 X'28e4b880e7a4be29', 9, 'A', 4),
(_utf8mb4 X'e382b7e383a429', 9, 'F', 3),
(_utf8mb4 X'28e382b7e383a4', 9, 'B', 3),
(_utf8mb4 X'e4b880e888ace8b2a1e59ba3e6b395e4baba', 10, 'A', 6),
(_utf8mb4 X'28e4b880e8b2a129', 10, 'A', 4),
(_utf8mb4 X'e382b6e382a429', 10, 'F', 3),
(_utf8mb4 X'28e382b6e382a4', 10, 'B', 3),
(_utf8mb4 X'e585ace79b8ae7a4bee59ba3e6b395e4baba', 11, 'A', 6),
(_utf8mb4 X'28e585ace7a4be29', 11, 'A', 4),
(_utf8mb4 X'e382b7e383a429', 11, 'F', 3),
(_utf8mb4 X'28e382b7e383a4', 11, 'B', 3),
(_utf8mb4 X'e585ace79b8ae8b2a1e59ba3e6b395e4baba', 12, 'A', 6),
(_utf8mb4 X'28e585ace8b2a129', 12, 'A', 4),
(_utf8mb4 X'e382b6e382a429', 12, 'F', 3),
(_utf8mb4 X'28e382b6e382a4', 12, 'B', 3),
(_utf8mb4 X'e789b9e5ae9ae99d9ee596b6e588a9e6b4bbe58b95e6b395e4baba', 13, 'A', 9),
(_utf8mb4 X'28e789b9e99d9e29', 13, 'A', 4),
(_utf8mb4 X'e38388e382afe3839229', 13, 'F', 4),
(_utf8mb4 X'28e38388e382afe38392', 13, 'B', 4),
(_utf8mb4 X'e58cbbe79982e6b395e4baba', 14, 'A', 4),
(_utf8mb4 X'28e58cbb29', 14, 'A', 3),
(_utf8mb4 X'e382a429', 14, 'F', 2),
(_utf8mb4 X'28e382a4', 14, 'B', 2),
(_utf8mb4 X'e58cbbe79982e6b395e4babae7a4bee59ba3', 15, 'A', 6),
(_utf8mb4 X'e382a429', 15, 'F', 2),
(_utf8mb4 X'28e382a4', 15, 'B', 2),
(_utf8mb4 X'e58cbbe79982e6b395e4babae8b2a1e59ba3', 16, 'A', 6),
(_utf8mb4 X'e382a429', 16, 'F', 2),
(_utf8mb4 X'28e382a4', 16, 'B', 2),
(_utf8mb4 X'e7a4bee4bc9ae58cbbe79982e6b395e4baba', 17, 'A', 6),
(_utf8mb4 X'e382a429', 17, 'F', 2),
(_utf8mb4 X'28e382a4', 17, 'B', 2),
(_utf8mb4 X'e7a4bee4bc9ae7a68fe7a589e6b395e4baba', 18, 'A', 6),
(_utf8mb4 X'28e7a68f29', 18, 'A', 3),
(_utf8mb4 X'e38395e382af29', 18, 'F', 3),
(_utf8mb4 X'28e38395e382af', 18, 'B', 3),
(_utf8mb4 X'e5ada6e6a0a1e6b395e4baba', 19, 'A', 4),
(_utf8mb4 X'28e5ada629', 19, 'A', 3),
(_utf8mb4 X'e382ace382af29', 19, 'F', 3),
(_utf8mb4 X'28e382ace382af', 19, 'B', 3),
(_utf8mb4 X'e5ae97e69599e6b395e4baba', 20, 'A', 4),
(_utf8mb4 X'28e5ae9729', 20, 'A', 3),
(_utf8mb4 X'e382b7e383a6e382a629', 20, 'F', 4),
(_utf8mb4 X'28e382b7e383a6e382a6', 20, 'B', 4),
(_utf8mb4 X'e69bb4e7949fe4bf9de8adb7e6b395e4baba', 21, 'A', 6),
(_utf8mb4 X'e3839be382b429', 21, 'F', 3),
(_utf8mb4 X'28e3839be382b4', 21, 'B', 3),
(_utf8mb4 X'e78bace7ab8be8a18ce694bfe6b395e4baba', 22, 'A', 6),
(_utf8mb4 X'e38389e382af29', 22, 'F', 3),
(_utf8mb4 X'28e38389e382af', 22, 'B', 3),
(_utf8mb4 X'e59cb0e696b9e78bace7ab8be8a18ce694bfe6b395e4baba', 23, 'A', 8),
(_utf8mb4 X'e38381e38389e382af29', 23, 'F', 4),
(_utf8mb4 X'28e38381e38389e382af', 23, 'B', 4),
(_utf8mb4 X'e4b8ade69c9fe79baee6a899e7aea1e79086e6b395e4baba', 24, 'A', 8),
(_utf8mb4 X'e383a2e382af29', 24, 'F', 3),
(_utf8mb4 X'28e383a2e382af', 24, 'B', 3),
(_utf8mb4 X'e59bbde7ab8be7a094e7a9b6e9968be799bae6b395e4baba', 25, 'A', 8),
(_utf8mb4 X'e382b1e383b329', 25, 'F', 3),
(_utf8mb4 X'28e382b1e383b3', 25, 'B', 3),
(_utf8mb4 X'e8a18ce694bfe59fb7e8a18ce6b395e4baba', 26, 'A', 6),
(_utf8mb4 X'e382b7e3838429', 26, 'F', 3),
(_utf8mb4 X'28e382b7e38384', 26, 'B', 3),
(_utf8mb4 X'e59bbde7ab8be5a4a7e5ada6e6b395e4baba', 27, 'A', 6),
(_utf8mb4 X'e38380e382a429', 27, 'F', 3),
(_utf8mb4 X'28e38380e382a4', 27, 'B', 3),
(_utf8mb4 X'e585ace7ab8be5a4a7e5ada6e6b395e4baba', 28, 'A', 6),
(_utf8mb4 X'e38380e382a429', 28, 'F', 3),
(_utf8mb4 X'28e38380e382a4', 28, 'B', 3),
(_utf8mb4 X'e5bc81e8adb7e5a3abe6b395e4baba', 29, 'A', 5),
(_utf8mb4 X'e38399e383b329', 29, 'F', 3),
(_utf8mb4 X'28e38399e383b3', 29, 'B', 3),
(_utf8mb4 X'e8a18ce694bfe69bb8e5a3abe6b395e4baba', 30, 'A', 6),
(_utf8mb4 X'e382aee383a829', 30, 'F', 3),
(_utf8mb4 X'28e382aee383a8', 30, 'B', 3),
(_utf8mb4 X'e58fb8e6b395e69bb8e5a3abe6b395e4baba', 31, 'A', 6),
(_utf8mb4 X'e382b7e3839be382a629', 31, 'F', 4),
(_utf8mb4 X'28e382b7e3839be382a6', 31, 'B', 4),
(_utf8mb4 X'e7a88ee79086e5a3abe6b395e4baba', 32, 'A', 5),
(_utf8mb4 X'e382bce382a429', 32, 'F', 3),
(_utf8mb4 X'28e382bce382a4', 32, 'B', 3),
(_utf8mb4 X'e7a4bee4bc9ae4bf9de999bae58ab4e58b99e5a3abe6b395e4baba', 33, 'A', 9),
(_utf8mb4 X'e383ade382a6e383a029', 33, 'F', 4),
(_utf8mb4 X'28e383ade382a6e383a0', 33, 'B', 4),
(_utf8mb4 X'e8beb2e4ba8be7b584e59088e6b395e4baba', 34, 'A', 6),
(_utf8mb4 X'e3838ee382a629', 34, 'F', 3),
(_utf8mb4 X'28e3838ee382a6', 34, 'B', 3),
(_utf8mb4 X'e7aea1e79086e7b584e59088e6b395e4baba', 35, 'A', 6),
(_utf8mb4 X'e382abe383b3e383aa29', 35, 'F', 4),
(_utf8mb4 X'28e382abe383b3e383aa', 35, 'B', 4),
(_utf8mb4 X'e69c89e99990e8b2ace4bbbbe4b8ade99693e6b395e4baba', 36, 'A', 8),
(_utf8mb4 X'e38381e383a6e382a629', 36, 'F', 4),
(_utf8mb4 X'28e38381e383a6e382a6', 36, 'B', 4),
(_utf8mb4 X'e784a1e99990e8b2ace4bbbbe4b8ade99693e6b395e4baba', 37, 'A', 8),
(_utf8mb4 X'e38381e383a6e382a629', 37, 'F', 4),
(_utf8mb4 X'28e38381e383a6e382a6', 37, 'B', 4),
(_utf8mb4 X'e69c89e99990e8b2ace4bbbbe4ba8be6a5ade7b584e59088', 38, 'A', 8),
(_utf8mb4 X'e58d94e5908ce7b584e59088', 39, 'A', 4),
(_utf8mb4 X'28e58d9429', 39, 'A', 3),
(_utf8mb4 X'e8beb2e6a5ade58d94e5908ce7b584e59088', 40, 'A', 6),
(_utf8mb4 X'e6bc81e6a5ade58d94e5908ce7b584e59088', 41, 'A', 6),
(_utf8mb4 X'e7949fe6b4bbe58d94e5908ce7b584e59088', 42, 'A', 6),
(_utf8mb4 X'e4bfa1e794a8e98791e5baab', 43, 'A', 4);

-- ==== 20_data_number.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 埋め込みデータ（市外局番の長さの規則（総務省「電気通信番号指定状況」から））
-- tools/sql/mysql_gen_data.py で生成。手で編集しない。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;

-- 固定電話の市外局番の規則。prefix の先頭を市外局番とすると area_len 桁
DROP TABLE IF EXISTS number_phone_area;
CREATE TABLE number_phone_area (
  prefix VARCHAR(6) NOT NULL PRIMARY KEY,
  area_len TINYINT UNSIGNED NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO number_phone_area (prefix, area_len) VALUES
('011', 3),
('0123', 4),
('0124', 4),
('0125', 4),
('01262', 4),
('01263', 4),
('01264', 4),
('01265', 4),
('01266', 4),
('01267', 5),
('0133', 4),
('0134', 4),
('0135', 4),
('0136', 4),
('01372', 5),
('01374', 5),
('01375', 4),
('01376', 4),
('01377', 5),
('01378', 4),
('0138', 4),
('01392', 5),
('01393', 4),
('01394', 4),
('01395', 4),
('01396', 4),
('01397', 5),
('01398', 5),
('0142', 4),
('0143', 4),
('0144', 4),
('01452', 4),
('01453', 4),
('01454', 4),
('01455', 4),
('01456', 5),
('01457', 5),
('01462', 4),
('01463', 4),
('01464', 4),
('01465', 4),
('01466', 5),
('0152', 4),
('0153', 4),
('01541', 3),
('01542', 4),
('01543', 4),
('01544', 4),
('01545', 4),
('01546', 4),
('01547', 5),
('01548', 3),
('01549', 4),
('01551', 3),
('01552', 4),
('01553', 4),
('01554', 4),
('01555', 4),
('01556', 4),
('01557', 3),
('01558', 5),
('01559', 4),
('01562', 4),
('01563', 4),
('01564', 5),
('01566', 4),
('01567', 4),
('0157', 4),
('01582', 4),
('01583', 4),
('01584', 4),
('01585', 4),
('01586', 5),
('01587', 5),
('01588', 4),
('01589', 4),
('0162', 4),
('01632', 5),
('01634', 5),
('01635', 5),
('01636', 4),
('01637', 4),
('01638', 4),
('01639', 4),
('01642', 4),
('01643', 4),
('01644', 4),
('01645', 4),
('01646', 4),
('01647', 4),
('01648', 5),
('01652', 4),
('01653', 4),
('01654', 5),
('01655', 5),
('01656', 5),
('01658', 5),
('0166', 4),
('0167', 4),
('0172', 4),
('0173', 4),
('0174', 4),
('0175', 4),
('0176', 4),
('0177', 3),
('0178', 4),
('0179', 4),
('0182', 4),
('0183', 4),
('0184', 4),
('0185', 4),
('0186', 4),
('0187', 4),
('0188', 3),
('0191', 4),
('0192', 4),
('0193', 4),
('0194', 4),
('0195', 4),
('0196', 3),
('0197', 4),
('0198', 4),
('0199', 3),
('0220', 4),
('0222', 3),
('02230', 3),
('02232', 4),
('02233', 4),
('02234', 3),
('02235', 3),
('02236', 3),
('02237', 3),
('02238', 3),
('02239', 3),
('0224', 4),
('0225', 4),
('0226', 4),
('0227', 3),
('0228', 4),
('0229', 4),
('0233', 4),
('0234', 4),
('0235', 4),
('0236', 3),
('0237', 4),
('0238', 4),
('0240', 4),
('0241', 4),
('0242', 4),
('0243', 4),
('0244', 4),
('0245', 3),
('0246', 4),
('0247', 4),
('0248', 4),
('0249', 3),
('0250', 4),
('0252', 3),
('0253', 3),
('0254', 4),
('02550', 3),
('02551', 3),
('02552', 3),
('02553', 3),
('02554', 3),
('02555', 3),
('02556', 3),
('02557', 4),
('02558', 4),
('02559', 3),
('02560', 3),
('02562', 4),
('02563', 4),
('02564', 4),
('02565', 4),
('02566', 4),
('02567', 4),
('02568', 4),
('02569', 4),
('02570', 3),
('02571', 3),
('02572', 4),
('02573', 4),
('02574', 4),
('02575', 3),
('02576', 3),
('02577', 3),
('02578', 3),
('02579', 3),
('02580', 3),
('02582', 4),
('02583', 4),
('02584', 4),
('02585', 4),
('02586', 4),
('02587', 4),
('02588', 4),
('02589', 4),
('0259', 4),
('0260', 4),
('0261', 4),
('0262', 3),
('0263', 4),
('02640', 3),
('02642', 4),
('02643', 4),
('02644', 4),
('02645', 4),
('02646', 3),
('02647', 3),
('02648', 3),
('02649', 3),
('0265', 4),
('0266', 4),
('0267', 4),
('0268', 4),
('0269', 4),
('0270', 4),
('0272', 3),
('0273', 3),
('0274', 4),
('0276', 4),
('0277', 4),
('02780', 3),
('02782', 4),
('02783', 4),
('02784', 4),
('02785', 4),
('02786', 4),
('02787', 4),
('02788', 3),
('02789', 3),
('0279', 4),
('0280', 4),
('0282', 4),
('02830', 3),
('02832', 4),
('02833', 3),
('02834', 3),
('02835', 4),
('02836', 4),
('02837', 4),
('02838', 4),
('02839', 4),
('0284', 4),
('0285', 4),
('0286', 3),
('0287', 4),
('0288', 4),
('02890', 3),
('02892', 3),
('02893', 3),
('02894', 3),
('02895', 3),
('02896', 4),
('02897', 4),
('02898', 4),
('02899', 4),
('0291', 4),
('0292', 3),
('02930', 3),
('02932', 4),
('02933', 4),
('02934', 4),
('02935', 3),
('02936', 3),
('02937', 3),
('02938', 3),
('02939', 3),
('0294', 4),
('0295', 4),
('0296', 4),
('0297', 4),
('0298', 3),
('0299', 4),
('03', 2),
('0420', 2),
('04220', 3),
('04222', 4),
('04223', 4),
('04224', 4),
('04225', 4),
('04226', 4),
('04227', 4),
('04228', 4),
('04229', 4),
('0423', 3),
('0424', 3),
('0425', 3),
('0426', 3),
('0427', 3),
('04280', 3),
('04281', 3),
('04282', 4),
('04283', 4),
('04284', 3),
('04285', 3),
('04286', 3),
('04287', 4),
('04288', 4),
('04289', 4),
('04290', 2),
('04291', 3),
('04292', 2),
('04293', 2),
('04294', 2),
('04295', 2),
('04296', 2),
('04297', 3),
('04298', 3),
('04299', 2),
('0432', 3),
('0433', 3),
('0434', 3),
('0436', 4),
('0438', 4),
('0439', 4),
('044', 3),
('045', 3),
('0460', 4),
('0462', 3),
('0463', 4),
('0464', 3),
('0465', 4),
('0466', 4),
('0467', 4),
('0468', 3),
('04700', 2),
('04702', 4),
('04703', 4),
('04704', 4),
('04705', 4),
('04706', 4),
('04707', 4),
('04708', 4),
('04709', 2),
('0471', 2),
('0473', 3),
('0474', 3),
('0475', 4),
('0476', 4),
('0477', 3),
('0478', 4),
('0479', 4),
('0480', 4),
('0482', 3),
('0484', 3),
('0485', 3),
('0486', 3),
('0487', 3),
('0488', 3),
('0489', 3),
('0492', 3),
('0493', 4),
('0494', 4),
('0495', 4),
('0499', 5),
('052', 3),
('0531', 4),
('0532', 4),
('0533', 4),
('0534', 3),
('0535', 3),
('0536', 4),
('0537', 4),
('0538', 4),
('05392', 3),
('05393', 3),
('05394', 3),
('05395', 3),
('053960', 4),
('053961', 4),
('053962', 4),
('053963', 4),
('053964', 3),
('053965', 3),
('053966', 3),
('053967', 3),
('053968', 3),
('053969', 3),
('053970', 3),
('053971', 3),
('053972', 3),
('053973', 3),
('053974', 4),
('053975', 3),
('053976', 3),
('053977', 4),
('053978', 3),
('053979', 3),
('05398', 3),
('05399', 4),
('0542', 3),
('0543', 3),
('0544', 4),
('0545', 4),
('0546', 3),
('0547', 4),
('0548', 4),
('0549', 3),
('0550', 4),
('0551', 4),
('0552', 3),
('0553', 4),
('0554', 4),
('0555', 4),
('0556', 4),
('0557', 4),
('0558', 4),
('0559', 3),
('056', 4),
('0572', 4),
('0573', 4),
('0574', 4),
('0575', 4),
('05762', 4),
('05763', 4),
('05764', 4),
('05765', 4),
('05766', 4),
('05767', 4),
('05768', 4),
('05769', 5),
('0577', 4),
('0578', 4),
('0581', 4),
('0582', 3),
('0583', 3),
('0584', 4),
('0585', 4),
('0586', 4),
('0587', 4),
('0592', 3),
('0593', 3),
('0594', 4),
('0595', 4),
('0596', 4),
('05972', 4),
('05973', 4),
('05974', 4),
('05977', 4),
('05978', 4),
('059790', 4),
('059792', 5),
('059793', 5),
('059794', 5),
('059795', 5),
('059796', 5),
('059797', 4),
('059798', 4),
('059799', 5),
('0598', 4),
('05992', 4),
('05993', 4),
('05994', 4),
('05995', 4),
('05996', 4),
('05997', 4),
('05998', 4),
('05999', 3),
('06', 2),
('0721', 4),
('0722', 3),
('0723', 3),
('0724', 3),
('0725', 4),
('0726', 3),
('0727', 3),
('0728', 3),
('0729', 3),
('0734', 3),
('0735', 4),
('0736', 4),
('0737', 4),
('0738', 4),
('0739', 4),
('0740', 4),
('0742', 4),
('0743', 4),
('0744', 4),
('0745', 4),
('07463', 4),
('07464', 4),
('07465', 4),
('07466', 4),
('07468', 5),
('0747', 4),
('0748', 4),
('0749', 4),
('075', 3),
('0761', 4),
('0762', 3),
('0763', 4),
('0764', 3),
('0765', 4),
('0766', 4),
('0767', 4),
('0768', 4),
('0770', 4),
('0771', 4);
INSERT INTO number_phone_area (prefix, area_len) VALUES
('0772', 4),
('0773', 4),
('0774', 4),
('0775', 3),
('0776', 4),
('0778', 4),
('0779', 4),
('078', 3),
('0790', 4),
('0791', 4),
('0792', 3),
('0793', 3),
('07940', 3),
('07942', 3),
('07943', 3),
('07944', 3),
('07945', 3),
('07946', 4),
('07947', 4),
('07948', 4),
('07949', 3),
('07950', 3),
('07952', 4),
('07953', 4),
('07954', 4),
('07955', 3),
('07956', 3),
('07957', 4),
('07958', 4),
('07959', 3),
('07960', 3),
('07962', 4),
('07963', 4),
('07964', 4),
('07965', 4),
('07966', 3),
('07967', 3),
('07968', 4),
('07969', 4),
('0797', 4),
('0798', 4),
('0799', 4),
('0820', 4),
('0822', 3),
('0823', 4),
('08240', 3),
('08242', 3),
('08243', 3),
('08244', 4),
('08245', 4),
('08246', 4),
('08247', 4),
('08248', 4),
('08249', 3),
('0825', 3),
('0826', 4),
('0827', 4),
('0828', 3),
('08290', 3),
('082920', 4),
('082921', 3),
('082922', 3),
('082923', 3),
('082924', 3),
('082925', 3),
('082926', 3),
('082927', 3),
('082928', 3),
('082929', 3),
('08293', 4),
('082940', 4),
('082941', 3),
('082942', 3),
('082943', 3),
('082944', 4),
('082945', 4),
('082946', 4),
('082947', 4),
('082948', 4),
('082949', 4),
('08295', 4),
('08296', 3),
('08297', 4),
('08298', 4),
('08299', 3),
('0832', 3),
('0833', 4),
('0834', 4),
('0835', 4),
('08360', 3),
('08362', 4),
('08363', 4),
('08364', 4),
('08365', 4),
('08366', 4),
('08367', 4),
('08368', 4),
('08369', 4),
('08372', 4),
('08373', 4),
('08374', 4),
('08375', 4),
('083760', 4),
('083761', 4),
('083762', 4),
('083763', 4),
('083764', 4),
('083765', 4),
('083766', 3),
('083767', 3),
('083768', 3),
('083769', 4),
('08377', 3),
('08378', 3),
('08382', 4),
('08383', 4),
('08384', 4),
('08385', 4),
('08387', 5),
('08388', 5),
('08390', 3),
('08391', 3),
('08392', 3),
('08393', 3),
('08394', 3),
('08395', 3),
('083960', 3),
('083962', 5),
('083963', 3),
('083964', 5),
('083965', 5),
('083966', 3),
('083967', 5),
('083968', 5),
('083969', 5),
('08397', 3),
('08398', 3),
('08399', 3),
('0845', 4),
('0846', 4),
('08472', 4),
('08473', 4),
('08474', 4),
('08475', 4),
('08476', 4),
('08477', 5),
('08478', 4),
('08479', 4),
('0848', 4),
('0849', 3),
('0851', 5),
('0852', 4),
('0853', 4),
('0854', 4),
('0855', 4),
('0856', 4),
('0857', 4),
('0858', 4),
('0859', 4),
('0862', 3),
('08632', 4),
('08633', 4),
('08634', 4),
('08635', 4),
('086362', 3),
('086363', 3),
('086364', 3),
('086365', 3),
('086366', 4),
('086367', 3),
('086368', 3),
('086369', 3),
('08637', 4),
('08638', 4),
('0864', 3),
('08652', 3),
('08654', 4),
('086550', 4),
('086551', 4),
('086552', 3),
('086553', 3),
('086554', 4),
('086555', 4),
('086556', 4),
('086557', 4),
('086558', 4),
('086559', 4),
('08656', 4),
('08657', 4),
('08660', 3),
('08662', 4),
('08663', 4),
('08664', 4),
('08665', 4),
('08666', 4),
('08667', 4),
('08668', 4),
('086690', 4),
('086691', 3),
('086692', 4),
('086693', 4),
('086694', 4),
('086695', 4),
('086696', 4),
('086697', 3),
('086698', 3),
('086699', 4),
('086720', 4),
('086721', 4),
('086722', 3),
('086723', 3),
('086724', 3),
('086725', 4),
('086726', 3),
('086727', 4),
('086728', 3),
('086729', 4),
('086730', 4),
('086731', 4),
('086732', 4),
('086733', 4),
('086734', 4),
('086735', 4),
('086736', 4),
('086737', 3),
('086738', 3),
('086739', 4),
('08674', 4),
('08675', 4),
('08676', 4),
('08677', 4),
('08678', 4),
('08679', 4),
('08680', 3),
('08682', 4),
('08683', 4),
('08684', 4),
('08685', 4),
('08686', 4),
('08687', 4),
('08688', 4),
('08689', 3),
('08690', 3),
('08692', 4),
('08693', 4),
('08694', 3),
('08695', 3),
('08696', 4),
('08697', 4),
('08698', 4),
('086992', 4),
('086993', 4),
('086994', 3),
('086995', 3),
('086996', 3),
('086997', 3),
('086998', 3),
('086999', 3),
('0875', 4),
('0877', 4),
('0878', 3),
('0879', 4),
('0880', 4),
('0883', 4),
('0884', 4),
('0885', 4),
('0886', 3),
('0887', 4),
('0888', 3),
('0889', 4),
('0892', 4),
('0893', 4),
('0894', 4),
('0895', 4),
('0896', 4),
('0897', 4),
('0898', 4),
('0899', 3),
('0920', 4),
('0922', 3),
('0923', 3),
('0924', 3),
('0925', 3),
('0926', 3),
('0927', 3),
('0928', 3),
('0929', 3),
('0930', 4),
('0932', 3),
('0933', 3),
('0934', 3),
('0935', 3),
('0936', 3),
('0937', 3),
('0938', 3),
('0939', 3),
('094', 4),
('0950', 4),
('0952', 4),
('0954', 4),
('0955', 4),
('0956', 4),
('0957', 4),
('0958', 3),
('0959', 4),
('0962', 3),
('0963', 3),
('0964', 4),
('0965', 4),
('0966', 4),
('0967', 4),
('0968', 4),
('0969', 4),
('0972', 4),
('0973', 4),
('0974', 4),
('0975', 3),
('0977', 4),
('0978', 4),
('0979', 4),
('09802', 5),
('09803', 4),
('09804', 4),
('09805', 4),
('09806', 4),
('09807', 4),
('09808', 4),
('09809', 4),
('0982', 4),
('0983', 4),
('0984', 4),
('0985', 4),
('0986', 4),
('0987', 4),
('0988', 3),
('0989', 3),
('0991', 5),
('0992', 3),
('09932', 4),
('099330', 4),
('099331', 3),
('099332', 4),
('099333', 4),
('099334', 4),
('099335', 4),
('099336', 4),
('099337', 4),
('099338', 4),
('099339', 4),
('099340', 4),
('099341', 4),
('099342', 4),
('099343', 3),
('099344', 4),
('099345', 3),
('099346', 4),
('099347', 3),
('099348', 4),
('099349', 4),
('09935', 4),
('09936', 4),
('09937', 4),
('09938', 4),
('09940', 3),
('09942', 4),
('09943', 4),
('09944', 4),
('09945', 4),
('09946', 4),
('09947', 3),
('09948', 3),
('09949', 4),
('0995', 4),
('09962', 4),
('09963', 4),
('09964', 4),
('09965', 4),
('09966', 4),
('09967', 4),
('09968', 4),
('09969', 5),
('0997', 4),
('0998', 3);

-- ==== 20_data_text.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 埋め込みデータ（CP932 で表せる文字の表・全銀の略語表）
-- tools/sql/mysql_gen_data.py で生成。手で編集しない。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;

-- CP932 で表せる文字（U+0000〜U+FFFF）。i = コードポイント >> 3 の番目のバイト、b の第 (コードポイント & 7) ビットが 1 なら表せる
DROP TABLE IF EXISTS text_cp932_bits;
CREATE TABLE text_cp932_bits (
  i SMALLINT UNSIGNED NOT NULL PRIMARY KEY,
  b TINYINT UNSIGNED NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO text_cp932_bits (i, b) VALUES
(0, 255),
(1, 255),
(2, 255),
(3, 255),
(4, 255),
(5, 255),
(6, 255),
(7, 255),
(8, 255),
(9, 255),
(10, 255),
(11, 255),
(12, 255),
(13, 255),
(14, 255),
(15, 255),
(16, 0),
(17, 0),
(18, 0),
(19, 0),
(20, 128),
(21, 1),
(22, 83),
(23, 0),
(24, 0),
(25, 0),
(26, 128),
(27, 0),
(28, 0),
(29, 0),
(30, 128),
(31, 0),
(32, 0),
(33, 0),
(34, 0),
(35, 0),
(36, 0),
(37, 0),
(38, 0),
(39, 0),
(40, 0),
(41, 0),
(42, 0),
(43, 0),
(44, 0),
(45, 0),
(46, 0),
(47, 0),
(48, 0),
(49, 0),
(50, 0),
(51, 0),
(52, 0),
(53, 0),
(54, 0),
(55, 0),
(56, 0),
(57, 0),
(58, 0),
(59, 0),
(60, 0),
(61, 0),
(62, 0),
(63, 0),
(64, 0),
(65, 0),
(66, 0),
(67, 0),
(68, 0),
(69, 0),
(70, 0),
(71, 0),
(72, 0),
(73, 0),
(74, 0),
(75, 0),
(76, 0),
(77, 0),
(78, 0),
(79, 0),
(80, 0),
(81, 0),
(82, 0),
(83, 0),
(84, 0),
(85, 0),
(86, 0),
(87, 0),
(88, 0),
(89, 0),
(90, 0),
(91, 0),
(92, 0),
(93, 0),
(94, 0),
(95, 0),
(96, 0),
(97, 0),
(98, 0),
(99, 0),
(100, 0),
(101, 0),
(102, 0),
(103, 0),
(104, 0),
(105, 0),
(106, 0),
(107, 0),
(108, 0),
(109, 0),
(110, 0),
(111, 0),
(112, 0),
(113, 0),
(114, 254),
(115, 255),
(116, 251),
(117, 3),
(118, 254),
(119, 255),
(120, 251),
(121, 3),
(122, 0),
(123, 0),
(124, 0),
(125, 0),
(126, 0),
(127, 0),
(128, 2),
(129, 0),
(130, 255),
(131, 255),
(132, 255),
(133, 255),
(134, 255),
(135, 255),
(136, 255),
(137, 255),
(138, 2),
(139, 0),
(140, 0),
(141, 0),
(142, 0),
(143, 0),
(144, 0),
(145, 0),
(146, 0),
(147, 0),
(148, 0),
(149, 0),
(150, 0),
(151, 0),
(152, 0),
(153, 0),
(154, 0),
(155, 0),
(156, 0),
(157, 0),
(158, 0),
(159, 0),
(160, 0),
(161, 0),
(162, 0),
(163, 0),
(164, 0),
(165, 0),
(166, 0),
(167, 0),
(168, 0),
(169, 0),
(170, 0),
(171, 0),
(172, 0),
(173, 0),
(174, 0),
(175, 0),
(176, 0),
(177, 0),
(178, 0),
(179, 0),
(180, 0),
(181, 0),
(182, 0),
(183, 0),
(184, 0),
(185, 0),
(186, 0),
(187, 0),
(188, 0),
(189, 0),
(190, 0),
(191, 0),
(192, 0),
(193, 0),
(194, 0),
(195, 0),
(196, 0),
(197, 0),
(198, 0),
(199, 0),
(200, 0),
(201, 0),
(202, 0),
(203, 0),
(204, 0),
(205, 0),
(206, 0),
(207, 0),
(208, 0),
(209, 0),
(210, 0),
(211, 0),
(212, 0),
(213, 0),
(214, 0),
(215, 0),
(216, 0),
(217, 0),
(218, 0),
(219, 0),
(220, 0),
(221, 0),
(222, 0),
(223, 0),
(224, 0),
(225, 0),
(226, 0),
(227, 0),
(228, 0),
(229, 0),
(230, 0),
(231, 0),
(232, 0),
(233, 0),
(234, 0),
(235, 0),
(236, 0),
(237, 0),
(238, 0),
(239, 0),
(240, 0),
(241, 0),
(242, 0),
(243, 0),
(244, 0),
(245, 0),
(246, 0),
(247, 0),
(248, 0),
(249, 0),
(250, 0),
(251, 0),
(252, 0),
(253, 0),
(254, 0),
(255, 0),
(256, 0),
(257, 0),
(258, 0),
(259, 0),
(260, 0),
(261, 0),
(262, 0),
(263, 0),
(264, 0),
(265, 0),
(266, 0),
(267, 0),
(268, 0),
(269, 0),
(270, 0),
(271, 0),
(272, 0),
(273, 0),
(274, 0),
(275, 0),
(276, 0),
(277, 0),
(278, 0),
(279, 0),
(280, 0),
(281, 0),
(282, 0),
(283, 0),
(284, 0),
(285, 0),
(286, 0),
(287, 0),
(288, 0),
(289, 0),
(290, 0),
(291, 0),
(292, 0),
(293, 0),
(294, 0),
(295, 0),
(296, 0),
(297, 0),
(298, 0),
(299, 0),
(300, 0),
(301, 0),
(302, 0),
(303, 0),
(304, 0),
(305, 0),
(306, 0),
(307, 0),
(308, 0),
(309, 0),
(310, 0),
(311, 0),
(312, 0),
(313, 0),
(314, 0),
(315, 0),
(316, 0),
(317, 0),
(318, 0),
(319, 0),
(320, 0),
(321, 0),
(322, 0),
(323, 0),
(324, 0),
(325, 0),
(326, 0),
(327, 0),
(328, 0),
(329, 0),
(330, 0),
(331, 0),
(332, 0),
(333, 0),
(334, 0),
(335, 0),
(336, 0),
(337, 0),
(338, 0),
(339, 0),
(340, 0),
(341, 0),
(342, 0),
(343, 0),
(344, 0),
(345, 0),
(346, 0),
(347, 0),
(348, 0),
(349, 0),
(350, 0),
(351, 0),
(352, 0),
(353, 0),
(354, 0),
(355, 0),
(356, 0),
(357, 0),
(358, 0),
(359, 0),
(360, 0),
(361, 0),
(362, 0),
(363, 0),
(364, 0),
(365, 0),
(366, 0),
(367, 0),
(368, 0),
(369, 0),
(370, 0),
(371, 0),
(372, 0),
(373, 0),
(374, 0),
(375, 0),
(376, 0),
(377, 0),
(378, 0),
(379, 0),
(380, 0),
(381, 0),
(382, 0),
(383, 0),
(384, 0),
(385, 0),
(386, 0),
(387, 0),
(388, 0),
(389, 0),
(390, 0),
(391, 0),
(392, 0),
(393, 0),
(394, 0),
(395, 0),
(396, 0),
(397, 0),
(398, 0),
(399, 0),
(400, 0),
(401, 0),
(402, 0),
(403, 0),
(404, 0),
(405, 0),
(406, 0),
(407, 0),
(408, 0),
(409, 0),
(410, 0),
(411, 0),
(412, 0),
(413, 0),
(414, 0),
(415, 0),
(416, 0),
(417, 0),
(418, 0),
(419, 0),
(420, 0),
(421, 0),
(422, 0),
(423, 0),
(424, 0),
(425, 0),
(426, 0),
(427, 0),
(428, 0),
(429, 0),
(430, 0),
(431, 0),
(432, 0),
(433, 0),
(434, 0),
(435, 0),
(436, 0),
(437, 0),
(438, 0),
(439, 0),
(440, 0),
(441, 0),
(442, 0),
(443, 0),
(444, 0),
(445, 0),
(446, 0),
(447, 0),
(448, 0),
(449, 0),
(450, 0),
(451, 0),
(452, 0),
(453, 0),
(454, 0),
(455, 0),
(456, 0),
(457, 0),
(458, 0),
(459, 0),
(460, 0),
(461, 0),
(462, 0),
(463, 0),
(464, 0),
(465, 0),
(466, 0),
(467, 0),
(468, 0),
(469, 0),
(470, 0),
(471, 0),
(472, 0),
(473, 0),
(474, 0),
(475, 0),
(476, 0),
(477, 0),
(478, 0),
(479, 0),
(480, 0),
(481, 0),
(482, 0),
(483, 0),
(484, 0),
(485, 0),
(486, 0),
(487, 0),
(488, 0),
(489, 0),
(490, 0),
(491, 0),
(492, 0),
(493, 0),
(494, 0),
(495, 0),
(496, 0),
(497, 0),
(498, 0),
(499, 0),
(500, 0),
(501, 0),
(502, 0),
(503, 0),
(504, 0),
(505, 0),
(506, 0),
(507, 0),
(508, 0),
(509, 0),
(510, 0),
(511, 0),
(512, 0),
(513, 0),
(514, 0),
(515, 0),
(516, 0),
(517, 0),
(518, 0),
(519, 0),
(520, 0),
(521, 0),
(522, 0),
(523, 0),
(524, 0),
(525, 0),
(526, 0),
(527, 0),
(528, 0),
(529, 0),
(530, 0),
(531, 0),
(532, 0),
(533, 0),
(534, 0),
(535, 0),
(536, 0),
(537, 0),
(538, 0),
(539, 0),
(540, 0),
(541, 0),
(542, 0),
(543, 0),
(544, 0),
(545, 0),
(546, 0),
(547, 0),
(548, 0),
(549, 0),
(550, 0),
(551, 0),
(552, 0),
(553, 0),
(554, 0),
(555, 0),
(556, 0),
(557, 0),
(558, 0),
(559, 0),
(560, 0),
(561, 0),
(562, 0),
(563, 0),
(564, 0),
(565, 0),
(566, 0),
(567, 0),
(568, 0),
(569, 0),
(570, 0),
(571, 0),
(572, 0),
(573, 0),
(574, 0),
(575, 0),
(576, 0),
(577, 0),
(578, 0),
(579, 0),
(580, 0),
(581, 0),
(582, 0),
(583, 0),
(584, 0),
(585, 0),
(586, 0),
(587, 0),
(588, 0),
(589, 0),
(590, 0),
(591, 0),
(592, 0),
(593, 0),
(594, 0),
(595, 0),
(596, 0),
(597, 0),
(598, 0),
(599, 0),
(600, 0),
(601, 0),
(602, 0),
(603, 0),
(604, 0),
(605, 0),
(606, 0),
(607, 0),
(608, 0),
(609, 0),
(610, 0),
(611, 0),
(612, 0),
(613, 0),
(614, 0),
(615, 0),
(616, 0),
(617, 0),
(618, 0),
(619, 0),
(620, 0),
(621, 0),
(622, 0),
(623, 0),
(624, 0),
(625, 0),
(626, 0),
(627, 0),
(628, 0),
(629, 0),
(630, 0),
(631, 0),
(632, 0),
(633, 0),
(634, 0),
(635, 0),
(636, 0),
(637, 0),
(638, 0),
(639, 0),
(640, 0),
(641, 0),
(642, 0),
(643, 0),
(644, 0),
(645, 0),
(646, 0),
(647, 0),
(648, 0),
(649, 0),
(650, 0),
(651, 0),
(652, 0),
(653, 0),
(654, 0),
(655, 0),
(656, 0),
(657, 0),
(658, 0),
(659, 0),
(660, 0),
(661, 0),
(662, 0),
(663, 0),
(664, 0),
(665, 0),
(666, 0),
(667, 0),
(668, 0),
(669, 0),
(670, 0),
(671, 0),
(672, 0),
(673, 0),
(674, 0),
(675, 0),
(676, 0),
(677, 0),
(678, 0),
(679, 0),
(680, 0),
(681, 0),
(682, 0),
(683, 0),
(684, 0),
(685, 0),
(686, 0),
(687, 0),
(688, 0),
(689, 0),
(690, 0),
(691, 0),
(692, 0),
(693, 0),
(694, 0),
(695, 0),
(696, 0),
(697, 0),
(698, 0),
(699, 0),
(700, 0),
(701, 0),
(702, 0),
(703, 0),
(704, 0),
(705, 0),
(706, 0),
(707, 0),
(708, 0),
(709, 0),
(710, 0),
(711, 0),
(712, 0),
(713, 0),
(714, 0),
(715, 0),
(716, 0),
(717, 0),
(718, 0),
(719, 0),
(720, 0),
(721, 0),
(722, 0),
(723, 0),
(724, 0),
(725, 0),
(726, 0),
(727, 0),
(728, 0),
(729, 0),
(730, 0),
(731, 0),
(732, 0),
(733, 0),
(734, 0),
(735, 0),
(736, 0),
(737, 0),
(738, 0),
(739, 0),
(740, 0),
(741, 0),
(742, 0),
(743, 0),
(744, 0),
(745, 0),
(746, 0),
(747, 0),
(748, 0),
(749, 0),
(750, 0),
(751, 0),
(752, 0),
(753, 0),
(754, 0),
(755, 0),
(756, 0),
(757, 0),
(758, 0),
(759, 0),
(760, 0),
(761, 0),
(762, 0),
(763, 0),
(764, 0),
(765, 0),
(766, 0),
(767, 0),
(768, 0),
(769, 0),
(770, 0),
(771, 0),
(772, 0),
(773, 0),
(774, 0),
(775, 0),
(776, 0),
(777, 0),
(778, 0),
(779, 0),
(780, 0),
(781, 0),
(782, 0),
(783, 0),
(784, 0),
(785, 0),
(786, 0),
(787, 0),
(788, 0),
(789, 0),
(790, 0),
(791, 0),
(792, 0),
(793, 0),
(794, 0),
(795, 0),
(796, 0),
(797, 0),
(798, 0),
(799, 0),
(800, 0),
(801, 0),
(802, 0),
(803, 0),
(804, 0),
(805, 0),
(806, 0),
(807, 0),
(808, 0),
(809, 0),
(810, 0),
(811, 0),
(812, 0),
(813, 0),
(814, 0),
(815, 0),
(816, 0),
(817, 0),
(818, 0),
(819, 0),
(820, 0),
(821, 0),
(822, 0),
(823, 0),
(824, 0),
(825, 0),
(826, 0),
(827, 0),
(828, 0),
(829, 0),
(830, 0),
(831, 0),
(832, 0),
(833, 0),
(834, 0),
(835, 0),
(836, 0),
(837, 0),
(838, 0),
(839, 0),
(840, 0),
(841, 0),
(842, 0),
(843, 0),
(844, 0),
(845, 0),
(846, 0),
(847, 0),
(848, 0),
(849, 0),
(850, 0),
(851, 0),
(852, 0),
(853, 0),
(854, 0),
(855, 0),
(856, 0),
(857, 0),
(858, 0),
(859, 0),
(860, 0),
(861, 0),
(862, 0),
(863, 0),
(864, 0),
(865, 0),
(866, 0),
(867, 0),
(868, 0),
(869, 0),
(870, 0),
(871, 0),
(872, 0),
(873, 0),
(874, 0),
(875, 0),
(876, 0),
(877, 0),
(878, 0),
(879, 0),
(880, 0),
(881, 0),
(882, 0),
(883, 0),
(884, 0),
(885, 0),
(886, 0),
(887, 0),
(888, 0),
(889, 0),
(890, 0),
(891, 0),
(892, 0),
(893, 0),
(894, 0),
(895, 0),
(896, 0),
(897, 0),
(898, 0),
(899, 0),
(900, 0),
(901, 0),
(902, 0),
(903, 0),
(904, 0),
(905, 0),
(906, 0),
(907, 0),
(908, 0),
(909, 0),
(910, 0),
(911, 0),
(912, 0),
(913, 0),
(914, 0),
(915, 0),
(916, 0),
(917, 0),
(918, 0),
(919, 0),
(920, 0),
(921, 0),
(922, 0),
(923, 0),
(924, 0),
(925, 0),
(926, 0),
(927, 0),
(928, 0),
(929, 0),
(930, 0),
(931, 0),
(932, 0),
(933, 0),
(934, 0),
(935, 0),
(936, 0),
(937, 0),
(938, 0),
(939, 0),
(940, 0),
(941, 0),
(942, 0),
(943, 0),
(944, 0),
(945, 0),
(946, 0),
(947, 0),
(948, 0),
(949, 0),
(950, 0),
(951, 0),
(952, 0),
(953, 0),
(954, 0),
(955, 0),
(956, 0),
(957, 0),
(958, 0),
(959, 0),
(960, 0),
(961, 0),
(962, 0),
(963, 0),
(964, 0),
(965, 0),
(966, 0),
(967, 0),
(968, 0),
(969, 0),
(970, 0),
(971, 0),
(972, 0),
(973, 0),
(974, 0),
(975, 0),
(976, 0),
(977, 0),
(978, 0),
(979, 0),
(980, 0),
(981, 0),
(982, 0),
(983, 0),
(984, 0),
(985, 0),
(986, 0),
(987, 0),
(988, 0),
(989, 0),
(990, 0),
(991, 0),
(992, 0),
(993, 0),
(994, 0),
(995, 0),
(996, 0),
(997, 0),
(998, 0),
(999, 0);
INSERT INTO text_cp932_bits (i, b) VALUES
(1000, 0),
(1001, 0),
(1002, 0),
(1003, 0),
(1004, 0),
(1005, 0),
(1006, 0),
(1007, 0),
(1008, 0),
(1009, 0),
(1010, 0),
(1011, 0),
(1012, 0),
(1013, 0),
(1014, 0),
(1015, 0),
(1016, 0),
(1017, 0),
(1018, 0),
(1019, 0),
(1020, 0),
(1021, 0),
(1022, 0),
(1023, 0),
(1024, 0),
(1025, 0),
(1026, 33),
(1027, 51),
(1028, 99),
(1029, 0),
(1030, 13),
(1031, 8),
(1032, 0),
(1033, 0),
(1034, 0),
(1035, 0),
(1036, 0),
(1037, 0),
(1038, 0),
(1039, 0),
(1040, 0),
(1041, 0),
(1042, 0),
(1043, 0),
(1044, 0),
(1045, 0),
(1046, 0),
(1047, 0),
(1048, 0),
(1049, 0),
(1050, 0),
(1051, 0),
(1052, 0),
(1053, 0),
(1054, 0),
(1055, 0),
(1056, 8),
(1057, 0),
(1058, 64),
(1059, 0),
(1060, 2),
(1061, 8),
(1062, 0),
(1063, 0),
(1064, 0),
(1065, 0),
(1066, 0),
(1067, 0),
(1068, 255),
(1069, 3),
(1070, 255),
(1071, 3),
(1072, 0),
(1073, 0),
(1074, 15),
(1075, 0),
(1076, 0),
(1077, 0),
(1078, 0),
(1079, 0),
(1080, 0),
(1081, 0),
(1082, 20),
(1083, 0),
(1084, 0),
(1085, 0),
(1086, 0),
(1087, 0),
(1088, 141),
(1089, 9),
(1090, 2),
(1091, 228),
(1092, 161),
(1093, 95),
(1094, 48),
(1095, 32),
(1096, 0),
(1097, 0),
(1098, 4),
(1099, 0),
(1100, 195),
(1101, 12),
(1102, 0),
(1103, 0),
(1104, 204),
(1105, 0),
(1106, 0),
(1107, 0),
(1108, 32),
(1109, 0),
(1110, 0),
(1111, 128),
(1112, 0),
(1113, 0),
(1114, 0),
(1115, 0),
(1116, 0),
(1117, 0),
(1118, 0),
(1119, 0),
(1120, 0),
(1121, 0),
(1122, 4),
(1123, 0),
(1124, 0),
(1125, 0),
(1126, 0),
(1127, 0),
(1128, 0),
(1129, 0),
(1130, 0),
(1131, 0),
(1132, 0),
(1133, 0),
(1134, 0),
(1135, 0),
(1136, 0),
(1137, 0),
(1138, 0),
(1139, 0),
(1140, 0),
(1141, 0),
(1142, 0),
(1143, 0),
(1144, 0),
(1145, 0),
(1146, 0),
(1147, 0),
(1148, 0),
(1149, 0),
(1150, 0),
(1151, 0),
(1152, 0),
(1153, 0),
(1154, 0),
(1155, 0),
(1156, 0),
(1157, 0),
(1158, 0),
(1159, 0),
(1160, 0),
(1161, 0),
(1162, 0),
(1163, 0),
(1164, 255),
(1165, 255),
(1166, 15),
(1167, 0),
(1168, 0),
(1169, 0),
(1170, 0),
(1171, 0),
(1172, 0),
(1173, 0),
(1174, 0),
(1175, 0),
(1176, 0),
(1177, 0),
(1178, 0),
(1179, 0),
(1180, 0),
(1181, 0),
(1182, 0),
(1183, 0),
(1184, 15),
(1185, 144),
(1186, 153),
(1187, 57),
(1188, 57),
(1189, 153),
(1190, 153),
(1191, 153),
(1192, 4),
(1193, 8),
(1194, 0),
(1195, 0),
(1196, 0),
(1197, 0),
(1198, 0),
(1199, 0),
(1200, 0),
(1201, 0),
(1202, 0),
(1203, 0),
(1204, 3),
(1205, 0),
(1206, 12),
(1207, 48),
(1208, 192),
(1209, 200),
(1210, 0),
(1211, 0),
(1212, 0),
(1213, 128),
(1214, 0),
(1215, 0),
(1216, 96),
(1217, 0),
(1218, 0),
(1219, 0),
(1220, 0),
(1221, 0),
(1222, 0),
(1223, 0),
(1224, 5),
(1225, 0),
(1226, 0),
(1227, 0),
(1228, 0),
(1229, 164),
(1230, 0),
(1231, 0),
(1232, 0),
(1233, 0),
(1234, 0),
(1235, 0),
(1236, 0),
(1237, 0),
(1238, 0),
(1239, 0),
(1240, 0),
(1241, 0),
(1242, 0),
(1243, 0),
(1244, 0),
(1245, 0),
(1246, 0),
(1247, 0),
(1248, 0),
(1249, 0),
(1250, 0),
(1251, 0),
(1252, 0),
(1253, 0),
(1254, 0),
(1255, 0),
(1256, 0),
(1257, 0),
(1258, 0),
(1259, 0),
(1260, 0),
(1261, 0),
(1262, 0),
(1263, 0),
(1264, 0),
(1265, 0),
(1266, 0),
(1267, 0),
(1268, 0),
(1269, 0),
(1270, 0),
(1271, 0),
(1272, 0),
(1273, 0),
(1274, 0),
(1275, 0),
(1276, 0),
(1277, 0),
(1278, 0),
(1279, 0),
(1280, 0),
(1281, 0),
(1282, 0),
(1283, 0),
(1284, 0),
(1285, 0),
(1286, 0),
(1287, 0),
(1288, 0),
(1289, 0),
(1290, 0),
(1291, 0),
(1292, 0),
(1293, 0),
(1294, 0),
(1295, 0),
(1296, 0),
(1297, 0),
(1298, 0),
(1299, 0),
(1300, 0),
(1301, 0),
(1302, 0),
(1303, 0),
(1304, 0),
(1305, 0),
(1306, 0),
(1307, 0),
(1308, 0),
(1309, 0),
(1310, 0),
(1311, 0),
(1312, 0),
(1313, 0),
(1314, 0),
(1315, 0),
(1316, 0),
(1317, 0),
(1318, 0),
(1319, 0),
(1320, 0),
(1321, 0),
(1322, 0),
(1323, 0),
(1324, 0),
(1325, 0),
(1326, 0),
(1327, 0),
(1328, 0),
(1329, 0),
(1330, 0),
(1331, 0),
(1332, 0),
(1333, 0),
(1334, 0),
(1335, 0),
(1336, 0),
(1337, 0),
(1338, 0),
(1339, 0),
(1340, 0),
(1341, 0),
(1342, 0),
(1343, 0),
(1344, 0),
(1345, 0),
(1346, 0),
(1347, 0),
(1348, 0),
(1349, 0),
(1350, 0),
(1351, 0),
(1352, 0),
(1353, 0),
(1354, 0),
(1355, 0),
(1356, 0),
(1357, 0),
(1358, 0),
(1359, 0),
(1360, 0),
(1361, 0),
(1362, 0),
(1363, 0),
(1364, 0),
(1365, 0),
(1366, 0),
(1367, 0),
(1368, 0),
(1369, 0),
(1370, 0),
(1371, 0),
(1372, 0),
(1373, 0),
(1374, 0),
(1375, 0),
(1376, 0),
(1377, 0),
(1378, 0),
(1379, 0),
(1380, 0),
(1381, 0),
(1382, 0),
(1383, 0),
(1384, 0),
(1385, 0),
(1386, 0),
(1387, 0),
(1388, 0),
(1389, 0),
(1390, 0),
(1391, 0),
(1392, 0),
(1393, 0),
(1394, 0),
(1395, 0),
(1396, 0),
(1397, 0),
(1398, 0),
(1399, 0),
(1400, 0),
(1401, 0),
(1402, 0),
(1403, 0),
(1404, 0),
(1405, 0),
(1406, 0),
(1407, 0),
(1408, 0),
(1409, 0),
(1410, 0),
(1411, 0),
(1412, 0),
(1413, 0),
(1414, 0),
(1415, 0),
(1416, 0),
(1417, 0),
(1418, 0),
(1419, 0),
(1420, 0),
(1421, 0),
(1422, 0),
(1423, 0),
(1424, 0),
(1425, 0),
(1426, 0),
(1427, 0),
(1428, 0),
(1429, 0),
(1430, 0),
(1431, 0),
(1432, 0),
(1433, 0),
(1434, 0),
(1435, 0),
(1436, 0),
(1437, 0),
(1438, 0),
(1439, 0),
(1440, 0),
(1441, 0),
(1442, 0),
(1443, 0),
(1444, 0),
(1445, 0),
(1446, 0),
(1447, 0),
(1448, 0),
(1449, 0),
(1450, 0),
(1451, 0),
(1452, 0),
(1453, 0),
(1454, 0),
(1455, 0),
(1456, 0),
(1457, 0),
(1458, 0),
(1459, 0),
(1460, 0),
(1461, 0),
(1462, 0),
(1463, 0),
(1464, 0),
(1465, 0),
(1466, 0),
(1467, 0),
(1468, 0),
(1469, 0),
(1470, 0),
(1471, 0),
(1472, 0),
(1473, 0),
(1474, 0),
(1475, 0),
(1476, 0),
(1477, 0),
(1478, 0),
(1479, 0),
(1480, 0),
(1481, 0),
(1482, 0),
(1483, 0),
(1484, 0),
(1485, 0),
(1486, 0),
(1487, 0),
(1488, 0),
(1489, 0),
(1490, 0),
(1491, 0),
(1492, 0),
(1493, 0),
(1494, 0),
(1495, 0),
(1496, 0),
(1497, 0),
(1498, 0),
(1499, 0),
(1500, 0),
(1501, 0),
(1502, 0),
(1503, 0),
(1504, 0),
(1505, 0),
(1506, 0),
(1507, 0),
(1508, 0),
(1509, 0),
(1510, 0),
(1511, 0),
(1512, 0),
(1513, 0),
(1514, 0),
(1515, 0),
(1516, 0),
(1517, 0),
(1518, 0),
(1519, 0),
(1520, 0),
(1521, 0),
(1522, 0),
(1523, 0),
(1524, 0),
(1525, 0),
(1526, 0),
(1527, 0),
(1528, 0),
(1529, 0),
(1530, 0),
(1531, 0),
(1532, 0),
(1533, 0),
(1534, 0),
(1535, 0),
(1536, 239),
(1537, 255),
(1538, 63),
(1539, 160),
(1540, 0),
(1541, 0),
(1542, 0),
(1543, 0),
(1544, 254),
(1545, 255),
(1546, 255),
(1547, 255),
(1548, 255),
(1549, 255),
(1550, 255),
(1551, 255),
(1552, 255),
(1553, 255),
(1554, 15),
(1555, 120),
(1556, 254),
(1557, 255),
(1558, 255),
(1559, 255),
(1560, 255),
(1561, 255),
(1562, 255),
(1563, 255),
(1564, 255),
(1565, 255),
(1566, 127),
(1567, 120),
(1568, 0),
(1569, 0),
(1570, 0),
(1571, 0),
(1572, 0),
(1573, 0),
(1574, 0),
(1575, 0),
(1576, 0),
(1577, 0),
(1578, 0),
(1579, 0),
(1580, 0),
(1581, 0),
(1582, 0),
(1583, 0),
(1584, 0),
(1585, 0),
(1586, 0),
(1587, 0),
(1588, 0),
(1589, 0),
(1590, 0),
(1591, 0),
(1592, 0),
(1593, 0),
(1594, 0),
(1595, 0),
(1596, 0),
(1597, 0),
(1598, 0),
(1599, 0),
(1600, 0),
(1601, 0),
(1602, 0),
(1603, 0),
(1604, 0),
(1605, 0),
(1606, 6),
(1607, 2),
(1608, 0),
(1609, 0),
(1610, 0),
(1611, 0),
(1612, 0),
(1613, 0),
(1614, 0),
(1615, 0),
(1616, 0),
(1617, 0),
(1618, 0),
(1619, 0),
(1620, 240),
(1621, 1),
(1622, 0),
(1623, 0),
(1624, 0),
(1625, 0),
(1626, 0),
(1627, 0),
(1628, 0),
(1629, 0),
(1630, 0),
(1631, 0),
(1632, 8),
(1633, 32),
(1634, 16),
(1635, 1),
(1636, 204),
(1637, 8),
(1638, 64),
(1639, 8),
(1640, 0),
(1641, 38),
(1642, 130),
(1643, 0),
(1644, 0),
(1645, 0),
(1646, 0),
(1647, 120),
(1648, 0),
(1649, 192),
(1650, 0),
(1651, 112),
(1652, 2),
(1653, 0),
(1654, 0),
(1655, 0),
(1656, 16),
(1657, 32),
(1658, 0),
(1659, 0),
(1660, 0),
(1661, 0),
(1662, 0),
(1663, 0),
(1664, 0),
(1665, 0),
(1666, 0),
(1667, 0),
(1668, 0),
(1669, 0),
(1670, 0),
(1671, 0),
(1672, 0),
(1673, 0),
(1674, 0),
(1675, 0),
(1676, 0),
(1677, 0),
(1678, 0),
(1679, 0),
(1680, 0),
(1681, 0),
(1682, 0),
(1683, 0),
(1684, 0),
(1685, 0),
(1686, 0),
(1687, 0),
(1688, 0),
(1689, 0),
(1690, 0),
(1691, 0),
(1692, 0),
(1693, 0),
(1694, 0),
(1695, 0),
(1696, 0),
(1697, 0),
(1698, 0),
(1699, 0),
(1700, 0),
(1701, 0),
(1702, 0),
(1703, 0),
(1704, 0),
(1705, 0),
(1706, 0),
(1707, 0),
(1708, 0),
(1709, 0),
(1710, 0),
(1711, 0),
(1712, 0),
(1713, 0),
(1714, 0),
(1715, 0),
(1716, 0),
(1717, 0),
(1718, 0),
(1719, 0),
(1720, 0),
(1721, 0),
(1722, 0),
(1723, 0),
(1724, 0),
(1725, 0),
(1726, 0),
(1727, 0),
(1728, 0),
(1729, 0),
(1730, 0),
(1731, 0),
(1732, 0),
(1733, 0),
(1734, 0),
(1735, 0),
(1736, 0),
(1737, 0),
(1738, 0),
(1739, 0),
(1740, 0),
(1741, 0),
(1742, 0),
(1743, 0),
(1744, 0),
(1745, 0),
(1746, 0),
(1747, 0),
(1748, 0),
(1749, 0),
(1750, 0),
(1751, 0),
(1752, 0),
(1753, 0),
(1754, 0),
(1755, 0),
(1756, 0),
(1757, 0),
(1758, 0),
(1759, 0),
(1760, 0),
(1761, 0),
(1762, 0),
(1763, 0),
(1764, 0),
(1765, 0),
(1766, 0),
(1767, 0),
(1768, 0),
(1769, 0),
(1770, 0),
(1771, 0),
(1772, 0),
(1773, 0),
(1774, 0),
(1775, 0),
(1776, 0),
(1777, 0),
(1778, 0),
(1779, 0),
(1780, 0),
(1781, 0),
(1782, 0),
(1783, 0),
(1784, 0),
(1785, 0),
(1786, 0),
(1787, 0),
(1788, 0),
(1789, 0),
(1790, 0),
(1791, 0),
(1792, 0),
(1793, 0),
(1794, 0),
(1795, 0),
(1796, 0),
(1797, 0),
(1798, 0),
(1799, 0),
(1800, 0),
(1801, 0),
(1802, 0),
(1803, 0),
(1804, 0),
(1805, 0),
(1806, 0),
(1807, 0),
(1808, 0),
(1809, 0),
(1810, 0),
(1811, 0),
(1812, 0),
(1813, 0),
(1814, 0),
(1815, 0),
(1816, 0),
(1817, 0),
(1818, 0),
(1819, 0),
(1820, 0),
(1821, 0),
(1822, 0),
(1823, 0),
(1824, 0),
(1825, 0),
(1826, 0),
(1827, 0),
(1828, 0),
(1829, 0),
(1830, 0),
(1831, 0),
(1832, 0),
(1833, 0),
(1834, 0),
(1835, 0),
(1836, 0),
(1837, 0),
(1838, 0),
(1839, 0),
(1840, 0),
(1841, 0),
(1842, 0),
(1843, 0),
(1844, 0),
(1845, 0),
(1846, 0),
(1847, 0),
(1848, 0),
(1849, 0),
(1850, 0),
(1851, 0),
(1852, 0),
(1853, 0),
(1854, 0),
(1855, 0),
(1856, 0),
(1857, 0),
(1858, 0),
(1859, 0),
(1860, 0),
(1861, 0),
(1862, 0),
(1863, 0),
(1864, 0),
(1865, 0),
(1866, 0),
(1867, 0),
(1868, 0),
(1869, 0),
(1870, 0),
(1871, 0),
(1872, 0),
(1873, 0),
(1874, 0),
(1875, 0),
(1876, 0),
(1877, 0),
(1878, 0),
(1879, 0),
(1880, 0),
(1881, 0),
(1882, 0),
(1883, 0),
(1884, 0),
(1885, 0),
(1886, 0),
(1887, 0),
(1888, 0),
(1889, 0),
(1890, 0),
(1891, 0),
(1892, 0),
(1893, 0),
(1894, 0),
(1895, 0),
(1896, 0),
(1897, 0),
(1898, 0),
(1899, 0),
(1900, 0),
(1901, 0),
(1902, 0),
(1903, 0),
(1904, 0),
(1905, 0),
(1906, 0),
(1907, 0),
(1908, 0),
(1909, 0),
(1910, 0),
(1911, 0),
(1912, 0),
(1913, 0),
(1914, 0),
(1915, 0),
(1916, 0),
(1917, 0),
(1918, 0),
(1919, 0),
(1920, 0),
(1921, 0),
(1922, 0),
(1923, 0),
(1924, 0),
(1925, 0),
(1926, 0),
(1927, 0),
(1928, 0),
(1929, 0),
(1930, 0),
(1931, 0),
(1932, 0),
(1933, 0),
(1934, 0),
(1935, 0),
(1936, 0),
(1937, 0),
(1938, 0),
(1939, 0),
(1940, 0),
(1941, 0),
(1942, 0),
(1943, 0),
(1944, 0),
(1945, 0),
(1946, 0),
(1947, 0),
(1948, 0),
(1949, 0),
(1950, 0),
(1951, 0),
(1952, 0),
(1953, 0),
(1954, 0),
(1955, 0),
(1956, 0),
(1957, 0),
(1958, 0),
(1959, 0),
(1960, 0),
(1961, 0),
(1962, 0),
(1963, 0),
(1964, 0),
(1965, 0),
(1966, 0),
(1967, 0),
(1968, 0),
(1969, 0),
(1970, 0),
(1971, 0),
(1972, 0),
(1973, 0),
(1974, 0),
(1975, 0),
(1976, 0),
(1977, 0),
(1978, 0),
(1979, 0),
(1980, 0),
(1981, 0),
(1982, 0),
(1983, 0),
(1984, 0),
(1985, 0),
(1986, 0),
(1987, 0),
(1988, 0),
(1989, 0),
(1990, 0),
(1991, 0),
(1992, 0),
(1993, 0),
(1994, 0),
(1995, 0),
(1996, 0),
(1997, 0),
(1998, 0),
(1999, 0);
INSERT INTO text_cp932_bits (i, b) VALUES
(2000, 0),
(2001, 0),
(2002, 0),
(2003, 0),
(2004, 0),
(2005, 0),
(2006, 0),
(2007, 0),
(2008, 0),
(2009, 0),
(2010, 0),
(2011, 0),
(2012, 0),
(2013, 0),
(2014, 0),
(2015, 0),
(2016, 0),
(2017, 0),
(2018, 0),
(2019, 0),
(2020, 0),
(2021, 0),
(2022, 0),
(2023, 0),
(2024, 0),
(2025, 0),
(2026, 0),
(2027, 0),
(2028, 0),
(2029, 0),
(2030, 0),
(2031, 0),
(2032, 0),
(2033, 0),
(2034, 0),
(2035, 0),
(2036, 0),
(2037, 0),
(2038, 0),
(2039, 0),
(2040, 0),
(2041, 0),
(2042, 0),
(2043, 0),
(2044, 0),
(2045, 0),
(2046, 0),
(2047, 0),
(2048, 0),
(2049, 0),
(2050, 0),
(2051, 0),
(2052, 0),
(2053, 0),
(2054, 0),
(2055, 0),
(2056, 0),
(2057, 0),
(2058, 0),
(2059, 0),
(2060, 0),
(2061, 0),
(2062, 0),
(2063, 0),
(2064, 0),
(2065, 0),
(2066, 0),
(2067, 0),
(2068, 0),
(2069, 0),
(2070, 0),
(2071, 0),
(2072, 0),
(2073, 0),
(2074, 0),
(2075, 0),
(2076, 0),
(2077, 0),
(2078, 0),
(2079, 0),
(2080, 0),
(2081, 0),
(2082, 0),
(2083, 0),
(2084, 0),
(2085, 0),
(2086, 0),
(2087, 0),
(2088, 0),
(2089, 0),
(2090, 0),
(2091, 0),
(2092, 0),
(2093, 0),
(2094, 0),
(2095, 0),
(2096, 0),
(2097, 0),
(2098, 0),
(2099, 0),
(2100, 0),
(2101, 0),
(2102, 0),
(2103, 0),
(2104, 0),
(2105, 0),
(2106, 0),
(2107, 0),
(2108, 0),
(2109, 0),
(2110, 0),
(2111, 0),
(2112, 0),
(2113, 0),
(2114, 0),
(2115, 0),
(2116, 0),
(2117, 0),
(2118, 0),
(2119, 0),
(2120, 0),
(2121, 0),
(2122, 0),
(2123, 0),
(2124, 0),
(2125, 0),
(2126, 0),
(2127, 0),
(2128, 0),
(2129, 0),
(2130, 0),
(2131, 0),
(2132, 0),
(2133, 0),
(2134, 0),
(2135, 0),
(2136, 0),
(2137, 0),
(2138, 0),
(2139, 0),
(2140, 0),
(2141, 0),
(2142, 0),
(2143, 0),
(2144, 0),
(2145, 0),
(2146, 0),
(2147, 0),
(2148, 0),
(2149, 0),
(2150, 0),
(2151, 0),
(2152, 0),
(2153, 0),
(2154, 0),
(2155, 0),
(2156, 0),
(2157, 0),
(2158, 0),
(2159, 0),
(2160, 0),
(2161, 0),
(2162, 0),
(2163, 0),
(2164, 0),
(2165, 0),
(2166, 0),
(2167, 0),
(2168, 0),
(2169, 0),
(2170, 0),
(2171, 0),
(2172, 0),
(2173, 0),
(2174, 0),
(2175, 0),
(2176, 0),
(2177, 0),
(2178, 0),
(2179, 0),
(2180, 0),
(2181, 0),
(2182, 0),
(2183, 0),
(2184, 0),
(2185, 0),
(2186, 0),
(2187, 0),
(2188, 0),
(2189, 0),
(2190, 0),
(2191, 0),
(2192, 0),
(2193, 0),
(2194, 0),
(2195, 0),
(2196, 0),
(2197, 0),
(2198, 0),
(2199, 0),
(2200, 0),
(2201, 0),
(2202, 0),
(2203, 0),
(2204, 0),
(2205, 0),
(2206, 0),
(2207, 0),
(2208, 0),
(2209, 0),
(2210, 0),
(2211, 0),
(2212, 0),
(2213, 0),
(2214, 0),
(2215, 0),
(2216, 0),
(2217, 0),
(2218, 0),
(2219, 0),
(2220, 0),
(2221, 0),
(2222, 0),
(2223, 0),
(2224, 0),
(2225, 0),
(2226, 0),
(2227, 0),
(2228, 0),
(2229, 0),
(2230, 0),
(2231, 0),
(2232, 0),
(2233, 0),
(2234, 0),
(2235, 0),
(2236, 0),
(2237, 0),
(2238, 0),
(2239, 0),
(2240, 0),
(2241, 0),
(2242, 0),
(2243, 0),
(2244, 0),
(2245, 0),
(2246, 0),
(2247, 0),
(2248, 0),
(2249, 0),
(2250, 0),
(2251, 0),
(2252, 0),
(2253, 0),
(2254, 0),
(2255, 0),
(2256, 0),
(2257, 0),
(2258, 0),
(2259, 0),
(2260, 0),
(2261, 0),
(2262, 0),
(2263, 0),
(2264, 0),
(2265, 0),
(2266, 0),
(2267, 0),
(2268, 0),
(2269, 0),
(2270, 0),
(2271, 0),
(2272, 0),
(2273, 0),
(2274, 0),
(2275, 0),
(2276, 0),
(2277, 0),
(2278, 0),
(2279, 0),
(2280, 0),
(2281, 0),
(2282, 0),
(2283, 0),
(2284, 0),
(2285, 0),
(2286, 0),
(2287, 0),
(2288, 0),
(2289, 0),
(2290, 0),
(2291, 0),
(2292, 0),
(2293, 0),
(2294, 0),
(2295, 0),
(2296, 0),
(2297, 0),
(2298, 0),
(2299, 0),
(2300, 0),
(2301, 0),
(2302, 0),
(2303, 0),
(2304, 0),
(2305, 0),
(2306, 0),
(2307, 0),
(2308, 0),
(2309, 0),
(2310, 0),
(2311, 0),
(2312, 0),
(2313, 0),
(2314, 0),
(2315, 0),
(2316, 0),
(2317, 0),
(2318, 0),
(2319, 0),
(2320, 0),
(2321, 0),
(2322, 0),
(2323, 0),
(2324, 0),
(2325, 0),
(2326, 0),
(2327, 0),
(2328, 0),
(2329, 0),
(2330, 0),
(2331, 0),
(2332, 0),
(2333, 0),
(2334, 0),
(2335, 0),
(2336, 0),
(2337, 0),
(2338, 0),
(2339, 0),
(2340, 0),
(2341, 0),
(2342, 0),
(2343, 0),
(2344, 0),
(2345, 0),
(2346, 0),
(2347, 0),
(2348, 0),
(2349, 0),
(2350, 0),
(2351, 0),
(2352, 0),
(2353, 0),
(2354, 0),
(2355, 0),
(2356, 0),
(2357, 0),
(2358, 0),
(2359, 0),
(2360, 0),
(2361, 0),
(2362, 0),
(2363, 0),
(2364, 0),
(2365, 0),
(2366, 0),
(2367, 0),
(2368, 0),
(2369, 0),
(2370, 0),
(2371, 0),
(2372, 0),
(2373, 0),
(2374, 0),
(2375, 0),
(2376, 0),
(2377, 0),
(2378, 0),
(2379, 0),
(2380, 0),
(2381, 0),
(2382, 0),
(2383, 0),
(2384, 0),
(2385, 0),
(2386, 0),
(2387, 0),
(2388, 0),
(2389, 0),
(2390, 0),
(2391, 0),
(2392, 0),
(2393, 0),
(2394, 0),
(2395, 0),
(2396, 0),
(2397, 0),
(2398, 0),
(2399, 0),
(2400, 0),
(2401, 0),
(2402, 0),
(2403, 0),
(2404, 0),
(2405, 0),
(2406, 0),
(2407, 0),
(2408, 0),
(2409, 0),
(2410, 0),
(2411, 0),
(2412, 0),
(2413, 0),
(2414, 0),
(2415, 0),
(2416, 0),
(2417, 0),
(2418, 0),
(2419, 0),
(2420, 0),
(2421, 0),
(2422, 0),
(2423, 0),
(2424, 0),
(2425, 0),
(2426, 0),
(2427, 0),
(2428, 0),
(2429, 0),
(2430, 0),
(2431, 0),
(2432, 0),
(2433, 0),
(2434, 0),
(2435, 0),
(2436, 0),
(2437, 0),
(2438, 0),
(2439, 0),
(2440, 0),
(2441, 0),
(2442, 0),
(2443, 0),
(2444, 0),
(2445, 0),
(2446, 0),
(2447, 0),
(2448, 0),
(2449, 0),
(2450, 0),
(2451, 0),
(2452, 0),
(2453, 0),
(2454, 0),
(2455, 0),
(2456, 0),
(2457, 0),
(2458, 0),
(2459, 0),
(2460, 0),
(2461, 0),
(2462, 0),
(2463, 0),
(2464, 0),
(2465, 0),
(2466, 0),
(2467, 0),
(2468, 0),
(2469, 0),
(2470, 0),
(2471, 0),
(2472, 0),
(2473, 0),
(2474, 0),
(2475, 0),
(2476, 0),
(2477, 0),
(2478, 0),
(2479, 0),
(2480, 0),
(2481, 0),
(2482, 0),
(2483, 0),
(2484, 0),
(2485, 0),
(2486, 0),
(2487, 0),
(2488, 0),
(2489, 0),
(2490, 0),
(2491, 0),
(2492, 0),
(2493, 0),
(2494, 0),
(2495, 0),
(2496, 139),
(2497, 111),
(2498, 243),
(2499, 67),
(2500, 66),
(2501, 37),
(2502, 70),
(2503, 155),
(2504, 44),
(2505, 232),
(2506, 224),
(2507, 227),
(2508, 4),
(2509, 0),
(2510, 10),
(2511, 64),
(2512, 101),
(2513, 95),
(2514, 54),
(2515, 219),
(2516, 119),
(2517, 121),
(2518, 73),
(2519, 4),
(2520, 215),
(2521, 236),
(2522, 240),
(2523, 227),
(2524, 58),
(2525, 96),
(2526, 197),
(2527, 24),
(2528, 11),
(2529, 230),
(2530, 3),
(2531, 52),
(2532, 0),
(2533, 128),
(2534, 81),
(2535, 55),
(2536, 200),
(2537, 224),
(2538, 235),
(2539, 126),
(2540, 0),
(2541, 130),
(2542, 105),
(2543, 152),
(2544, 72),
(2545, 173),
(2546, 86),
(2547, 45),
(2548, 3),
(2549, 232),
(2550, 96),
(2551, 128),
(2552, 28),
(2553, 102),
(2554, 147),
(2555, 173),
(2556, 58),
(2557, 192),
(2558, 104),
(2559, 197),
(2560, 96),
(2561, 170),
(2562, 86),
(2563, 198),
(2564, 126),
(2565, 63),
(2566, 64),
(2567, 2),
(2568, 205),
(2569, 131),
(2570, 97),
(2571, 20),
(2572, 32),
(2573, 16),
(2574, 117),
(2575, 33),
(2576, 33),
(2577, 32),
(2578, 18),
(2579, 7),
(2580, 0),
(2581, 48),
(2582, 188),
(2583, 64),
(2584, 36),
(2585, 166),
(2586, 98),
(2587, 69),
(2588, 168),
(2589, 96),
(2590, 48),
(2591, 10),
(2592, 23),
(2593, 2),
(2594, 116),
(2595, 133),
(2596, 2),
(2597, 4),
(2598, 132),
(2599, 156),
(2600, 251),
(2601, 127),
(2602, 21),
(2603, 20),
(2604, 52),
(2605, 127),
(2606, 226),
(2607, 17),
(2608, 101),
(2609, 182),
(2610, 239),
(2611, 34),
(2612, 117),
(2613, 31),
(2614, 255),
(2615, 96),
(2616, 112),
(2617, 58),
(2618, 64),
(2619, 56),
(2620, 195),
(2621, 54),
(2622, 99),
(2623, 103),
(2624, 217),
(2625, 77),
(2626, 178),
(2627, 32),
(2628, 176),
(2629, 70),
(2630, 201),
(2631, 15),
(2632, 152),
(2633, 188),
(2634, 80),
(2635, 72),
(2636, 56),
(2637, 134),
(2638, 63),
(2639, 160),
(2640, 136),
(2641, 35),
(2642, 22),
(2643, 152),
(2644, 73),
(2645, 190),
(2646, 50),
(2647, 82),
(2648, 171),
(2649, 34),
(2650, 164),
(2651, 235),
(2652, 221),
(2653, 0),
(2654, 44),
(2655, 199),
(2656, 231),
(2657, 161),
(2658, 225),
(2659, 38),
(2660, 27),
(2661, 132),
(2662, 10),
(2663, 143),
(2664, 235),
(2665, 39),
(2666, 158),
(2667, 85),
(2668, 65),
(2669, 194),
(2670, 191),
(2671, 137),
(2672, 20),
(2673, 0),
(2674, 72),
(2675, 133),
(2676, 97),
(2677, 99),
(2678, 77),
(2679, 8),
(2680, 12),
(2681, 127),
(2682, 208),
(2683, 170),
(2684, 62),
(2685, 255),
(2686, 207),
(2687, 5),
(2688, 26),
(2689, 255),
(2690, 3),
(2691, 168),
(2692, 65),
(2693, 122),
(2694, 64),
(2695, 123),
(2696, 69),
(2697, 71),
(2698, 2),
(2699, 128),
(2700, 0),
(2701, 5),
(2702, 235),
(2703, 56),
(2704, 81),
(2705, 220),
(2706, 5),
(2707, 16),
(2708, 52),
(2709, 155),
(2710, 12),
(2711, 113),
(2712, 151),
(2713, 3),
(2714, 0),
(2715, 1),
(2716, 102),
(2717, 99),
(2718, 4),
(2719, 164),
(2720, 208),
(2721, 128),
(2722, 81),
(2723, 0),
(2724, 0),
(2725, 192),
(2726, 10),
(2727, 67),
(2728, 113),
(2729, 144),
(2730, 200),
(2731, 48),
(2732, 8),
(2733, 0),
(2734, 0),
(2735, 88),
(2736, 217),
(2737, 14),
(2738, 0),
(2739, 247),
(2740, 128),
(2741, 95),
(2742, 65),
(2743, 0),
(2744, 176),
(2745, 0),
(2746, 16),
(2747, 148),
(2748, 24),
(2749, 0),
(2750, 128),
(2751, 98),
(2752, 64),
(2753, 2),
(2754, 208),
(2755, 9),
(2756, 0),
(2757, 130),
(2758, 86),
(2759, 1),
(2760, 4),
(2761, 80),
(2762, 1),
(2763, 8),
(2764, 16),
(2765, 29),
(2766, 16),
(2767, 5),
(2768, 193),
(2769, 132),
(2770, 16),
(2771, 0),
(2772, 37),
(2773, 64),
(2774, 80),
(2775, 16),
(2776, 15),
(2777, 65),
(2778, 138),
(2779, 77),
(2780, 9),
(2781, 64),
(2782, 13),
(2783, 166),
(2784, 25),
(2785, 171),
(2786, 76),
(2787, 145),
(2788, 192),
(2789, 33),
(2790, 129),
(2791, 9),
(2792, 133),
(2793, 196),
(2794, 3),
(2795, 2),
(2796, 114),
(2797, 6),
(2798, 0),
(2799, 128),
(2800, 4),
(2801, 11),
(2802, 8),
(2803, 0),
(2804, 29),
(2805, 20),
(2806, 9),
(2807, 0),
(2808, 201),
(2809, 73),
(2810, 92),
(2811, 144),
(2812, 9),
(2813, 0),
(2814, 144),
(2815, 22),
(2816, 101),
(2817, 12),
(2818, 32),
(2819, 34),
(2820, 18),
(2821, 132),
(2822, 51),
(2823, 36),
(2824, 3),
(2825, 12),
(2826, 150),
(2827, 71),
(2828, 4),
(2829, 10),
(2830, 37),
(2831, 66),
(2832, 40),
(2833, 0),
(2834, 136),
(2835, 208),
(2836, 0),
(2837, 73),
(2838, 12),
(2839, 79),
(2840, 162),
(2841, 20),
(2842, 170),
(2843, 211),
(2844, 48),
(2845, 216),
(2846, 135),
(2847, 62),
(2848, 4),
(2849, 142),
(2850, 97),
(2851, 31),
(2852, 164),
(2853, 126),
(2854, 134),
(2855, 65),
(2856, 144),
(2857, 195),
(2858, 187),
(2859, 45),
(2860, 173),
(2861, 87),
(2862, 24),
(2863, 33),
(2864, 30),
(2865, 36),
(2866, 72),
(2867, 42),
(2868, 56),
(2869, 17),
(2870, 4),
(2871, 78),
(2872, 64),
(2873, 10),
(2874, 27),
(2875, 22),
(2876, 96),
(2877, 13),
(2878, 64),
(2879, 136),
(2880, 10),
(2881, 2),
(2882, 2),
(2883, 149),
(2884, 33),
(2885, 130),
(2886, 96),
(2887, 16),
(2888, 67),
(2889, 2),
(2890, 0),
(2891, 4),
(2892, 68),
(2893, 20),
(2894, 0),
(2895, 128),
(2896, 0),
(2897, 0),
(2898, 4),
(2899, 12),
(2900, 0),
(2901, 0),
(2902, 0),
(2903, 112),
(2904, 6),
(2905, 26),
(2906, 193),
(2907, 0),
(2908, 74),
(2909, 2),
(2910, 0),
(2911, 12),
(2912, 0),
(2913, 26),
(2914, 64),
(2915, 0),
(2916, 4),
(2917, 20),
(2918, 69),
(2919, 64),
(2920, 41),
(2921, 0),
(2922, 243),
(2923, 189),
(2924, 120),
(2925, 10),
(2926, 43),
(2927, 5),
(2928, 169),
(2929, 187),
(2930, 160),
(2931, 191),
(2932, 124),
(2933, 64),
(2934, 121),
(2935, 131),
(2936, 253),
(2937, 18),
(2938, 29),
(2939, 233),
(2940, 246),
(2941, 91),
(2942, 105),
(2943, 197),
(2944, 246),
(2945, 239),
(2946, 74),
(2947, 68),
(2948, 21),
(2949, 33),
(2950, 2),
(2951, 255),
(2952, 99),
(2953, 237),
(2954, 43),
(2955, 64),
(2956, 51),
(2957, 208),
(2958, 66),
(2959, 2),
(2960, 0),
(2961, 16),
(2962, 19),
(2963, 0),
(2964, 66),
(2965, 27),
(2966, 202),
(2967, 93),
(2968, 160),
(2969, 0),
(2970, 0),
(2971, 2),
(2972, 3),
(2973, 167),
(2974, 97),
(2975, 44),
(2976, 128),
(2977, 72),
(2978, 242),
(2979, 143),
(2980, 132),
(2981, 2),
(2982, 0),
(2983, 0),
(2984, 4),
(2985, 88),
(2986, 13),
(2987, 16),
(2988, 0),
(2989, 178),
(2990, 72),
(2991, 0),
(2992, 148),
(2993, 24),
(2994, 1),
(2995, 32),
(2996, 4),
(2997, 80),
(2998, 128),
(2999, 55);
INSERT INTO text_cp932_bits (i, b) VALUES
(3000, 0),
(3001, 50),
(3002, 77),
(3003, 104),
(3004, 234),
(3005, 73),
(3006, 190),
(3007, 104),
(3008, 76),
(3009, 24),
(3010, 66),
(3011, 46),
(3012, 32),
(3013, 168),
(3014, 201),
(3015, 33),
(3016, 185),
(3017, 80),
(3018, 176),
(3019, 128),
(3020, 30),
(3021, 0),
(3022, 124),
(3023, 255),
(3024, 154),
(3025, 132),
(3026, 224),
(3027, 20),
(3028, 193),
(3029, 40),
(3030, 224),
(3031, 1),
(3032, 14),
(3033, 135),
(3034, 73),
(3035, 172),
(3036, 15),
(3037, 19),
(3038, 219),
(3039, 221),
(3040, 26),
(3041, 190),
(3042, 251),
(3043, 137),
(3044, 226),
(3045, 162),
(3046, 178),
(3047, 81),
(3048, 34),
(3049, 85),
(3050, 202),
(3051, 50),
(3052, 198),
(3053, 62),
(3054, 139),
(3055, 146),
(3056, 191),
(3057, 29),
(3058, 143),
(3059, 67),
(3060, 3),
(3061, 103),
(3062, 152),
(3063, 50),
(3064, 40),
(3065, 48),
(3066, 192),
(3067, 115),
(3068, 17),
(3069, 8),
(3070, 35),
(3071, 169),
(3072, 0),
(3073, 192),
(3074, 101),
(3075, 58),
(3076, 227),
(3077, 143),
(3078, 2),
(3079, 4),
(3080, 78),
(3081, 44),
(3082, 37),
(3083, 166),
(3084, 61),
(3085, 191),
(3086, 161),
(3087, 0),
(3088, 58),
(3089, 62),
(3090, 212),
(3091, 140),
(3092, 201),
(3093, 6),
(3094, 124),
(3095, 49),
(3096, 224),
(3097, 0),
(3098, 42),
(3099, 213),
(3100, 139),
(3101, 1),
(3102, 223),
(3103, 14),
(3104, 75),
(3105, 227),
(3106, 34),
(3107, 140),
(3108, 131),
(3109, 17),
(3110, 145),
(3111, 240),
(3112, 148),
(3113, 125),
(3114, 40),
(3115, 167),
(3116, 172),
(3117, 201),
(3118, 251),
(3119, 64),
(3120, 132),
(3121, 68),
(3122, 83),
(3123, 7),
(3124, 144),
(3125, 90),
(3126, 68),
(3127, 68),
(3128, 200),
(3129, 63),
(3130, 1),
(3131, 0),
(3132, 72),
(3133, 0),
(3134, 212),
(3135, 245),
(3136, 1),
(3137, 119),
(3138, 95),
(3139, 236),
(3140, 66),
(3141, 196),
(3142, 29),
(3143, 137),
(3144, 131),
(3145, 107),
(3146, 40),
(3147, 73),
(3148, 9),
(3149, 65),
(3150, 66),
(3151, 210),
(3152, 29),
(3153, 6),
(3154, 254),
(3155, 89),
(3156, 64),
(3157, 24),
(3158, 34),
(3159, 58),
(3160, 228),
(3161, 183),
(3162, 159),
(3163, 59),
(3164, 3),
(3165, 240),
(3166, 234),
(3167, 192),
(3168, 134),
(3169, 19),
(3170, 2),
(3171, 130),
(3172, 128),
(3173, 137),
(3174, 0),
(3175, 228),
(3176, 0),
(3177, 178),
(3178, 161),
(3179, 16),
(3180, 128),
(3181, 75),
(3182, 196),
(3183, 12),
(3184, 9),
(3185, 211),
(3186, 68),
(3187, 137),
(3188, 175),
(3189, 31),
(3190, 52),
(3191, 72),
(3192, 89),
(3193, 130),
(3194, 69),
(3195, 12),
(3196, 10),
(3197, 66),
(3198, 112),
(3199, 4),
(3200, 64),
(3201, 160),
(3202, 200),
(3203, 16),
(3204, 64),
(3205, 49),
(3206, 80),
(3207, 68),
(3208, 4),
(3209, 64),
(3210, 0),
(3211, 1),
(3212, 129),
(3213, 130),
(3214, 64),
(3215, 5),
(3216, 8),
(3217, 1),
(3218, 44),
(3219, 100),
(3220, 48),
(3221, 106),
(3222, 5),
(3223, 26),
(3224, 166),
(3225, 96),
(3226, 20),
(3227, 5),
(3228, 207),
(3229, 144),
(3230, 86),
(3231, 100),
(3232, 33),
(3233, 0),
(3234, 0),
(3235, 49),
(3236, 24),
(3237, 156),
(3238, 240),
(3239, 203),
(3240, 32),
(3241, 225),
(3242, 226),
(3243, 99),
(3244, 76),
(3245, 16),
(3246, 181),
(3247, 1),
(3248, 140),
(3249, 83),
(3250, 131),
(3251, 154),
(3252, 178),
(3253, 184),
(3254, 129),
(3255, 50),
(3256, 122),
(3257, 152),
(3258, 132),
(3259, 10),
(3260, 231),
(3261, 51),
(3262, 2),
(3263, 12),
(3264, 205),
(3265, 214),
(3266, 56),
(3267, 208),
(3268, 177),
(3269, 225),
(3270, 114),
(3271, 152),
(3272, 30),
(3273, 138),
(3274, 132),
(3275, 226),
(3276, 244),
(3277, 195),
(3278, 89),
(3279, 4),
(3280, 154),
(3281, 67),
(3282, 194),
(3283, 35),
(3284, 69),
(3285, 72),
(3286, 20),
(3287, 211),
(3288, 146),
(3289, 2),
(3290, 64),
(3291, 54),
(3292, 65),
(3293, 2),
(3294, 189),
(3295, 255),
(3296, 9),
(3297, 235),
(3298, 240),
(3299, 232),
(3300, 192),
(3301, 125),
(3302, 210),
(3303, 165),
(3304, 66),
(3305, 194),
(3306, 75),
(3307, 210),
(3308, 127),
(3309, 164),
(3310, 175),
(3311, 208),
(3312, 160),
(3313, 26),
(3314, 161),
(3315, 52),
(3316, 71),
(3317, 130),
(3318, 216),
(3319, 11),
(3320, 83),
(3321, 196),
(3322, 27),
(3323, 101),
(3324, 148),
(3325, 210),
(3326, 58),
(3327, 200),
(3328, 30),
(3329, 0),
(3330, 200),
(3331, 64),
(3332, 6),
(3333, 14),
(3334, 20),
(3335, 51),
(3336, 95),
(3337, 97),
(3338, 31),
(3339, 178),
(3340, 136),
(3341, 0),
(3342, 208),
(3343, 192),
(3344, 42),
(3345, 160),
(3346, 152),
(3347, 168),
(3348, 197),
(3349, 161),
(3350, 107),
(3351, 22),
(3352, 80),
(3353, 175),
(3354, 180),
(3355, 133),
(3356, 139),
(3357, 192),
(3358, 4),
(3359, 6),
(3360, 51),
(3361, 249),
(3362, 4),
(3363, 30),
(3364, 110),
(3365, 5),
(3366, 81),
(3367, 162),
(3368, 0),
(3369, 4),
(3370, 56),
(3371, 118),
(3372, 7),
(3373, 237),
(3374, 184),
(3375, 115),
(3376, 6),
(3377, 68),
(3378, 50),
(3379, 25),
(3380, 129),
(3381, 64),
(3382, 22),
(3383, 200),
(3384, 138),
(3385, 124),
(3386, 9),
(3387, 99),
(3388, 132),
(3389, 41),
(3390, 4),
(3391, 170),
(3392, 36),
(3393, 28),
(3394, 156),
(3395, 202),
(3396, 14),
(3397, 78),
(3398, 97),
(3399, 39),
(3400, 208),
(3401, 9),
(3402, 0),
(3403, 131),
(3404, 70),
(3405, 8),
(3406, 12),
(3407, 193),
(3408, 17),
(3409, 96),
(3410, 129),
(3411, 16),
(3412, 13),
(3413, 84),
(3414, 8),
(3415, 9),
(3416, 14),
(3417, 0),
(3418, 10),
(3419, 204),
(3420, 20),
(3421, 5),
(3422, 0),
(3423, 12),
(3424, 48),
(3425, 4),
(3426, 68),
(3427, 160),
(3428, 139),
(3429, 0),
(3430, 132),
(3431, 103),
(3432, 136),
(3433, 82),
(3434, 25),
(3435, 138),
(3436, 94),
(3437, 134),
(3438, 24),
(3439, 139),
(3440, 89),
(3441, 46),
(3442, 96),
(3443, 65),
(3444, 16),
(3445, 140),
(3446, 190),
(3447, 156),
(3448, 97),
(3449, 104),
(3450, 92),
(3451, 137),
(3452, 0),
(3453, 152),
(3454, 8),
(3455, 0),
(3456, 0),
(3457, 129),
(3458, 154),
(3459, 8),
(3460, 24),
(3461, 0),
(3462, 144),
(3463, 193),
(3464, 7),
(3465, 64),
(3466, 161),
(3467, 244),
(3468, 5),
(3469, 133),
(3470, 13),
(3471, 100),
(3472, 78),
(3473, 49),
(3474, 77),
(3475, 14),
(3476, 6),
(3477, 72),
(3478, 10),
(3479, 255),
(3480, 50),
(3481, 22),
(3482, 168),
(3483, 46),
(3484, 46),
(3485, 133),
(3486, 11),
(3487, 0),
(3488, 16),
(3489, 24),
(3490, 132),
(3491, 202),
(3492, 32),
(3493, 14),
(3494, 108),
(3495, 105),
(3496, 50),
(3497, 0),
(3498, 0),
(3499, 22),
(3500, 88),
(3501, 214),
(3502, 144),
(3503, 3),
(3504, 160),
(3505, 81),
(3506, 104),
(3507, 26),
(3508, 0),
(3509, 144),
(3510, 36),
(3511, 17),
(3512, 225),
(3513, 152),
(3514, 38),
(3515, 67),
(3516, 82),
(3517, 93),
(3518, 174),
(3519, 31),
(3520, 160),
(3521, 15),
(3522, 40),
(3523, 174),
(3524, 251),
(3525, 250),
(3526, 0),
(3527, 87),
(3528, 8),
(3529, 100),
(3530, 64),
(3531, 153),
(3532, 128),
(3533, 200),
(3534, 68),
(3535, 192),
(3536, 5),
(3537, 144),
(3538, 65),
(3539, 177),
(3540, 36),
(3541, 132),
(3542, 196),
(3543, 164),
(3544, 52),
(3545, 26),
(3546, 58),
(3547, 96),
(3548, 0),
(3549, 144),
(3550, 148),
(3551, 193),
(3552, 70),
(3553, 130),
(3554, 58),
(3555, 0),
(3556, 13),
(3557, 24),
(3558, 6),
(3559, 193),
(3560, 34),
(3561, 0),
(3562, 16),
(3563, 153),
(3564, 80),
(3565, 224),
(3566, 17),
(3567, 21),
(3568, 87),
(3569, 65),
(3570, 130),
(3571, 0),
(3572, 26),
(3573, 4),
(3574, 42),
(3575, 2),
(3576, 79),
(3577, 0),
(3578, 48),
(3579, 137),
(3580, 19),
(3581, 216),
(3582, 106),
(3583, 68),
(3584, 162),
(3585, 138),
(3586, 34),
(3587, 237),
(3588, 192),
(3589, 17),
(3590, 5),
(3591, 64),
(3592, 0),
(3593, 16),
(3594, 2),
(3595, 1),
(3596, 8),
(3597, 136),
(3598, 1),
(3599, 49),
(3600, 32),
(3601, 70),
(3602, 4),
(3603, 2),
(3604, 0),
(3605, 248),
(3606, 8),
(3607, 15),
(3608, 0),
(3609, 137),
(3610, 0),
(3611, 162),
(3612, 0),
(3613, 0),
(3614, 2),
(3615, 34),
(3616, 16),
(3617, 130),
(3618, 16),
(3619, 22),
(3620, 66),
(3621, 0),
(3622, 64),
(3623, 16),
(3624, 192),
(3625, 82),
(3626, 96),
(3627, 18),
(3628, 244),
(3629, 82),
(3630, 0),
(3631, 32),
(3632, 16),
(3633, 133),
(3634, 48),
(3635, 130),
(3636, 0),
(3637, 17),
(3638, 2),
(3639, 66),
(3640, 10),
(3641, 67),
(3642, 181),
(3643, 128),
(3644, 225),
(3645, 112),
(3646, 32),
(3647, 218),
(3648, 64),
(3649, 32),
(3650, 1),
(3651, 8),
(3652, 0),
(3653, 53),
(3654, 101),
(3655, 252),
(3656, 193),
(3657, 25),
(3658, 4),
(3659, 171),
(3660, 134),
(3661, 2),
(3662, 20),
(3663, 98),
(3664, 135),
(3665, 0),
(3666, 68),
(3667, 0),
(3668, 133),
(3669, 144),
(3670, 70),
(3671, 66),
(3672, 92),
(3673, 64),
(3674, 133),
(3675, 10),
(3676, 7),
(3677, 50),
(3678, 128),
(3679, 51),
(3680, 0),
(3681, 4),
(3682, 192),
(3683, 184),
(3684, 48),
(3685, 206),
(3686, 208),
(3687, 192),
(3688, 48),
(3689, 192),
(3690, 128),
(3691, 0),
(3692, 8),
(3693, 5),
(3694, 165),
(3695, 13),
(3696, 144),
(3697, 10),
(3698, 64),
(3699, 0),
(3700, 0),
(3701, 2),
(3702, 12),
(3703, 40),
(3704, 5),
(3705, 103),
(3706, 68),
(3707, 64),
(3708, 41),
(3709, 100),
(3710, 34),
(3711, 65),
(3712, 232),
(3713, 2),
(3714, 0),
(3715, 0),
(3716, 100),
(3717, 70),
(3718, 124),
(3719, 132),
(3720, 2),
(3721, 0),
(3722, 32),
(3723, 222),
(3724, 29),
(3725, 134),
(3726, 73),
(3727, 64),
(3728, 8),
(3729, 10),
(3730, 0),
(3731, 192),
(3732, 132),
(3733, 0),
(3734, 1),
(3735, 32),
(3736, 0),
(3737, 132),
(3738, 16),
(3739, 16),
(3740, 205),
(3741, 66),
(3742, 199),
(3743, 1),
(3744, 58),
(3745, 112),
(3746, 42),
(3747, 213),
(3748, 104),
(3749, 153),
(3750, 143),
(3751, 29),
(3752, 80),
(3753, 190),
(3754, 18),
(3755, 62),
(3756, 245),
(3757, 174),
(3758, 217),
(3759, 129),
(3760, 196),
(3761, 206),
(3762, 18),
(3763, 36),
(3764, 40),
(3765, 8),
(3766, 46),
(3767, 115),
(3768, 172),
(3769, 36),
(3770, 52),
(3771, 75),
(3772, 12),
(3773, 2),
(3774, 29),
(3775, 212),
(3776, 2),
(3777, 42),
(3778, 0),
(3779, 128),
(3780, 151),
(3781, 0),
(3782, 17),
(3783, 8),
(3784, 196),
(3785, 17),
(3786, 68),
(3787, 17),
(3788, 134),
(3789, 23),
(3790, 69),
(3791, 125),
(3792, 221),
(3793, 73),
(3794, 73),
(3795, 94),
(3796, 64),
(3797, 64),
(3798, 145),
(3799, 135),
(3800, 76),
(3801, 37),
(3802, 196),
(3803, 216),
(3804, 186),
(3805, 68),
(3806, 20),
(3807, 73),
(3808, 146),
(3809, 27),
(3810, 0),
(3811, 200),
(3812, 113),
(3813, 2),
(3814, 128),
(3815, 21),
(3816, 193),
(3817, 0),
(3818, 0),
(3819, 12),
(3820, 106),
(3821, 9),
(3822, 0),
(3823, 194),
(3824, 0),
(3825, 72),
(3826, 2),
(3827, 64),
(3828, 33),
(3829, 48),
(3830, 73),
(3831, 186),
(3832, 128),
(3833, 32),
(3834, 128),
(3835, 28),
(3836, 172),
(3837, 226),
(3838, 8),
(3839, 16),
(3840, 4),
(3841, 16),
(3842, 52),
(3843, 0),
(3844, 227),
(3845, 0),
(3846, 20),
(3847, 132),
(3848, 32),
(3849, 64),
(3850, 0),
(3851, 32),
(3852, 16),
(3853, 152),
(3854, 20),
(3855, 20),
(3856, 194),
(3857, 112),
(3858, 170),
(3859, 4),
(3860, 136),
(3861, 134),
(3862, 32),
(3863, 84),
(3864, 98),
(3865, 12),
(3866, 19),
(3867, 4),
(3868, 128),
(3869, 145),
(3870, 16),
(3871, 32),
(3872, 130),
(3873, 64),
(3874, 6),
(3875, 2),
(3876, 64),
(3877, 28),
(3878, 1),
(3879, 84),
(3880, 131),
(3881, 3),
(3882, 233),
(3883, 228),
(3884, 37),
(3885, 33),
(3886, 128),
(3887, 132),
(3888, 51),
(3889, 228),
(3890, 16),
(3891, 40),
(3892, 192),
(3893, 68),
(3894, 9),
(3895, 230),
(3896, 3),
(3897, 10),
(3898, 38),
(3899, 129),
(3900, 218),
(3901, 18),
(3902, 1),
(3903, 8),
(3904, 1),
(3905, 105),
(3906, 144),
(3907, 151),
(3908, 1),
(3909, 64),
(3910, 134),
(3911, 248),
(3912, 77),
(3913, 226),
(3914, 129),
(3915, 0),
(3916, 14),
(3917, 10),
(3918, 81),
(3919, 166),
(3920, 26),
(3921, 1),
(3922, 236),
(3923, 129),
(3924, 0),
(3925, 198),
(3926, 65),
(3927, 132),
(3928, 184),
(3929, 173),
(3930, 46),
(3931, 182),
(3932, 239),
(3933, 172),
(3934, 65),
(3935, 135),
(3936, 84),
(3937, 141),
(3938, 2),
(3939, 75),
(3940, 97),
(3941, 17),
(3942, 104),
(3943, 2),
(3944, 96),
(3945, 187),
(3946, 87),
(3947, 32),
(3948, 160),
(3949, 80),
(3950, 51),
(3951, 4),
(3952, 192),
(3953, 168),
(3954, 180),
(3955, 247),
(3956, 2),
(3957, 36),
(3958, 18),
(3959, 1),
(3960, 211),
(3961, 154),
(3962, 0),
(3963, 32),
(3964, 113),
(3965, 34),
(3966, 200),
(3967, 0),
(3968, 129),
(3969, 32),
(3970, 158),
(3971, 128),
(3972, 138),
(3973, 12),
(3974, 128),
(3975, 225),
(3976, 9),
(3977, 176),
(3978, 81),
(3979, 129),
(3980, 49),
(3981, 16),
(3982, 40),
(3983, 64),
(3984, 14),
(3985, 42),
(3986, 165),
(3987, 137),
(3988, 182),
(3989, 105),
(3990, 14),
(3991, 98),
(3992, 37),
(3993, 68),
(3994, 68),
(3995, 209),
(3996, 133),
(3997, 128),
(3998, 84),
(3999, 77);
INSERT INTO text_cp932_bits (i, b) VALUES
(4000, 117),
(4001, 44),
(4002, 177),
(4003, 31),
(4004, 7),
(4005, 216),
(4006, 45),
(4007, 134),
(4008, 124),
(4009, 217),
(4010, 65),
(4011, 88),
(4012, 78),
(4013, 65),
(4014, 110),
(4015, 34),
(4016, 0),
(4017, 130),
(4018, 8),
(4019, 158),
(4020, 13),
(4021, 248),
(4022, 183),
(4023, 237),
(4024, 128),
(4025, 140),
(4026, 102),
(4027, 117),
(4028, 19),
(4029, 147),
(4030, 20),
(4031, 8),
(4032, 50),
(4033, 14),
(4034, 4),
(4035, 200),
(4036, 78),
(4037, 72),
(4038, 166),
(4039, 110),
(4040, 74),
(4041, 44),
(4042, 116),
(4043, 102),
(4044, 192),
(4045, 38),
(4046, 1),
(4047, 186),
(4048, 12),
(4049, 215),
(4050, 93),
(4051, 24),
(4052, 0),
(4053, 0),
(4054, 0),
(4055, 0),
(4056, 0),
(4057, 0),
(4058, 0),
(4059, 0),
(4060, 0),
(4061, 0),
(4062, 0),
(4063, 0),
(4064, 0),
(4065, 0),
(4066, 0),
(4067, 0),
(4068, 0),
(4069, 0),
(4070, 64),
(4071, 5),
(4072, 160),
(4073, 112),
(4074, 51),
(4075, 129),
(4076, 129),
(4077, 79),
(4078, 165),
(4079, 3),
(4080, 236),
(4081, 85),
(4082, 16),
(4083, 100),
(4084, 26),
(4085, 195),
(4086, 68),
(4087, 35),
(4088, 98),
(4089, 20),
(4090, 52),
(4091, 0),
(4092, 67),
(4093, 10),
(4094, 9),
(4095, 26),
(4096, 123),
(4097, 24),
(4098, 165),
(4099, 19),
(4100, 2),
(4101, 1),
(4102, 72),
(4103, 168),
(4104, 64),
(4105, 4),
(4106, 68),
(4107, 197),
(4108, 6),
(4109, 129),
(4110, 221),
(4111, 226),
(4112, 240),
(4113, 26),
(4114, 72),
(4115, 45),
(4116, 38),
(4117, 182),
(4118, 22),
(4119, 4),
(4120, 88),
(4121, 80),
(4122, 64),
(4123, 110),
(4124, 50),
(4125, 128),
(4126, 18),
(4127, 49),
(4128, 228),
(4129, 7),
(4130, 0),
(4131, 12),
(4132, 8),
(4133, 130),
(4134, 10),
(4135, 66),
(4136, 64),
(4137, 72),
(4138, 59),
(4139, 128),
(4140, 96),
(4141, 72),
(4142, 19),
(4143, 135),
(4144, 13),
(4145, 133),
(4146, 40),
(4147, 52),
(4148, 25),
(4149, 3),
(4150, 41),
(4151, 229),
(4152, 69),
(4153, 35),
(4154, 10),
(4155, 135),
(4156, 169),
(4157, 37),
(4158, 24),
(4159, 92),
(4160, 166),
(4161, 119),
(4162, 197),
(4163, 217),
(4164, 0),
(4165, 94),
(4166, 232),
(4167, 3),
(4168, 129),
(4169, 0),
(4170, 0),
(4171, 167),
(4172, 84),
(4173, 205),
(4174, 198),
(4175, 65),
(4176, 0),
(4177, 40),
(4178, 4),
(4179, 162),
(4180, 96),
(4181, 184),
(4182, 10),
(4183, 43),
(4184, 32),
(4185, 0),
(4186, 158),
(4187, 218),
(4188, 234),
(4189, 8),
(4190, 26),
(4191, 14),
(4192, 126),
(4193, 66),
(4194, 192),
(4195, 17),
(4196, 8),
(4197, 137),
(4198, 118),
(4199, 3),
(4200, 33),
(4201, 134),
(4202, 5),
(4203, 1),
(4204, 4),
(4205, 0),
(4206, 168),
(4207, 152),
(4208, 160),
(4209, 70),
(4210, 72),
(4211, 196),
(4212, 5),
(4213, 13),
(4214, 34),
(4215, 32),
(4216, 162),
(4217, 84),
(4218, 72),
(4219, 145),
(4220, 1),
(4221, 138),
(4222, 215),
(4223, 40),
(4224, 152),
(4225, 120),
(4226, 8),
(4227, 0),
(4228, 5),
(4229, 22),
(4230, 34),
(4231, 49),
(4232, 64),
(4233, 67),
(4234, 128),
(4235, 8),
(4236, 78),
(4237, 250),
(4238, 162),
(4239, 6),
(4240, 20),
(4241, 8),
(4242, 17),
(4243, 146),
(4244, 2),
(4245, 32),
(4246, 20),
(4247, 155),
(4248, 82),
(4249, 46),
(4250, 67),
(4251, 22),
(4252, 0),
(4253, 80),
(4254, 16),
(4255, 144),
(4256, 65),
(4257, 0),
(4258, 186),
(4259, 133),
(4260, 66),
(4261, 48),
(4262, 32),
(4263, 32),
(4264, 11),
(4265, 79),
(4266, 168),
(4267, 7),
(4268, 8),
(4269, 47),
(4270, 128),
(4271, 64),
(4272, 145),
(4273, 5),
(4274, 147),
(4275, 26),
(4276, 80),
(4277, 223),
(4278, 1),
(4279, 6),
(4280, 2),
(4281, 162),
(4282, 33),
(4283, 48),
(4284, 48),
(4285, 6),
(4286, 128),
(4287, 78),
(4288, 196),
(4289, 12),
(4290, 200),
(4291, 4),
(4292, 4),
(4293, 160),
(4294, 1),
(4295, 128),
(4296, 0),
(4297, 96),
(4298, 49),
(4299, 212),
(4300, 128),
(4301, 8),
(4302, 2),
(4303, 10),
(4304, 0),
(4305, 28),
(4306, 40),
(4307, 0),
(4308, 24),
(4309, 142),
(4310, 65),
(4311, 0),
(4312, 208),
(4313, 106),
(4314, 16),
(4315, 202),
(4316, 16),
(4317, 242),
(4318, 0),
(4319, 75),
(4320, 77),
(4321, 39),
(4322, 6),
(4323, 21),
(4324, 32),
(4325, 2),
(4326, 144),
(4327, 136),
(4328, 0),
(4329, 90),
(4330, 168),
(4331, 130),
(4332, 73),
(4333, 69),
(4334, 80),
(4335, 129),
(4336, 4),
(4337, 32),
(4338, 0),
(4339, 128),
(4340, 4),
(4341, 136),
(4342, 8),
(4343, 44),
(4344, 209),
(4345, 8),
(4346, 5),
(4347, 0),
(4348, 1),
(4349, 128),
(4350, 196),
(4351, 74),
(4352, 160),
(4353, 224),
(4354, 98),
(4355, 0),
(4356, 142),
(4357, 0),
(4358, 66),
(4359, 10),
(4360, 85),
(4361, 48),
(4362, 140),
(4363, 106),
(4364, 14),
(4365, 9),
(4366, 165),
(4367, 224),
(4368, 6),
(4369, 41),
(4370, 196),
(4371, 66),
(4372, 20),
(4373, 72),
(4374, 179),
(4375, 128),
(4376, 62),
(4377, 128),
(4378, 48),
(4379, 179),
(4380, 2),
(4381, 1),
(4382, 60),
(4383, 115),
(4384, 148),
(4385, 20),
(4386, 13),
(4387, 112),
(4388, 32),
(4389, 12),
(4390, 64),
(4391, 9),
(4392, 26),
(4393, 48),
(4394, 64),
(4395, 192),
(4396, 81),
(4397, 164),
(4398, 148),
(4399, 192),
(4400, 202),
(4401, 141),
(4402, 200),
(4403, 5),
(4404, 194),
(4405, 150),
(4406, 12),
(4407, 164),
(4408, 1),
(4409, 0),
(4410, 4),
(4411, 52),
(4412, 200),
(4413, 0),
(4414, 16),
(4415, 1),
(4416, 13),
(4417, 85),
(4418, 205),
(4419, 169),
(4420, 40),
(4421, 36),
(4422, 218),
(4423, 28),
(4424, 66),
(4425, 1),
(4426, 55),
(4427, 72),
(4428, 77),
(4429, 122),
(4430, 15),
(4431, 18),
(4432, 180),
(4433, 50),
(4434, 42),
(4435, 69),
(4436, 251),
(4437, 49),
(4438, 5),
(4439, 210),
(4440, 148),
(4441, 184),
(4442, 68),
(4443, 220),
(4444, 215),
(4445, 104),
(4446, 202),
(4447, 69),
(4448, 151),
(4449, 80),
(4450, 209),
(4451, 46),
(4452, 67),
(4453, 25),
(4454, 8),
(4455, 66),
(4456, 2),
(4457, 210),
(4458, 72),
(4459, 157),
(4460, 64),
(4461, 152),
(4462, 151),
(4463, 160),
(4464, 9),
(4465, 84),
(4466, 77),
(4467, 6),
(4468, 0),
(4469, 0),
(4470, 0),
(4471, 0),
(4472, 0),
(4473, 0),
(4474, 0),
(4475, 0),
(4476, 0),
(4477, 0),
(4478, 0),
(4479, 0),
(4480, 0),
(4481, 0),
(4482, 0),
(4483, 0),
(4484, 0),
(4485, 0),
(4486, 128),
(4487, 132),
(4488, 66),
(4489, 85),
(4490, 33),
(4491, 4),
(4492, 6),
(4493, 28),
(4494, 0),
(4495, 23),
(4496, 36),
(4497, 118),
(4498, 16),
(4499, 97),
(4500, 135),
(4501, 255),
(4502, 221),
(4503, 185),
(4504, 159),
(4505, 101),
(4506, 10),
(4507, 92),
(4508, 93),
(4509, 36),
(4510, 17),
(4511, 60),
(4512, 176),
(4513, 173),
(4514, 93),
(4515, 0),
(4516, 0),
(4517, 0),
(4518, 0),
(4519, 0),
(4520, 0),
(4521, 0),
(4522, 0),
(4523, 0),
(4524, 208),
(4525, 40),
(4526, 219),
(4527, 0),
(4528, 34),
(4529, 4),
(4530, 0),
(4531, 2),
(4532, 8),
(4533, 1),
(4534, 8),
(4535, 68),
(4536, 4),
(4537, 152),
(4538, 64),
(4539, 172),
(4540, 10),
(4541, 141),
(4542, 40),
(4543, 144),
(4544, 0),
(4545, 135),
(4546, 1),
(4547, 224),
(4548, 0),
(4549, 4),
(4550, 49),
(4551, 0),
(4552, 148),
(4553, 23),
(4554, 33),
(4555, 130),
(4556, 25),
(4557, 0),
(4558, 84),
(4559, 16),
(4560, 178),
(4561, 44),
(4562, 26),
(4563, 2),
(4564, 2),
(4565, 156),
(4566, 3),
(4567, 64),
(4568, 96),
(4569, 189),
(4570, 4),
(4571, 136),
(4572, 12),
(4573, 8),
(4574, 0),
(4575, 121),
(4576, 40),
(4577, 22),
(4578, 60),
(4579, 186),
(4580, 64),
(4581, 134),
(4582, 8),
(4583, 203),
(4584, 116),
(4585, 114),
(4586, 128),
(4587, 144),
(4588, 30),
(4589, 0),
(4590, 0),
(4591, 0),
(4592, 0),
(4593, 0),
(4594, 0),
(4595, 216),
(4596, 136),
(4597, 225),
(4598, 135),
(4599, 156),
(4600, 52),
(4601, 64),
(4602, 18),
(4603, 4),
(4604, 100),
(4605, 174),
(4606, 145),
(4607, 39),
(4608, 107),
(4609, 232),
(4610, 251),
(4611, 230),
(4612, 143),
(4613, 64),
(4614, 102),
(4615, 83),
(4616, 166),
(4617, 238),
(4618, 127),
(4619, 83),
(4620, 171),
(4621, 227),
(4622, 228),
(4623, 181),
(4624, 159),
(4625, 134),
(4626, 2),
(4627, 0),
(4628, 72),
(4629, 133),
(4630, 34),
(4631, 1),
(4632, 2),
(4633, 68),
(4634, 0),
(4635, 72),
(4636, 22),
(4637, 33),
(4638, 160),
(4639, 32),
(4640, 4),
(4641, 0),
(4642, 36),
(4643, 2),
(4644, 128),
(4645, 32),
(4646, 5),
(4647, 0),
(4648, 0),
(4649, 126),
(4650, 84),
(4651, 1),
(4652, 44),
(4653, 22),
(4654, 172),
(4655, 1),
(4656, 132),
(4657, 42),
(4658, 133),
(4659, 16),
(4660, 20),
(4661, 140),
(4662, 48),
(4663, 5),
(4664, 195),
(4665, 251),
(4666, 195),
(4667, 253),
(4668, 250),
(4669, 96),
(4670, 96),
(4671, 144),
(4672, 64),
(4673, 100),
(4674, 51),
(4675, 64),
(4676, 0),
(4677, 18),
(4678, 144),
(4679, 150),
(4680, 49),
(4681, 75),
(4682, 131),
(4683, 78),
(4684, 212),
(4685, 0),
(4686, 130),
(4687, 65),
(4688, 41),
(4689, 1),
(4690, 106),
(4691, 29),
(4692, 128),
(4693, 32),
(4694, 128),
(4695, 2),
(4696, 0),
(4697, 128),
(4698, 173),
(4699, 2),
(4700, 145),
(4701, 38),
(4702, 12),
(4703, 159),
(4704, 68),
(4705, 128),
(4706, 1),
(4707, 103),
(4708, 111),
(4709, 217),
(4710, 36),
(4711, 12),
(4712, 16),
(4713, 41),
(4714, 208),
(4715, 24),
(4716, 1),
(4717, 80),
(4718, 33),
(4719, 80),
(4720, 0),
(4721, 16),
(4722, 208),
(4723, 4),
(4724, 144),
(4725, 112),
(4726, 1),
(4727, 2),
(4728, 72),
(4729, 1),
(4730, 195),
(4731, 97),
(4732, 50),
(4733, 1),
(4734, 0),
(4735, 1),
(4736, 136),
(4737, 0),
(4738, 25),
(4739, 7),
(4740, 2),
(4741, 8),
(4742, 98),
(4743, 5),
(4744, 50),
(4745, 1),
(4746, 14),
(4747, 76),
(4748, 5),
(4749, 4),
(4750, 161),
(4751, 240),
(4752, 2),
(4753, 0),
(4754, 0),
(4755, 0),
(4756, 0),
(4757, 0),
(4758, 0),
(4759, 0),
(4760, 0),
(4761, 0),
(4762, 0),
(4763, 0),
(4764, 0),
(4765, 0),
(4766, 0),
(4767, 0),
(4768, 0),
(4769, 0),
(4770, 0),
(4771, 0),
(4772, 0),
(4773, 0),
(4774, 0),
(4775, 0),
(4776, 0),
(4777, 0),
(4778, 0),
(4779, 0),
(4780, 0),
(4781, 0),
(4782, 128),
(4783, 0),
(4784, 141),
(4785, 142),
(4786, 94),
(4787, 3),
(4788, 189),
(4789, 33),
(4790, 4),
(4791, 90),
(4792, 136),
(4793, 52),
(4794, 112),
(4795, 17),
(4796, 38),
(4797, 0),
(4798, 0),
(4799, 0),
(4800, 0),
(4801, 0),
(4802, 0),
(4803, 16),
(4804, 2),
(4805, 197),
(4806, 4),
(4807, 136),
(4808, 21),
(4809, 184),
(4810, 1),
(4811, 248),
(4812, 124),
(4813, 20),
(4814, 237),
(4815, 37),
(4816, 96),
(4817, 237),
(4818, 176),
(4819, 59),
(4820, 137),
(4821, 133),
(4822, 215),
(4823, 27),
(4824, 243),
(4825, 122),
(4826, 98),
(4827, 26),
(4828, 12),
(4829, 13),
(4830, 197),
(4831, 10),
(4832, 209),
(4833, 229),
(4834, 74),
(4835, 82),
(4836, 144),
(4837, 4),
(4838, 13),
(4839, 107),
(4840, 92),
(4841, 163),
(4842, 102),
(4843, 82),
(4844, 87),
(4845, 43),
(4846, 18),
(4847, 22),
(4848, 114),
(4849, 168),
(4850, 1),
(4851, 17),
(4852, 73),
(4853, 41),
(4854, 24),
(4855, 0),
(4856, 72),
(4857, 9),
(4858, 8),
(4859, 16),
(4860, 0),
(4861, 96),
(4862, 108),
(4863, 136),
(4864, 110),
(4865, 145),
(4866, 143),
(4867, 5),
(4868, 18),
(4869, 48),
(4870, 144),
(4871, 57),
(4872, 64),
(4873, 248),
(4874, 176),
(4875, 73),
(4876, 160),
(4877, 136),
(4878, 27),
(4879, 0),
(4880, 0),
(4881, 0),
(4882, 0),
(4883, 0),
(4884, 0),
(4885, 133),
(4886, 66),
(4887, 0),
(4888, 88),
(4889, 0),
(4890, 0),
(4891, 152),
(4892, 4),
(4893, 234),
(4894, 20),
(4895, 112),
(4896, 40),
(4897, 22),
(4898, 29),
(4899, 97),
(4900, 147),
(4901, 81),
(4902, 0),
(4903, 96),
(4904, 36),
(4905, 26),
(4906, 167),
(4907, 0),
(4908, 0),
(4909, 0),
(4910, 0),
(4911, 0),
(4912, 0),
(4913, 0),
(4914, 192),
(4915, 67),
(4916, 32),
(4917, 113),
(4918, 24),
(4919, 16),
(4920, 114),
(4921, 1),
(4922, 39),
(4923, 169),
(4924, 4),
(4925, 96),
(4926, 6),
(4927, 137),
(4928, 34),
(4929, 192),
(4930, 12),
(4931, 2),
(4932, 0),
(4933, 9),
(4934, 129),
(4935, 64),
(4936, 45),
(4937, 96),
(4938, 160),
(4939, 140),
(4940, 52),
(4941, 14),
(4942, 0),
(4943, 0),
(4944, 0),
(4945, 0),
(4946, 0),
(4947, 0),
(4948, 0),
(4949, 33),
(4950, 1),
(4951, 17),
(4952, 17),
(4953, 128),
(4954, 26),
(4955, 211),
(4956, 76),
(4957, 236),
(4958, 146),
(4959, 8),
(4960, 64),
(4961, 0),
(4962, 0),
(4963, 133),
(4964, 172),
(4965, 199),
(4966, 6),
(4967, 24),
(4968, 62),
(4969, 224),
(4970, 18),
(4971, 5),
(4972, 0),
(4973, 128),
(4974, 52),
(4975, 0),
(4976, 8),
(4977, 192),
(4978, 206),
(4979, 128),
(4980, 1),
(4981, 109),
(4982, 18),
(4983, 10),
(4984, 65),
(4985, 134),
(4986, 86),
(4987, 8),
(4988, 30),
(4989, 1),
(4990, 39),
(4991, 0),
(4992, 81),
(4993, 55),
(4994, 61),
(4995, 8),
(4996, 50),
(4997, 224),
(4998, 5),
(4999, 78);
INSERT INTO text_cp932_bits (i, b) VALUES
(5000, 192),
(5001, 1),
(5002, 132),
(5003, 4),
(5004, 129),
(5005, 0),
(5006, 64),
(5007, 1),
(5008, 0),
(5009, 0),
(5010, 0),
(5011, 0),
(5012, 0),
(5013, 0),
(5014, 0),
(5015, 0),
(5016, 0),
(5017, 0),
(5018, 0),
(5019, 0),
(5020, 160),
(5021, 26),
(5022, 89),
(5023, 0),
(5024, 200),
(5025, 67),
(5026, 36),
(5027, 136),
(5028, 72),
(5029, 29),
(5030, 0),
(5031, 200),
(5032, 82),
(5033, 1),
(5034, 3),
(5035, 114),
(5036, 19),
(5037, 152),
(5038, 5),
(5039, 4),
(5040, 128),
(5041, 130),
(5042, 0),
(5043, 4),
(5044, 16),
(5045, 138),
(5046, 20),
(5047, 13),
(5048, 86),
(5049, 128),
(5050, 8),
(5051, 2),
(5052, 64),
(5053, 160),
(5054, 4),
(5055, 39),
(5056, 0),
(5057, 0),
(5058, 0),
(5059, 78),
(5060, 0),
(5061, 0),
(5062, 0),
(5063, 0),
(5064, 0),
(5065, 0),
(5066, 0),
(5067, 0),
(5068, 0),
(5069, 0),
(5070, 32),
(5071, 163),
(5072, 2),
(5073, 25),
(5074, 174),
(5075, 160),
(5076, 96),
(5077, 38),
(5078, 0),
(5079, 223),
(5080, 16),
(5081, 240),
(5082, 23),
(5083, 123),
(5084, 33),
(5085, 129),
(5086, 208),
(5087, 58),
(5088, 128),
(5089, 65),
(5090, 40),
(5091, 0),
(5092, 3),
(5093, 16),
(5094, 0),
(5095, 72),
(5096, 0),
(5097, 204),
(5098, 20),
(5099, 128),
(5100, 207),
(5101, 20),
(5102, 196),
(5103, 0),
(5104, 0),
(5105, 32),
(5106, 32),
(5107, 48),
(5108, 1),
(5109, 0),
(5110, 0),
(5111, 0),
(5112, 0),
(5113, 0),
(5114, 0),
(5115, 0),
(5116, 0),
(5117, 0),
(5118, 0),
(5119, 0),
(5120, 0),
(5121, 0),
(5122, 0),
(5123, 0),
(5124, 0),
(5125, 0),
(5126, 0),
(5127, 0),
(5128, 0),
(5129, 0),
(5130, 0),
(5131, 0),
(5132, 0),
(5133, 0),
(5134, 0),
(5135, 0),
(5136, 0),
(5137, 0),
(5138, 0),
(5139, 0),
(5140, 0),
(5141, 0),
(5142, 0),
(5143, 0),
(5144, 0),
(5145, 0),
(5146, 0),
(5147, 0),
(5148, 0),
(5149, 0),
(5150, 0),
(5151, 0),
(5152, 0),
(5153, 0),
(5154, 0),
(5155, 0),
(5156, 0),
(5157, 0),
(5158, 0),
(5159, 0),
(5160, 0),
(5161, 0),
(5162, 0),
(5163, 0),
(5164, 0),
(5165, 0),
(5166, 0),
(5167, 0),
(5168, 0),
(5169, 0),
(5170, 0),
(5171, 0),
(5172, 0),
(5173, 0),
(5174, 0),
(5175, 0),
(5176, 0),
(5177, 0),
(5178, 0),
(5179, 0),
(5180, 0),
(5181, 0),
(5182, 0),
(5183, 0),
(5184, 0),
(5185, 0),
(5186, 0),
(5187, 0),
(5188, 0),
(5189, 0),
(5190, 0),
(5191, 0),
(5192, 0),
(5193, 0),
(5194, 0),
(5195, 0),
(5196, 0),
(5197, 0),
(5198, 0),
(5199, 0),
(5200, 0),
(5201, 0),
(5202, 0),
(5203, 0),
(5204, 0),
(5205, 0),
(5206, 0),
(5207, 0),
(5208, 0),
(5209, 0),
(5210, 0),
(5211, 0),
(5212, 0),
(5213, 0),
(5214, 0),
(5215, 0),
(5216, 0),
(5217, 0),
(5218, 0),
(5219, 0),
(5220, 0),
(5221, 0),
(5222, 0),
(5223, 0),
(5224, 0),
(5225, 0),
(5226, 0),
(5227, 0),
(5228, 0),
(5229, 0),
(5230, 0),
(5231, 0),
(5232, 0),
(5233, 0),
(5234, 0),
(5235, 0),
(5236, 0),
(5237, 0),
(5238, 0),
(5239, 0),
(5240, 0),
(5241, 0),
(5242, 0),
(5243, 0),
(5244, 0),
(5245, 0),
(5246, 0),
(5247, 0),
(5248, 0),
(5249, 0),
(5250, 0),
(5251, 0),
(5252, 0),
(5253, 0),
(5254, 0),
(5255, 0),
(5256, 0),
(5257, 0),
(5258, 0),
(5259, 0),
(5260, 0),
(5261, 0),
(5262, 0),
(5263, 0),
(5264, 0),
(5265, 0),
(5266, 0),
(5267, 0),
(5268, 0),
(5269, 0),
(5270, 0),
(5271, 0),
(5272, 0),
(5273, 0),
(5274, 0),
(5275, 0),
(5276, 0),
(5277, 0),
(5278, 0),
(5279, 0),
(5280, 0),
(5281, 0),
(5282, 0),
(5283, 0),
(5284, 0),
(5285, 0),
(5286, 0),
(5287, 0),
(5288, 0),
(5289, 0),
(5290, 0),
(5291, 0),
(5292, 0),
(5293, 0),
(5294, 0),
(5295, 0),
(5296, 0),
(5297, 0),
(5298, 0),
(5299, 0),
(5300, 0),
(5301, 0),
(5302, 0),
(5303, 0),
(5304, 0),
(5305, 0),
(5306, 0),
(5307, 0),
(5308, 0),
(5309, 0),
(5310, 0),
(5311, 0),
(5312, 0),
(5313, 0),
(5314, 0),
(5315, 0),
(5316, 0),
(5317, 0),
(5318, 0),
(5319, 0),
(5320, 0),
(5321, 0),
(5322, 0),
(5323, 0),
(5324, 0),
(5325, 0),
(5326, 0),
(5327, 0),
(5328, 0),
(5329, 0),
(5330, 0),
(5331, 0),
(5332, 0),
(5333, 0),
(5334, 0),
(5335, 0),
(5336, 0),
(5337, 0),
(5338, 0),
(5339, 0),
(5340, 0),
(5341, 0),
(5342, 0),
(5343, 0),
(5344, 0),
(5345, 0),
(5346, 0),
(5347, 0),
(5348, 0),
(5349, 0),
(5350, 0),
(5351, 0),
(5352, 0),
(5353, 0),
(5354, 0),
(5355, 0),
(5356, 0),
(5357, 0),
(5358, 0),
(5359, 0),
(5360, 0),
(5361, 0),
(5362, 0),
(5363, 0),
(5364, 0),
(5365, 0),
(5366, 0),
(5367, 0),
(5368, 0),
(5369, 0),
(5370, 0),
(5371, 0),
(5372, 0),
(5373, 0),
(5374, 0),
(5375, 0),
(5376, 0),
(5377, 0),
(5378, 0),
(5379, 0),
(5380, 0),
(5381, 0),
(5382, 0),
(5383, 0),
(5384, 0),
(5385, 0),
(5386, 0),
(5387, 0),
(5388, 0),
(5389, 0),
(5390, 0),
(5391, 0),
(5392, 0),
(5393, 0),
(5394, 0),
(5395, 0),
(5396, 0),
(5397, 0),
(5398, 0),
(5399, 0),
(5400, 0),
(5401, 0),
(5402, 0),
(5403, 0),
(5404, 0),
(5405, 0),
(5406, 0),
(5407, 0),
(5408, 0),
(5409, 0),
(5410, 0),
(5411, 0),
(5412, 0),
(5413, 0),
(5414, 0),
(5415, 0),
(5416, 0),
(5417, 0),
(5418, 0),
(5419, 0),
(5420, 0),
(5421, 0),
(5422, 0),
(5423, 0),
(5424, 0),
(5425, 0),
(5426, 0),
(5427, 0),
(5428, 0),
(5429, 0),
(5430, 0),
(5431, 0),
(5432, 0),
(5433, 0),
(5434, 0),
(5435, 0),
(5436, 0),
(5437, 0),
(5438, 0),
(5439, 0),
(5440, 0),
(5441, 0),
(5442, 0),
(5443, 0),
(5444, 0),
(5445, 0),
(5446, 0),
(5447, 0),
(5448, 0),
(5449, 0),
(5450, 0),
(5451, 0),
(5452, 0),
(5453, 0),
(5454, 0),
(5455, 0),
(5456, 0),
(5457, 0),
(5458, 0),
(5459, 0),
(5460, 0),
(5461, 0),
(5462, 0),
(5463, 0),
(5464, 0),
(5465, 0),
(5466, 0),
(5467, 0),
(5468, 0),
(5469, 0),
(5470, 0),
(5471, 0),
(5472, 0),
(5473, 0),
(5474, 0),
(5475, 0),
(5476, 0),
(5477, 0),
(5478, 0),
(5479, 0),
(5480, 0),
(5481, 0),
(5482, 0),
(5483, 0),
(5484, 0),
(5485, 0),
(5486, 0),
(5487, 0),
(5488, 0),
(5489, 0),
(5490, 0),
(5491, 0),
(5492, 0),
(5493, 0),
(5494, 0),
(5495, 0),
(5496, 0),
(5497, 0),
(5498, 0),
(5499, 0),
(5500, 0),
(5501, 0),
(5502, 0),
(5503, 0),
(5504, 0),
(5505, 0),
(5506, 0),
(5507, 0),
(5508, 0),
(5509, 0),
(5510, 0),
(5511, 0),
(5512, 0),
(5513, 0),
(5514, 0),
(5515, 0),
(5516, 0),
(5517, 0),
(5518, 0),
(5519, 0),
(5520, 0),
(5521, 0),
(5522, 0),
(5523, 0),
(5524, 0),
(5525, 0),
(5526, 0),
(5527, 0),
(5528, 0),
(5529, 0),
(5530, 0),
(5531, 0),
(5532, 0),
(5533, 0),
(5534, 0),
(5535, 0),
(5536, 0),
(5537, 0),
(5538, 0),
(5539, 0),
(5540, 0),
(5541, 0),
(5542, 0),
(5543, 0),
(5544, 0),
(5545, 0),
(5546, 0),
(5547, 0),
(5548, 0),
(5549, 0),
(5550, 0),
(5551, 0),
(5552, 0),
(5553, 0),
(5554, 0),
(5555, 0),
(5556, 0),
(5557, 0),
(5558, 0),
(5559, 0),
(5560, 0),
(5561, 0),
(5562, 0),
(5563, 0),
(5564, 0),
(5565, 0),
(5566, 0),
(5567, 0),
(5568, 0),
(5569, 0),
(5570, 0),
(5571, 0),
(5572, 0),
(5573, 0),
(5574, 0),
(5575, 0),
(5576, 0),
(5577, 0),
(5578, 0),
(5579, 0),
(5580, 0),
(5581, 0),
(5582, 0),
(5583, 0),
(5584, 0),
(5585, 0),
(5586, 0),
(5587, 0),
(5588, 0),
(5589, 0),
(5590, 0),
(5591, 0),
(5592, 0),
(5593, 0),
(5594, 0),
(5595, 0),
(5596, 0),
(5597, 0),
(5598, 0),
(5599, 0),
(5600, 0),
(5601, 0),
(5602, 0),
(5603, 0),
(5604, 0),
(5605, 0),
(5606, 0),
(5607, 0),
(5608, 0),
(5609, 0),
(5610, 0),
(5611, 0),
(5612, 0),
(5613, 0),
(5614, 0),
(5615, 0),
(5616, 0),
(5617, 0),
(5618, 0),
(5619, 0),
(5620, 0),
(5621, 0),
(5622, 0),
(5623, 0),
(5624, 0),
(5625, 0),
(5626, 0),
(5627, 0),
(5628, 0),
(5629, 0),
(5630, 0),
(5631, 0),
(5632, 0),
(5633, 0),
(5634, 0),
(5635, 0),
(5636, 0),
(5637, 0),
(5638, 0),
(5639, 0),
(5640, 0),
(5641, 0),
(5642, 0),
(5643, 0),
(5644, 0),
(5645, 0),
(5646, 0),
(5647, 0),
(5648, 0),
(5649, 0),
(5650, 0),
(5651, 0),
(5652, 0),
(5653, 0),
(5654, 0),
(5655, 0),
(5656, 0),
(5657, 0),
(5658, 0),
(5659, 0),
(5660, 0),
(5661, 0),
(5662, 0),
(5663, 0),
(5664, 0),
(5665, 0),
(5666, 0),
(5667, 0),
(5668, 0),
(5669, 0),
(5670, 0),
(5671, 0),
(5672, 0),
(5673, 0),
(5674, 0),
(5675, 0),
(5676, 0),
(5677, 0),
(5678, 0),
(5679, 0),
(5680, 0),
(5681, 0),
(5682, 0),
(5683, 0),
(5684, 0),
(5685, 0),
(5686, 0),
(5687, 0),
(5688, 0),
(5689, 0),
(5690, 0),
(5691, 0),
(5692, 0),
(5693, 0),
(5694, 0),
(5695, 0),
(5696, 0),
(5697, 0),
(5698, 0),
(5699, 0),
(5700, 0),
(5701, 0),
(5702, 0),
(5703, 0),
(5704, 0),
(5705, 0),
(5706, 0),
(5707, 0),
(5708, 0),
(5709, 0),
(5710, 0),
(5711, 0),
(5712, 0),
(5713, 0),
(5714, 0),
(5715, 0),
(5716, 0),
(5717, 0),
(5718, 0),
(5719, 0),
(5720, 0),
(5721, 0),
(5722, 0),
(5723, 0),
(5724, 0),
(5725, 0),
(5726, 0),
(5727, 0),
(5728, 0),
(5729, 0),
(5730, 0),
(5731, 0),
(5732, 0),
(5733, 0),
(5734, 0),
(5735, 0),
(5736, 0),
(5737, 0),
(5738, 0),
(5739, 0),
(5740, 0),
(5741, 0),
(5742, 0),
(5743, 0),
(5744, 0),
(5745, 0),
(5746, 0),
(5747, 0),
(5748, 0),
(5749, 0),
(5750, 0),
(5751, 0),
(5752, 0),
(5753, 0),
(5754, 0),
(5755, 0),
(5756, 0),
(5757, 0),
(5758, 0),
(5759, 0),
(5760, 0),
(5761, 0),
(5762, 0),
(5763, 0),
(5764, 0),
(5765, 0),
(5766, 0),
(5767, 0),
(5768, 0),
(5769, 0),
(5770, 0),
(5771, 0),
(5772, 0),
(5773, 0),
(5774, 0),
(5775, 0),
(5776, 0),
(5777, 0),
(5778, 0),
(5779, 0),
(5780, 0),
(5781, 0),
(5782, 0),
(5783, 0),
(5784, 0),
(5785, 0),
(5786, 0),
(5787, 0),
(5788, 0),
(5789, 0),
(5790, 0),
(5791, 0),
(5792, 0),
(5793, 0),
(5794, 0),
(5795, 0),
(5796, 0),
(5797, 0),
(5798, 0),
(5799, 0),
(5800, 0),
(5801, 0),
(5802, 0),
(5803, 0),
(5804, 0),
(5805, 0),
(5806, 0),
(5807, 0),
(5808, 0),
(5809, 0),
(5810, 0),
(5811, 0),
(5812, 0),
(5813, 0),
(5814, 0),
(5815, 0),
(5816, 0),
(5817, 0),
(5818, 0),
(5819, 0),
(5820, 0),
(5821, 0),
(5822, 0),
(5823, 0),
(5824, 0),
(5825, 0),
(5826, 0),
(5827, 0),
(5828, 0),
(5829, 0),
(5830, 0),
(5831, 0),
(5832, 0),
(5833, 0),
(5834, 0),
(5835, 0),
(5836, 0),
(5837, 0),
(5838, 0),
(5839, 0),
(5840, 0),
(5841, 0),
(5842, 0),
(5843, 0),
(5844, 0),
(5845, 0),
(5846, 0),
(5847, 0),
(5848, 0),
(5849, 0),
(5850, 0),
(5851, 0),
(5852, 0),
(5853, 0),
(5854, 0),
(5855, 0),
(5856, 0),
(5857, 0),
(5858, 0),
(5859, 0),
(5860, 0),
(5861, 0),
(5862, 0),
(5863, 0),
(5864, 0),
(5865, 0),
(5866, 0),
(5867, 0),
(5868, 0),
(5869, 0),
(5870, 0),
(5871, 0),
(5872, 0),
(5873, 0),
(5874, 0),
(5875, 0),
(5876, 0),
(5877, 0),
(5878, 0),
(5879, 0),
(5880, 0),
(5881, 0),
(5882, 0),
(5883, 0),
(5884, 0),
(5885, 0),
(5886, 0),
(5887, 0),
(5888, 0),
(5889, 0),
(5890, 0),
(5891, 0),
(5892, 0),
(5893, 0),
(5894, 0),
(5895, 0),
(5896, 0),
(5897, 0),
(5898, 0),
(5899, 0),
(5900, 0),
(5901, 0),
(5902, 0),
(5903, 0),
(5904, 0),
(5905, 0),
(5906, 0),
(5907, 0),
(5908, 0),
(5909, 0),
(5910, 0),
(5911, 0),
(5912, 0),
(5913, 0),
(5914, 0),
(5915, 0),
(5916, 0),
(5917, 0),
(5918, 0),
(5919, 0),
(5920, 0),
(5921, 0),
(5922, 0),
(5923, 0),
(5924, 0),
(5925, 0),
(5926, 0),
(5927, 0),
(5928, 0),
(5929, 0),
(5930, 0),
(5931, 0),
(5932, 0),
(5933, 0),
(5934, 0),
(5935, 0),
(5936, 0),
(5937, 0),
(5938, 0),
(5939, 0),
(5940, 0),
(5941, 0),
(5942, 0),
(5943, 0),
(5944, 0),
(5945, 0),
(5946, 0),
(5947, 0),
(5948, 0),
(5949, 0),
(5950, 0),
(5951, 0),
(5952, 0),
(5953, 0),
(5954, 0),
(5955, 0),
(5956, 0),
(5957, 0),
(5958, 0),
(5959, 0),
(5960, 0),
(5961, 0),
(5962, 0),
(5963, 0),
(5964, 0),
(5965, 0),
(5966, 0),
(5967, 0),
(5968, 0),
(5969, 0),
(5970, 0),
(5971, 0),
(5972, 0),
(5973, 0),
(5974, 0),
(5975, 0),
(5976, 0),
(5977, 0),
(5978, 0),
(5979, 0),
(5980, 0),
(5981, 0),
(5982, 0),
(5983, 0),
(5984, 0),
(5985, 0),
(5986, 0),
(5987, 0),
(5988, 0),
(5989, 0),
(5990, 0),
(5991, 0),
(5992, 0),
(5993, 0),
(5994, 0),
(5995, 0),
(5996, 0),
(5997, 0),
(5998, 0),
(5999, 0);
INSERT INTO text_cp932_bits (i, b) VALUES
(6000, 0),
(6001, 0),
(6002, 0),
(6003, 0),
(6004, 0),
(6005, 0),
(6006, 0),
(6007, 0),
(6008, 0),
(6009, 0),
(6010, 0),
(6011, 0),
(6012, 0),
(6013, 0),
(6014, 0),
(6015, 0),
(6016, 0),
(6017, 0),
(6018, 0),
(6019, 0),
(6020, 0),
(6021, 0),
(6022, 0),
(6023, 0),
(6024, 0),
(6025, 0),
(6026, 0),
(6027, 0),
(6028, 0),
(6029, 0),
(6030, 0),
(6031, 0),
(6032, 0),
(6033, 0),
(6034, 0),
(6035, 0),
(6036, 0),
(6037, 0),
(6038, 0),
(6039, 0),
(6040, 0),
(6041, 0),
(6042, 0),
(6043, 0),
(6044, 0),
(6045, 0),
(6046, 0),
(6047, 0),
(6048, 0),
(6049, 0),
(6050, 0),
(6051, 0),
(6052, 0),
(6053, 0),
(6054, 0),
(6055, 0),
(6056, 0),
(6057, 0),
(6058, 0),
(6059, 0),
(6060, 0),
(6061, 0),
(6062, 0),
(6063, 0),
(6064, 0),
(6065, 0),
(6066, 0),
(6067, 0),
(6068, 0),
(6069, 0),
(6070, 0),
(6071, 0),
(6072, 0),
(6073, 0),
(6074, 0),
(6075, 0),
(6076, 0),
(6077, 0),
(6078, 0),
(6079, 0),
(6080, 0),
(6081, 0),
(6082, 0),
(6083, 0),
(6084, 0),
(6085, 0),
(6086, 0),
(6087, 0),
(6088, 0),
(6089, 0),
(6090, 0),
(6091, 0),
(6092, 0),
(6093, 0),
(6094, 0),
(6095, 0),
(6096, 0),
(6097, 0),
(6098, 0),
(6099, 0),
(6100, 0),
(6101, 0),
(6102, 0),
(6103, 0),
(6104, 0),
(6105, 0),
(6106, 0),
(6107, 0),
(6108, 0),
(6109, 0),
(6110, 0),
(6111, 0),
(6112, 0),
(6113, 0),
(6114, 0),
(6115, 0),
(6116, 0),
(6117, 0),
(6118, 0),
(6119, 0),
(6120, 0),
(6121, 0),
(6122, 0),
(6123, 0),
(6124, 0),
(6125, 0),
(6126, 0),
(6127, 0),
(6128, 0),
(6129, 0),
(6130, 0),
(6131, 0),
(6132, 0),
(6133, 0),
(6134, 0),
(6135, 0),
(6136, 0),
(6137, 0),
(6138, 0),
(6139, 0),
(6140, 0),
(6141, 0),
(6142, 0),
(6143, 0),
(6144, 0),
(6145, 0),
(6146, 0),
(6147, 0),
(6148, 0),
(6149, 0),
(6150, 0),
(6151, 0),
(6152, 0),
(6153, 0),
(6154, 0),
(6155, 0),
(6156, 0),
(6157, 0),
(6158, 0),
(6159, 0),
(6160, 0),
(6161, 0),
(6162, 0),
(6163, 0),
(6164, 0),
(6165, 0),
(6166, 0),
(6167, 0),
(6168, 0),
(6169, 0),
(6170, 0),
(6171, 0),
(6172, 0),
(6173, 0),
(6174, 0),
(6175, 0),
(6176, 0),
(6177, 0),
(6178, 0),
(6179, 0),
(6180, 0),
(6181, 0),
(6182, 0),
(6183, 0),
(6184, 0),
(6185, 0),
(6186, 0),
(6187, 0),
(6188, 0),
(6189, 0),
(6190, 0),
(6191, 0),
(6192, 0),
(6193, 0),
(6194, 0),
(6195, 0),
(6196, 0),
(6197, 0),
(6198, 0),
(6199, 0),
(6200, 0),
(6201, 0),
(6202, 0),
(6203, 0),
(6204, 0),
(6205, 0),
(6206, 0),
(6207, 0),
(6208, 0),
(6209, 0),
(6210, 0),
(6211, 0),
(6212, 0),
(6213, 0),
(6214, 0),
(6215, 0),
(6216, 0),
(6217, 0),
(6218, 0),
(6219, 0),
(6220, 0),
(6221, 0),
(6222, 0),
(6223, 0),
(6224, 0),
(6225, 0),
(6226, 0),
(6227, 0),
(6228, 0),
(6229, 0),
(6230, 0),
(6231, 0),
(6232, 0),
(6233, 0),
(6234, 0),
(6235, 0),
(6236, 0),
(6237, 0),
(6238, 0),
(6239, 0),
(6240, 0),
(6241, 0),
(6242, 0),
(6243, 0),
(6244, 0),
(6245, 0),
(6246, 0),
(6247, 0),
(6248, 0),
(6249, 0),
(6250, 0),
(6251, 0),
(6252, 0),
(6253, 0),
(6254, 0),
(6255, 0),
(6256, 0),
(6257, 0),
(6258, 0),
(6259, 0),
(6260, 0),
(6261, 0),
(6262, 0),
(6263, 0),
(6264, 0),
(6265, 0),
(6266, 0),
(6267, 0),
(6268, 0),
(6269, 0),
(6270, 0),
(6271, 0),
(6272, 0),
(6273, 0),
(6274, 0),
(6275, 0),
(6276, 0),
(6277, 0),
(6278, 0),
(6279, 0),
(6280, 0),
(6281, 0),
(6282, 0),
(6283, 0),
(6284, 0),
(6285, 0),
(6286, 0),
(6287, 0),
(6288, 0),
(6289, 0),
(6290, 0),
(6291, 0),
(6292, 0),
(6293, 0),
(6294, 0),
(6295, 0),
(6296, 0),
(6297, 0),
(6298, 0),
(6299, 0),
(6300, 0),
(6301, 0),
(6302, 0),
(6303, 0),
(6304, 0),
(6305, 0),
(6306, 0),
(6307, 0),
(6308, 0),
(6309, 0),
(6310, 0),
(6311, 0),
(6312, 0),
(6313, 0),
(6314, 0),
(6315, 0),
(6316, 0),
(6317, 0),
(6318, 0),
(6319, 0),
(6320, 0),
(6321, 0),
(6322, 0),
(6323, 0),
(6324, 0),
(6325, 0),
(6326, 0),
(6327, 0),
(6328, 0),
(6329, 0),
(6330, 0),
(6331, 0),
(6332, 0),
(6333, 0),
(6334, 0),
(6335, 0),
(6336, 0),
(6337, 0),
(6338, 0),
(6339, 0),
(6340, 0),
(6341, 0),
(6342, 0),
(6343, 0),
(6344, 0),
(6345, 0),
(6346, 0),
(6347, 0),
(6348, 0),
(6349, 0),
(6350, 0),
(6351, 0),
(6352, 0),
(6353, 0),
(6354, 0),
(6355, 0),
(6356, 0),
(6357, 0),
(6358, 0),
(6359, 0),
(6360, 0),
(6361, 0),
(6362, 0),
(6363, 0),
(6364, 0),
(6365, 0),
(6366, 0),
(6367, 0),
(6368, 0),
(6369, 0),
(6370, 0),
(6371, 0),
(6372, 0),
(6373, 0),
(6374, 0),
(6375, 0),
(6376, 0),
(6377, 0),
(6378, 0),
(6379, 0),
(6380, 0),
(6381, 0),
(6382, 0),
(6383, 0),
(6384, 0),
(6385, 0),
(6386, 0),
(6387, 0),
(6388, 0),
(6389, 0),
(6390, 0),
(6391, 0),
(6392, 0),
(6393, 0),
(6394, 0),
(6395, 0),
(6396, 0),
(6397, 0),
(6398, 0),
(6399, 0),
(6400, 0),
(6401, 0),
(6402, 0),
(6403, 0),
(6404, 0),
(6405, 0),
(6406, 0),
(6407, 0),
(6408, 0),
(6409, 0),
(6410, 0),
(6411, 0),
(6412, 0),
(6413, 0),
(6414, 0),
(6415, 0),
(6416, 0),
(6417, 0),
(6418, 0),
(6419, 0),
(6420, 0),
(6421, 0),
(6422, 0),
(6423, 0),
(6424, 0),
(6425, 0),
(6426, 0),
(6427, 0),
(6428, 0),
(6429, 0),
(6430, 0),
(6431, 0),
(6432, 0),
(6433, 0),
(6434, 0),
(6435, 0),
(6436, 0),
(6437, 0),
(6438, 0),
(6439, 0),
(6440, 0),
(6441, 0),
(6442, 0),
(6443, 0),
(6444, 0),
(6445, 0),
(6446, 0),
(6447, 0),
(6448, 0),
(6449, 0),
(6450, 0),
(6451, 0),
(6452, 0),
(6453, 0),
(6454, 0),
(6455, 0),
(6456, 0),
(6457, 0),
(6458, 0),
(6459, 0),
(6460, 0),
(6461, 0),
(6462, 0),
(6463, 0),
(6464, 0),
(6465, 0),
(6466, 0),
(6467, 0),
(6468, 0),
(6469, 0),
(6470, 0),
(6471, 0),
(6472, 0),
(6473, 0),
(6474, 0),
(6475, 0),
(6476, 0),
(6477, 0),
(6478, 0),
(6479, 0),
(6480, 0),
(6481, 0),
(6482, 0),
(6483, 0),
(6484, 0),
(6485, 0),
(6486, 0),
(6487, 0),
(6488, 0),
(6489, 0),
(6490, 0),
(6491, 0),
(6492, 0),
(6493, 0),
(6494, 0),
(6495, 0),
(6496, 0),
(6497, 0),
(6498, 0),
(6499, 0),
(6500, 0),
(6501, 0),
(6502, 0),
(6503, 0),
(6504, 0),
(6505, 0),
(6506, 0),
(6507, 0),
(6508, 0),
(6509, 0),
(6510, 0),
(6511, 0),
(6512, 0),
(6513, 0),
(6514, 0),
(6515, 0),
(6516, 0),
(6517, 0),
(6518, 0),
(6519, 0),
(6520, 0),
(6521, 0),
(6522, 0),
(6523, 0),
(6524, 0),
(6525, 0),
(6526, 0),
(6527, 0),
(6528, 0),
(6529, 0),
(6530, 0),
(6531, 0),
(6532, 0),
(6533, 0),
(6534, 0),
(6535, 0),
(6536, 0),
(6537, 0),
(6538, 0),
(6539, 0),
(6540, 0),
(6541, 0),
(6542, 0),
(6543, 0),
(6544, 0),
(6545, 0),
(6546, 0),
(6547, 0),
(6548, 0),
(6549, 0),
(6550, 0),
(6551, 0),
(6552, 0),
(6553, 0),
(6554, 0),
(6555, 0),
(6556, 0),
(6557, 0),
(6558, 0),
(6559, 0),
(6560, 0),
(6561, 0),
(6562, 0),
(6563, 0),
(6564, 0),
(6565, 0),
(6566, 0),
(6567, 0),
(6568, 0),
(6569, 0),
(6570, 0),
(6571, 0),
(6572, 0),
(6573, 0),
(6574, 0),
(6575, 0),
(6576, 0),
(6577, 0),
(6578, 0),
(6579, 0),
(6580, 0),
(6581, 0),
(6582, 0),
(6583, 0),
(6584, 0),
(6585, 0),
(6586, 0),
(6587, 0),
(6588, 0),
(6589, 0),
(6590, 0),
(6591, 0),
(6592, 0),
(6593, 0),
(6594, 0),
(6595, 0),
(6596, 0),
(6597, 0),
(6598, 0),
(6599, 0),
(6600, 0),
(6601, 0),
(6602, 0),
(6603, 0),
(6604, 0),
(6605, 0),
(6606, 0),
(6607, 0),
(6608, 0),
(6609, 0),
(6610, 0),
(6611, 0),
(6612, 0),
(6613, 0),
(6614, 0),
(6615, 0),
(6616, 0),
(6617, 0),
(6618, 0),
(6619, 0),
(6620, 0),
(6621, 0),
(6622, 0),
(6623, 0),
(6624, 0),
(6625, 0),
(6626, 0),
(6627, 0),
(6628, 0),
(6629, 0),
(6630, 0),
(6631, 0),
(6632, 0),
(6633, 0),
(6634, 0),
(6635, 0),
(6636, 0),
(6637, 0),
(6638, 0),
(6639, 0),
(6640, 0),
(6641, 0),
(6642, 0),
(6643, 0),
(6644, 0),
(6645, 0),
(6646, 0),
(6647, 0),
(6648, 0),
(6649, 0),
(6650, 0),
(6651, 0),
(6652, 0),
(6653, 0),
(6654, 0),
(6655, 0),
(6656, 0),
(6657, 0),
(6658, 0),
(6659, 0),
(6660, 0),
(6661, 0),
(6662, 0),
(6663, 0),
(6664, 0),
(6665, 0),
(6666, 0),
(6667, 0),
(6668, 0),
(6669, 0),
(6670, 0),
(6671, 0),
(6672, 0),
(6673, 0),
(6674, 0),
(6675, 0),
(6676, 0),
(6677, 0),
(6678, 0),
(6679, 0),
(6680, 0),
(6681, 0),
(6682, 0),
(6683, 0),
(6684, 0),
(6685, 0),
(6686, 0),
(6687, 0),
(6688, 0),
(6689, 0),
(6690, 0),
(6691, 0),
(6692, 0),
(6693, 0),
(6694, 0),
(6695, 0),
(6696, 0),
(6697, 0),
(6698, 0),
(6699, 0),
(6700, 0),
(6701, 0),
(6702, 0),
(6703, 0),
(6704, 0),
(6705, 0),
(6706, 0),
(6707, 0),
(6708, 0),
(6709, 0),
(6710, 0),
(6711, 0),
(6712, 0),
(6713, 0),
(6714, 0),
(6715, 0),
(6716, 0),
(6717, 0),
(6718, 0),
(6719, 0),
(6720, 0),
(6721, 0),
(6722, 0),
(6723, 0),
(6724, 0),
(6725, 0),
(6726, 0),
(6727, 0),
(6728, 0),
(6729, 0),
(6730, 0),
(6731, 0),
(6732, 0),
(6733, 0),
(6734, 0),
(6735, 0),
(6736, 0),
(6737, 0),
(6738, 0),
(6739, 0),
(6740, 0),
(6741, 0),
(6742, 0),
(6743, 0),
(6744, 0),
(6745, 0),
(6746, 0),
(6747, 0),
(6748, 0),
(6749, 0),
(6750, 0),
(6751, 0),
(6752, 0),
(6753, 0),
(6754, 0),
(6755, 0),
(6756, 0),
(6757, 0),
(6758, 0),
(6759, 0),
(6760, 0),
(6761, 0),
(6762, 0),
(6763, 0),
(6764, 0),
(6765, 0),
(6766, 0),
(6767, 0),
(6768, 0),
(6769, 0),
(6770, 0),
(6771, 0),
(6772, 0),
(6773, 0),
(6774, 0),
(6775, 0),
(6776, 0),
(6777, 0),
(6778, 0),
(6779, 0),
(6780, 0),
(6781, 0),
(6782, 0),
(6783, 0),
(6784, 0),
(6785, 0),
(6786, 0),
(6787, 0),
(6788, 0),
(6789, 0),
(6790, 0),
(6791, 0),
(6792, 0),
(6793, 0),
(6794, 0),
(6795, 0),
(6796, 0),
(6797, 0),
(6798, 0),
(6799, 0),
(6800, 0),
(6801, 0),
(6802, 0),
(6803, 0),
(6804, 0),
(6805, 0),
(6806, 0),
(6807, 0),
(6808, 0),
(6809, 0),
(6810, 0),
(6811, 0),
(6812, 0),
(6813, 0),
(6814, 0),
(6815, 0),
(6816, 0),
(6817, 0),
(6818, 0),
(6819, 0),
(6820, 0),
(6821, 0),
(6822, 0),
(6823, 0),
(6824, 0),
(6825, 0),
(6826, 0),
(6827, 0),
(6828, 0),
(6829, 0),
(6830, 0),
(6831, 0),
(6832, 0),
(6833, 0),
(6834, 0),
(6835, 0),
(6836, 0),
(6837, 0),
(6838, 0),
(6839, 0),
(6840, 0),
(6841, 0),
(6842, 0),
(6843, 0),
(6844, 0),
(6845, 0),
(6846, 0),
(6847, 0),
(6848, 0),
(6849, 0),
(6850, 0),
(6851, 0),
(6852, 0),
(6853, 0),
(6854, 0),
(6855, 0),
(6856, 0),
(6857, 0),
(6858, 0),
(6859, 0),
(6860, 0),
(6861, 0),
(6862, 0),
(6863, 0),
(6864, 0),
(6865, 0),
(6866, 0),
(6867, 0),
(6868, 0),
(6869, 0),
(6870, 0),
(6871, 0),
(6872, 0),
(6873, 0),
(6874, 0),
(6875, 0),
(6876, 0),
(6877, 0),
(6878, 0),
(6879, 0),
(6880, 0),
(6881, 0),
(6882, 0),
(6883, 0),
(6884, 0),
(6885, 0),
(6886, 0),
(6887, 0),
(6888, 0),
(6889, 0),
(6890, 0),
(6891, 0),
(6892, 0),
(6893, 0),
(6894, 0),
(6895, 0),
(6896, 0),
(6897, 0),
(6898, 0),
(6899, 0),
(6900, 0),
(6901, 0),
(6902, 0),
(6903, 0),
(6904, 0),
(6905, 0),
(6906, 0),
(6907, 0),
(6908, 0),
(6909, 0),
(6910, 0),
(6911, 0),
(6912, 0),
(6913, 0),
(6914, 0),
(6915, 0),
(6916, 0),
(6917, 0),
(6918, 0),
(6919, 0),
(6920, 0),
(6921, 0),
(6922, 0),
(6923, 0),
(6924, 0),
(6925, 0),
(6926, 0),
(6927, 0),
(6928, 0),
(6929, 0),
(6930, 0),
(6931, 0),
(6932, 0),
(6933, 0),
(6934, 0),
(6935, 0),
(6936, 0),
(6937, 0),
(6938, 0),
(6939, 0),
(6940, 0),
(6941, 0),
(6942, 0),
(6943, 0),
(6944, 0),
(6945, 0),
(6946, 0),
(6947, 0),
(6948, 0),
(6949, 0),
(6950, 0),
(6951, 0),
(6952, 0),
(6953, 0),
(6954, 0),
(6955, 0),
(6956, 0),
(6957, 0),
(6958, 0),
(6959, 0),
(6960, 0),
(6961, 0),
(6962, 0),
(6963, 0),
(6964, 0),
(6965, 0),
(6966, 0),
(6967, 0),
(6968, 0),
(6969, 0),
(6970, 0),
(6971, 0),
(6972, 0),
(6973, 0),
(6974, 0),
(6975, 0),
(6976, 0),
(6977, 0),
(6978, 0),
(6979, 0),
(6980, 0),
(6981, 0),
(6982, 0),
(6983, 0),
(6984, 0),
(6985, 0),
(6986, 0),
(6987, 0),
(6988, 0),
(6989, 0),
(6990, 0),
(6991, 0),
(6992, 0),
(6993, 0),
(6994, 0),
(6995, 0),
(6996, 0),
(6997, 0),
(6998, 0),
(6999, 0);
INSERT INTO text_cp932_bits (i, b) VALUES
(7000, 0),
(7001, 0),
(7002, 0),
(7003, 0),
(7004, 0),
(7005, 0),
(7006, 0),
(7007, 0),
(7008, 0),
(7009, 0),
(7010, 0),
(7011, 0),
(7012, 0),
(7013, 0),
(7014, 0),
(7015, 0),
(7016, 0),
(7017, 0),
(7018, 0),
(7019, 0),
(7020, 0),
(7021, 0),
(7022, 0),
(7023, 0),
(7024, 0),
(7025, 0),
(7026, 0),
(7027, 0),
(7028, 0),
(7029, 0),
(7030, 0),
(7031, 0),
(7032, 0),
(7033, 0),
(7034, 0),
(7035, 0),
(7036, 0),
(7037, 0),
(7038, 0),
(7039, 0),
(7040, 0),
(7041, 0),
(7042, 0),
(7043, 0),
(7044, 0),
(7045, 0),
(7046, 0),
(7047, 0),
(7048, 0),
(7049, 0),
(7050, 0),
(7051, 0),
(7052, 0),
(7053, 0),
(7054, 0),
(7055, 0),
(7056, 0),
(7057, 0),
(7058, 0),
(7059, 0),
(7060, 0),
(7061, 0),
(7062, 0),
(7063, 0),
(7064, 0),
(7065, 0),
(7066, 0),
(7067, 0),
(7068, 0),
(7069, 0),
(7070, 0),
(7071, 0),
(7072, 0),
(7073, 0),
(7074, 0),
(7075, 0),
(7076, 0),
(7077, 0),
(7078, 0),
(7079, 0),
(7080, 0),
(7081, 0),
(7082, 0),
(7083, 0),
(7084, 0),
(7085, 0),
(7086, 0),
(7087, 0),
(7088, 0),
(7089, 0),
(7090, 0),
(7091, 0),
(7092, 0),
(7093, 0),
(7094, 0),
(7095, 0),
(7096, 0),
(7097, 0),
(7098, 0),
(7099, 0),
(7100, 0),
(7101, 0),
(7102, 0),
(7103, 0),
(7104, 0),
(7105, 0),
(7106, 0),
(7107, 0),
(7108, 0),
(7109, 0),
(7110, 0),
(7111, 0),
(7112, 0),
(7113, 0),
(7114, 0),
(7115, 0),
(7116, 0),
(7117, 0),
(7118, 0),
(7119, 0),
(7120, 0),
(7121, 0),
(7122, 0),
(7123, 0),
(7124, 0),
(7125, 0),
(7126, 0),
(7127, 0),
(7128, 0),
(7129, 0),
(7130, 0),
(7131, 0),
(7132, 0),
(7133, 0),
(7134, 0),
(7135, 0),
(7136, 0),
(7137, 0),
(7138, 0),
(7139, 0),
(7140, 0),
(7141, 0),
(7142, 0),
(7143, 0),
(7144, 0),
(7145, 0),
(7146, 0),
(7147, 0),
(7148, 0),
(7149, 0),
(7150, 0),
(7151, 0),
(7152, 0),
(7153, 0),
(7154, 0),
(7155, 0),
(7156, 0),
(7157, 0),
(7158, 0),
(7159, 0),
(7160, 0),
(7161, 0),
(7162, 0),
(7163, 0),
(7164, 0),
(7165, 0),
(7166, 0),
(7167, 0),
(7168, 255),
(7169, 255),
(7170, 255),
(7171, 255),
(7172, 255),
(7173, 255),
(7174, 255),
(7175, 255),
(7176, 255),
(7177, 255),
(7178, 255),
(7179, 255),
(7180, 255),
(7181, 255),
(7182, 255),
(7183, 255),
(7184, 255),
(7185, 255),
(7186, 255),
(7187, 255),
(7188, 255),
(7189, 255),
(7190, 255),
(7191, 255),
(7192, 255),
(7193, 255),
(7194, 255),
(7195, 255),
(7196, 255),
(7197, 255),
(7198, 255),
(7199, 255),
(7200, 255),
(7201, 255),
(7202, 255),
(7203, 255),
(7204, 255),
(7205, 255),
(7206, 255),
(7207, 255),
(7208, 255),
(7209, 255),
(7210, 255),
(7211, 255),
(7212, 255),
(7213, 255),
(7214, 255),
(7215, 255),
(7216, 255),
(7217, 255),
(7218, 255),
(7219, 255),
(7220, 255),
(7221, 255),
(7222, 255),
(7223, 255),
(7224, 255),
(7225, 255),
(7226, 255),
(7227, 255),
(7228, 255),
(7229, 255),
(7230, 255),
(7231, 255),
(7232, 255),
(7233, 255),
(7234, 255),
(7235, 255),
(7236, 255),
(7237, 255),
(7238, 255),
(7239, 255),
(7240, 255),
(7241, 255),
(7242, 255),
(7243, 255),
(7244, 255),
(7245, 255),
(7246, 255),
(7247, 255),
(7248, 255),
(7249, 255),
(7250, 255),
(7251, 255),
(7252, 255),
(7253, 255),
(7254, 255),
(7255, 255),
(7256, 255),
(7257, 255),
(7258, 255),
(7259, 255),
(7260, 255),
(7261, 255),
(7262, 255),
(7263, 255),
(7264, 255),
(7265, 255),
(7266, 255),
(7267, 255),
(7268, 255),
(7269, 255),
(7270, 255),
(7271, 255),
(7272, 255),
(7273, 255),
(7274, 255),
(7275, 255),
(7276, 255),
(7277, 255),
(7278, 255),
(7279, 255),
(7280, 255),
(7281, 255),
(7282, 255),
(7283, 255),
(7284, 255),
(7285, 255),
(7286, 255),
(7287, 255),
(7288, 255),
(7289, 255),
(7290, 255),
(7291, 255),
(7292, 255),
(7293, 255),
(7294, 255),
(7295, 255),
(7296, 255),
(7297, 255),
(7298, 255),
(7299, 255),
(7300, 255),
(7301, 255),
(7302, 255),
(7303, 255),
(7304, 255),
(7305, 255),
(7306, 255),
(7307, 255),
(7308, 255),
(7309, 255),
(7310, 255),
(7311, 255),
(7312, 255),
(7313, 255),
(7314, 255),
(7315, 255),
(7316, 255),
(7317, 255),
(7318, 255),
(7319, 255),
(7320, 255),
(7321, 255),
(7322, 255),
(7323, 255),
(7324, 255),
(7325, 255),
(7326, 255),
(7327, 255),
(7328, 255),
(7329, 255),
(7330, 255),
(7331, 255),
(7332, 255),
(7333, 255),
(7334, 255),
(7335, 255),
(7336, 255),
(7337, 255),
(7338, 255),
(7339, 255),
(7340, 255),
(7341, 255),
(7342, 255),
(7343, 255),
(7344, 255),
(7345, 255),
(7346, 255),
(7347, 255),
(7348, 255),
(7349, 255),
(7350, 255),
(7351, 255),
(7352, 255),
(7353, 255),
(7354, 255),
(7355, 255),
(7356, 255),
(7357, 255),
(7358, 255),
(7359, 255),
(7360, 255),
(7361, 255),
(7362, 255),
(7363, 255),
(7364, 255),
(7365, 255),
(7366, 255),
(7367, 255),
(7368, 255),
(7369, 255),
(7370, 255),
(7371, 255),
(7372, 255),
(7373, 255),
(7374, 255),
(7375, 255),
(7376, 255),
(7377, 255),
(7378, 255),
(7379, 255),
(7380, 255),
(7381, 255),
(7382, 255),
(7383, 255),
(7384, 255),
(7385, 255),
(7386, 255),
(7387, 255),
(7388, 255),
(7389, 255),
(7390, 255),
(7391, 255),
(7392, 255),
(7393, 255),
(7394, 255),
(7395, 255),
(7396, 255),
(7397, 255),
(7398, 255),
(7399, 255),
(7400, 255),
(7401, 255),
(7402, 255),
(7403, 0),
(7404, 0),
(7405, 0),
(7406, 0),
(7407, 0),
(7408, 0),
(7409, 0),
(7410, 0),
(7411, 0),
(7412, 0),
(7413, 0),
(7414, 0),
(7415, 0),
(7416, 0),
(7417, 0),
(7418, 0),
(7419, 0),
(7420, 0),
(7421, 0),
(7422, 0),
(7423, 0),
(7424, 0),
(7425, 0),
(7426, 0),
(7427, 0),
(7428, 0),
(7429, 0),
(7430, 0),
(7431, 0),
(7432, 0),
(7433, 0),
(7434, 0),
(7435, 0),
(7436, 0),
(7437, 0),
(7438, 0),
(7439, 0),
(7440, 0),
(7441, 0),
(7442, 0),
(7443, 0),
(7444, 0),
(7445, 0),
(7446, 0),
(7447, 0),
(7448, 0),
(7449, 0),
(7450, 0),
(7451, 0),
(7452, 0),
(7453, 0),
(7454, 0),
(7455, 0),
(7456, 0),
(7457, 0),
(7458, 0),
(7459, 0),
(7460, 0),
(7461, 0),
(7462, 0),
(7463, 0),
(7464, 0),
(7465, 0),
(7466, 0),
(7467, 0),
(7468, 0),
(7469, 0),
(7470, 0),
(7471, 0),
(7472, 0),
(7473, 0),
(7474, 0),
(7475, 0),
(7476, 0),
(7477, 0),
(7478, 0),
(7479, 0),
(7480, 0),
(7481, 0),
(7482, 0),
(7483, 0),
(7484, 0),
(7485, 0),
(7486, 0),
(7487, 0),
(7488, 0),
(7489, 0),
(7490, 0),
(7491, 0),
(7492, 0),
(7493, 0),
(7494, 0),
(7495, 0),
(7496, 0),
(7497, 0),
(7498, 0),
(7499, 0),
(7500, 0),
(7501, 0),
(7502, 0),
(7503, 0),
(7504, 0),
(7505, 0),
(7506, 0),
(7507, 0),
(7508, 0),
(7509, 0),
(7510, 0),
(7511, 0),
(7512, 0),
(7513, 0),
(7514, 0),
(7515, 0),
(7516, 0),
(7517, 0),
(7518, 0),
(7519, 0),
(7520, 0),
(7521, 0),
(7522, 0),
(7523, 0),
(7524, 0),
(7525, 0),
(7526, 0),
(7527, 0),
(7528, 0),
(7529, 0),
(7530, 0),
(7531, 0),
(7532, 0),
(7533, 0),
(7534, 0),
(7535, 0),
(7536, 0),
(7537, 0),
(7538, 0),
(7539, 0),
(7540, 0),
(7541, 0),
(7542, 0),
(7543, 0),
(7544, 0),
(7545, 0),
(7546, 0),
(7547, 0),
(7548, 0),
(7549, 0),
(7550, 0),
(7551, 0),
(7552, 0),
(7553, 0),
(7554, 0),
(7555, 0),
(7556, 0),
(7557, 0),
(7558, 0),
(7559, 0),
(7560, 0),
(7561, 0),
(7562, 0),
(7563, 0),
(7564, 0),
(7565, 0),
(7566, 0),
(7567, 0),
(7568, 0),
(7569, 0),
(7570, 0),
(7571, 0),
(7572, 0),
(7573, 0),
(7574, 0),
(7575, 0),
(7576, 0),
(7577, 0),
(7578, 0),
(7579, 0),
(7580, 0),
(7581, 0),
(7582, 0),
(7583, 0),
(7584, 0),
(7585, 0),
(7586, 0),
(7587, 0),
(7588, 0),
(7589, 0),
(7590, 0),
(7591, 0),
(7592, 0),
(7593, 0),
(7594, 0),
(7595, 0),
(7596, 0),
(7597, 0),
(7598, 0),
(7599, 0),
(7600, 0),
(7601, 0),
(7602, 0),
(7603, 0),
(7604, 0),
(7605, 0),
(7606, 0),
(7607, 0),
(7608, 0),
(7609, 0),
(7610, 0),
(7611, 0),
(7612, 0),
(7613, 0),
(7614, 0),
(7615, 0),
(7616, 0),
(7617, 0),
(7618, 0),
(7619, 0),
(7620, 0),
(7621, 0),
(7622, 0),
(7623, 0),
(7624, 0),
(7625, 0),
(7626, 0),
(7627, 0),
(7628, 0),
(7629, 0),
(7630, 0),
(7631, 0),
(7632, 0),
(7633, 0),
(7634, 0),
(7635, 0),
(7636, 0),
(7637, 0),
(7638, 0),
(7639, 0),
(7640, 0),
(7641, 0),
(7642, 0),
(7643, 0),
(7644, 0),
(7645, 0),
(7646, 0),
(7647, 0),
(7648, 0),
(7649, 0),
(7650, 0),
(7651, 0),
(7652, 0),
(7653, 0),
(7654, 0),
(7655, 0),
(7656, 0),
(7657, 0),
(7658, 0),
(7659, 0),
(7660, 0),
(7661, 0),
(7662, 0),
(7663, 0),
(7664, 0),
(7665, 0),
(7666, 0),
(7667, 0),
(7668, 0),
(7669, 0),
(7670, 0),
(7671, 0),
(7672, 0),
(7673, 0),
(7674, 0),
(7675, 0),
(7676, 0),
(7677, 0),
(7678, 0),
(7679, 0),
(7680, 0),
(7681, 0),
(7682, 0),
(7683, 0),
(7684, 0),
(7685, 0),
(7686, 0),
(7687, 0),
(7688, 0),
(7689, 0),
(7690, 0),
(7691, 0),
(7692, 0),
(7693, 0),
(7694, 0),
(7695, 0),
(7696, 0),
(7697, 0),
(7698, 0),
(7699, 0),
(7700, 0),
(7701, 0),
(7702, 0),
(7703, 0),
(7704, 0),
(7705, 0),
(7706, 0),
(7707, 0),
(7708, 0),
(7709, 0),
(7710, 0),
(7711, 0),
(7712, 0),
(7713, 0),
(7714, 0),
(7715, 0),
(7716, 0),
(7717, 0),
(7718, 0),
(7719, 0),
(7720, 0),
(7721, 0),
(7722, 0),
(7723, 0),
(7724, 0),
(7725, 0),
(7726, 0),
(7727, 0),
(7728, 0),
(7729, 0),
(7730, 0),
(7731, 0),
(7732, 0),
(7733, 0),
(7734, 0),
(7735, 0),
(7736, 0),
(7737, 0),
(7738, 0),
(7739, 0),
(7740, 0),
(7741, 0),
(7742, 0),
(7743, 0),
(7744, 0),
(7745, 0),
(7746, 0),
(7747, 0),
(7748, 0),
(7749, 0),
(7750, 0),
(7751, 0),
(7752, 0),
(7753, 0),
(7754, 0),
(7755, 0),
(7756, 0),
(7757, 0),
(7758, 0),
(7759, 0),
(7760, 0),
(7761, 0),
(7762, 0),
(7763, 0),
(7764, 0),
(7765, 0),
(7766, 0),
(7767, 0),
(7768, 0),
(7769, 0),
(7770, 0),
(7771, 0),
(7772, 0),
(7773, 0),
(7774, 0),
(7775, 0),
(7776, 0),
(7777, 0),
(7778, 0),
(7779, 0),
(7780, 0),
(7781, 0),
(7782, 0),
(7783, 0),
(7784, 0),
(7785, 0),
(7786, 0),
(7787, 0),
(7788, 0),
(7789, 0),
(7790, 0),
(7791, 0),
(7792, 0),
(7793, 0),
(7794, 0),
(7795, 0),
(7796, 0),
(7797, 0),
(7798, 0),
(7799, 0),
(7800, 0),
(7801, 0),
(7802, 0),
(7803, 0),
(7804, 0),
(7805, 0),
(7806, 0),
(7807, 0),
(7808, 0),
(7809, 0),
(7810, 0),
(7811, 0),
(7812, 0),
(7813, 0),
(7814, 0),
(7815, 0),
(7816, 0),
(7817, 0),
(7818, 0),
(7819, 0),
(7820, 0),
(7821, 0),
(7822, 0),
(7823, 0),
(7824, 0),
(7825, 0),
(7826, 0),
(7827, 0),
(7828, 0),
(7829, 0),
(7830, 0),
(7831, 0),
(7832, 0),
(7833, 0),
(7834, 0),
(7835, 0),
(7836, 0),
(7837, 0),
(7838, 0),
(7839, 0),
(7840, 0),
(7841, 0),
(7842, 0),
(7843, 0),
(7844, 0),
(7845, 0),
(7846, 0),
(7847, 0),
(7848, 0),
(7849, 0),
(7850, 0),
(7851, 0),
(7852, 0),
(7853, 0),
(7854, 0),
(7855, 0),
(7856, 0),
(7857, 0),
(7858, 0),
(7859, 0),
(7860, 0),
(7861, 0),
(7862, 0),
(7863, 0),
(7864, 0),
(7865, 0),
(7866, 0),
(7867, 0),
(7868, 0),
(7869, 0),
(7870, 0),
(7871, 0),
(7872, 0),
(7873, 0),
(7874, 0),
(7875, 0),
(7876, 0),
(7877, 0),
(7878, 0),
(7879, 0),
(7880, 0),
(7881, 0),
(7882, 0),
(7883, 0),
(7884, 0),
(7885, 0),
(7886, 0),
(7887, 0),
(7888, 0),
(7889, 0),
(7890, 0),
(7891, 0),
(7892, 0),
(7893, 0),
(7894, 0),
(7895, 0),
(7896, 0),
(7897, 0),
(7898, 0),
(7899, 0),
(7900, 0),
(7901, 0),
(7902, 0),
(7903, 0),
(7904, 0),
(7905, 0),
(7906, 0),
(7907, 0),
(7908, 0),
(7909, 0),
(7910, 0),
(7911, 0),
(7912, 0),
(7913, 0),
(7914, 0),
(7915, 0),
(7916, 0),
(7917, 0),
(7918, 0),
(7919, 0),
(7920, 0),
(7921, 0),
(7922, 0),
(7923, 0),
(7924, 0),
(7925, 0),
(7926, 0),
(7927, 0),
(7928, 0),
(7929, 0),
(7930, 0),
(7931, 0),
(7932, 0),
(7933, 0),
(7934, 0),
(7935, 0),
(7936, 0),
(7937, 0),
(7938, 0),
(7939, 0),
(7940, 0),
(7941, 0),
(7942, 0),
(7943, 0),
(7944, 0),
(7945, 0),
(7946, 0),
(7947, 0),
(7948, 0),
(7949, 0),
(7950, 0),
(7951, 0),
(7952, 0),
(7953, 0),
(7954, 0),
(7955, 0),
(7956, 0),
(7957, 0),
(7958, 0),
(7959, 0),
(7960, 0),
(7961, 0),
(7962, 0),
(7963, 0),
(7964, 0),
(7965, 0),
(7966, 0),
(7967, 0),
(7968, 0),
(7969, 0),
(7970, 0),
(7971, 0),
(7972, 0),
(7973, 2),
(7974, 0),
(7975, 0),
(7976, 0),
(7977, 0),
(7978, 0),
(7979, 0),
(7980, 0),
(7981, 0),
(7982, 0),
(7983, 0),
(7984, 0),
(7985, 0),
(7986, 0),
(7987, 0),
(7988, 0),
(7989, 0),
(7990, 0),
(7991, 0),
(7992, 0),
(7993, 0),
(7994, 0),
(7995, 16),
(7996, 0),
(7997, 0),
(7998, 0),
(7999, 0);
INSERT INTO text_cp932_bits (i, b) VALUES
(8000, 0),
(8001, 192),
(8002, 255),
(8003, 255),
(8004, 255),
(8005, 63),
(8006, 0),
(8007, 0),
(8008, 0),
(8009, 0),
(8010, 0),
(8011, 0),
(8012, 0),
(8013, 0),
(8014, 0),
(8015, 0),
(8016, 0),
(8017, 0),
(8018, 0),
(8019, 0),
(8020, 0),
(8021, 0),
(8022, 0),
(8023, 0),
(8024, 0),
(8025, 0),
(8026, 0),
(8027, 0),
(8028, 0),
(8029, 0),
(8030, 0),
(8031, 0),
(8032, 0),
(8033, 0),
(8034, 0),
(8035, 0),
(8036, 0),
(8037, 0),
(8038, 0),
(8039, 0),
(8040, 0),
(8041, 0),
(8042, 0),
(8043, 0),
(8044, 0),
(8045, 0),
(8046, 0),
(8047, 0),
(8048, 0),
(8049, 0),
(8050, 0),
(8051, 0),
(8052, 0),
(8053, 0),
(8054, 0),
(8055, 0),
(8056, 0),
(8057, 0),
(8058, 0),
(8059, 0),
(8060, 0),
(8061, 0),
(8062, 0),
(8063, 0),
(8064, 0),
(8065, 0),
(8066, 0),
(8067, 0),
(8068, 0),
(8069, 0),
(8070, 0),
(8071, 0),
(8072, 0),
(8073, 0),
(8074, 0),
(8075, 0),
(8076, 0),
(8077, 0),
(8078, 0),
(8079, 0),
(8080, 0),
(8081, 0),
(8082, 0),
(8083, 0),
(8084, 0),
(8085, 0),
(8086, 0),
(8087, 0),
(8088, 0),
(8089, 0),
(8090, 0),
(8091, 0),
(8092, 0),
(8093, 0),
(8094, 0),
(8095, 0),
(8096, 0),
(8097, 0),
(8098, 0),
(8099, 0),
(8100, 0),
(8101, 0),
(8102, 0),
(8103, 0),
(8104, 0),
(8105, 0),
(8106, 0),
(8107, 0),
(8108, 0),
(8109, 0),
(8110, 0),
(8111, 0),
(8112, 0),
(8113, 0),
(8114, 0),
(8115, 0),
(8116, 0),
(8117, 0),
(8118, 0),
(8119, 0),
(8120, 0),
(8121, 0),
(8122, 0),
(8123, 0),
(8124, 0),
(8125, 0),
(8126, 0),
(8127, 0),
(8128, 0),
(8129, 0),
(8130, 0),
(8131, 0),
(8132, 0),
(8133, 0),
(8134, 0),
(8135, 0),
(8136, 0),
(8137, 0),
(8138, 0),
(8139, 0),
(8140, 0),
(8141, 0),
(8142, 0),
(8143, 0),
(8144, 0),
(8145, 0),
(8146, 0),
(8147, 0),
(8148, 0),
(8149, 0),
(8150, 0),
(8151, 0),
(8152, 0),
(8153, 0),
(8154, 0),
(8155, 0),
(8156, 0),
(8157, 0),
(8158, 0),
(8159, 0),
(8160, 254),
(8161, 255),
(8162, 255),
(8163, 255),
(8164, 255),
(8165, 255),
(8166, 255),
(8167, 255),
(8168, 255),
(8169, 255),
(8170, 255),
(8171, 127),
(8172, 254),
(8173, 255),
(8174, 255),
(8175, 255),
(8176, 255),
(8177, 255),
(8178, 255),
(8179, 255),
(8180, 0),
(8181, 0),
(8182, 0),
(8183, 0),
(8184, 0),
(8185, 0),
(8186, 0),
(8187, 0),
(8188, 63),
(8189, 0),
(8190, 0),
(8191, 0);

-- 全銀の略語表（category: C=法人 O=営業所 B=事業）。kana は半角カナ（かっこは付けない）
DROP TABLE IF EXISTS text_zengin_abbreviation;
CREATE TABLE text_zengin_abbreviation (
  name VARCHAR(40) NOT NULL PRIMARY KEY,
  category CHAR(1) NOT NULL,
  kana VARCHAR(40) NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
INSERT INTO text_zengin_abbreviation (name, category, kana) VALUES
('株式会社', 'C', 'ｶ'),
('有限会社', 'C', 'ﾕ'),
('合名会社', 'C', 'ﾒ'),
('合資会社', 'C', 'ｼ'),
('合同会社', 'C', 'ﾄﾞ'),
('医療法人', 'C', 'ｲ'),
('医療法人社団', 'C', 'ｲ'),
('医療法人財団', 'C', 'ｲ'),
('社会医療法人', 'C', 'ｲ'),
('財団法人', 'C', 'ｻﾞｲ'),
('一般財団法人', 'C', 'ｻﾞｲ'),
('公益財団法人', 'C', 'ｻﾞｲ'),
('社団法人', 'C', 'ｼﾔ'),
('一般社団法人', 'C', 'ｼﾔ'),
('公益社団法人', 'C', 'ｼﾔ'),
('宗教法人', 'C', 'ｼﾕｳ'),
('学校法人', 'C', 'ｶﾞｸ'),
('社会福祉法人', 'C', 'ﾌｸ'),
('更生保護法人', 'C', 'ﾎｺﾞ'),
('相互会社', 'C', 'ｿ'),
('特定非営利活動法人', 'C', 'ﾄｸﾋ'),
('独立行政法人', 'C', 'ﾄﾞｸ'),
('地方独立行政法人', 'C', 'ﾁﾄﾞｸ'),
('中期目標管理法人', 'C', 'ﾓｸ'),
('国立研究開発法人', 'C', 'ｹﾝ'),
('行政執行法人', 'C', 'ｼﾂ'),
('弁護士法人', 'C', 'ﾍﾞﾝ'),
('有限責任中間法人', 'C', 'ﾁﾕｳ'),
('無限責任中間法人', 'C', 'ﾁﾕｳ'),
('行政書士法人', 'C', 'ｷﾞﾖ'),
('司法書士法人', 'C', 'ｼﾎｳ'),
('税理士法人', 'C', 'ｾﾞｲ'),
('国立大学法人', 'C', 'ﾀﾞｲ'),
('公立大学法人', 'C', 'ﾀﾞｲ'),
('農事組合法人', 'C', 'ﾉｳ'),
('管理組合法人', 'C', 'ｶﾝﾘ'),
('社会保険労務士法人', 'C', 'ﾛｳﾑ'),
('営業所', 'O', 'ｴｲ'),
('出張所', 'O', 'ｼﾕﾂ'),
('連合会', 'B', 'ﾚﾝ'),
('共済組合', 'B', 'ｷﾖｳｻｲ'),
('協同組合', 'B', 'ｷﾖｳｸﾐ'),
('生命保険', 'B', 'ｾｲﾒｲ'),
('海上火災保険', 'B', 'ｶｲｼﾞﾖｳ'),
('火災海上保険', 'B', 'ｶｻｲ'),
('健康保険組合', 'B', 'ｹﾝﾎﾟ'),
('国民健康保険組合', 'B', 'ｺｸﾎ'),
('国民健康保険団体連合会', 'B', 'ｺｸﾎﾚﾝ'),
('社会保険診療報酬支払基金', 'B', 'ｼﾔﾎ'),
('厚生年金基金', 'B', 'ｺｳﾈﾝ'),
('従業員組合', 'B', 'ｼﾞﾕｳｸﾐ'),
('労働組合', 'B', 'ﾛｳｸﾐ'),
('生活協同組合', 'B', 'ｾｲｷﾖｳ'),
('食糧販売協同組合', 'B', 'ｼﾖｸﾊﾝｷﾖｳ'),
('国家公務員共済組合連合会', 'B', 'ｺｸｷﾖｳﾚﾝ'),
('農業協同組合連合会', 'B', 'ﾉｳｷﾖｳﾚﾝ'),
('経済農業協同組合連合会', 'B', 'ｹｲｻﾞｲﾚﾝ'),
('共済農業協同組合連合会', 'B', 'ｷﾖｳｻｲﾚﾝ'),
('漁業協同組合', 'B', 'ｷﾞﾖｷﾖｳ'),
('漁業協同組合連合会', 'B', 'ｷﾞﾖﾚﾝ'),
('公共職業安定所', 'B', 'ｼﾖｸｱﾝ'),
('社会福祉協議会', 'B', 'ｼﾔｷﾖｳ'),
('特別養護老人ホーム', 'B', 'ﾄｸﾖｳ'),
('有限責任事業組合', 'B', 'ﾕｳｸﾐ');

-- ==== 30_dates.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 日付モジュール（和暦・祝日・営業日・年齢）
-- 手本は Java 版 com.mileagetechno.hikarikit.date。エラーは SIGNAL SQLSTATE '45000' で、
-- メッセージの頭が RANGE / INVALID / PARSE。日付は DATE 型（時刻・タイムゾーンは見ない）。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部の補助 ----

DROP FUNCTION IF EXISTS _dates_days_in_month$$
CREATE FUNCTION _dates_days_in_month(y INT, m INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF m = 2 THEN
    RETURN IF((y % 4 = 0 AND y % 100 <> 0) OR y % 400 = 0, 29, 28);
  END IF;
  IF m IN (4, 6, 9, 11) THEN RETURN 30; END IF;
  RETURN 31;
END$$

DROP FUNCTION IF EXISTS _dates_make$$
CREATE FUNCTION _dates_make(y INT, m INT, d INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CAST(CONCAT(LPAD(y, 4, '0'), '-', LPAD(m, 2, '0'), '-', LPAD(d, 2, '0')) AS DATE);
END$$

-- 日数を足す。DATE の範囲（〜9999-12-31）を超えたら RANGE
DROP FUNCTION IF EXISTS _dates_plus_days$$
CREATE FUNCTION _dates_plus_days(p_date DATE, n INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t BIGINT;
  -- DATE_ADD は 9999 年を越えるとエラーに、0001-01-01 の前は 0000 年の日付になる。作る前に通日（TO_DAYS: 0001-01-01=366、9999-12-31=3652424）で範囲を判定する
  SET t = CAST(TO_DAYS(p_date) AS SIGNED) + n;
  IF t < 366 OR t > 3652424 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外になりました';
  END IF;
  RETURN FROM_DAYS(t);
END$$

-- 0 以上の DECIMAL の割り算（切り捨て）。DIV は結果を BIGINT にするので、答えが 64 ビットを超える計算では使えない
DROP FUNCTION IF EXISTS _dec_div$$
CREATE FUNCTION _dec_div(p_n DECIMAL(40, 0), p_d DECIMAL(40, 0)) RETURNS DECIMAL(40, 0)
  DETERMINISTIC NO SQL
BEGIN
  RETURN (p_n - MOD(p_n, p_d)) / p_d;
END$$

-- 元号の番号（1=明治 2=大正 3=昭和 4=平成 5=令和）。1873-01-01 より前は RANGE
DROP FUNCTION IF EXISTS _dates_era_index$$
CREATE FUNCTION _dates_era_index(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date < '1873-01-01' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 1873-01-01 より前は扱えません';
  END IF;
  IF p_date >= '2019-05-01' THEN RETURN 5; END IF;
  IF p_date >= '1989-01-08' THEN RETURN 4; END IF;
  IF p_date >= '1926-12-25' THEN RETURN 3; END IF;
  IF p_date >= '1912-07-30' THEN RETURN 2; END IF;
  RETURN 1;
END$$

-- 元号・和暦年・月・日 → 日付（元号の期間に無い日付は INVALID）
DROP FUNCTION IF EXISTS _dates_wareki_to_date$$
CREATE FUNCTION _dates_wareki_to_date(p_era INT, ey INT, m INT, d INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE sy INT;
  DECLARE y INT;
  DECLARE r DATE;
  SET sy = ELT(p_era, 1868, 1912, 1926, 1989, 2019);
  IF ey < 1 OR ey > 9999 - sy + 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0005] 和暦の年が不正です';
  END IF;
  SET y = sy + ey - 1;
  IF m < 1 OR m > 12 OR d < 1 OR d > _dates_days_in_month(y, m) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です';
  END IF;
  SET r = _dates_make(y, m, d);
  IF r < '1873-01-01' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 1873-01-01 より前は扱えません';
  END IF;
  IF _dates_era_index(r) <> p_era THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0004] 元号の期間外です';
  END IF;
  RETURN r;
END$$

-- s の位置 pos（1 始まり）から続く半角数字の数
DROP FUNCTION IF EXISTS _dates_digit_run$$
CREATE FUNCTION _dates_digit_run(s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, pos INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE n INT DEFAULT 0;
  WHILE pos + n <= CHAR_LENGTH(s) AND SUBSTRING(s, pos + n, 1) BETWEEN '0' AND '9' DO
    SET n = n + 1;
  END WHILE;
  RETURN n;
END$$

-- ---- 和暦 ----

-- 和暦の文字列にする。style: 0=令和元年5月1日 1=令和1年5月1日 2=R1.5.1 3=R01.05.01
DROP FUNCTION IF EXISTS dates_wareki_format$$
CREATE FUNCTION dates_wareki_format(p_date DATE, p_style INT) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE e INT;
  DECLARE ey INT;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF p_style IS NULL OR p_style < 0 OR p_style > 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 書式の番号が不正です';
  END IF;
  SET e = _dates_era_index(p_date);
  SET ey = YEAR(p_date) - ELT(e, 1868, 1912, 1926, 1989, 2019) + 1;
  IF p_style = 0 THEN
    RETURN CONCAT(ELT(e, '明治', '大正', '昭和', '平成', '令和'), IF(ey = 1, '元', ey), '年', MONTH(p_date), '月', DAY(p_date), '日');
  ELSEIF p_style = 1 THEN
    RETURN CONCAT(ELT(e, '明治', '大正', '昭和', '平成', '令和'), ey, '年', MONTH(p_date), '月', DAY(p_date), '日');
  ELSEIF p_style = 2 THEN
    RETURN CONCAT(ELT(e, 'M', 'T', 'S', 'H', 'R'), ey, '.', MONTH(p_date), '.', DAY(p_date));
  END IF;
  RETURN CONCAT(ELT(e, 'M', 'T', 'S', 'H', 'R'), IF(ey < 10, CONCAT('0', ey), ey), '.', LPAD(MONTH(p_date), 2, '0'), '.', LPAD(DAY(p_date), 2, '0'));
END$$

-- 和暦の文字列を日付にする。令和元年5月1日 / R1.5.1 / r01/05/01 / Ｒ１．５．１ など（空白は無視）。
-- 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE
DROP FUNCTION IF EXISTS dates_wareki_parse$$
CREATE FUNCTION dates_wareki_parse(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE cp INT;
  DECLARE i INT DEFAULT 1;
  DECLARE n INT;
  DECLARE era INT DEFAULT 0;
  DECLARE pos INT DEFAULT 1;
  DECLARE ey INT;
  DECLARE mo INT;
  DECLARE dd INT;
  DECLARE sep1 INT DEFAULT 0;
  DECLARE sep2 INT DEFAULT 0;
  DECLARE run INT;
  DECLARE head2 VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE head1 VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;

  IF p_text IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  -- 全角の英数記号を半角に、空白を除く
  SET n = CHAR_LENGTH(p_text);
  WHILE i <= n DO
    SET ch = SUBSTRING(p_text, i, 1);
    SET cp = _ord(ch);
    IF cp NOT IN (32, 9, 13, 10, 12288) THEN
      IF cp BETWEEN 65281 AND 65374 THEN SET ch = _chr(cp - 65248); END IF;
      SET s = CONCAT(s, ch);
    END IF;
    SET i = i + 1;
  END WHILE;

  -- 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
  IF CHAR_LENGTH(s) = 7 AND s REGEXP '^[1-5][0-9]+$' THEN
    SET s = CONCAT(SUBSTRING('MTSHR', CAST(LEFT(s, 1) AS UNSIGNED), 1), SUBSTRING(s, 2, 2), '.', SUBSTRING(s, 4, 2), '.', SUBSTRING(s, 6, 2));
  END IF;

  -- 元号（漢字 2 文字 → 漢字 1 文字 → 英字）
  SET head2 = LEFT(s, 2);
  SET head1 = LEFT(s, 1);
  IF head2 = '明治' THEN SET era = 1, pos = 3;
  ELSEIF head2 = '大正' THEN SET era = 2, pos = 3;
  ELSEIF head2 = '昭和' THEN SET era = 3, pos = 3;
  ELSEIF head2 = '平成' THEN SET era = 4, pos = 3;
  ELSEIF head2 = '令和' THEN SET era = 5, pos = 3;
  ELSEIF head1 = '明' THEN SET era = 1, pos = 2;
  ELSEIF head1 = '大' THEN SET era = 2, pos = 2;
  ELSEIF head1 = '昭' THEN SET era = 3, pos = 2;
  ELSEIF head1 = '平' THEN SET era = 4, pos = 2;
  ELSEIF head1 = '令' THEN SET era = 5, pos = 2;
  ELSEIF head1 <> '' AND _ord(head1) < 128 THEN
    SET head1 = UPPER(head1);
    IF head1 = 'M' THEN SET era = 1, pos = 2;
    ELSEIF head1 = 'T' THEN SET era = 2, pos = 2;
    ELSEIF head1 = 'S' THEN SET era = 3, pos = 2;
    ELSEIF head1 = 'H' THEN SET era = 4, pos = 2;
    ELSEIF head1 = 'R' THEN SET era = 5, pos = 2;
    END IF;
  END IF;
  IF era = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;

  -- 年（元 または 数字 1〜4 桁）
  IF SUBSTRING(s, pos, 1) = '元' THEN
    SET ey = 1, pos = pos + 1;
  ELSE
    SET run = _dates_digit_run(s, pos);
    IF run = 0 OR run > 4 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
    END IF;
    SET ey = CAST(SUBSTRING(s, pos, run) AS UNSIGNED), pos = pos + run;
  END IF;
  -- 年の区切り（1=年 2=. / -）
  SET ch = SUBSTRING(s, pos, 1);
  IF ch = '年' THEN SET sep1 = 1, pos = pos + 1;
  ELSEIF ch IN ('.', '/', '-') THEN SET sep1 = 2, pos = pos + 1;
  END IF;
  IF sep1 = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  -- 月
  SET run = _dates_digit_run(s, pos);
  IF run = 0 OR run > 4 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  SET mo = CAST(SUBSTRING(s, pos, run) AS UNSIGNED), pos = pos + run;
  SET ch = SUBSTRING(s, pos, 1);
  IF ch = '月' THEN SET sep2 = 1, pos = pos + 1;
  ELSEIF ch IN ('.', '/', '-') THEN SET sep2 = 2, pos = pos + 1;
  END IF;
  IF sep2 = 0 OR sep1 <> sep2 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  -- 日
  SET run = _dates_digit_run(s, pos);
  IF run = 0 OR run > 4 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  SET dd = CAST(SUBSTRING(s, pos, run) AS UNSIGNED), pos = pos + run;
  IF sep1 = 1 AND SUBSTRING(s, pos, 1) = '日' THEN SET pos = pos + 1; END IF;
  IF pos <> CHAR_LENGTH(s) + 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  RETURN _dates_wareki_to_date(era, ey, mo, dd);
END$$

-- ---- 祝日 ----

-- その月の第 n 月曜日の日
DROP FUNCTION IF EXISTS _dates_nth_monday$$
CREATE FUNCTION _dates_nth_monday(y INT, m INT, n INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN 1 + (7 - WEEKDAY(_dates_make(y, m, 1))) % 7 + 7 * (n - 1);
END$$

DROP FUNCTION IF EXISTS _dates_vernal_equinox$$
CREATE FUNCTION _dates_vernal_equinox(y INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v BIGINT;
  IF y <= 1979 THEN
    SET v = 208357 * 100 + 242194 * (y - 1980) - ((y - 1983) DIV 4) * 1000000;
  ELSE
    SET v = 208431 * 100 + 242194 * (y - 1980) - ((y - 1980) DIV 4) * 1000000;
  END IF;
  RETURN v DIV 1000000;
END$$

DROP FUNCTION IF EXISTS _dates_autumnal_equinox$$
CREATE FUNCTION _dates_autumnal_equinox(y INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v BIGINT;
  IF y <= 1979 THEN
    SET v = 232588 * 100 + 242194 * (y - 1980) - ((y - 1983) DIV 4) * 1000000;
  ELSE
    SET v = 232488 * 100 + 242194 * (y - 1980) - ((y - 1980) DIV 4) * 1000000;
  END IF;
  RETURN v DIV 1000000;
END$$

-- 国民の祝日（振替休日・国民の休日を除く）。範囲外の年・祝日でない日は NULL
DROP FUNCTION IF EXISTS _dates_national_holiday$$
CREATE FUNCTION _dates_national_holiday(p_date DATE) RETURNS VARCHAR(32) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE y INT DEFAULT YEAR(p_date);
  DECLARE mo INT DEFAULT MONTH(p_date);
  DECLARE d INT DEFAULT DAY(p_date);
  IF y < 1955 OR y > 2099 THEN RETURN NULL; END IF;
  CASE mo
    WHEN 1 THEN
      IF d = 1 THEN RETURN '元日'; END IF;
      IF IF(y <= 1999, d = 15, d = _dates_nth_monday(y, 1, 2)) THEN RETURN '成人の日'; END IF;
    WHEN 2 THEN
      IF d = 11 AND y >= 1967 THEN RETURN '建国記念の日'; END IF;
      IF d = 23 AND y >= 2020 THEN RETURN '天皇誕生日'; END IF;
      IF y = 1989 AND d = 24 THEN RETURN '大喪の礼'; END IF;
    WHEN 3 THEN
      IF d = _dates_vernal_equinox(y) THEN RETURN '春分の日'; END IF;
    WHEN 4 THEN
      IF d = 29 THEN
        RETURN IF(y <= 1988, '天皇誕生日', IF(y <= 2006, 'みどりの日', '昭和の日'));
      END IF;
      IF y = 1959 AND d = 10 THEN RETURN '結婚の儀'; END IF;
    WHEN 5 THEN
      IF d = 3 THEN RETURN '憲法記念日'; END IF;
      IF d = 4 AND y >= 2007 THEN RETURN 'みどりの日'; END IF;
      IF d = 5 THEN RETURN 'こどもの日'; END IF;
      IF y = 2019 AND d = 1 THEN RETURN '休日（祝日扱い）'; END IF;
    WHEN 6 THEN
      IF y = 1993 AND d = 9 THEN RETURN '結婚の儀'; END IF;
    WHEN 7 THEN
      IF y = 2020 THEN
        RETURN IF(d = 23, '海の日', IF(d = 24, 'スポーツの日', NULL));
      END IF;
      IF y = 2021 THEN
        RETURN IF(d = 22, '海の日', IF(d = 23, 'スポーツの日', NULL));
      END IF;
      IF y BETWEEN 1996 AND 2002 AND d = 20 THEN RETURN '海の日'; END IF;
      IF y >= 2003 AND d = _dates_nth_monday(y, 7, 3) THEN RETURN '海の日'; END IF;
    WHEN 8 THEN
      IF y = 2020 THEN RETURN IF(d = 10, '山の日', NULL); END IF;
      IF y = 2021 THEN RETURN IF(d = 8, '山の日', NULL); END IF;
      IF y >= 2016 AND d = 11 THEN RETURN '山の日'; END IF;
    WHEN 9 THEN
      IF d = _dates_autumnal_equinox(y) THEN RETURN '秋分の日'; END IF;
      IF y BETWEEN 1966 AND 2002 AND d = 15 THEN RETURN '敬老の日'; END IF;
      IF y >= 2003 AND d = _dates_nth_monday(y, 9, 3) THEN RETURN '敬老の日'; END IF;
    WHEN 10 THEN
      IF y = 2020 OR y = 2021 THEN RETURN NULL; END IF;
      IF y BETWEEN 1966 AND 1999 AND d = 10 THEN RETURN '体育の日'; END IF;
      IF y >= 2000 AND d = _dates_nth_monday(y, 10, 2) THEN
        IF y <= 2018 THEN RETURN '体育の日'; END IF;
        RETURN IF(y = 2019, '体育の日（スポーツの日）', 'スポーツの日');
      END IF;
      IF y = 2019 AND d = 22 THEN RETURN '休日（祝日扱い）'; END IF;
    WHEN 11 THEN
      IF d = 3 THEN RETURN '文化の日'; END IF;
      IF d = 23 THEN RETURN '勤労感謝の日'; END IF;
      IF y = 1990 AND d = 12 THEN RETURN '即位礼正殿の儀'; END IF;
    WHEN 12 THEN
      IF d = 23 AND y BETWEEN 1989 AND 2018 THEN RETURN '天皇誕生日'; END IF;
    ELSE
      BEGIN END;
  END CASE;
  RETURN NULL;
END$$

-- 祝日・休日の名前。祝日でなければ NULL。1955〜2099 年の範囲外は RANGE
DROP FUNCTION IF EXISTS dates_holidays_name_of$$
CREATE FUNCTION dates_holidays_name_of(p_date DATE) RETURNS VARCHAR(32) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE nm VARCHAR(32) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE k DATE;
  DECLARE prev DATE;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF YEAR(p_date) < 1955 OR YEAR(p_date) > 2099 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけ扱えます';
  END IF;
  SET nm = _dates_national_holiday(p_date);
  IF nm IS NOT NULL THEN RETURN nm; END IF;
  SET prev = DATE_SUB(p_date, INTERVAL 1 DAY);
  -- 振替休日（2007 年〜: 祝日が日曜なら、その後の最初の祝日でない日）
  IF p_date >= '2007-01-02' THEN
    SET k = prev;
    WHILE _dates_national_holiday(k) IS NOT NULL DO
      IF WEEKDAY(k) = 6 AND k >= '2007-01-01' THEN RETURN '休日'; END IF;
      SET k = DATE_SUB(k, INTERVAL 1 DAY);
    END WHILE;
  END IF;
  -- 振替休日（1973-04-12〜2006 年: 日曜の祝日の翌日）
  IF prev >= '1973-04-12' AND prev < '2007-01-01' AND WEEKDAY(prev) = 6
     AND _dates_national_holiday(prev) IS NOT NULL THEN
    RETURN '休日';
  END IF;
  -- 国民の休日（祝日にはさまれた日）
  IF p_date >= '1985-12-27' AND _dates_national_holiday(prev) IS NOT NULL
     AND _dates_national_holiday(DATE_ADD(p_date, INTERVAL 1 DAY)) IS NOT NULL THEN
    IF p_date >= '2007-01-01' OR WEEKDAY(p_date) <> 6 THEN RETURN '休日'; END IF;
  END IF;
  RETURN NULL;
END$$

-- 祝日・休日なら 1、そうでなければ 0。範囲外は RANGE
DROP FUNCTION IF EXISTS dates_holidays_is_holiday$$
CREATE FUNCTION dates_holidays_is_holiday(p_date DATE) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  RETURN dates_holidays_name_of(p_date) IS NOT NULL;
END$$

-- ---- 営業日 ----
-- flags: 1=土 2=日 4=祝日・休日 8=年末年始(12/29-1/3) 16=銀行(12/31-1/3)。標準（土日祝休み）は 7
-- closed_days: 会社独自の休み。YYYY-MM-DD を | か , か ; でつなぐ（無ければ NULL か ''）

DROP FUNCTION IF EXISTS _dates_in_list$$
CREATE FUNCTION _dates_in_list(p_date DATE, p_list TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_list IS NULL OR p_list = '' THEN RETURN 0; END IF;
  RETURN INSTR(CONCAT('|', REPLACE(REPLACE(REPLACE(p_list, ',', '|'), ';', '|'), ' ', ''), '|'),
               CONCAT('|', DATE_FORMAT(p_date, '%Y-%m-%d'), '|')) > 0;
END$$

-- 会社独自の休みの一覧の検査。存在しない日付（2026-02-30 など）があれば INVALID（黙って無視しない）
DROP FUNCTION IF EXISTS _dates_check_list$$
CREATE FUNCTION _dates_check_list(p_list TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC NO SQL
BEGIN
  DECLARE rest TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT REPLACE(REPLACE(REPLACE(IFNULL(p_list, ''), ',', '|'), ';', '|'), ' ', '');
  DECLARE x TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE ok INT;
  WHILE rest <> '' DO
    SET x = SUBSTRING_INDEX(rest, '|', 1);
    SET rest = SUBSTRING(rest, CHAR_LENGTH(x) + 2);
    IF x <> '' THEN
      SET ok = 0;
      IF REGEXP_LIKE(x, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') THEN
        IF LEFT(x, 4) <> '0000' AND SUBSTRING(x, 6, 2) BETWEEN '01' AND '12' THEN
          SET ok = CAST(RIGHT(x, 2) AS UNSIGNED) BETWEEN 1 AND _dates_days_in_month(CAST(LEFT(x, 4) AS UNSIGNED), CAST(SUBSTRING(x, 6, 2) AS UNSIGNED));
        END IF;
      END IF;
      IF NOT ok THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 会社の休みの一覧に存在しない日付があります';
      END IF;
    END IF;
  END WHILE;
  RETURN 1;
END$$

-- 営業日なら 1（内部用。一覧の検査は公開の関数が先にする）
DROP FUNCTION IF EXISTS _dates_is_bd$$
CREATE FUNCTION _dates_is_bd(p_date DATE, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE w INT DEFAULT WEEKDAY(p_date);
  DECLARE m INT DEFAULT MONTH(p_date);
  DECLARE d INT DEFAULT DAY(p_date);
  DECLARE f INT DEFAULT IFNULL(p_flags, 0);
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF (f & 1) <> 0 AND w = 5 THEN RETURN 0; END IF;
  IF (f & 2) <> 0 AND w = 6 THEN RETURN 0; END IF;
  IF (f & 8) <> 0 AND ((m = 12 AND d >= 29) OR (m = 1 AND d <= 3)) THEN RETURN 0; END IF;
  IF (f & 16) <> 0 AND ((m = 12 AND d = 31) OR (m = 1 AND d <= 3)) THEN RETURN 0; END IF;
  IF (f & 4) <> 0 AND dates_holidays_is_holiday(p_date) THEN RETURN 0; END IF;
  IF _dates_in_list(p_date, p_closed_days) THEN RETURN 0; END IF;
  RETURN 1;
END$$

-- 営業日なら 1。祝日を見る設定で範囲外の年は RANGE
DROP FUNCTION IF EXISTS dates_business_calendar_is_business_day$$
CREATE FUNCTION dates_business_calendar_is_business_day(p_date DATE, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  RETURN _dates_is_bd(p_date, p_flags, p_closed_days);
END$$

-- 1 営業日ぶん進める（step=1）か戻る（step=-1）。休みが 366 日続いたら INVALID
DROP FUNCTION IF EXISTS _dates_bd_step$$
CREATE FUNCTION _dates_bd_step(p_date DATE, step INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE i INT DEFAULT 0;
  DECLARE d DATE DEFAULT p_date;
  WHILE i < 366 DO
    SET d = _dates_plus_days(d, step);
    IF _dates_is_bd(d, p_flags, p_closed_days) THEN RETURN d; END IF;
    SET i = i + 1;
  END WHILE;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0008] 営業日が見つかりません（休みが続きすぎます）';
  RETURN NULL;
END$$

-- n 営業日後（負なら前）。起点の日は数えない。n=0 なら起点のまま
DROP FUNCTION IF EXISTS dates_business_calendar_add_business_days$$
CREATE FUNCTION dates_business_calendar_add_business_days(p_date DATE, p_n INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE d DATE DEFAULT p_date;
  DECLARE s INT DEFAULT IF(p_n >= 0, 1, -1);
  DECLARE i INT DEFAULT 0;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  WHILE i < ABS(p_n) DO
    SET d = _dates_bd_step(d, s, p_flags, p_closed_days);
    SET i = i + 1;
  END WHILE;
  RETURN d;
END$$

-- 休みの日を営業日に寄せる。mode: 0=寄せない 1=翌営業日 2=前営業日 3=翌（月をまたぐなら前） 4=前（月をまたぐなら翌）
DROP FUNCTION IF EXISTS dates_business_calendar_adjust$$
CREATE FUNCTION dates_business_calendar_adjust(p_date DATE, p_mode INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE f DATE;
  DECLARE p DATE;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF p_mode IS NULL OR p_mode < 0 OR p_mode > 4 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 寄せ方の番号が不正です';
  END IF;
  IF p_mode = 0 OR _dates_is_bd(p_date, p_flags, p_closed_days) THEN RETURN p_date; END IF;
  IF p_mode = 1 THEN RETURN _dates_bd_step(p_date, 1, p_flags, p_closed_days); END IF;
  IF p_mode = 2 THEN RETURN _dates_bd_step(p_date, -1, p_flags, p_closed_days); END IF;
  IF p_mode = 3 THEN
    SET f = _dates_bd_step(p_date, 1, p_flags, p_closed_days);
    RETURN IF(MONTH(f) = MONTH(p_date), f, _dates_bd_step(p_date, -1, p_flags, p_closed_days));
  END IF;
  SET p = _dates_bd_step(p_date, -1, p_flags, p_closed_days);
  RETURN IF(MONTH(p) = MONTH(p_date), p, _dates_bd_step(p_date, 1, p_flags, p_closed_days));
END$$

-- 両端を含む営業日数。from が後なら負
DROP FUNCTION IF EXISTS dates_business_calendar_count_business_days$$
CREATE FUNCTION dates_business_calendar_count_business_days(p_from DATE, p_to DATE, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE a DATE DEFAULT p_from;
  DECLARE b DATE DEFAULT p_to;
  DECLARE sign INT DEFAULT 1;
  DECLARE c INT DEFAULT 0;
  DECLARE n INT;
  DECLARE i INT DEFAULT 0;
  DECLARE t DATE;
  IF YEAR(p_from) = 0 OR YEAR(p_to) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF a > b THEN SET t = a, a = b, b = t, sign = -1; END IF;
  SET n = DATEDIFF(b, a) + 1;
  WHILE i < n DO
    IF _dates_is_bd(DATE_ADD(a, INTERVAL i DAY), p_flags, p_closed_days) THEN SET c = c + 1; END IF;
    SET i = i + 1;
  END WHILE;
  RETURN c * sign;
END$$

-- 締め日と支払日から支払日を求める（例: 20日締め翌月10日払い = closing_day 20・months_after 1・pay_day 10）。
-- closing_day・pay_day の 0 は月末。支払日が休みなら mode（dates_business_calendar_adjust と同じ）で寄せる
DROP FUNCTION IF EXISTS dates_business_calendar_payment_date$$
CREATE FUNCTION dates_business_calendar_payment_date(p_date DATE, p_closing_day INT, p_months_after INT, p_pay_day INT, p_mode INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE y INT DEFAULT YEAR(p_date);
  DECLARE m INT DEFAULT MONTH(p_date);
  DECLARE len INT;
  DECLARE close_day INT;
  DECLARE pd INT;
  DECLARE total INT;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF p_closing_day < 0 OR (p_closing_day > 31 AND p_closing_day <> 99) OR p_pay_day < 0 OR (p_pay_day > 31 AND p_pay_day <> 99) OR p_months_after < 0 OR p_months_after > 120 THEN
    -- 寄せ方の番号も不正なら、手本の実行役と同じく番号の誤りを先に言う（止まる入力・種類は変わらない）
    IF p_mode IS NULL OR p_mode < 0 OR p_mode > 4 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 寄せ方の番号が不正です';
    END IF;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0009] 締め日・支払日の指定が不正です';
  END IF;
  SET len = _dates_days_in_month(y, m);
  SET close_day = IF(p_closing_day = 0 OR p_closing_day > len, len, p_closing_day);
  SET total = y * 12 + (m - 1);
  IF DAY(p_date) > close_day THEN SET total = total + 1; END IF;
  SET total = total + p_months_after;
  SET y = total DIV 12, m = total % 12 + 1;
  IF y > 9999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外になりました';
  END IF;
  SET len = _dates_days_in_month(y, m);
  SET pd = IF(p_pay_day = 0 OR p_pay_day > len, len, p_pay_day);
  RETURN dates_business_calendar_adjust(_dates_make(y, m, pd), p_mode, p_flags, p_closed_days);
END$$

-- その月の n 番目の営業日（1=月初の営業日、-1=月末の営業日）。無ければ INVALID
DROP FUNCTION IF EXISTS dates_business_calendar_nth_business_day_of_month$$
CREATE FUNCTION dates_business_calendar_nth_business_day_of_month(p_year INT, p_month INT, p_n INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE len INT;
  DECLARE cnt INT DEFAULT 0;
  DECLARE target INT;
  DECLARE i INT DEFAULT 1;
  DECLARE d DATE;
  IF p_n = 0 OR p_month < 1 OR p_month > 12 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0010] n または月が不正です';
  END IF;
  IF p_year < 1 OR p_year > 9999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0011] 年が範囲外です';
  END IF;
  SET len = _dates_days_in_month(p_year, p_month);
  SET target = ABS(p_n);
  WHILE i <= len DO
    SET d = _dates_make(p_year, p_month, IF(p_n > 0, i, len + 1 - i));
    IF _dates_is_bd(d, p_flags, p_closed_days) THEN
      SET cnt = cnt + 1;
      IF cnt = target THEN RETURN d; END IF;
    END IF;
    SET i = i + 1;
  END WHILE;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0012] その月の営業日が足りません';
  RETURN NULL;
END$$

-- ---- 年齢・学年 ----

-- 満年齢（年齢計算ニ関スル法律。2/29 生まれは平年なら 3/1 に加算）。基準日が生年月日より前なら INVALID
DROP FUNCTION IF EXISTS dates_ages_age$$
CREATE FUNCTION dates_ages_age(p_birth DATE, p_on DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE a INT;
  IF YEAR(p_birth) = 0 OR YEAR(p_on) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF p_on < p_birth THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0007] 基準日が生年月日より前です';
  END IF;
  SET a = YEAR(p_on) - YEAR(p_birth);
  IF MONTH(p_on) * 100 + DAY(p_on) < MONTH(p_birth) * 100 + DAY(p_birth) THEN SET a = a - 1; END IF;
  RETURN a;
END$$

-- 小学校に入学する年（その年の 4 月に入学。4/1 生まれは前の学年）
DROP FUNCTION IF EXISTS dates_ages_school_entry_year$$
CREATE FUNCTION dates_ages_school_entry_year(p_birth DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF YEAR(p_birth) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  RETURN IF(MONTH(p_birth) * 100 + DAY(p_birth) <= 401, YEAR(p_birth) + 6, YEAR(p_birth) + 7);
END$$

DELIMITER ;

-- ==== 31_text.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 文字モジュール（全角・半角・かな・全銀カナ・CP932）
-- 手本は Java 版 com.mileagetechno.hikarikit.text。エラーは SIGNAL SQLSTATE '45000'。
-- 全銀カナに直せない文字は「INVALID@位置: …」（位置は 0 始まりのコードポイント位置）。
-- 前提: 20_data_text.sql（CP932 の表・全銀の略語表）が先に入っていること。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部の補助 ----

DROP FUNCTION IF EXISTS _text_full_of_half$$
CREATE FUNCTION _text_full_of_half() RETURNS VARCHAR(80) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  -- U+FF61〜U+FF9D の半角カナに対応する全角の文字
  RETURN '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
END$$

-- 全角の文字（コードポイント）に対応する半角カナ。無ければ ''
DROP FUNCTION IF EXISTS _text_half_of$$
CREATE FUNCTION _text_half_of(cp INT) RETURNS VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE i INT DEFAULT INSTR(_text_full_of_half(), _chr(cp));
  IF i = 0 THEN RETURN ''; END IF;
  RETURN _chr(65377 + i - 1);
END$$

-- カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
DROP FUNCTION IF EXISTS _text_is_voiced_ka$$
CREATE FUNCTION _text_is_voiced_ka(c INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF c <= 12482 THEN RETURN (c - 12459) % 2 = 1; END IF;
  RETURN c IN (12485, 12487, 12489);
END$$

-- 全角カナ（コードポイント）を半角にする。濁点つきは 2 文字。変換できなければ NULL
DROP FUNCTION IF EXISTS _text_half_kana$$
CREATE FUNCTION _text_half_kana(c INT) RETURNS VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE h VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE k INT;
  SET h = _text_half_of(c);
  IF h <> '' THEN RETURN h; END IF;
  IF c = 12532 THEN RETURN CONCAT(_text_half_of(12454), _chr(65438)); END IF;   -- ヴ
  IF c = 12535 THEN RETURN CONCAT(_text_half_of(12527), _chr(65438)); END IF;   -- ヷ
  IF c = 12538 THEN RETURN CONCAT(_text_half_of(12530), _chr(65438)); END IF;   -- ヺ
  IF c IN (12443, 12441) THEN RETURN _chr(65438); END IF;                       -- ゛ と結合用の濁点
  IF c IN (12444, 12442) THEN RETURN _chr(65439); END IF;                       -- ゜ と結合用の半濁点
  IF c BETWEEN 12460 AND 12489 AND _text_is_voiced_ka(c) THEN
    RETURN CONCAT(_text_half_of(c - 1), _chr(65438));
  END IF;
  IF c BETWEEN 12495 AND 12509 THEN
    SET k = (c - 12495) % 3;
    IF k = 1 THEN RETURN CONCAT(_text_half_of(c - k), _chr(65438)); END IF;
    IF k = 2 THEN RETURN CONCAT(_text_half_of(c - k), _chr(65439)); END IF;
  END IF;
  RETURN NULL;
END$$

-- 半角カナ＋濁点・半濁点を 1 文字の全角にできればそのコードポイント、できなければ 0
DROP FUNCTION IF EXISTS _text_combine$$
CREATE FUNCTION _text_combine(half VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, mark VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE i INT DEFAULT _ord(half) - 65377;
  DECLARE f INT;
  IF i < 0 OR i >= CHAR_LENGTH(_text_full_of_half()) THEN RETURN 0; END IF;
  SET f = _ord(SUBSTRING(_text_full_of_half(), i + 1, 1));
  IF mark = _chr(65438) THEN
    IF f = 12454 THEN RETURN 12532; END IF;
    IF f = 12527 THEN RETURN 12535; END IF;
    IF f = 12530 THEN RETURN 12538; END IF;
    IF (f BETWEEN 12459 AND 12481 AND (f - 12459) % 2 = 0) OR f IN (12484, 12486, 12488) THEN RETURN f + 1; END IF;
    IF f BETWEEN 12495 AND 12507 AND (f - 12495) % 3 = 0 THEN RETURN f + 1; END IF;
  ELSEIF mark = _chr(65439) THEN
    IF f BETWEEN 12495 AND 12507 AND (f - 12495) % 3 = 0 THEN RETURN f + 2; END IF;
  END IF;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _text_hira_to_kata$$
CREATE FUNCTION _text_hira_to_kata(c INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF (c BETWEEN 12353 AND 12438) OR c = 12445 OR c = 12446 THEN RETURN c + 96; END IF;
  RETURN c;
END$$

DROP FUNCTION IF EXISTS _text_is_alnum$$
CREATE FUNCTION _text_is_alnum(c INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (c BETWEEN 48 AND 57) OR (c BETWEEN 65 AND 90) OR (c BETWEEN 97 AND 122);
END$$

-- ---- 全角・半角、ひらがな・カタカナ ----

-- 全角を半角にする。flags: 1=英数字 2=記号 4=空白 8=カナ（15 で全部）
DROP FUNCTION IF EXISTS text_kana_to_hankaku$$
CREATE FUNCTION text_kana_to_hankaku(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE c INT;
  DECLARE a INT;
  DECLARE h VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE alnum TINYINT(1);
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET ch = SUBSTRING(p_input, i, 1);
    SET c = _ord(ch);
    IF c BETWEEN 65281 AND 65374 THEN
      SET a = c - 65248;
      SET alnum = _text_is_alnum(a);
      IF (alnum AND (p_flags & 1) <> 0) OR (NOT alnum AND (p_flags & 2) <> 0) THEN
        SET o = CONCAT(o, _chr(a));
      ELSE
        SET o = CONCAT(o, ch);
      END IF;
    ELSEIF c = 12288 THEN
      IF (p_flags & 4) <> 0 THEN SET o = CONCAT(o, ' '); ELSE SET o = CONCAT(o, ch); END IF;
    ELSEIF (p_flags & 8) <> 0 THEN
      SET h = _text_half_kana(c);
      IF h IS NOT NULL THEN SET o = CONCAT(o, h); ELSE SET o = CONCAT(o, ch); END IF;
    ELSE
      SET o = CONCAT(o, ch);
    END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- 半角を全角にする（ｶﾞ のような 2 文字は 1 文字にまとめる）。flags は text_kana_to_hankaku と同じ
DROP FUNCTION IF EXISTS text_kana_to_zenkaku$$
CREATE FUNCTION text_kana_to_zenkaku(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE m VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE c INT;
  DECLARE comb INT;
  DECLARE alnum TINYINT(1);
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET ch = SUBSTRING(p_input, i, 1);
    SET c = _ord(ch);
    SET i = i + 1;
    IF c BETWEEN 33 AND 126 THEN
      SET alnum = _text_is_alnum(c);
      IF (alnum AND (p_flags & 1) <> 0) OR (NOT alnum AND (p_flags & 2) <> 0) THEN
        SET o = CONCAT(o, _chr(c + 65248));
      ELSE
        SET o = CONCAT(o, ch);
      END IF;
    ELSEIF c = 32 THEN
      IF (p_flags & 4) <> 0 THEN SET o = CONCAT(o, _chr(12288)); ELSE SET o = CONCAT(o, ch); END IF;
    ELSEIF (p_flags & 8) <> 0 AND c BETWEEN 65377 AND 65437 THEN
      SET comb = 0;
      IF i <= n THEN
        SET m = SUBSTRING(p_input, i, 1);
        IF m = _chr(65438) OR m = _chr(65439) THEN
          SET comb = _text_combine(ch, m);
        END IF;
      END IF;
      IF comb <> 0 THEN
        SET o = CONCAT(o, _chr(comb));
        SET i = i + 1;
      ELSE
        SET o = CONCAT(o, SUBSTRING(_text_full_of_half(), c - 65377 + 1, 1));
      END IF;
    ELSEIF (p_flags & 8) <> 0 AND c = 65438 THEN
      SET o = CONCAT(o, _chr(12443));
    ELSEIF (p_flags & 8) <> 0 AND c = 65439 THEN
      SET o = CONCAT(o, _chr(12444));
    ELSE
      SET o = CONCAT(o, ch);
    END IF;
  END WHILE;
  RETURN o;
END$$

-- ひらがなをカタカナにする（ぁ〜ゖ、ゝゞ）。半角カナにはしない
DROP FUNCTION IF EXISTS text_kana_hiragana_to_katakana$$
CREATE FUNCTION text_kana_hiragana_to_katakana(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET o = CONCAT(o, _chr(_text_hira_to_kata(_ord(SUBSTRING(p_input, i, 1)))));
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- カタカナをひらがなにする（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
DROP FUNCTION IF EXISTS text_kana_katakana_to_hiragana$$
CREATE FUNCTION text_kana_katakana_to_hiragana(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE c INT;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET c = _ord(SUBSTRING(p_input, i, 1));
    IF (c BETWEEN 12449 AND 12534) OR c = 12541 OR c = 12542 THEN SET c = c - 96; END IF;
    SET o = CONCAT(o, _chr(c));
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- ---- 全銀カナ ----

-- 全銀フォーマット用の半角カナにする（offset は account_name から呼ぶときの位置の足し算）
DROP FUNCTION IF EXISTS _text_zengin_convert$$
CREATE FUNCTION _text_zengin_convert(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_ext TINYINT(1), p_offset INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_s);
  DECLARE c INT;
  DECLARE k INT;
  DECLARE j INT;
  DECLARE m INT;
  DECLARE x VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE seq VARCHAR(16) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE h VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE xc INT;
  DECLARE ok TINYINT(1);
  DECLARE msg VARCHAR(128) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_s IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET c = _ord(SUBSTRING(p_s, i, 1));
    IF c BETWEEN 65281 AND 65374 THEN SET c = c - 65248;
    ELSEIF c = 12288 THEN SET c = 32;
    END IF;
    IF c BETWEEN 97 AND 122 THEN SET c = c - 32; END IF;
    SET c = _text_hira_to_kata(c);
    IF INSTR('ーｰ-‐‑–—―−', _chr(c)) > 0 THEN
      SET o = CONCAT(o, '-');
    ELSEIF c = 12539 OR c = 65381 THEN
      SET o = CONCAT(o, '.');
    ELSEIF c IN (92, 165, 65509) THEN
      IF NOT p_ext THEN
        SET msg = CONCAT('INVALID@', p_offset + i - 1, ': [HK-TEXT-0001] 全銀フォーマットで使えない文字です');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
      END IF;
      SET o = CONCAT(o, _chr(92));
    ELSE
      IF c = 12300 THEN SET c = 65378;
      ELSEIF c = 12301 THEN SET c = 65379;
      END IF;
      IF c = 12536 THEN
        SET seq = CONCAT(_chr(65394), _chr(65438));      -- ヸ
      ELSEIF c = 12537 THEN
        SET seq = CONCAT(_chr(65396), _chr(65438));      -- ヹ
      ELSE
        SET k = INSTR('ァィゥェォッャュョヮヵヶヰヱ', _chr(c));
        IF k > 0 THEN SET c = _ord(SUBSTRING('アイウエオツヤユヨワカケイエ', k, 1)); END IF;
        SET h = _text_half_kana(c);
        IF h IS NOT NULL THEN SET seq = h; ELSE SET seq = _chr(c); END IF;
      END IF;
      SET j = 1;
      SET m = CHAR_LENGTH(seq);
      WHILE j <= m DO
        SET x = SUBSTRING(seq, j, 1);
        SET k = INSTR('ｧｨｩｪｫｯｬｭｮ', x);
        IF k > 0 THEN SET x = SUBSTRING('ｱｲｳｴｵﾂﾔﾕﾖ', k, 1); END IF;
        SET xc = _ord(x);
        SET ok = (xc BETWEEN 48 AND 57) OR (xc BETWEEN 65 AND 90) OR xc IN (32, 40, 41, 45, 46)
                 OR (xc BETWEEN 65382 AND 65439 AND xc <> 65392)
                 OR (p_ext AND xc IN (92, 47, 65378, 65379));
        IF NOT ok THEN
          SET msg = CONCAT('INVALID@', p_offset + i - 1, ': [HK-TEXT-0001] 全銀フォーマットで使えない文字です');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
        END IF;
        SET o = CONCAT(o, x);
        SET j = j + 1;
      END WHILE;
    END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- 全銀フォーマット用の半角カナにする。ext=1 で ￥ ／ ｢ ｣ も使う。使えない文字は INVALID@位置
DROP FUNCTION IF EXISTS text_zengin_to_zengin$$
CREATE FUNCTION text_zengin_to_zengin(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_ext TINYINT(1)) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN _text_zengin_convert(p_input, p_ext, 0);
END$$

-- 全銀フォーマット用のバイト列（JIS X 0201 = Shift_JIS の 1 バイト文字）にする。VARBINARY で返る
DROP FUNCTION IF EXISTS text_zengin_to_zengin_bytes$$
CREATE FUNCTION text_zengin_to_zengin_bytes(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_ext TINYINT(1)) RETURNS VARBINARY(16000)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE z TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT _text_zengin_convert(p_input, p_ext, 0);
  DECLARE hx TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(z);
  DECLARE c INT;
  WHILE i <= n DO
    SET c = _ord(SUBSTRING(z, i, 1));
    SET hx = CONCAT(hx, LPAD(HEX(IF(c < 128, c, c - 65377 + 161)), 2, '0'));
    SET i = i + 1;
  END WHILE;
  RETURN UNHEX(hx);
END$$

DROP FUNCTION IF EXISTS _text_is_space$$
CREATE FUNCTION _text_is_space(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN ch = ' ' OR ch = _chr(12288);
END$$

-- 口座名義を略語と全銀カナにする。
--   株式会社ユウチヨシヨウジ → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ ／ ユウチヨシヨウジ株式会社トウキヨウ営業所 → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
-- 法人・営業所の略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
-- 同じ種類の略語が 2 回出る、漢字の名称が残る、のときは INVALID@位置
DROP FUNCTION IF EXISTS text_zengin_account_name$$
CREATE FUNCTION text_zengin_account_name(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_ext TINYINT(1)) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE s_start INT DEFAULT 0;       -- 0 始まりの位置（end は含まない）
  DECLARE s_end INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE used VARCHAR(3) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE buf_start INT;
  DECLARE after_abbrev TINYINT(1) DEFAULT 0;
  DECLARE i INT;
  DECLARE h_name VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE h_cat CHAR(1) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE h_kana VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE h_len INT;
  DECLARE a INT;
  DECLARE b INT;
  DECLARE msg VARCHAR(128) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE s_start < s_end AND _text_is_space(SUBSTRING(p_input, s_start + 1, 1)) DO SET s_start = s_start + 1; END WHILE;
  WHILE s_end > s_start AND _text_is_space(SUBSTRING(p_input, s_end, 1)) DO SET s_end = s_end - 1; END WHILE;
  SET buf_start = s_start;
  SET i = s_start;
  WHILE i < s_end DO
    SET h_name = NULL;
    SELECT name, category, kana INTO h_name, h_cat, h_kana
      FROM text_zengin_abbreviation
     WHERE name = SUBSTRING(p_input, i + 1, CHAR_LENGTH(name)) AND i + CHAR_LENGTH(name) <= s_end
     ORDER BY CHAR_LENGTH(name) DESC LIMIT 1;
    IF h_name IS NULL THEN
      SET i = i + 1;
    ELSE
      IF LOCATE(h_cat, used) > 0 THEN
        SET msg = CONCAT('INVALID@', i, ': [HK-TEXT-0002] 同じ種類の略語が 2 回あります');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
      END IF;
      SET used = CONCAT(used, h_cat);
      -- 略語の前の文字列（前の略語の後ろなら先頭の空白、略語の前なので末尾の空白を落とす）
      SET a = buf_start, b = i;
      IF after_abbrev THEN
        WHILE a < b AND _text_is_space(SUBSTRING(p_input, a + 1, 1)) DO SET a = a + 1; END WHILE;
      END IF;
      WHILE b > a AND _text_is_space(SUBSTRING(p_input, b, 1)) DO SET b = b - 1; END WHILE;
      SET o = CONCAT(o, _text_zengin_convert(SUBSTRING(p_input, a + 1, b - a), p_ext, a));
      SET h_len = CHAR_LENGTH(h_name);
      IF h_cat = 'B' THEN
        SET o = CONCAT(o, h_kana);
      ELSEIF i = s_start THEN
        SET o = CONCAT(o, h_kana, ')');
      ELSEIF i + h_len = s_end THEN
        SET o = CONCAT(o, '(', h_kana);
      ELSE
        SET o = CONCAT(o, '(', h_kana, ')');
      END IF;
      SET i = i + h_len;
      SET buf_start = i;
      SET after_abbrev = 1;
    END IF;
  END WHILE;
  SET a = buf_start, b = s_end;
  IF after_abbrev THEN
    WHILE a < b AND _text_is_space(SUBSTRING(p_input, a + 1, 1)) DO SET a = a + 1; END WHILE;
  END IF;
  SET o = CONCAT(o, _text_zengin_convert(SUBSTRING(p_input, a + 1, b - a), p_ext, a));
  RETURN o;
END$$

-- ---- CP932 ----

-- そのコードポイントを CP932 で表せるか（表は text_cp932_bits）
DROP FUNCTION IF EXISTS _text_is_cp932_char$$
CREATE FUNCTION _text_is_cp932_char(cp INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v INT;
  IF cp < 0 OR cp > 65535 THEN RETURN 0; END IF;
  SELECT b INTO v FROM text_cp932_bits WHERE i = (cp >> 3);
  RETURN (v & (1 << (cp & 7))) <> 0;
END$$

-- CP932 で表せない最初の文字の位置（0 始まり）。無ければ -1
DROP FUNCTION IF EXISTS text_cp932_find_non_cp932$$
CREATE FUNCTION text_cp932_find_non_cp932(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    IF NOT _text_is_cp932_char(_ord(SUBSTRING(p_input, i, 1))) THEN RETURN i - 1; END IF;
    SET i = i + 1;
  END WHILE;
  RETURN -1;
END$$

-- 全部 CP932 で表せれば 1
DROP FUNCTION IF EXISTS text_cp932_is_cp932$$
CREATE FUNCTION text_cp932_is_cp932(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN text_cp932_find_non_cp932(p_input) < 0;
END$$

-- 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える
DROP FUNCTION IF EXISTS text_cp932_to_cp932_safe$$
CREATE FUNCTION text_cp932_to_cp932_safe(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(p_input,
           _chr(12316), _chr(65374)), _chr(8722), _chr(65293)), _chr(8214), _chr(8741)),
           _chr(162), _chr(65504)), _chr(163), _chr(65505)), _chr(172), _chr(65506)), _chr(8212), _chr(8213));
END$$

DELIMITER ;

-- ==== 32_number.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 番号モジュール（検査用数字・電話番号・郵便番号・公的コード）
-- 手本は Java 版 com.mileagetechno.hikarikit.number。is_valid_* は形式の検査だけ（1=正しい 0=正しくない）。
-- *_check_digit は不正な入力に対して「INVALID: …」のエラー。
-- 前提: 20_data_number.sql（市外局番の規則の表）が先に入っていること。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 検査用数字 ----

DROP FUNCTION IF EXISTS _number_is_digits$$
CREATE FUNCTION _number_is_digits(s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, len INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF s IS NULL OR s = '' THEN RETURN 0; END IF;
  IF len >= 0 AND CHAR_LENGTH(s) <> len THEN RETURN 0; END IF;
  RETURN s REGEXP '^[0-9]+$';
END$$

-- 個人番号（マイナンバー）の検査用数字。body は先頭 11 桁
DROP FUNCTION IF EXISTS number_check_digits_my_number_check_digit$$
CREATE FUNCTION number_check_digits_my_number_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  DECLARE q INT;
  DECLARE r INT;
  IF NOT _number_is_digits(p_body, 11) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0001] 個人番号の先頭 11 桁は半角数字 11 桁で指定してください';
  END IF;
  WHILE n <= 11 DO
    SET q = IF(n <= 6, n + 1, n - 5);
    SET total = total + CAST(SUBSTRING(p_body, 11 - n + 1, 1) AS UNSIGNED) * q;
    SET n = n + 1;
  END WHILE;
  SET r = total % 11;
  RETURN IF(r <= 1, 0, 11 - r);
END$$

-- 個人番号（12 桁）として正しいか
DROP FUNCTION IF EXISTS number_check_digits_is_valid_my_number$$
CREATE FUNCTION number_check_digits_is_valid_my_number(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_input, 12) THEN RETURN 0; END IF;
  RETURN number_check_digits_my_number_check_digit(LEFT(p_input, 11)) = CAST(SUBSTRING(p_input, 12, 1) AS UNSIGNED);
END$$

-- 法人番号の検査用数字（法人番号では先頭の 1 桁）。body は基礎番号 12 桁
DROP FUNCTION IF EXISTS number_check_digits_corporate_number_check_digit$$
CREATE FUNCTION number_check_digits_corporate_number_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  IF NOT _number_is_digits(p_body, 12) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0001] 法人番号の基礎番号 12 桁は半角数字 12 桁で指定してください';
  END IF;
  WHILE n <= 12 DO
    SET total = total + CAST(SUBSTRING(p_body, 12 - n + 1, 1) AS UNSIGNED) * IF(n % 2 = 1, 1, 2);
    SET n = n + 1;
  END WHILE;
  RETURN 9 - total % 9;
END$$

-- 法人番号（13 桁）として正しいか
DROP FUNCTION IF EXISTS number_check_digits_is_valid_corporate_number$$
CREATE FUNCTION number_check_digits_is_valid_corporate_number(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_input, 13) THEN RETURN 0; END IF;
  RETURN number_check_digits_corporate_number_check_digit(SUBSTRING(p_input, 2)) = CAST(LEFT(p_input, 1) AS UNSIGNED);
END$$

-- インボイスの登録番号（T ＋ 13 桁）として正しいか。T は半角大文字のみ
DROP FUNCTION IF EXISTS number_check_digits_is_valid_invoice_number$$
CREATE FUNCTION number_check_digits_is_valid_invoice_number(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL OR CHAR_LENGTH(p_input) <> 14 OR LEFT(p_input, 1) <> 'T' THEN RETURN 0; END IF;
  RETURN number_check_digits_is_valid_corporate_number(SUBSTRING(p_input, 2));
END$$

-- GTIN（JAN・EAN-13/8・UPC-A・ITF-14）の検査用数字。body は 7・11・12・13 桁
DROP FUNCTION IF EXISTS number_check_digits_gtin_check_digit$$
CREATE FUNCTION number_check_digits_gtin_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  DECLARE len INT;
  IF NOT _number_is_digits(p_body, -1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0001] GTIN は半角数字で指定してください';
  END IF;
  SET len = CHAR_LENGTH(p_body);
  IF len NOT IN (7, 11, 12, 13) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0002] GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）';
  END IF;
  WHILE n <= len DO
    SET total = total + CAST(SUBSTRING(p_body, len - n + 1, 1) AS UNSIGNED) * IF(n % 2 = 1, 3, 1);
    SET n = n + 1;
  END WHILE;
  RETURN (10 - total % 10) % 10;
END$$

-- GTIN（8・12・13・14 桁）として正しいか
DROP FUNCTION IF EXISTS number_check_digits_is_valid_gtin$$
CREATE FUNCTION number_check_digits_is_valid_gtin(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE n INT;
  IF NOT _number_is_digits(p_input, -1) THEN RETURN 0; END IF;
  SET n = CHAR_LENGTH(p_input);
  IF n NOT IN (8, 12, 13, 14) THEN RETURN 0; END IF;
  RETURN number_check_digits_gtin_check_digit(LEFT(p_input, n - 1)) = CAST(RIGHT(p_input, 1) AS UNSIGNED);
END$$

-- Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上
DROP FUNCTION IF EXISTS number_check_digits_luhn_check_digit$$
CREATE FUNCTION number_check_digits_luhn_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  DECLARE len INT;
  DECLARE x INT;
  IF NOT _number_is_digits(p_body, -1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0001] Luhn は半角数字で指定してください';
  END IF;
  SET len = CHAR_LENGTH(p_body);
  WHILE n <= len DO
    SET x = CAST(SUBSTRING(p_body, len - n + 1, 1) AS UNSIGNED);
    IF n % 2 = 1 THEN
      SET x = x * 2;
      IF x > 9 THEN SET x = x - 9; END IF;
    END IF;
    SET total = total + x;
    SET n = n + 1;
  END WHILE;
  RETURN (10 - total % 10) % 10;
END$$

-- Luhn で正しいか（2 桁以上）
DROP FUNCTION IF EXISTS number_check_digits_is_valid_luhn$$
CREATE FUNCTION number_check_digits_is_valid_luhn(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_input, -1) OR CHAR_LENGTH(p_input) < 2 THEN RETURN 0; END IF;
  RETURN number_check_digits_luhn_check_digit(LEFT(p_input, CHAR_LENGTH(p_input) - 1)) = CAST(RIGHT(p_input, 1) AS UNSIGNED);
END$$

-- 全角の英数字を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く
DROP FUNCTION IF EXISTS number_check_digits_normalize$$
CREATE FUNCTION number_check_digits_normalize(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE c INT;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET ch = SUBSTRING(p_input, i, 1);
    SET c = _ord(ch);
    IF c NOT IN (32, 12288, 45, 8208, 8722, 12540, 65293, 8213) THEN
      IF (c BETWEEN 65296 AND 65305) OR (c BETWEEN 65313 AND 65338) OR (c BETWEEN 65345 AND 65370) THEN
        SET ch = _chr(c - 65248);
      END IF;
      SET o = CONCAT(o, ch);
    END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- ---- 電話番号・郵便番号 ----

-- 数字だけにする（全角数字は半角に、+81 は 0 に）。使えない文字があれば NULL
DROP FUNCTION IF EXISTS _number_phone_digits$$
CREATE FUNCTION _number_phone_digits(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE d TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE c INT;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET ch = SUBSTRING(p_input, i, 1);
    SET c = _ord(ch);
    IF c BETWEEN 65296 AND 65305 THEN SET c = c - 65248; END IF;
    IF c = 65291 THEN SET c = 43; END IF;
    IF (c BETWEEN 48 AND 57) OR c = 43 THEN
      SET d = CONCAT(d, _chr(c));
    ELSEIF c NOT IN (32, 12288, 45, 8208, 8722, 12540, 65293, 8213, 40, 41, 65288, 65289, 46) THEN
      RETURN NULL;
    END IF;
    SET i = i + 1;
  END WHILE;
  IF LEFT(d, 3) = '+81' THEN SET d = CONCAT('0', SUBSTRING(d, 4)); END IF;
  IF INSTR(d, '+') > 0 THEN RETURN NULL; END IF;
  RETURN d;
END$$

-- 整形できれば電話番号のハイフン区切り、できなければ NULL
DROP FUNCTION IF EXISTS _number_format_phone$$
CREATE FUNCTION _number_format_phone(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE d TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE n INT;
  DECLARE p3 VARCHAR(3) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE p4 VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE k INT;
  DECLARE alen INT;
  SET d = _number_phone_digits(p_input);
  IF d IS NULL OR LEFT(d, 1) <> '0' THEN RETURN NULL; END IF;
  SET n = CHAR_LENGTH(d);
  IF n = 11 AND LEFT(d, 4) = '0800' THEN
    RETURN CONCAT(LEFT(d, 4), '-', SUBSTRING(d, 5, 3), '-', SUBSTRING(d, 8));
  END IF;
  IF n = 11 THEN
    SET p3 = LEFT(d, 3);
    IF p3 IN ('070', '080', '090', '060', '050', '020') THEN
      RETURN CONCAT(p3, '-', SUBSTRING(d, 4, 4), '-', SUBSTRING(d, 8));
    END IF;
  END IF;
  IF n = 10 THEN
    SET p4 = LEFT(d, 4);
    IF p4 IN ('0120', '0570', '0990', '0180') THEN
      RETURN CONCAT(p4, '-', SUBSTRING(d, 5, 3), '-', SUBSTRING(d, 8));
    END IF;
    IF SUBSTRING(d, 2, 1) <> '0' THEN
      SET k = 6;
      WHILE k >= 2 DO
        SET alen = (SELECT area_len FROM number_phone_area WHERE prefix = LEFT(d, k));
        IF alen IS NOT NULL THEN
          RETURN CONCAT(LEFT(d, alen), '-', SUBSTRING(d, alen + 1, 6 - alen), '-', SUBSTRING(d, 7));
        END IF;
        SET k = k - 1;
      END WHILE;
    END IF;
  END IF;
  RETURN NULL;
END$$

-- 電話番号をハイフン区切りにする（03-1234-5678 / 090-1234-5678 / 0120-123-456 など）。不正なら INVALID
DROP FUNCTION IF EXISTS number_phone_numbers_format_phone$$
CREATE FUNCTION number_phone_numbers_format_phone(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE r VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT _number_format_phone(p_input);
  IF r IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0004] 整形できない番号です';
  END IF;
  RETURN r;
END$$

-- 電話番号として整形できれば 1
DROP FUNCTION IF EXISTS number_phone_numbers_is_valid_phone$$
CREATE FUNCTION number_phone_numbers_is_valid_phone(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN _number_format_phone(p_input) IS NOT NULL;
END$$

-- 郵便番号を 123-4567 の形にする（先頭の 〒・空白・ハイフン類は無視、全角数字も可。形式だけを見る）
DROP FUNCTION IF EXISTS number_phone_numbers_format_postal_code$$
CREATE FUNCTION number_phone_numbers_format_postal_code(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE a INT DEFAULT 1;
  DECLARE b INT;
  IF p_input IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0005] 整形できない番号です';
  END IF;
  SET b = CHAR_LENGTH(p_input);
  WHILE a <= b AND SUBSTRING(p_input, a, 1) IN (' ', _chr(12288)) DO SET a = a + 1; END WHILE;
  WHILE b >= a AND SUBSTRING(p_input, b, 1) IN (' ', _chr(12288)) DO SET b = b - 1; END WHILE;
  SET t = SUBSTRING(p_input, a, b - a + 1);
  IF LEFT(t, 1) = _chr(12306) THEN SET t = SUBSTRING(t, 2); END IF;
  SET t = number_check_digits_normalize(t);
  IF CHAR_LENGTH(t) <> 7 OR NOT (t REGEXP '^[0-9]{7}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0005] 整形できない番号です';
  END IF;
  RETURN CONCAT(LEFT(t, 3), '-', SUBSTRING(t, 4));
END$$

-- ---- 公的なコード ----

-- 都道府県コード（"01"〜"47"）から都道府県名。不正なら NULL
DROP FUNCTION IF EXISTS number_public_codes_prefecture_name$$
CREATE FUNCTION number_public_codes_prefecture_name(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE n INT;
  IF NOT _number_is_digits(p_code, 2) THEN RETURN NULL; END IF;
  SET n = CAST(p_code AS UNSIGNED);
  IF n < 1 OR n > 47 THEN RETURN NULL; END IF;
  RETURN ELT(n, '北海道', '青森県', '岩手県', '宮城県', '秋田県', '山形県', '福島県', '茨城県', '栃木県', '群馬県',
    '埼玉県', '千葉県', '東京都', '神奈川県', '新潟県', '富山県', '石川県', '福井県', '山梨県', '長野県',
    '岐阜県', '静岡県', '愛知県', '三重県', '滋賀県', '京都府', '大阪府', '兵庫県', '奈良県', '和歌山県',
    '鳥取県', '島根県', '岡山県', '広島県', '山口県', '徳島県', '香川県', '愛媛県', '高知県', '福岡県',
    '佐賀県', '長崎県', '熊本県', '大分県', '宮崎県', '鹿児島県', '沖縄県');
END$$

-- 全国地方公共団体コードの検査数字。body は第 1〜5 桁
DROP FUNCTION IF EXISTS number_public_codes_local_government_code_check_digit$$
CREATE FUNCTION number_public_codes_local_government_code_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE i INT DEFAULT 1;
  IF NOT _number_is_digits(p_body, 5) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0003] 地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください';
  END IF;
  WHILE i <= 5 DO
    SET total = total + CAST(SUBSTRING(p_body, i, 1) AS UNSIGNED) * (7 - i);
    SET i = i + 1;
  END WHILE;
  RETURN (11 - total % 11) % 10;
END$$

-- 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか
DROP FUNCTION IF EXISTS number_public_codes_is_valid_local_government_code$$
CREATE FUNCTION number_public_codes_is_valid_local_government_code(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_code, 6) OR number_public_codes_prefecture_name(LEFT(p_code, 2)) IS NULL THEN RETURN 0; END IF;
  RETURN number_public_codes_local_government_code_check_digit(LEFT(p_code, 5)) = CAST(RIGHT(p_code, 1) AS UNSIGNED);
END$$

-- 学校コードの検査数字の計算。split=1 なら積の桁を足す（資料どおり）、0 なら足さない
DROP FUNCTION IF EXISTS _number_school_cd$$
CREATE FUNCTION _number_school_cd(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_split TINYINT(1)) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE dg VARCHAR(16) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE total INT DEFAULT 0;
  DECLARE i INT DEFAULT 1;
  DECLARE p INT;
  SET dg = CONCAT(LPAD(ASCII(LEFT(p_code, 1)) - 65 + 1, 2, '0'), SUBSTRING(p_code, 2, 11));
  WHILE i <= CHAR_LENGTH(dg) DO
    SET p = CAST(SUBSTRING(dg, i, 1) AS UNSIGNED) * IF(i % 2 = 1, 1, 2);
    SET total = total + IF(p_split, p DIV 10 + p % 10, p);
    SET i = i + 1;
  END WHILE;
  RETURN (10 - total % 10) % 10;
END$$

-- 学校コードの検査数字。body は先頭 12 桁（先頭が A〜H、残り 11 桁が数字）
DROP FUNCTION IF EXISTS number_public_codes_school_code_check_digit$$
CREATE FUNCTION number_public_codes_school_code_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_body IS NULL OR CHAR_LENGTH(p_body) <> 12 OR NOT (p_body REGEXP '^[A-H][0-9]{11}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0003] 学校コードの先頭 12 桁が不正です';
  END IF;
  RETURN _number_school_cd(p_body, 1);
END$$

-- 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）
DROP FUNCTION IF EXISTS _number_school_body_ok$$
CREATE FUNCTION _number_school_body_ok(b TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE k INT;
  IF b IS NULL OR CHAR_LENGTH(b) <> 12 THEN RETURN 0; END IF;
  SET k = INSTR('A1A2B1C1C2D1D2E1F1F2G1H1H2', LEFT(b, 2)) - 1;
  IF k < 0 OR k % 2 <> 0 THEN RETURN 0; END IF;
  IF number_public_codes_prefecture_name(SUBSTRING(b, 3, 2)) IS NULL THEN RETURN 0; END IF;
  IF SUBSTRING(b, 5, 1) < '1' OR SUBSTRING(b, 5, 1) > '3' THEN RETURN 0; END IF;
  RETURN _number_is_digits(SUBSTRING(b, 6, 7), 7) AND SUBSTRING(b, 6, 1) <> '0';
END$$

-- 学校コード（13 桁）として正しいか。lenient=1 なら「積の桁を足さない計算」の検査数字も正しいとする
DROP FUNCTION IF EXISTS number_public_codes_is_valid_school_code$$
CREATE FUNCTION number_public_codes_is_valid_school_code(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_lenient TINYINT(1)) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE cd INT;
  IF p_code IS NULL OR CHAR_LENGTH(p_code) <> 13 OR NOT _number_school_body_ok(LEFT(p_code, 12)) THEN RETURN 0; END IF;
  IF NOT (RIGHT(p_code, 1) REGEXP '^[0-9]$') THEN RETURN 0; END IF;
  SET cd = CAST(RIGHT(p_code, 1) AS UNSIGNED);
  RETURN cd = _number_school_cd(p_code, 1) OR (p_lenient AND cd = _number_school_cd(p_code, 0));
END$$

-- 保険者番号の検証番号。body は検証番号を除いた 7 桁（国民健康保険は 5 桁）
DROP FUNCTION IF EXISTS number_public_codes_insurer_number_check_digit$$
CREATE FUNCTION number_public_codes_insurer_number_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  DECLARE len INT;
  DECLARE p INT;
  IF NOT _number_is_digits(p_body, 7) AND NOT _number_is_digits(p_body, 5) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0003] 保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください';
  END IF;
  SET len = CHAR_LENGTH(p_body);
  WHILE n <= len DO
    SET p = CAST(SUBSTRING(p_body, len - n + 1, 1) AS UNSIGNED) * IF(n % 2 = 1, 2, 1);
    SET total = total + p DIV 10 + p % 10;
    SET n = n + 1;
  END WHILE;
  RETURN (10 - total % 10) % 10;
END$$

-- 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか
DROP FUNCTION IF EXISTS number_public_codes_is_valid_insurer_number$$
CREATE FUNCTION number_public_codes_is_valid_insurer_number(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_code, 8) AND NOT _number_is_digits(p_code, 6) THEN RETURN 0; END IF;
  RETURN number_public_codes_insurer_number_check_digit(LEFT(p_code, CHAR_LENGTH(p_code) - 1)) = CAST(RIGHT(p_code, 1) AS UNSIGNED);
END$$

DELIMITER ;

-- ==== 33_money.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 金額モジュール（端数処理・消費税・インボイス・漢数字・3 桁区切り）
-- 手本は Java 版 com.mileagetechno.hikarikit.money。金額はすべて整数（BIGINT・円）で、浮動小数点は使わない。
-- 端数処理 mode: 0=切り捨て 1=四捨五入 2=切り上げ 3=銀行型（偶数丸め）。範囲外は「INVALID: …」。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- 分数を整数にする（denominator は正。0 に近いほう・遠いほうは符号を除いた値で決める）
DROP FUNCTION IF EXISTS money_tax_round$$
CREATE FUNCTION money_tax_round(p_numerator BIGINT, p_denominator BIGINT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE a DECIMAL(20, 0);
  DECLARE q DECIMAL(20, 0);
  DECLARE r DECIMAL(20, 0);
  DECLARE up TINYINT(1);
  DECLARE v DECIMAL(20, 0);
  -- 手本の実行役と同じ順で調べる（番号が分かれる。どれも INVALID）: 端数処理の指定 → 割る数 → 64 ビットの最小値
  IF p_mode IS NULL OR p_mode < 0 OR p_mode > 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 端数処理の指定が不正です';
  END IF;
  IF p_denominator IS NULL OR p_denominator <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0003] 割る数は正にしてください';
  END IF;
  IF p_numerator = -9223372036854775807 - 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0005] 64 ビットの最小値は受けません';
  END IF;
  SET a = ABS(CAST(p_numerator AS DECIMAL(20, 0)));
  SET q = a DIV p_denominator;
  SET r = a - q * p_denominator;
  IF p_mode = 0 THEN SET up = 0;
  ELSEIF p_mode = 2 THEN SET up = r > 0;
  ELSEIF p_mode = 1 THEN SET up = r >= p_denominator - r;
  ELSE SET up = r > p_denominator - r OR (r = p_denominator - r AND q % 2 = 1);
  END IF;
  SET v = IF(up, q + 1, q);
  RETURN IF(p_numerator < 0, -v, v);
END$$

-- 端数処理の指定の検査。手本の実行役と同じく、金額・税率の検査より先に呼ぶ（番号が分かれる。止まる入力は変わらない: 最後の money_tax_round が同じ検査をする）
DROP FUNCTION IF EXISTS _money_check_mode$$
CREATE FUNCTION _money_check_mode(p_mode INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_mode IS NULL OR p_mode < 0 OR p_mode > 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 端数処理の指定が不正です';
  END IF;
  RETURN 1;
END$$

DROP FUNCTION IF EXISTS _money_check$$
CREATE FUNCTION _money_check(p_amount BIGINT, p_rate INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_amount IS NULL OR p_amount <= -1000000000000000 OR p_amount >= 1000000000000000 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0001] 金額が範囲外です（絶対値 1,000 兆円未満）';
  END IF;
  IF p_rate IS NULL OR p_rate < 0 OR p_rate > 100 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0002] 税率が範囲外です（0〜100）';
  END IF;
  RETURN 1;
END$$

-- 税抜金額から消費税（外税）を求める
DROP FUNCTION IF EXISTS money_tax_tax_of_net$$
CREATE FUNCTION money_tax_tax_of_net(p_net BIGINT, p_rate INT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok0 TINYINT(1) DEFAULT _money_check_mode(p_mode);
  DECLARE ok TINYINT(1) DEFAULT _money_check(p_net, p_rate);
  RETURN money_tax_round(p_net * p_rate, 100, p_mode);
END$$

-- 税抜金額から税込金額を求める
DROP FUNCTION IF EXISTS money_tax_gross_of_net$$
CREATE FUNCTION money_tax_gross_of_net(p_net BIGINT, p_rate INT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN p_net + money_tax_tax_of_net(p_net, p_rate, p_mode);
END$$

-- 税込金額に含まれる消費税（内税）を求める
DROP FUNCTION IF EXISTS money_tax_tax_in_gross$$
CREATE FUNCTION money_tax_tax_in_gross(p_gross BIGINT, p_rate INT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok0 TINYINT(1) DEFAULT _money_check_mode(p_mode);
  DECLARE ok TINYINT(1) DEFAULT _money_check(p_gross, p_rate);
  RETURN money_tax_round(p_gross * p_rate, 100 + p_rate, p_mode);
END$$

-- 税込金額から税抜金額を求める
DROP FUNCTION IF EXISTS money_tax_net_of_gross$$
CREATE FUNCTION money_tax_net_of_gross(p_gross BIGINT, p_rate INT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN p_gross - money_tax_tax_in_gross(p_gross, p_rate, p_mode);
END$$

-- インボイス（適格請求書）の税率ごとの合計。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
-- p_lines は「税率|金額」を ; でつないだ文字列（例 '10|1000;10|2000;8|500'）。p_inclusive=1 なら明細の金額は税込。
-- 結果は 税率|税抜合計|消費税|税込合計 を ; でつないだ文字列（税率の大きい順）。
-- 表として使うときは money_tax_invoice（JSON を返す）を JSON_TABLE にかける。
DROP FUNCTION IF EXISTS money_tax_invoice_text$$
CREATE FUNCTION money_tax_invoice_text(p_lines TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_inclusive TINYINT(1), p_mode INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE item VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE rate_s VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE amt_s VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE cnt INT;
  DECLARE i INT;
  DECLARE r INT;
  DECLARE found TINYINT(1);
  DECLARE total BIGINT;
  DECLARE amt BIGINT;
  DECLARE tx BIGINT;
  IF p_lines IS NULL OR p_lines = '' THEN RETURN ''; END IF;
  IF _money_check_mode(p_mode) THEN SET i = 1; END IF;   -- 手本の実行役と同じく、明細の検査より先（明細が空なら、今までどおり検査しない）
  SET cnt = CHAR_LENGTH(p_lines) - CHAR_LENGTH(REPLACE(p_lines, ';', '')) + 1;
  -- 全明細の形と範囲を先に確かめる
  SET i = 1;
  WHILE i <= cnt DO
    SET item = SUBSTRING_INDEX(SUBSTRING_INDEX(p_lines, ';', i), ';', -1);
    SET rate_s = SUBSTRING_INDEX(item, '|', 1);
    SET amt_s = SUBSTRING_INDEX(item, '|', -1);
    IF item NOT REGEXP '^-?[0-9]+[|]-?[0-9]+$' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0006] 明細は 税率|金額 の形で指定してください';
    END IF;
    IF item NOT REGEXP '^[0-9]{1,3}[|]-?[0-9]{1,18}$' THEN
      -- 整数だが桁が多すぎる（税率は 3 桁、金額は 18 桁まで）: 範囲外。金額の検査が先（手本と同じ）
      IF CHAR_LENGTH(TRIM(LEADING '0' FROM REPLACE(amt_s, '-', ''))) > 15 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0001] 金額が範囲外です（絶対値 1,000 兆円未満）';
      END IF;
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0002] 税率が範囲外です（0〜100）';
    END IF;
    IF _money_check(CAST(amt_s AS SIGNED), CAST(rate_s AS SIGNED)) THEN SET i = i + 1; END IF;
  END WHILE;
  SET r = 100;
  WHILE r >= 0 DO
    SET found = 0;
    SET total = 0;
    SET i = 1;
    WHILE i <= cnt DO
      SET item = SUBSTRING_INDEX(SUBSTRING_INDEX(p_lines, ';', i), ';', -1);
      IF CAST(SUBSTRING_INDEX(item, '|', 1) AS SIGNED) = r THEN
        SET found = 1;
        SET total = total + CAST(SUBSTRING_INDEX(item, '|', -1) AS SIGNED);
      END IF;
      SET i = i + 1;
    END WHILE;
    IF found THEN
      IF p_inclusive THEN
        SET tx = money_tax_tax_in_gross(total, r, p_mode);
        SET o = CONCAT(o, IF(o = '', '', ';'), r, '|', total - tx, '|', tx, '|', total);
      ELSE
        SET tx = money_tax_tax_of_net(total, r, p_mode);
        SET o = CONCAT(o, IF(o = '', '', ';'), r, '|', total, '|', tx, '|', total + tx);
      END IF;
    END IF;
    SET r = r - 1;
  END WHILE;
  RETURN o;
END$$

-- 同じ計算の結果を JSON で返す: [{"rate":10,"net":3000,"tax":300,"gross":3300}, …]（税率の大きい順）。
--   SELECT * FROM JSON_TABLE(money_tax_invoice('10|1000;8|500', 0, 0), '$[*]'
--     COLUMNS (rate INT PATH '$.rate', net BIGINT PATH '$.net', tax BIGINT PATH '$.tax', gross BIGINT PATH '$.gross')) t;
DROP FUNCTION IF EXISTS money_tax_invoice$$
CREATE FUNCTION money_tax_invoice(p_lines TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_inclusive TINYINT(1), p_mode INT) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT money_tax_invoice_text(p_lines, p_inclusive, p_mode);
  DECLARE j JSON DEFAULT JSON_ARRAY();
  DECLARE item VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE i INT DEFAULT 1;
  DECLARE cnt INT;
  IF t = '' THEN RETURN j; END IF;
  SET cnt = CHAR_LENGTH(t) - CHAR_LENGTH(REPLACE(t, ';', '')) + 1;
  WHILE i <= cnt DO
    SET item = SUBSTRING_INDEX(SUBSTRING_INDEX(t, ';', i), ';', -1);
    SET j = JSON_ARRAY_APPEND(j, '$', JSON_OBJECT(
      'rate', CAST(SUBSTRING_INDEX(item, '|', 1) AS SIGNED),
      'net', CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(item, '|', 2), '|', -1) AS SIGNED),
      'tax', CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(item, '|', 3), '|', -1) AS SIGNED),
      'gross', CAST(SUBSTRING_INDEX(item, '|', -1) AS SIGNED)));
    SET i = i + 1;
  END WHILE;
  RETURN j;
END$$

-- ---- 漢数字・大字・3 桁区切り ----

-- 漢数字・大字に直す共通部分（0 以上 1 京未満）。p_daiji=1 で大字（壱 弐 参 拾）
DROP FUNCTION IF EXISTS _money_build_kanji$$
CREATE FUNCTION _money_build_kanji(p_n BIGINT, p_daiji TINYINT(1)) RETURNS VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE gi INT DEFAULT 3;
  DECLARE k INT;
  DECLARE g INT;
  DECLARE dg INT;
  DECLARE pw BIGINT;
  IF p_n < 0 OR p_n >= 10000000000000000 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0004] 範囲外です（0 以上 1 京未満）';
  END IF;
  IF p_n = 0 THEN RETURN '零'; END IF;
  WHILE gi >= 0 DO
    SET pw = ELT(gi + 1, 1, 10000, 100000000, 1000000000000);
    SET g = (p_n DIV pw) % 10000;
    IF g <> 0 THEN
      SET k = 0;
      WHILE k < 4 DO
        SET dg = (g DIV ELT(k + 1, 1000, 100, 10, 1)) % 10;
        IF dg <> 0 THEN
          IF NOT (dg = 1 AND k < 3 AND NOT p_daiji) THEN
            IF p_daiji AND dg BETWEEN 1 AND 3 THEN
              SET o = CONCAT(o, ELT(dg, '壱', '弐', '参'));
            ELSE
              SET o = CONCAT(o, ELT(dg + 1, '〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'));
            END IF;
          END IF;
          IF p_daiji AND k = 2 THEN SET o = CONCAT(o, '拾');
          ELSE SET o = CONCAT(o, ELT(k + 1, '千', '百', '十', ''));
          END IF;
        END IF;
        SET k = k + 1;
      END WHILE;
      SET o = CONCAT(o, ELT(gi + 1, '', '万', '億', '兆'));
    END IF;
    SET gi = gi - 1;
  END WHILE;
  RETURN o;
END$$

-- 金額を漢数字にする（0 は「零」。0 未満と 1 京以上は INVALID）
DROP FUNCTION IF EXISTS money_kanji_numbers_to_kanji$$
CREATE FUNCTION money_kanji_numbers_to_kanji(p_number BIGINT) RETURNS VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN _money_build_kanji(p_number, 0);
END$$

-- 金額を大字（壱 弐 参 拾）にする
DROP FUNCTION IF EXISTS money_kanji_numbers_to_daiji$$
CREATE FUNCTION money_kanji_numbers_to_daiji(p_number BIGINT) RETURNS VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN _money_build_kanji(p_number, 1);
END$$

-- 領収書の金額欄の書き方（金壱万弐千参百四拾五円也。1 以上 1 京未満）
DROP FUNCTION IF EXISTS money_kanji_numbers_receipt_amount$$
CREATE FUNCTION money_kanji_numbers_receipt_amount(p_number BIGINT) RETURNS VARCHAR(110) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_number <= 0 OR p_number >= 10000000000000000 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0005] 金額が範囲外です（1 以上 1 京未満）';
  END IF;
  RETURN CONCAT('金', _money_build_kanji(p_number, 1), '円也');
END$$

-- 3 桁区切り（-1234567 → -1,234,567）
DROP FUNCTION IF EXISTS money_kanji_numbers_with_commas$$
CREATE FUNCTION money_kanji_numbers_with_commas(p_number BIGINT) RETURNS VARCHAR(30) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE s VARCHAR(30) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT CONVERT(p_number, CHAR);
  DECLARE neg TINYINT(1) DEFAULT 0;
  DECLARE o VARCHAR(30) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  IF p_number = -9223372036854775807 - 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0005] 64 ビットの最小値は受けません';
  END IF;
  IF LEFT(s, 1) = '-' THEN SET neg = 1, s = SUBSTRING(s, 2); END IF;
  WHILE CHAR_LENGTH(s) > 3 DO
    SET o = CONCAT(',', RIGHT(s, 3), o);
    SET s = LEFT(s, CHAR_LENGTH(s) - 3);
  END WHILE;
  RETURN CONCAT(IF(neg, '-', ''), s, o);
END$$

DELIMITER ;

-- ==== 38_nayose.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 名寄せモジュール（ゆれをそろえる）
-- 手本は Java 版 com.mileagetechno.hikarikit.nayose と 説明書_名寄せモジュール.md。エラーは SIGNAL SQLSTATE '45000'（INVALID: …）。
-- 文字はコードポイント（utf8mb4 の 1 文字）で数える。𠮷 のような 4 バイトの文字も 1 文字。
-- 前提: 20_data_nayose.sql（幅・互換・旧字体・カナのゆれ・法人格の表）が先に入っていること。
-- 名前の決まり: 関数の一覧（catalog/functions.json）の id は nayose.nayose.<名前> なので nayose_nayose_<名前>。
-- 表を返す company_parts は、JSON を返す nayose_nayose_company_parts と、「種類|位置|本体」の文字列を返す _text の組。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 文字の種類（1 文字を渡す） ----

-- 空白（U+0009〜000D・0020・00A0・1680・2000〜200A・2028・2029・202F・205F・3000）
DROP FUNCTION IF EXISTS _nayose_is_space$$
CREATE FUNCTION _nayose_is_space(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF LENGTH(ch) = 1 THEN
    RETURN ch = ' ' OR ch BETWEEN _utf8mb4 X'09' AND _utf8mb4 X'0D';
  END IF;
  RETURN ch IN (_utf8mb4 X'C2A0', _utf8mb4 X'E19A80', _utf8mb4 X'E280A8', _utf8mb4 X'E280A9', _utf8mb4 X'E280AF', _utf8mb4 X'E2819F', _utf8mb4 X'E38080')
    OR ch BETWEEN _utf8mb4 X'E28080' AND _utf8mb4 X'E2808A';
END$$

-- 区切り記号（SYMBOL で取り除くもの）
DROP FUNCTION IF EXISTS _nayose_is_symbol$$
CREATE FUNCTION _nayose_is_symbol(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN INSTR('・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》', ch) > 0;
END$$

-- ハイフン・長音・ダッシュの類（- ‐ ‑ ‒ – — ― − － ー ｰ ─ ━ ﹘ ﹣）
DROP FUNCTION IF EXISTS _nayose_is_hyphen$$
CREATE FUNCTION _nayose_is_hyphen(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF LENGTH(ch) = 1 THEN RETURN ch = '-'; END IF;
  RETURN ch IN (_utf8mb4 X'E28090', _utf8mb4 X'E28091', _utf8mb4 X'E28092', _utf8mb4 X'E28093', _utf8mb4 X'E28094', _utf8mb4 X'E28095',
                _utf8mb4 X'E28892', _utf8mb4 X'EFBC8D', _utf8mb4 X'E383BC', _utf8mb4 X'EFBDB0', _utf8mb4 X'E29480', _utf8mb4 X'E29481',
                _utf8mb4 X'EFB998', _utf8mb4 X'EFB9A3');
END$$

-- かな（ひらがな・カタカナ・小書き・ヽヾ・半角カナ・ー）
DROP FUNCTION IF EXISTS _nayose_is_kana$$
CREATE FUNCTION _nayose_is_kana(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF LENGTH(ch) < 3 THEN RETURN 0; END IF;
  RETURN ch BETWEEN _utf8mb4 X'E38181' AND _utf8mb4 X'E38296'
      OR ch BETWEEN _utf8mb4 X'E3829D' AND _utf8mb4 X'E3829F'
      OR ch BETWEEN _utf8mb4 X'E382A1' AND _utf8mb4 X'E383BA'
      OR ch BETWEEN _utf8mb4 X'E383BC' AND _utf8mb4 X'E383BF'
      OR ch BETWEEN _utf8mb4 X'E387B0' AND _utf8mb4 X'E387BF'
      OR ch BETWEEN _utf8mb4 X'EFBDA6' AND _utf8mb4 X'EFBE9F';
END$$

-- 漢字（U+3400〜4DBF・4E00〜9FFF・F900〜FAFF・20000〜2FA1F・々）
DROP FUNCTION IF EXISTS _nayose_is_kanji$$
CREATE FUNCTION _nayose_is_kanji(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF LENGTH(ch) < 3 THEN RETURN 0; END IF;
  RETURN ch BETWEEN _utf8mb4 X'E39080' AND _utf8mb4 X'E4B6BF'
      OR ch BETWEEN _utf8mb4 X'E4B880' AND _utf8mb4 X'E9BFBF'
      OR ch BETWEEN _utf8mb4 X'EFA480' AND _utf8mb4 X'EFABBF'
      OR ch BETWEEN _utf8mb4 X'F0A08080' AND _utf8mb4 X'F0AFA89F'
      OR ch = _utf8mb4 X'E38085';
END$$

-- ---- normalize_text の各段階 ----

-- COMPAT: 互換の分解（表は分解し終わった形）。ASCII・かな・ふつうの漢字は表に無いので引かない
DROP FUNCTION IF EXISTS _nayose_compat$$
CREATE FUNCTION _nayose_compat(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_s);
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v VARCHAR(24) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF LENGTH(p_s) = n THEN RETURN p_s; END IF;
  WHILE i <= n DO
    SET c = SUBSTRING(p_s, i, 1);
    SET v = NULL;
    IF LENGTH(c) > 1 AND NOT (c BETWEEN _utf8mb4 X'E38181' AND _utf8mb4 X'E383BF') AND NOT (c BETWEEN _utf8mb4 X'E4B880' AND _utf8mb4 X'E9BFBF') THEN
      SET v = (SELECT to_str FROM nayose_compat WHERE ch = c);
    END IF;
    SET o = CONCAT(o, IFNULL(v, c));
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- WIDTH: 全角の英数字・記号 → 半角、半角カナ・記号 → 全角。半角の濁点・半濁点は直前の字と合成できれば 1 文字にする
DROP FUNCTION IF EXISTS _nayose_width$$
CREATE FUNCTION _nayose_width(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_s);
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE m VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF LENGTH(p_s) = n THEN RETURN p_s; END IF;
  WHILE i <= n DO
    SET c = SUBSTRING(p_s, i, 1);
    SET v = NULL;
    IF c >= _utf8mb4 X'EFBC80' OR c = _utf8mb4 X'E38080' THEN
      SET v = (SELECT to_ch FROM nayose_width WHERE ch = c);
    END IF;
    IF v IS NULL THEN
      SET o = CONCAT(o, c);
    ELSEIF (c = _utf8mb4 X'EFBE9E' OR c = _utf8mb4 X'EFBE9F') AND o <> '' THEN
      -- 直前の字に濁点・半濁点を合成できるか
      SET m = IF(c = _utf8mb4 X'EFBE9E', _utf8mb4 X'E38299', _utf8mb4 X'E3829A');
      SET m = (SELECT composed FROM nayose_compose WHERE base = RIGHT(o, 1) AND mark = m);
      IF m IS NULL THEN
        SET o = CONCAT(o, v);
      ELSE
        SET o = CONCAT(LEFT(o, CHAR_LENGTH(o) - 1), m);
      END IF;
    ELSE
      SET o = CONCAT(o, v);
    END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- KANJI・HYPHEN・KANA_LOOSE・SYMBOL・SPACE・CASE を、1 文字ずつ 1 回の走査で行う（この順に適用するのと同じ結果。
-- ハイフンの「直前の字」は ハイフンの段階を通したあとの字）。flags は 0〜255 であること
DROP FUNCTION IF EXISTS _nayose_tail$$
CREATE FUNCTION _nayose_tail(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_s);
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE pk TINYINT DEFAULT 0;
  DECLARE keep TINYINT;
  WHILE i <= n DO
    SET c = SUBSTRING(p_s, i, 1);
    SET keep = 1;
    -- KANJI（表の鍵は U+4E00 以上）
    IF (p_flags & 4) <> 0 AND c >= _utf8mb4 X'E4B880' THEN
      SET v = (SELECT to_ch FROM nayose_kanji WHERE ch = c);
      IF v IS NOT NULL THEN SET c = v; END IF;
    END IF;
    -- HYPHEN: かなの後ろは ー、それ以外（先頭を含む）は -
    IF (p_flags & 32) <> 0 THEN
      IF _nayose_is_hyphen(c) THEN
        SET c = IF(pk = 1, _utf8mb4 X'E383BC', '-');
      END IF;
      SET pk = _nayose_is_kana(c);
    END IF;
    -- KANA_LOOSE: 長音 ー と ゛゜（U+3099〜309C）は取り除く。ほかは表（ひらがなも）
    IF (p_flags & 128) <> 0 THEN
      IF c = _utf8mb4 X'E383BC' OR c BETWEEN _utf8mb4 X'E38299' AND _utf8mb4 X'E3829C' THEN
        SET keep = 0;
      ELSEIF c BETWEEN _utf8mb4 X'E38181' AND _utf8mb4 X'E383BF' THEN
        SET v = (SELECT to_ch FROM nayose_kana_loose WHERE ch = c);
        IF v IS NOT NULL THEN SET c = v; END IF;
      END IF;
    END IF;
    IF keep = 1 AND (p_flags & 64) <> 0 AND _nayose_is_symbol(c) THEN SET keep = 0; END IF;
    IF keep = 1 AND (p_flags & 8) <> 0 AND _nayose_is_space(c) THEN SET keep = 0; END IF;
    IF keep = 1 AND (p_flags & 16) <> 0 THEN
      IF LENGTH(c) = 1 THEN
        SET c = UPPER(c);
      ELSEIF c BETWEEN _utf8mb4 X'EFBD81' AND _utf8mb4 X'EFBD9A' THEN
        SET c = _chr(_ord(c) - 32);
      END IF;
    END IF;
    IF keep = 1 THEN SET o = CONCAT(o, c); END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE（flags は 0〜255 であること）
DROP FUNCTION IF EXISTS _nayose_norm$$
CREATE FUNCTION _nayose_norm(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT p_s;
  IF (p_flags & 2) <> 0 THEN SET s = _nayose_compat(s); END IF;
  IF (p_flags & 1) <> 0 THEN SET s = _nayose_width(s); END IF;
  IF (p_flags & 252) <> 0 THEN SET s = _nayose_tail(s, p_flags); END IF;
  RETURN s;
END$$

-- 前後の空白を取り除く
DROP FUNCTION IF EXISTS _nayose_trim$$
CREATE FUNCTION _nayose_trim(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE a INT DEFAULT 1;
  DECLARE b INT DEFAULT CHAR_LENGTH(p_s);
  WHILE a <= b AND _nayose_is_space(SUBSTRING(p_s, a, 1)) DO SET a = a + 1; END WHILE;
  WHILE b >= a AND _nayose_is_space(SUBSTRING(p_s, b, 1)) DO SET b = b - 1; END WHILE;
  RETURN SUBSTRING(p_s, a, b - a + 1);
END$$

-- ---- 公開の関数 ----

-- 汎用のそろえ。flags: 1=幅 2=互換 4=旧字体 8=空白 16=大文字 32=ハイフン 64=記号 128=カナのゆれ（63 で標準、255 で全部）
DROP FUNCTION IF EXISTS nayose_nayose_normalize_text$$
CREATE FUNCTION nayose_nayose_normalize_text(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL OR p_flags IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  RETURN _nayose_norm(p_input, p_flags);
END$$

-- 旧字体・異体字を標準の字に置き換えるだけ
DROP FUNCTION IF EXISTS nayose_nayose_standard_kanji$$
CREATE FUNCTION nayose_nayose_standard_kanji(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL THEN RETURN NULL; END IF;
  RETURN _nayose_tail(p_input, 4);
END$$

-- 法人格の種類・位置・本体を「種類|位置|本体」の文字列にする（内部用。種類 0=なし、位置 0=なし 1=前 2=後）
-- 本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。前を先に調べ、最も長いもの（同じ長さなら番号が小さい種類）
DROP FUNCTION IF EXISTS _nayose_parts$$
CREATE FUNCTION _nayose_parts(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE d TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT _nayose_trim(_nayose_norm(p_s, 7));
  DECLARE dl INT DEFAULT CHAR_LENGTH(d);
  DECLARE pk INT;
  SET pk = (SELECT len * 256 + id FROM nayose_corp_variant
             WHERE pos IN ('A', 'F') AND len <= dl AND LEFT(d, len) = txt ORDER BY len DESC, id ASC LIMIT 1);
  IF pk IS NOT NULL THEN
    RETURN CONCAT(pk MOD 256, '|1|', _nayose_trim(SUBSTRING(d, pk DIV 256 + 1)));
  END IF;
  SET pk = (SELECT len * 256 + id FROM nayose_corp_variant
             WHERE pos IN ('A', 'B') AND len <= dl AND RIGHT(d, len) = txt ORDER BY len DESC, id ASC LIMIT 1);
  IF pk IS NOT NULL THEN
    RETURN CONCAT(pk MOD 256, '|2|', _nayose_trim(LEFT(d, dl - pk DIV 256)));
  END IF;
  RETURN CONCAT('0|0|', d);
END$$

-- 会社・法人名を法人格と本体に分ける（「種類|位置|本体」の文字列）
DROP FUNCTION IF EXISTS nayose_nayose_company_parts_text$$
CREATE FUNCTION nayose_nayose_company_parts_text(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL THEN RETURN NULL; END IF;
  RETURN _nayose_parts(p_input);
END$$

-- 会社・法人名を法人格と本体に分ける（JSON: {"corp_type": 種類の番号, "corp_position": 0 なし・1 前・2 後, "body": 本体}）
DROP FUNCTION IF EXISTS nayose_nayose_company_parts$$
CREATE FUNCTION nayose_nayose_company_parts(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE p1 INT;
  DECLARE p2 INT;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  SET t = _nayose_parts(p_input);
  SET p1 = LOCATE('|', t);
  SET p2 = LOCATE('|', t, p1 + 1);
  RETURN JSON_OBJECT('corp_type', CAST(LEFT(t, p1 - 1) AS UNSIGNED), 'corp_position', CAST(SUBSTRING(t, p1 + 1, p2 - p1 - 1) AS UNSIGNED),
                     'body', SUBSTRING(t, p2 + 1));
END$$

-- 会社・法人名のそろえ。corp_mode: 0=そのまま 1=法人格を取り除く 2=統一表記（正式名）
-- 1・2 では法人格の検出のために先に COMPAT・WIDTH・KANJI をかける（flags に含まれていなくても本体に反映される）
DROP FUNCTION IF EXISTS nayose_nayose_normalize_company$$
CREATE FUNCTION nayose_nayose_normalize_company(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT, p_corp_mode INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE p1 INT;
  DECLARE p2 INT;
  DECLARE ty INT;
  DECLARE body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE formal VARCHAR(16) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_input IS NULL OR p_flags IS NULL OR p_corp_mode IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  IF p_corp_mode < 0 OR p_corp_mode > 2 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] corp_mode は 0〜2';
  END IF;
  IF p_corp_mode = 0 THEN RETURN _nayose_norm(p_input, p_flags); END IF;
  SET t = _nayose_parts(p_input);
  SET p1 = LOCATE('|', t);
  SET p2 = LOCATE('|', t, p1 + 1);
  SET ty = CAST(LEFT(t, p1 - 1) AS UNSIGNED);
  SET body = SUBSTRING(t, p2 + 1);
  IF p_corp_mode = 2 AND ty <> 0 THEN
    SET formal = (SELECT c.formal FROM nayose_corp c WHERE c.id = ty);
    IF SUBSTRING(t, p1 + 1, 1) = '1' THEN SET body = CONCAT(formal, body); ELSE SET body = CONCAT(body, formal); END IF;
  END IF;
  RETURN _nayose_norm(body, p_flags);
END$$

-- 個人の氏名のそろえ。前後の空白を取り除いてから normalize_text
DROP FUNCTION IF EXISTS nayose_nayose_normalize_person$$
CREATE FUNCTION nayose_nayose_normalize_person(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL OR p_flags IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  RETURN _nayose_norm(_nayose_trim(p_input), p_flags);
END$$

-- 読みのカナのそろえ。ひらがな（ぁ〜ゖ・ゝゞ）→ カタカナを行い、WIDTH を必ず付けて normalize_text
DROP FUNCTION IF EXISTS nayose_nayose_normalize_kana$$
CREATE FUNCTION nayose_nayose_normalize_kana(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_input IS NULL OR p_flags IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  WHILE i <= n DO
    SET c = SUBSTRING(p_input, i, 1);
    IF c BETWEEN _utf8mb4 X'E38181' AND _utf8mb4 X'E38296' OR c = _utf8mb4 X'E3829D' OR c = _utf8mb4 X'E3829E' THEN
      SET c = _chr(_ord(c) + 96);
    END IF;
    SET o = CONCAT(o, c);
    SET i = i + 1;
  END WHILE;
  RETURN _nayose_norm(o, p_flags | 1);
END$$

-- ---- 住所 ----

-- 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ NULL（十十・十一二・十が千より後など）
DROP FUNCTION IF EXISTS _nayose_kanji_number$$
CREATE FUNCTION _nayose_kanji_number(p_run TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE n INT DEFAULT CHAR_LENGTH(p_run);
  DECLARE i INT DEFAULT 1;
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE u INT;
  DECLARE has_unit TINYINT DEFAULT 0;
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE total INT DEFAULT 0;
  DECLARE cur INT DEFAULT -1;
  DECLARE last_u INT DEFAULT 10000;
  IF INSTR(p_run, '十') > 0 OR INSTR(p_run, '百') > 0 OR INSTR(p_run, '千') > 0 THEN SET has_unit = 1; END IF;
  IF has_unit = 0 THEN
    WHILE i <= n DO
      SET o = CONCAT(o, INSTR('〇一二三四五六七八九', SUBSTRING(p_run, i, 1)) - 1);
      SET i = i + 1;
    END WHILE;
    RETURN o;
  END IF;
  WHILE i <= n DO
    SET c = SUBSTRING(p_run, i, 1);
    SET u = IF(c = '十', 10, IF(c = '百', 100, IF(c = '千', 1000, 0)));
    IF u = 0 THEN
      IF cur <> -1 THEN RETURN NULL; END IF;
      SET cur = INSTR('〇一二三四五六七八九', c) - 1;
    ELSE
      IF u >= last_u THEN RETURN NULL; END IF;
      SET total = total + IF(cur = -1, 1, cur) * u;
      SET cur = -1;
      SET last_u = u;
    END IF;
    SET i = i + 1;
  END WHILE;
  IF cur <> -1 THEN SET total = total + cur; END IF;
  RETURN CAST(total AS CHAR);
END$$

-- out の終わりが「-数字…」か（数字を取り除いた直前が -）
DROP FUNCTION IF EXISTS _nayose_after_hyphen$$
CREATE FUNCTION _nayose_after_hyphen(p_o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE k INT DEFAULT CHAR_LENGTH(p_o);
  WHILE k > 0 AND SUBSTRING(p_o, k, 1) BETWEEN '0' AND '9' DO SET k = k - 1; END WHILE;
  RETURN k > 0 AND SUBSTRING(p_o, k, 1) = '-';
END$$

-- 住所の規則（漢数字 → 算用数字、丁目・番地・番 → -、号を取る、ヶ・が・の・ノ・之）。入力は COMPAT・WIDTH・HYPHEN 済み
DROP FUNCTION IF EXISTS _nayose_address_rules$$
CREATE FUNCTION _nayose_address_rules(p_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT p_t;
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE kn VARCHAR(16) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '〇一二三四五六七八九十百千';
  DECLARE no_chars VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT _utf8mb4 X'E381AEE3838EE4B98B';
  DECLARE n INT DEFAULT CHAR_LENGTH(p_t);
  DECLARE i INT DEFAULT 1;
  DECLARE j INT;
  DECLARE k INT;
  DECLARE olen INT;
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE nx VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE conv TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE unit VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE after_no TINYINT;
  DECLARE handled TINYINT;
  DECLARE prev_k TINYINT;
  DECLARE next_k TINYINT;

  -- 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
  WHILE i <= n DO
    SET c = SUBSTRING(t, i, 1);
    IF INSTR(kn, c) > 0 THEN
      SET j = i + 1;
      WHILE j <= n AND INSTR(kn, SUBSTRING(t, j, 1)) > 0 DO SET j = j + 1; END WHILE;
      SET conv = NULL;
      SET olen = CHAR_LENGTH(o);
      SET after_no = olen >= 2 AND INSTR(no_chars, RIGHT(o, 1)) > 0
        AND (SUBSTRING(o, olen - 1, 1) = '番' OR (olen >= 3 AND (SUBSTRING(o, olen - 2, 2) = '丁目' OR SUBSTRING(o, olen - 2, 2) = '番地')));
      IF after_no THEN
        SET conv = _nayose_kanji_number(SUBSTRING(t, i, j - i));
      ELSEIF SUBSTRING(t, j, 2) = '丁目' OR SUBSTRING(t, j, 2) = '番地' OR SUBSTRING(t, j, 1) = '号' OR SUBSTRING(t, j, 1) = '階' THEN
        SET conv = _nayose_kanji_number(SUBSTRING(t, i, j - i));
      ELSEIF SUBSTRING(t, j, 1) = '番' AND NOT (j - i = 1 AND SUBSTRING(t, i, 1) = '十') THEN
        IF j + 1 <= n THEN
          SET nx = SUBSTRING(t, j + 1, 1);
          IF nx BETWEEN '0' AND '9' OR INSTR(kn, nx) > 0 THEN
            SET conv = _nayose_kanji_number(SUBSTRING(t, i, j - i));
          END IF;
        END IF;
      END IF;
      SET o = CONCAT(o, IFNULL(conv, SUBSTRING(t, i, j - i)));
      SET i = j;
    ELSE
      SET o = CONCAT(o, c);
      SET i = i + 1;
    END IF;
  END WHILE;

  -- 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
  SET t = o;
  SET o = '';
  SET n = CHAR_LENGTH(t);
  SET i = 1;
  WHILE i <= n DO
    SET c = SUBSTRING(t, i, 1);
    SET handled = 0;
    IF i > 1 AND SUBSTRING(t, i - 1, 1) BETWEEN '0' AND '9' THEN
      SET unit = NULL;
      IF SUBSTRING(t, i, 2) = '丁目' THEN SET unit = '丁目';
      ELSEIF SUBSTRING(t, i, 2) = '番地' THEN SET unit = '番地';
      ELSEIF c = '番' THEN SET unit = '番';
      END IF;
      IF unit IS NOT NULL THEN
        SET k = i + CHAR_LENGTH(unit);
        IF k <= n AND SUBSTRING(t, k, 1) BETWEEN '0' AND '9' THEN
          SET o = CONCAT(o, '-');
          SET i = k;
          SET handled = 1;
        ELSEIF k + 1 <= n AND INSTR(no_chars, SUBSTRING(t, k, 1)) > 0 AND SUBSTRING(t, k + 1, 1) BETWEEN '0' AND '9' THEN
          SET o = CONCAT(o, '-');
          SET i = k + 1;
          SET handled = 1;
        END IF;
      END IF;
      IF handled = 0 THEN
        IF INSTR(no_chars, c) > 0 AND i + 1 <= n AND SUBSTRING(t, i + 1, 1) BETWEEN '0' AND '9' THEN
          SET o = CONCAT(o, '-');
          SET i = i + 1;
          SET handled = 1;
        ELSEIF c = '号' AND (i = n OR (SUBSTRING(t, i + 1, 1) <> '室' AND _nayose_after_hyphen(o))) THEN
          SET i = i + 1;
          SET handled = 1;
        END IF;
      END IF;
    END IF;
    IF handled = 0 THEN
      SET o = CONCAT(o, c);
      SET i = i + 1;
    END IF;
  END WHILE;

  -- 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
  SET t = o;
  SET o = '';
  SET n = CHAR_LENGTH(t);
  SET i = 1;
  WHILE i <= n DO
    SET c = SUBSTRING(t, i, 1);
    IF c = _utf8mb4 X'E383B6' OR c = _utf8mb4 X'E38296' THEN
      SET c = _utf8mb4 X'E382B1';
    ELSEIF (c = _utf8mb4 X'E3818C' OR INSTR(no_chars, c) > 0) AND LENGTH(c) > 1 THEN
      SET prev_k = i > 1 AND _nayose_is_kanji(SUBSTRING(t, i - 1, 1));
      SET next_k = i < n AND _nayose_is_kanji(SUBSTRING(t, i + 1, 1));
      IF prev_k = 1 AND next_k = 1 THEN
        SET c = IF(c = _utf8mb4 X'E3818C', _utf8mb4 X'E382B1', _utf8mb4 X'E3838E');
      END IF;
    END IF;
    SET o = CONCAT(o, c);
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて normalize_text し、漢数字・丁目番地号・ヶ・ノ をそろえる
DROP FUNCTION IF EXISTS nayose_nayose_normalize_address$$
CREATE FUNCTION nayose_nayose_normalize_address(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL OR p_flags IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  RETURN _nayose_address_rules(_nayose_norm(p_input, p_flags | 35));
END$$

DELIMITER ;

-- ==== 41_dates_calc.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 日付の計算モジュール（dates_calc: 曜日・足し引き・差・月と年・週・年度・期間・元号・干支・学年）
-- 手本は PostgreSQL 版（sql/postgres/src/）。エラーは SIGNAL SQLSTATE '45000'（RANGE / INVALID / PARSE。カレンダー定義の誤りは INVALID@場所）。
-- 引数の省略はできない（全引数を渡す）。一覧・表を返すものは JSON を返す関数と、_text（| と ; でつないだ文字列）の組。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部（エラー・日付の基本）----

-- エラーのメッセージは「種類: [番号] 文面」。番号（HK-DATE-0002 など）は呼ぶ側が渡す。種類は頭で見分けられるので、番号を付ける前と同じ使い方ができる。
-- MESSAGE_TEXT は 128 文字までなので、頭の種類と番号は必ず残し、後ろの文面だけが（長ければ）切れる。
DROP FUNCTION IF EXISTS _dx_range$$
CREATE FUNCTION _dx_range(p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_msg VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_t = CONCAT('RANGE: [', p_code, '] ', IFNULL(p_msg, '日付が範囲外です'));
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_t;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _dx_invalid$$
CREATE FUNCTION _dx_invalid(p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_msg VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_t = CONCAT('INVALID: [', p_code, '] ', IFNULL(p_msg, '不正な値です'));
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_t;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _dx_parse$$
CREATE FUNCTION _dx_parse(p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_msg VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_t = CONCAT('PARSE: [', p_code, '] ', IFNULL(p_msg, '読み取れません'));
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_t;
  RETURN 0;
END$$

-- カレンダーの定義の誤り。場所（yearly:2 など）が付く。場所が NULL なら付けない
-- 場所は項目の名前など長くなりうるので、メッセージ全体が 128 文字に収まるように場所のほうを切る（頭の種類と番号と文面は残る）
DROP FUNCTION IF EXISTS _dx_invalid_at$$
CREATE FUNCTION _dx_invalid_at(p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_loc VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_msg VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_tail VARCHAR(150) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_tail = CONCAT('[', p_code, '] ', IFNULL(p_msg, 'カレンダーの定義が不正です'));
  IF p_loc IS NULL THEN
    SET v_t = CONCAT('INVALID: ', v_tail);
  ELSE
    SET v_t = CONCAT('INVALID@', LEFT(p_loc, GREATEST(0, 128 - 10 - CHAR_LENGTH(v_tail))), ': ', v_tail);
  END IF;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_t;
  RETURN 0;
END$$

-- 切り下げの商と、割る数と同じ符号の余り
DROP FUNCTION IF EXISTS _dx_fmod$$
CREATE FUNCTION _dx_fmod(p_a BIGINT, p_b BIGINT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN ((p_a % p_b) + p_b) % p_b;
END$$

DROP FUNCTION IF EXISTS _dx_fdiv$$
CREATE FUNCTION _dx_fdiv(p_a BIGINT, p_b BIGINT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (p_a - (((p_a % p_b) + p_b) % p_b)) DIV p_b;
END$$

DROP FUNCTION IF EXISTS _dx_is_leap$$
CREATE FUNCTION _dx_is_leap(p_y BIGINT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (p_y % 4 = 0 AND p_y % 100 <> 0) OR p_y % 400 = 0;
END$$

DROP FUNCTION IF EXISTS _dx_dim$$
CREATE FUNCTION _dx_dim(p_y BIGINT, p_m INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_m = 2 THEN RETURN IF(_dx_is_leap(p_y), 29, 28); END IF;
  IF p_m IN (4, 6, 9, 11) THEN RETURN 30; END IF;
  RETURN 31;
END$$

-- 0001-01-01 を 1 とする通日。0000 年の日付は INVALID（MySQL の DATE は 0000 年を持てるため）
DROP FUNCTION IF EXISTS _dx_ord$$
CREATE FUNCTION _dx_ord(p_d DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF YEAR(p_d) < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 日付は 0001-01-01 以降です';
  END IF;
  RETURN TO_DAYS(p_d) - 365;
END$$

-- 通日 → 日付（0001-01-01〜9999-12-31 の外は RANGE）
DROP FUNCTION IF EXISTS _dx_dt$$
CREATE FUNCTION _dx_dt(p_n BIGINT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_n < 1 OR p_n > 3652059 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
  END IF;
  RETURN FROM_DAYS(p_n + 365);
END$$

-- 年月日 → 通日（年は 1 以上なら 9999 を超えてもよい）
DROP FUNCTION IF EXISTS _dx_to_ord$$
CREATE FUNCTION _dx_to_ord(p_y BIGINT, p_m INT, p_d INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (p_y - 1) * 365 + (p_y - 1) DIV 4 - (p_y - 1) DIV 100 + (p_y - 1) DIV 400
         + ELT(p_m, 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334)
         + IF(p_m > 2 AND ((p_y % 4 = 0 AND p_y % 100 <> 0) OR p_y % 400 = 0), 1, 0) + p_d;
END$$

-- 実在する年月日 → DATE（検査なし。呼ぶ側が年 1〜9999・実在を保証する）
DROP FUNCTION IF EXISTS _dx_mk$$
CREATE FUNCTION _dx_mk(p_y BIGINT, p_m INT, p_d INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN FROM_DAYS(_dx_to_ord(p_y, p_m, p_d) + 365);
END$$

-- ISO の曜日（月=1 … 日=7）
DROP FUNCTION IF EXISTS _dx_wd$$
CREATE FUNCTION _dx_wd(p_d DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (_dx_ord(p_d) - 1) % 7 + 1;
END$$

DROP FUNCTION IF EXISTS _dx_need_year$$
CREATE FUNCTION _dx_need_year(p_y BIGINT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_y < 1 OR p_y > 9999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0011] 年は 1〜9999 です';
  END IF;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _dx_need_month$$
CREATE FUNCTION _dx_need_month(p_m INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_m < 1 OR p_m > 12 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0003] 月は 1〜12 です';
  END IF;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _dx_need_start$$
CREATE FUNCTION _dx_need_start(p_sm INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_sm < 1 OR p_sm > 12 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0004] 年度の始まりの月は 1〜12 です';
  END IF;
  RETURN 0;
END$$

-- 年月（YYYY-MM）を読む。戻りは 年*100+月。形の誤り・月の誤りは INVALID、0000 年は RANGE
DROP FUNCTION IF EXISTS _dx_parse_ym$$
CREATE FUNCTION _dx_parse_ym(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  IF CHAR_LENGTH(p_s) <> 7 OR p_s NOT REGEXP '^[0-9]{4}-[0-9]{2}$' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0002] YYYY-MM の形ではありません';
  END IF;
  SET v_y = CAST(SUBSTRING(p_s, 1, 4) AS UNSIGNED);
  SET v_m = CAST(SUBSTRING(p_s, 6, 2) AS UNSIGNED);
  IF v_m < 1 OR v_m > 12 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0003] 月は 1〜12 です';
  END IF;
  IF v_y < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
  END IF;
  RETURN v_y * 100 + v_m;
END$$

DROP FUNCTION IF EXISTS _dx_fmt_ym$$
CREATE FUNCTION _dx_fmt_ym(p_y BIGINT, p_m INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CONCAT(LPAD(p_y, 4, '0'), '-', LPAD(p_m, 2, '0'));
END$$

-- 年月に k か月を足す。戻りは 年*100+月（年が 1〜9999 の外なら RANGE）
DROP FUNCTION IF EXISTS _dx_ym_add$$
CREATE FUNCTION _dx_ym_add(p_y INT, p_m INT, p_k BIGINT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t BIGINT;
  DECLARE v_y2 BIGINT;
  SET v_t = p_y * 12 + (p_m - 1) + p_k;
  SET v_y2 = _dx_fdiv(v_t, 12);
  IF v_y2 < 1 OR v_y2 > 9999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
  END IF;
  RETURN v_y2 * 100 + _dx_fmod(v_t, 12) + 1;
END$$

-- 月を足す（end_mode: 0 丸める・1 あふれる・2 月末を保つ）
DROP FUNCTION IF EXISTS _dx_add_months$$
CREATE FUNCTION _dx_add_months(p_d DATE, p_k BIGINT, p_mode INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_dd INT;
  DECLARE v_ym INT;
  DECLARE v_y2 INT;
  DECLARE v_m2 INT;
  DECLARE v_dm INT;
  DECLARE v_x INT;
  SET v_x = _dx_ord(p_d);
  SET v_y = YEAR(p_d); SET v_m = MONTH(p_d); SET v_dd = DAY(p_d);
  IF p_mode NOT IN (0, 1, 2) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 月末の扱いは 0・1・2 です';
  END IF;
  SET v_ym = _dx_ym_add(v_y, v_m, p_k);
  SET v_y2 = v_ym DIV 100;
  SET v_m2 = v_ym % 100;
  SET v_dm = _dx_dim(v_y2, v_m2);
  IF p_mode = 1 AND v_dd > v_dm THEN
    RETURN _dx_dt(_dx_to_ord(v_y2, v_m2, v_dm) + (v_dd - v_dm));
  END IF;
  IF p_mode = 2 AND v_dd = _dx_dim(v_y, v_m) THEN
    RETURN _dx_mk(v_y2, v_m2, v_dm);
  END IF;
  RETURN _dx_mk(v_y2, v_m2, LEAST(v_dd, v_dm));
END$$

-- 満の月数（add_months(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）
DROP FUNCTION IF EXISTS _dx_diff_months$$
CREATE FUNCTION _dx_diff_months(p_a DATE, p_b DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_m0 INT;
  DECLARE v_s INT DEFAULT 1;
  DECLARE v_x DATE;
  DECLARE v_lo DATE;
  DECLARE v_hi DATE;
  SET v_lo = p_a; SET v_hi = p_b;
  IF p_b < p_a THEN SET v_lo = p_b; SET v_hi = p_a; SET v_s = -1; END IF;
  SET v_m0 = (YEAR(v_hi) * 12 + MONTH(v_hi)) - (YEAR(v_lo) * 12 + MONTH(v_lo));
  IF _dx_add_months(v_lo, v_m0, 0) <= v_hi THEN RETURN v_s * v_m0; END IF;
  RETURN v_s * (v_m0 - 1);
END$$

-- 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
DROP FUNCTION IF EXISTS _dx_week_offset$$
CREATE FUNCTION _dx_week_offset(p_d DATE, p_start INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_start = 0 THEN RETURN _dx_wd(p_d) - 1; END IF;
  IF p_start = 1 THEN RETURN _dx_wd(p_d) % 7; END IF;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 週の始まりは 0（月曜）か 1（日曜）です';
  RETURN 0;
END$$

-- 元号の開始日（1=明治 … 5=令和）の通日
DROP FUNCTION IF EXISTS _dx_era_start_ord$$
CREATE FUNCTION _dx_era_start_ord(p_e INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN ELT(p_e, 681932, 698189, 703450, 726110, 737180);
END$$

-- ---- 曜日 ----

DROP FUNCTION IF EXISTS dates_calc_weekday$$
CREATE FUNCTION dates_calc_weekday(p_date DATE, p_style INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_w INT;
  IF p_date IS NULL OR p_style IS NULL THEN RETURN NULL; END IF;
  SET v_w = _dx_wd(p_date);
  IF p_style = 0 THEN RETURN v_w; END IF;
  IF p_style = 1 THEN RETURN v_w % 7; END IF;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] style は 0 か 1 です';
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS dates_calc_weekday_name$$
CREATE FUNCTION dates_calc_weekday_name(p_date DATE, p_style INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_w INT;
  IF p_date IS NULL OR p_style IS NULL THEN RETURN NULL; END IF;
  SET v_w = _dx_wd(p_date);
  IF p_style = 0 THEN RETURN SUBSTRING('月火水木金土日', v_w, 1); END IF;
  IF p_style = 1 THEN RETURN CONCAT(SUBSTRING('月火水木金土日', v_w, 1), '曜日'); END IF;
  IF p_style = 2 THEN RETURN ELT(v_w, 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'); END IF;
  IF p_style = 3 THEN RETURN ELT(v_w, 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'); END IF;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] style は 0〜3 です';
  RETURN NULL;
END$$

DROP FUNCTION IF EXISTS dates_calc_is_weekend$$
CREATE FUNCTION dates_calc_is_weekend(p_date DATE) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_wd(p_date) >= 6;
END$$

-- その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める
DROP FUNCTION IF EXISTS dates_calc_next_weekday$$
CREATE FUNCTION dates_calc_next_weekday(p_date DATE, p_weekday INT, p_include TINYINT(1)) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_delta INT;
  IF p_date IS NULL OR p_weekday IS NULL OR p_include IS NULL THEN RETURN NULL; END IF;
  SET v_n = _dx_ord(p_date);
  IF p_weekday < 1 OR p_weekday > 7 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 曜日は 1〜7 です';
  END IF;
  SET v_delta = _dx_fmod(p_weekday - _dx_wd(p_date), 7);
  IF v_delta = 0 AND NOT p_include THEN SET v_delta = 7; END IF;
  RETURN _dx_dt(v_n + v_delta);
END$$

DROP FUNCTION IF EXISTS dates_calc_prev_weekday$$
CREATE FUNCTION dates_calc_prev_weekday(p_date DATE, p_weekday INT, p_include TINYINT(1)) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_delta INT;
  IF p_date IS NULL OR p_weekday IS NULL OR p_include IS NULL THEN RETURN NULL; END IF;
  SET v_n = _dx_ord(p_date);
  IF p_weekday < 1 OR p_weekday > 7 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 曜日は 1〜7 です';
  END IF;
  SET v_delta = _dx_fmod(_dx_wd(p_date) - p_weekday, 7);
  IF v_delta = 0 AND NOT p_include THEN SET v_delta = 7; END IF;
  RETURN _dx_dt(v_n - v_delta);
END$$

-- 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID
DROP FUNCTION IF EXISTS dates_calc_nth_weekday$$
CREATE FUNCTION dates_calc_nth_weekday(p_year INT, p_month INT, p_n INT, p_weekday INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_first DATE;
  DECLARE v_dm INT;
  DECLARE v_day INT;
  DECLARE v_w1 INT;
  IF p_year IS NULL OR p_month IS NULL OR p_n IS NULL OR p_weekday IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_month(p_month);
  IF p_weekday < 1 OR p_weekday > 7 OR p_n = 0 OR p_n > 5 OR p_n < -5 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0005] n か曜日が範囲外です';
  END IF;
  DO _dx_need_year(p_year);
  SET v_first = _dx_mk(p_year, p_month, 1);
  SET v_dm = _dx_dim(p_year, p_month);
  SET v_w1 = _dx_wd(v_first);
  IF p_n > 0 THEN
    SET v_day = 1 + _dx_fmod(p_weekday - v_w1, 7) + 7 * (p_n - 1);
  ELSE
    SET v_day = v_dm - _dx_fmod(((v_w1 - 1 + v_dm - 1) % 7 + 1) - p_weekday, 7) - 7 * (-p_n - 1);
  END IF;
  IF v_day < 1 OR v_day > v_dm THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0006] その月に該当の日がありません';
  END IF;
  RETURN _dx_mk(p_year, p_month, v_day);
END$$

-- ---- 足し引き ----

DROP FUNCTION IF EXISTS dates_calc_add_days$$
CREATE FUNCTION dates_calc_add_days(p_date DATE, p_n INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_n IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_dt(_dx_ord(p_date) + p_n);
END$$

DROP FUNCTION IF EXISTS dates_calc_add_weeks$$
CREATE FUNCTION dates_calc_add_weeks(p_date DATE, p_n INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_n IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_dt(_dx_ord(p_date) + 7 * CAST(p_n AS SIGNED));
END$$

DROP FUNCTION IF EXISTS dates_calc_add_months$$
CREATE FUNCTION dates_calc_add_months(p_date DATE, p_n INT, p_end_mode INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_n IS NULL OR p_end_mode IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_add_months(p_date, p_n, p_end_mode);
END$$

-- 年を足す。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う
DROP FUNCTION IF EXISTS dates_calc_add_years$$
CREATE FUNCTION dates_calc_add_years(p_date DATE, p_n INT, p_leap_mode INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y2 BIGINT;
  DECLARE v_m INT;
  DECLARE v_dd INT;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_n IS NULL OR p_leap_mode IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  SET v_m = MONTH(p_date); SET v_dd = DAY(p_date);
  IF p_leap_mode NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] leap_mode は 0 か 1 です';
  END IF;
  SET v_y2 = CAST(YEAR(p_date) AS SIGNED) + CAST(p_n AS SIGNED);
  DO _dx_need_year(v_y2);
  IF v_m = 2 AND v_dd = 29 AND NOT _dx_is_leap(v_y2) THEN
    IF p_leap_mode = 0 THEN RETURN _dx_mk(v_y2, 2, 28); END IF;
    RETURN _dx_mk(v_y2, 3, 1);
  END IF;
  RETURN _dx_mk(v_y2, v_m, v_dd);
END$$

DROP FUNCTION IF EXISTS dates_calc_add_ymd$$
CREATE FUNCTION dates_calc_add_ymd(p_date DATE, p_years INT, p_months INT, p_days INT, p_end_mode INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_r DATE;
  IF p_date IS NULL OR p_years IS NULL OR p_months IS NULL OR p_days IS NULL OR p_end_mode IS NULL THEN RETURN NULL; END IF;
  SET v_r = _dx_add_months(p_date, CAST(p_years AS SIGNED) * 12 + p_months, p_end_mode);
  RETURN _dx_dt(_dx_ord(v_r) + CAST(p_days AS SIGNED));
END$$

-- ---- 差 ----

DROP FUNCTION IF EXISTS dates_calc_diff_days$$
CREATE FUNCTION dates_calc_diff_days(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_ord(p_to) - _dx_ord(p_from);
END$$

-- 0 の方へ切り捨てる
DROP FUNCTION IF EXISTS dates_calc_diff_weeks$$
CREATE FUNCTION dates_calc_diff_weeks(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  RETURN (_dx_ord(p_to) - _dx_ord(p_from)) DIV 7;
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_months$$
CREATE FUNCTION dates_calc_diff_months(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_from) + _dx_ord(p_to);
  RETURN _dx_diff_months(p_from, p_to);
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_years$$
CREATE FUNCTION dates_calc_diff_years(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_from) + _dx_ord(p_to);
  RETURN _dx_diff_months(p_from, p_to) DIV 12;
END$$

-- [年, 月, 日]。to が from より前なら INVALID。p_json=1 なら JSON、0 なら y|m|d
DROP FUNCTION IF EXISTS _dx_diff_ymd$$
CREATE FUNCTION _dx_diff_ymd(p_from DATE, p_to DATE, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_a INT;
  DECLARE v_b INT;
  DECLARE v_m INT;
  DECLARE v_base DATE;
  SET v_a = _dx_ord(p_from);
  SET v_b = _dx_ord(p_to);
  IF v_b < v_a THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0007] 終了日が開始日より前です';
  END IF;
  SET v_m = _dx_diff_months(p_from, p_to);
  SET v_base = _dx_add_months(p_from, v_m, 0);
  IF p_json = 1 THEN
    RETURN CONCAT('[', v_m DIV 12, ',', v_m % 12, ',', v_b - _dx_ord(v_base), ']');
  END IF;
  RETURN CONCAT(v_m DIV 12, '|', v_m % 12, '|', v_b - _dx_ord(v_base));
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_ymd$$
CREATE FUNCTION dates_calc_diff_ymd(p_from DATE, p_to DATE) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_dx_diff_ymd(p_from, p_to, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_ymd_text$$
CREATE FUNCTION dates_calc_diff_ymd_text(p_from DATE, p_to DATE) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_diff_ymd(p_from, p_to, 0);
END$$

-- ---- 月・年 ----

DROP FUNCTION IF EXISTS dates_calc_first_of_month$$
CREATE FUNCTION dates_calc_first_of_month(p_date DATE) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  RETURN _dx_mk(YEAR(p_date), MONTH(p_date), 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_end_of_month$$
CREATE FUNCTION dates_calc_end_of_month(p_date DATE) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  RETURN _dx_mk(YEAR(p_date), MONTH(p_date), _dx_dim(YEAR(p_date), MONTH(p_date)));
END$$

DROP FUNCTION IF EXISTS dates_calc_days_in_month$$
CREATE FUNCTION dates_calc_days_in_month(p_year INT, p_month INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_year IS NULL OR p_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_month(p_month);
  DO _dx_need_year(p_year);
  RETURN _dx_dim(p_year, p_month);
END$$

DROP FUNCTION IF EXISTS dates_calc_is_leap_year$$
CREATE FUNCTION dates_calc_is_leap_year(p_year INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_year IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_year(p_year);
  RETURN _dx_is_leap(p_year);
END$$

DROP FUNCTION IF EXISTS dates_calc_day_of_year$$
CREATE FUNCTION dates_calc_day_of_year(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_ord(p_date) - _dx_to_ord(YEAR(p_date), 1, 1) + 1;
END$$

DROP FUNCTION IF EXISTS dates_calc_add_year_month$$
CREATE FUNCTION dates_calc_add_year_month(p_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_n INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_p INT;
  DECLARE v_r INT;
  IF p_ym IS NULL OR p_n IS NULL THEN RETURN NULL; END IF;
  SET v_p = _dx_parse_ym(p_ym);
  SET v_r = _dx_ym_add(v_p DIV 100, v_p % 100, p_n);
  RETURN _dx_fmt_ym(v_r DIV 100, v_r % 100);
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_year_month$$
CREATE FUNCTION dates_calc_diff_year_month(p_from_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_f INT;
  DECLARE v_t INT;
  IF p_from_ym IS NULL OR p_to_ym IS NULL THEN RETURN NULL; END IF;
  SET v_f = _dx_parse_ym(p_from_ym);
  SET v_t = _dx_parse_ym(p_to_ym);
  RETURN ((v_t DIV 100) * 12 + v_t % 100) - ((v_f DIV 100) * 12 + v_f % 100);
END$$

-- 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE
DROP FUNCTION IF EXISTS _dx_list_year_months$$
CREATE FUNCTION _dx_list_year_months(p_from_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_f INT;
  DECLARE v_t INT;
  DECLARE v_cnt INT;
  DECLARE v_r INT;
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_out LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  SET v_f = _dx_parse_ym(p_from_ym);
  SET v_t = _dx_parse_ym(p_to_ym);
  SET v_cnt = ((v_t DIV 100) * 12 + v_t % 100) - ((v_f DIV 100) * 12 + v_f % 100) + 1;
  IF v_cnt <= 0 THEN RETURN IF(p_json = 1, '[]', ''); END IF;
  IF v_cnt > 3700 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-CALC-0009] 一覧が 3,700 個を超えます';
  END IF;
  WHILE v_i < v_cnt DO
    SET v_r = _dx_ym_add(v_f DIV 100, v_f % 100, v_i);
    SET v_out = CONCAT(v_out, IF(v_i > 0, IF(p_json = 1, ',', '|'), ''),
                       IF(p_json = 1, '"', ''), _dx_fmt_ym(v_r DIV 100, v_r % 100), IF(p_json = 1, '"', ''));
    SET v_i = v_i + 1;
  END WHILE;
  RETURN IF(p_json = 1, CONCAT('[', v_out, ']'), v_out);
END$$

DROP FUNCTION IF EXISTS dates_calc_list_year_months$$
CREATE FUNCTION dates_calc_list_year_months(p_from_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from_ym IS NULL OR p_to_ym IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_dx_list_year_months(p_from_ym, p_to_ym, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calc_list_year_months_text$$
CREATE FUNCTION dates_calc_list_year_months_text(p_from_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from_ym IS NULL OR p_to_ym IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_list_year_months(p_from_ym, p_to_ym, 0);
END$$

-- ---- 週 ----

DROP FUNCTION IF EXISTS dates_calc_week_start$$
CREATE FUNCTION dates_calc_week_start(p_date DATE, p_start INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_start IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_dt(_dx_ord(p_date) - _dx_week_offset(p_date, p_start));
END$$

DROP FUNCTION IF EXISTS dates_calc_week_end$$
CREATE FUNCTION dates_calc_week_end(p_date DATE, p_start INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_start IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_dt(_dx_ord(p_date) - _dx_week_offset(p_date, p_start) + 6);
END$$

DROP FUNCTION IF EXISTS dates_calc_iso_week$$
CREATE FUNCTION dates_calc_iso_week(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_th BIGINT;
  IF p_date IS NULL THEN RETURN NULL; END IF;
  SET v_th = _dx_ord(p_date) - _dx_wd(p_date) + 4;
  RETURN (v_th - _dx_to_ord(YEAR(FROM_DAYS(v_th + 365)), 1, 1)) DIV 7 + 1;
END$$

DROP FUNCTION IF EXISTS dates_calc_iso_week_year$$
CREATE FUNCTION dates_calc_iso_week_year(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN YEAR(FROM_DAYS(_dx_ord(p_date) - _dx_wd(p_date) + 4 + 365));
END$$

-- 1 日を含む週を第 1 週として、何週目か
DROP FUNCTION IF EXISTS dates_calc_week_of_month$$
CREATE FUNCTION dates_calc_week_of_month(p_date DATE, p_start INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_off INT;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  SET v_off = _dx_week_offset(_dx_mk(YEAR(p_date), MONTH(p_date), 1), p_start);
  RETURN (v_off + DAY(p_date) - 1) DIV 7 + 1;
END$$

-- ---- 年度・期 ----

DROP FUNCTION IF EXISTS dates_calc_fiscal_year$$
CREATE FUNCTION dates_calc_fiscal_year(p_date DATE, p_start_month INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  RETURN IF(MONTH(p_date) >= p_start_month, YEAR(p_date), YEAR(p_date) - 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_fiscal_year_start$$
CREATE FUNCTION dates_calc_fiscal_year_start(p_fiscal_year INT, p_start_month INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_fiscal_year IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  DO _dx_need_year(p_fiscal_year);
  RETURN _dx_mk(p_fiscal_year, p_start_month, 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_fiscal_year_end$$
CREATE FUNCTION dates_calc_fiscal_year_end(p_fiscal_year INT, p_start_month INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_fiscal_year IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  DO _dx_need_year(p_fiscal_year);
  IF p_start_month = 1 THEN RETURN _dx_mk(p_fiscal_year, 12, 31); END IF;
  DO _dx_need_year(CAST(p_fiscal_year AS SIGNED) + 1);
  RETURN _dx_dt(_dx_to_ord(CAST(p_fiscal_year AS SIGNED) + 1, p_start_month, 1) - 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_fiscal_quarter$$
CREATE FUNCTION dates_calc_fiscal_quarter(p_date DATE, p_start_month INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  RETURN _dx_fmod(MONTH(p_date) - p_start_month, 12) DIV 3 + 1;
END$$

DROP FUNCTION IF EXISTS dates_calc_quarter_start$$
CREATE FUNCTION dates_calc_quarter_start(p_date DATE, p_start_month INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_k INT;
  DECLARE v_r INT;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  SET v_k = _dx_fmod(MONTH(p_date) - p_start_month, 12);
  SET v_r = _dx_ym_add(YEAR(p_date), MONTH(p_date), -(v_k % 3));
  RETURN _dx_mk(v_r DIV 100, v_r % 100, 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_quarter_end$$
CREATE FUNCTION dates_calc_quarter_end(p_date DATE, p_start_month INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_k INT;
  DECLARE v_r INT;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  SET v_k = _dx_fmod(MONTH(p_date) - p_start_month, 12);
  SET v_r = _dx_ym_add(YEAR(p_date), MONTH(p_date), 3 - (v_k % 3));
  RETURN _dx_dt(_dx_to_ord(v_r DIV 100, v_r % 100, 1) - 1);
END$$

-- 1 上期・2 下期
DROP FUNCTION IF EXISTS dates_calc_fiscal_half$$
CREATE FUNCTION dates_calc_fiscal_half(p_date DATE, p_start_month INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  RETURN IF(_dx_fmod(MONTH(p_date) - p_start_month, 12) < 6, 1, 2);
END$$

-- ---- 期間 ----

DROP FUNCTION IF EXISTS dates_calc_overlaps$$
CREATE FUNCTION dates_calc_overlaps(p_a_from DATE, p_a_to DATE, p_b_from DATE, p_b_to DATE) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_af INT; DECLARE v_at INT; DECLARE v_bf INT; DECLARE v_bt INT;
  IF p_a_from IS NULL OR p_a_to IS NULL OR p_b_from IS NULL OR p_b_to IS NULL THEN RETURN NULL; END IF;
  SET v_af = _dx_ord(p_a_from); SET v_at = _dx_ord(p_a_to); SET v_bf = _dx_ord(p_b_from); SET v_bt = _dx_ord(p_b_to);
  IF v_af > v_at OR v_bf > v_bt THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0008] 期間の始めが終わりより後です';
  END IF;
  RETURN GREATEST(v_af, v_bf) <= LEAST(v_at, v_bt);
END$$

DROP FUNCTION IF EXISTS dates_calc_overlap_days$$
CREATE FUNCTION dates_calc_overlap_days(p_a_from DATE, p_a_to DATE, p_b_from DATE, p_b_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_af INT; DECLARE v_at INT; DECLARE v_bf INT; DECLARE v_bt INT;
  IF p_a_from IS NULL OR p_a_to IS NULL OR p_b_from IS NULL OR p_b_to IS NULL THEN RETURN NULL; END IF;
  SET v_af = _dx_ord(p_a_from); SET v_at = _dx_ord(p_a_to); SET v_bf = _dx_ord(p_b_from); SET v_bt = _dx_ord(p_b_to);
  IF v_af > v_at OR v_bf > v_bt THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0008] 期間の始めが終わりより後です';
  END IF;
  RETURN GREATEST(0, LEAST(v_at, v_bt) - GREATEST(v_af, v_bf) + 1);
END$$

-- 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE
DROP FUNCTION IF EXISTS _dx_list_days$$
CREATE FUNCTION _dx_list_days(p_from DATE, p_to DATE, p_weekdays INT, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_f INT;
  DECLARE v_t INT;
  DECLARE v_c INT;
  DECLARE v_k INT DEFAULT 0;
  DECLARE v_w INT;
  DECLARE v_out LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  SET v_f = _dx_ord(p_from);
  SET v_t = _dx_ord(p_to);
  IF p_weekdays < 1 OR p_weekdays > 127 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0010] weekdays は 1〜127 です';
  END IF;
  SET v_c = v_f;
  SET v_w = (v_f - 1) % 7 + 1;
  WHILE v_c <= v_t DO
    IF (p_weekdays & (1 << (v_w - 1))) <> 0 THEN
      SET v_k = v_k + 1;
      IF v_k > 3700 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-CALC-0009] 一覧が 3,700 個を超えます';
      END IF;
      SET v_out = CONCAT(v_out, IF(v_k > 1, IF(p_json = 1, ',', '|'), ''),
                         IF(p_json = 1, '"', ''), FROM_DAYS(v_c + 365), IF(p_json = 1, '"', ''));
    END IF;
    SET v_c = v_c + 1;
    SET v_w = v_w % 7 + 1;
  END WHILE;
  RETURN IF(p_json = 1, CONCAT('[', v_out, ']'), v_out);
END$$

DROP FUNCTION IF EXISTS dates_calc_list_days$$
CREATE FUNCTION dates_calc_list_days(p_from DATE, p_to DATE, p_weekdays INT) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_weekdays IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_dx_list_days(p_from, p_to, p_weekdays, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calc_list_days_text$$
CREATE FUNCTION dates_calc_list_days_text(p_from DATE, p_to DATE, p_weekdays INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_weekdays IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_list_days(p_from, p_to, p_weekdays, 0);
END$$

-- YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら 1
DROP FUNCTION IF EXISTS dates_calc_is_valid_date$$
CREATE FUNCTION dates_calc_is_valid_date(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_d INT;
  IF p_text IS NULL THEN RETURN NULL; END IF;
  IF CHAR_LENGTH(p_text) <> 10 OR p_text NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN RETURN 0; END IF;
  SET v_y = CAST(SUBSTRING(p_text, 1, 4) AS UNSIGNED);
  SET v_m = CAST(SUBSTRING(p_text, 6, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_text, 9, 2) AS UNSIGNED);
  IF v_y < 1 OR v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(v_y, v_m) THEN RETURN 0; END IF;
  RETURN 1;
END$$

-- ---- 暦の周辺（元号・干支・学年）----

-- 元号の番号（1 明治 … 5 令和）。1873-01-01〜2099-12-31 の外は RANGE
DROP FUNCTION IF EXISTS _dx_era_idx$$
CREATE FUNCTION _dx_era_idx(p_d DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF _dx_ord(p_d) < 683735 OR _dx_ord(p_d) > 766644 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 和暦は 1873-01-01〜2099-12-31 だけです';
  END IF;
  RETURN CASE WHEN p_d >= '2019-05-01' THEN 5 WHEN p_d >= '1989-01-08' THEN 4
              WHEN p_d >= '1926-12-25' THEN 3 WHEN p_d >= '1912-07-30' THEN 2 ELSE 1 END;
END$$

DROP FUNCTION IF EXISTS dates_wareki_era_of$$
CREATE FUNCTION dates_wareki_era_of(p_date DATE) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN ELT(_dx_era_idx(p_date), '明治', '大正', '昭和', '平成', '令和');
END$$

DROP FUNCTION IF EXISTS dates_wareki_era_year$$
CREATE FUNCTION dates_wareki_era_year(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN YEAR(p_date) - ELT(_dx_era_idx(p_date), 1868, 1912, 1926, 1989, 2019) + 1;
END$$

-- 元号の表（元号・略記・初日・末日。末日の無い令和は空）
DROP FUNCTION IF EXISTS dates_wareki_eras$$
CREATE FUNCTION dates_wareki_eras() RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CAST('[{"era":"明治","abbr":"M","first_day":"1868-01-25","last_day":"1912-07-29"},{"era":"大正","abbr":"T","first_day":"1912-07-30","last_day":"1926-12-24"},{"era":"昭和","abbr":"S","first_day":"1926-12-25","last_day":"1989-01-07"},{"era":"平成","abbr":"H","first_day":"1989-01-08","last_day":"2019-04-30"},{"era":"令和","abbr":"R","first_day":"2019-05-01","last_day":null}]' AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_wareki_eras_text$$
CREATE FUNCTION dates_wareki_eras_text() RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN '明治|M|1868-01-25|1912-07-29;大正|T|1912-07-30|1926-12-24;昭和|S|1926-12-25|1989-01-07;平成|H|1989-01-08|2019-04-30;令和|R|2019-05-01|';
END$$

-- 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE
DROP FUNCTION IF EXISTS dates_wareki_to_seireki$$
CREATE FUNCTION dates_wareki_to_seireki(p_era TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_year INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_e INT DEFAULT 0;
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_gy BIGINT;
  DECLARE v_nm VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_era IS NULL OR p_year IS NULL THEN RETURN NULL; END IF;
  WHILE v_i <= 5 DO
    SET v_nm = ELT(v_i, '明治', '大正', '昭和', '平成', '令和');
    IF p_era = v_nm OR p_era = SUBSTRING(v_nm, 1, 1)
       OR (CHAR_LENGTH(p_era) = 1 AND p_era REGEXP '^[A-Za-z]$' AND UPPER(p_era) = SUBSTRING('MTSHR', v_i, 1)) THEN
      SET v_e = v_i;
      SET v_i = 99;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  IF v_e = 0 OR p_year < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0011] 元号か年が不正です';
  END IF;
  SET v_gy = ELT(v_e, 1868, 1912, 1926, 1989, 2019) + CAST(p_year AS SIGNED) - 1;
  IF v_e < 5 AND v_gy > ELT(v_e, 1912, 1926, 1989, 2019) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0012] その元号にない年です';
  END IF;
  IF v_gy < 1873 OR v_gy > 2099 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 和暦は 1873〜2099 年だけです';
  END IF;
  RETURN v_gy;
END$$

-- ---- 元号の番号つきの和暦（1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え）----

-- 半角数字 p_w けたの文字を確かめ、元号の番号 * 100 + 年 を返す。けた・文字の誤りは PARSE、番号が 1〜5 の外・年が 00 は INVALID
DROP FUNCTION IF EXISTS _dx_code_split$$
CREATE FUNCTION _dx_code_split(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_w INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_g INT;
  DECLARE v_yy INT;
  IF CHAR_LENGTH(p_text) <> p_w OR p_text REGEXP '[^0-9]' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-CALC-0013] 半角数字で決まったけた数で書いてください';
  END IF;
  SET v_g = CAST(SUBSTRING(p_text, 1, 1) AS UNSIGNED);
  SET v_yy = CAST(SUBSTRING(p_text, 2, 2) AS UNSIGNED);
  IF v_g < 1 OR v_g > 5 OR v_yy < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0014] 元号の番号（1〜5）か年が不正です';
  END IF;
  RETURN v_g * 100 + v_yy;
END$$

DROP FUNCTION IF EXISTS _dx_need_era_rule$$
CREATE FUNCTION _dx_need_era_rule(p_rule INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_rule NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] rule は 0（法律どおり）か 1（年度で切り替え）です';
  END IF;
  RETURN 0;
END$$

-- 元号の初日（1=明治 … 5=令和）
DROP FUNCTION IF EXISTS _dx_era_start$$
CREATE FUNCTION _dx_era_start(p_e INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CAST(ELT(p_e, '1868-01-25', '1912-07-30', '1926-12-25', '1989-01-08', '2019-05-01') AS DATE);
END$$

-- 改元の日 p_d 以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）
DROP FUNCTION IF EXISTS _dx_fiscal_first_year$$
CREATE FUNCTION _dx_fiscal_first_year(p_d DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CASE WHEN MONTH(p_d) * 100 + DAY(p_d) <= 401 THEN YEAR(p_d) ELSE YEAR(p_d) + 1 END;
END$$

-- 元号 p_g（1〜5）の年 p_yy がルールで何年か。その元号に無い年は INVALID、1873〜2099 年の外は RANGE
DROP FUNCTION IF EXISTS _dx_code_year$$
CREATE FUNCTION _dx_code_year(p_g INT, p_yy INT, p_rule INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_first INT;
  DECLARE v_last INT;
  DECLARE v_gy INT;
  IF p_rule = 0 THEN
    SET v_first = YEAR(_dx_era_start(p_g));
    SET v_last = IF(p_g < 5, YEAR(DATE_SUB(_dx_era_start(p_g + 1), INTERVAL 1 DAY)), NULL);
  ELSE
    SET v_first = _dx_fiscal_first_year(_dx_era_start(p_g));
    SET v_last = IF(p_g < 5, _dx_fiscal_first_year(_dx_era_start(p_g + 1)), NULL);
  END IF;
  SET v_gy = YEAR(_dx_era_start(p_g)) + p_yy - 1;
  IF v_gy < v_first OR (v_last IS NOT NULL AND v_gy > v_last) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0012] その元号にない年です';
  END IF;
  IF v_gy < 1873 OR v_gy > 2099 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 和暦は 1873〜2099 年だけです';
  END IF;
  RETURN v_gy;
END$$

-- 日付 p_d の元号の番号（1〜5）。rule が 1 なら年度の初日の元号。1873-01-01〜2099-12-31 の外は RANGE
DROP FUNCTION IF EXISTS _dx_era_idx_rule$$
CREATE FUNCTION _dx_era_idx_rule(p_d DATE, p_rule INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_k DATE;
  DECLARE v_i INT;
  SET v_i = _dx_era_idx(p_d);
  SET v_k = p_d;
  IF p_rule = 1 THEN
    SET v_k = CAST(CONCAT(IF(MONTH(p_d) >= 4, YEAR(p_d), YEAR(p_d) - 1), '-04-01') AS DATE);
  END IF;
  SET v_i = 5;
  WHILE v_i > 1 DO
    IF v_k >= _dx_era_start(v_i) THEN RETURN v_i; END IF;
    SET v_i = v_i - 1;
  END WHILE;
  RETURN 1;
END$$

-- 元号の番号つきの年 GYY（"504" = 令和 4 年）から西暦の年
DROP FUNCTION IF EXISTS dates_wareki_year_from_code$$
CREATE FUNCTION dates_wareki_year_from_code(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rule INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_gy INT;
  IF p_text IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  SET v_gy = _dx_code_split(p_text, 3);
  DO _dx_need_era_rule(p_rule);
  RETURN _dx_code_year(v_gy DIV 100, v_gy MOD 100, p_rule);
END$$

-- 元号の番号つきの日付 GYYMMDD（"5040401" = 令和 4 年 4 月 1 日）を日付にする
DROP FUNCTION IF EXISTS dates_wareki_from_code$$
CREATE FUNCTION dates_wareki_from_code(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rule INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_gy INT;
  DECLARE v_g INT;
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_d INT;
  DECLARE v_date DATE;
  IF p_text IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  SET v_gy = _dx_code_split(p_text, 7);
  DO _dx_need_era_rule(p_rule);
  SET v_g = v_gy DIV 100;
  SET v_y = _dx_code_year(v_g, v_gy MOD 100, p_rule);
  SET v_m = CAST(SUBSTRING(p_text, 4, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_text, 6, 2) AS UNSIGNED);
  IF v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(v_y, v_m) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日です';
  END IF;
  SET v_date = CAST(CONCAT(v_y, '-', v_m, '-', v_d) AS DATE);
  IF _dx_era_idx_rule(v_date, p_rule) <> v_g THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0004] その元号の期間にない日です';
  END IF;
  RETURN v_date;
END$$

-- 日付を元号の番号つきの 7 けた GYYMMDD にする。1873-01-01〜2099-12-31 の外は RANGE（rule より先）
DROP FUNCTION IF EXISTS dates_wareki_to_code$$
CREATE FUNCTION dates_wareki_to_code(p_date DATE, p_rule INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_g INT;
  IF p_date IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  SET v_g = _dx_era_idx(p_date);
  DO _dx_need_era_rule(p_rule);
  SET v_g = _dx_era_idx_rule(p_date, p_rule);
  RETURN CONCAT(v_g, LPAD(YEAR(p_date) - YEAR(_dx_era_start(v_g)) + 1, 2, '0'), LPAD(MONTH(p_date), 2, '0'), LPAD(DAY(p_date), 2, '0'));
END$$

-- 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは dates_wareki_from_code と同じ
DROP FUNCTION IF EXISTS dates_wareki_code_to_ymd$$
CREATE FUNCTION dates_wareki_code_to_ymd(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rule INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_date DATE;
  SET v_date = dates_wareki_from_code(p_text, p_rule);
  RETURN CONCAT(LPAD(YEAR(v_date), 4, '0'), LPAD(MONTH(v_date), 2, '0'), LPAD(DAY(v_date), 2, '0'));
END$$

-- 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
-- 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
DROP FUNCTION IF EXISTS dates_wareki_ymd_to_code$$
CREATE FUNCTION dates_wareki_ymd_to_code(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rule INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_d INT;
  IF p_text IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  IF CHAR_LENGTH(p_text) <> 8 OR p_text REGEXP '[^0-9]' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-CALC-0013] 半角数字 8 けたで書いてください';
  END IF;
  SET v_y = CAST(SUBSTRING(p_text, 1, 4) AS UNSIGNED);
  SET v_m = CAST(SUBSTRING(p_text, 5, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_text, 7, 2) AS UNSIGNED);
  IF v_y < 1 OR v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(v_y, v_m) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日です';
  END IF;
  RETURN dates_wareki_to_code(CAST(CONCAT(LPAD(v_y, 4, '0'), '-', v_m, '-', v_d) AS DATE), p_rule);
END$$

-- 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates_wareki_format と同じ（0〜3）。範囲外は INVALID
DROP FUNCTION IF EXISTS dates_wareki_format_with_rule$$
CREATE FUNCTION dates_wareki_format_with_rule(p_date DATE, p_style INT, p_rule INT) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_g INT;
  DECLARE v_ey INT;
  DECLARE v_nm VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_lt VARCHAR(2) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_date IS NULL OR p_style IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  SET v_g = _dx_era_idx(p_date);
  IF p_style < 0 OR p_style > 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] style は 0〜3 です';
  END IF;
  DO _dx_need_era_rule(p_rule);
  SET v_g = _dx_era_idx_rule(p_date, p_rule);
  SET v_ey = YEAR(p_date) - YEAR(_dx_era_start(v_g)) + 1;
  SET v_nm = ELT(v_g, '明治', '大正', '昭和', '平成', '令和');
  SET v_lt = SUBSTRING('MTSHR', v_g, 1);
  IF p_style = 0 THEN
    RETURN CONCAT(v_nm, IF(v_ey = 1, '元', v_ey), '年', MONTH(p_date), '月', DAY(p_date), '日');
  END IF;
  IF p_style = 1 THEN
    RETURN CONCAT(v_nm, v_ey, '年', MONTH(p_date), '月', DAY(p_date), '日');
  END IF;
  IF p_style = 2 THEN
    RETURN CONCAT(v_lt, v_ey, '.', MONTH(p_date), '.', DAY(p_date));
  END IF;
  RETURN CONCAT(v_lt, LPAD(v_ey, 2, '0'), '.', LPAD(MONTH(p_date), 2, '0'), '.', LPAD(DAY(p_date), 2, '0'));
END$$

-- 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）
DROP FUNCTION IF EXISTS dates_calc_eto_of_year$$
CREATE FUNCTION dates_calc_eto_of_year(p_year INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_i INT;
  IF p_year IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_year(p_year);
  SET v_i = _dx_fmod(CAST(p_year AS SIGNED) - 4, 60);
  RETURN CONCAT(SUBSTRING('甲乙丙丁戊己庚辛壬癸', v_i % 10 + 1, 1), SUBSTRING('子丑寅卯辰巳午未申酉戌亥', v_i % 12 + 1, 1));
END$$

-- 日の干支（60 日の周期。2000-01-01 は戊午）
DROP FUNCTION IF EXISTS dates_calc_eto_of_day$$
CREATE FUNCTION dates_calc_eto_of_day(p_date DATE) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_i INT;
  IF p_date IS NULL THEN RETURN NULL; END IF;
  SET v_i = (_dx_ord(p_date) + 1721425 + 49) % 60;
  RETURN CONCAT(SUBSTRING('甲乙丙丁戊己庚辛壬癸', v_i % 10 + 1, 1), SUBSTRING('子丑寅卯辰巳午未申酉戌亥', v_i % 12 + 1, 1));
END$$

-- 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）
DROP FUNCTION IF EXISTS dates_ages_school_grade$$
CREATE FUNCTION dates_ages_school_grade(p_birth DATE, p_on DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_entry INT;
  DECLARE v_sy INT;
  DECLARE v_g INT;
  IF p_birth IS NULL OR p_on IS NULL THEN RETURN NULL; END IF;
  IF _dx_ord(p_on) < _dx_ord(p_birth) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0007] 基準日が生年月日より前です';
  END IF;
  SET v_sy = IF(MONTH(p_on) >= 4, YEAR(p_on), YEAR(p_on) - 1);
  SET v_entry = IF(MONTH(p_birth) * 100 + DAY(p_birth) <= 401, YEAR(p_birth) + 6, YEAR(p_birth) + 7);
  SET v_g = v_sy - v_entry + 1;
  IF v_g < 1 THEN RETURN 0; END IF;
  RETURN IF(v_g > 12, 13, v_g);
END$$

DELIMITER ;

-- ==== 42_dates_text.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 日付の読み書きモジュール（dates_text: いろいろな書き方の日付・年月を読む／Excel の表示形式で書く／期間・年月を文字にする）
-- 手本は PostgreSQL 版（sql/postgres/src/）。エラーは SIGNAL SQLSTATE '45000'（RANGE / INVALID / PARSE。カレンダー定義の誤りは INVALID@場所）。
-- 引数の省略はできない（全引数を渡す）。一覧・表を返すものは JSON を返す関数と、_text（| と ; でつないだ文字列）の組。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部 ----
-- 依存: dates_calc（41_dates_calc.sql）が作る内部関数 _dx_* だけを使う。

-- 全角の記号・英数（U+FF01〜U+FF5E）を半角にする
DROP FUNCTION IF EXISTS _tx_norm$$
CREATE FUNCTION _tx_norm(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_full VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '！＂＃＄％＆＇（）＊＋，－．／０１２３４５６７８９：；＜＝＞？＠ＡＢＣＤＥＦＧＨＩＪＫＬＭＮＯＰＱＲＳＴＵＶＷＸＹＺ［＼］＾＿｀ａｂｃｄｅｆｇｈｉｊｋｌｍｎｏｐｑｒｓｔｕｖｗｘｙｚ｛｜｝～';
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_n INT;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_p INT;
  SET v_n = CHAR_LENGTH(p_s);
  WHILE v_i <= v_n DO
    SET v_c = SUBSTRING(p_s, v_i, 1);
    SET v_p = LOCATE(v_c, v_full);
    IF v_p > 0 THEN
      SET v_out = CONCAT(v_out, CHAR(32 + v_p USING utf8mb4));
    ELSE
      SET v_out = CONCAT(v_out, v_c);
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN v_out;
END$$

-- 空白（半角・タブ・改行・全角）
DROP FUNCTION IF EXISTS _tx_ws$$
CREATE FUNCTION _tx_ws() RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CONCAT(' ', CHAR(9 USING utf8mb4), CHAR(13 USING utf8mb4), CHAR(10 USING utf8mb4), '　');
END$$

DROP FUNCTION IF EXISTS _tx_strip$$
CREATE FUNCTION _tx_strip(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_ws VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a INT DEFAULT 1;
  DECLARE v_b INT;
  SET v_ws = _tx_ws();
  SET v_b = CHAR_LENGTH(p_s);
  WHILE v_a <= v_b AND LOCATE(SUBSTRING(p_s, v_a, 1), v_ws) > 0 DO SET v_a = v_a + 1; END WHILE;
  WHILE v_b >= v_a AND LOCATE(SUBSTRING(p_s, v_b, 1), v_ws) > 0 DO SET v_b = v_b - 1; END WHILE;
  RETURN SUBSTRING(p_s, v_a, v_b - v_a + 1);
END$$

-- 区切りで分けた k 番目（1 始まり。無ければ ''）。区切りは 1 文字
DROP FUNCTION IF EXISTS _tx_part$$
CREATE FUNCTION _tx_part(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_sep VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_k INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_k > CHAR_LENGTH(p_s) - CHAR_LENGTH(REPLACE(p_s, p_sep, '')) + 1 THEN RETURN ''; END IF;
  RETURN SUBSTRING_INDEX(SUBSTRING_INDEX(p_s, p_sep, p_k), p_sep, -1);
END$$

-- 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0
DROP FUNCTION IF EXISTS _tx_weekday_token$$
CREATE FUNCTION _tx_weekday_token(p_tok TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_low TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_n INT;
  SET v_n = CHAR_LENGTH(p_tok);
  SET v_low = LOWER(p_tok);
  IF v_n = 1 AND LOCATE(p_tok, '月火水木金土日') > 0 THEN
    RETURN LOCATE(p_tok, '月火水木金土日');
  END IF;
  IF v_n = 3 AND LOCATE(SUBSTRING(p_tok, 1, 1), '月火水木金土日') > 0 AND SUBSTRING(p_tok, 2) = '曜日' THEN
    RETURN LOCATE(SUBSTRING(p_tok, 1, 1), '月火水木金土日');
  END IF;
  WHILE v_i <= 7 DO
    IF v_low = ELT(v_i, 'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun')
       OR v_low = ELT(v_i, 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday') THEN
      RETURN v_i;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN 0;
END$$

-- 数字か漢数字の 1 文字か
DROP FUNCTION IF EXISTS _tx_is_numch$$
CREATE FUNCTION _tx_is_numch(p_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_c IS NULL OR p_c = '' THEN RETURN 0; END IF;
  RETURN (p_c >= '0' AND p_c <= '9') OR LOCATE(p_c, '〇一二三四五六七八九十百千') > 0;
END$$

-- 語と語の間の空白を取り除く。数字の途中（`20 26`）に空白があれば PARSE
DROP FUNCTION IF EXISTS _tx_squeeze$$
CREATE FUNCTION _tx_squeeze(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_ws VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_j INT;
  DECLARE v_n INT;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_b VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_ws = _tx_ws();
  SET v_n = CHAR_LENGTH(p_s);
  WHILE v_i <= v_n DO
    SET v_c = SUBSTRING(p_s, v_i, 1);
    IF LOCATE(v_c, v_ws) > 0 THEN
      IF v_i > 1 AND v_i < v_n THEN
        SET v_a = SUBSTRING(p_s, v_i - 1, 1);
        SET v_j = v_i + 1;
        WHILE v_j <= v_n AND LOCATE(SUBSTRING(p_s, v_j, 1), v_ws) > 0 DO SET v_j = v_j + 1; END WHILE;
        SET v_b = IF(v_j <= v_n, SUBSTRING(p_s, v_j, 1), '');
        IF _tx_is_numch(v_a) AND v_b <> '' AND _tx_is_numch(v_b) THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
        END IF;
      END IF;
    ELSE
      SET v_out = CONCAT(v_out, v_c);
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN v_out;
END$$

-- 漢数字の並びの値。戻りは '値|形'（形は p<文字数> か l<千があるか 0/1>）。読めなければ ''
DROP FUNCTION IF EXISTS _tx_kanji_value$$
CREATE FUNCTION _tx_kanji_value(p_tok TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_v BIGINT DEFAULT 0;
  DECLARE v_pos INT DEFAULT 1;
  DECLARE v_total BIGINT DEFAULT 0;
  DECLARE v_sen INT DEFAULT 0;
  DECLARE v_n INT;
  DECLARE v_k INT;
  DECLARE v_u VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_n = CHAR_LENGTH(p_tok);
  WHILE v_i <= v_n DO
    SET v_k = LOCATE(SUBSTRING(p_tok, v_i, 1), '〇一二三四五六七八九');
    IF v_k = 0 THEN SET v_v = -1; SET v_i = v_n + 1;
    ELSE SET v_v = LEAST(v_v * 10 + v_k - 1, 1000000); SET v_i = v_i + 1;
    END IF;
  END WHILE;
  IF v_v >= 0 AND v_n > 0 THEN RETURN CONCAT(v_v, '|p', v_n); END IF;
  SET v_i = 1;
  WHILE v_i <= 3 DO
    SET v_u = ELT(v_i, '千', '百', '十');
    IF v_pos + 1 <= v_n AND LOCATE(SUBSTRING(p_tok, v_pos, 1), '一二三四五六七八九') > 0 AND SUBSTRING(p_tok, v_pos + 1, 1) = v_u THEN
      SET v_total = v_total + (LOCATE(SUBSTRING(p_tok, v_pos, 1), '〇一二三四五六七八九') - 1) * ELT(v_i, 1000, 100, 10);
      SET v_pos = v_pos + 2;
      IF v_i = 1 THEN SET v_sen = 1; END IF;
    ELSEIF v_pos <= v_n AND SUBSTRING(p_tok, v_pos, 1) = v_u THEN
      SET v_total = v_total + ELT(v_i, 1000, 100, 10);
      SET v_pos = v_pos + 1;
      IF v_i = 1 THEN SET v_sen = 1; END IF;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  IF v_pos <= v_n AND LOCATE(SUBSTRING(p_tok, v_pos, 1), '一二三四五六七八九') > 0 THEN
    SET v_total = v_total + LOCATE(SUBSTRING(p_tok, v_pos, 1), '〇一二三四五六七八九') - 1;
    SET v_pos = v_pos + 1;
  END IF;
  IF v_pos <> v_n + 1 THEN RETURN ''; END IF;
  RETURN CONCAT(v_total, '|l', v_sen);
END$$

-- 位置 i（1 始まり）から数を読む。戻りは '種類|値|形|次の位置'（種類 a=半角数字 k=漢数字）。数でなければ ''。漢数字の文法違反は PARSE
DROP FUNCTION IF EXISTS _tx_read_num$$
CREATE FUNCTION _tx_read_num(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_i INT) RETURNS VARCHAR(60) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_j INT;
  DECLARE v_r VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_ds VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_n = CHAR_LENGTH(p_s);
  IF p_i > v_n THEN RETURN ''; END IF;
  SET v_c = SUBSTRING(p_s, p_i, 1);
  IF v_c >= '0' AND v_c <= '9' THEN
    SET v_j = p_i;
    WHILE v_j <= v_n AND SUBSTRING(p_s, v_j, 1) >= '0' AND SUBSTRING(p_s, v_j, 1) <= '9' DO SET v_j = v_j + 1; END WHILE;
    SET v_ds = SUBSTRING(p_s, p_i, v_j - p_i);
    RETURN CONCAT('a|', IF(CHAR_LENGTH(v_ds) <= 4, CAST(v_ds AS UNSIGNED), 0), '|', CHAR_LENGTH(v_ds), '|', v_j);
  END IF;
  IF LOCATE(v_c, '〇一二三四五六七八九十百千') > 0 THEN
    SET v_j = p_i;
    WHILE v_j <= v_n AND LOCATE(SUBSTRING(p_s, v_j, 1), '〇一二三四五六七八九十百千') > 0 DO SET v_j = v_j + 1; END WHILE;
    SET v_r = _tx_kanji_value(SUBSTRING(p_s, p_i, v_j - p_i));
    IF v_r = '' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
    END IF;
    RETURN CONCAT('k|', v_r, '|', v_j);
  END IF;
  RETURN '';
END$$

-- 日付（with_day = 1）か年月（0）を読んで、'YYYY-MM-DD' か 'YYYY-MM' にする
DROP FUNCTION IF EXISTS _tx_parse$$
CREATE FUNCTION _tx_parse(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_with_day INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_wd INT DEFAULT 0;
  DECLARE v_n INT;
  DECLARE v_i INT;
  DECLARE v_k INT;
  DECLARE v_era INT DEFAULT 0;
  DECLARE v_yv BIGINT;
  DECLARE v_mv BIGINT;
  DECLARE v_dv BIGINT DEFAULT 0;
  DECLARE v_ykind VARCHAR(2) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_gan INT DEFAULT 0;
  DECLARE v_marker INT;
  DECLARE v_sep VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_t VARCHAR(60) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_tk VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_tf VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_gy BIGINT;
  DECLARE v_ord BIGINT;
  DECLARE v_first BIGINT;
  DECLARE v_last BIGINT;
  DECLARE v_p INT;
  DECLARE v_wmin BIGINT DEFAULT 683735;
  DECLARE v_wmax BIGINT DEFAULT 766644;
  DECLARE v_start BIGINT;
  DECLARE v_end BIGINT;
  DECLARE v_sy INT;
  SET v_s = _tx_strip(_tx_norm(p_text));
  IF p_with_day = 1 THEN
    -- 末尾の曜日を取り除く
    IF RIGHT(v_s, 1) = ')' AND LOCATE('(', v_s) > 0 THEN
      SET v_p = CHAR_LENGTH(v_s) - LOCATE('(', REVERSE(v_s)) + 1;
      SET v_k = _tx_weekday_token(SUBSTRING(v_s, v_p + 1, CHAR_LENGTH(v_s) - v_p - 1));
      IF v_k > 0 THEN
        SET v_wd = v_k;
        SET v_s = _tx_strip(SUBSTRING(v_s, 1, v_p - 1));
      END IF;
    END IF;
    IF v_wd = 0 AND CHAR_LENGTH(v_s) >= 3 AND RIGHT(v_s, 2) = '曜日'
       AND LOCATE(SUBSTRING(v_s, CHAR_LENGTH(v_s) - 2, 1), '月火水木金土日') > 0 THEN
      SET v_wd = LOCATE(SUBSTRING(v_s, CHAR_LENGTH(v_s) - 2, 1), '月火水木金土日');
      SET v_s = _tx_strip(SUBSTRING(v_s, 1, CHAR_LENGTH(v_s) - 3));
    END IF;
  END IF;
  IF p_with_day = 1 AND v_s = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
  END IF;
  SET v_s = _tx_squeeze(v_s);
  IF p_with_day = 0 AND CHAR_LENGTH(v_s) > 1 AND RIGHT(v_s, 1) IN ('分', '度') THEN
    SET v_s = SUBSTRING(v_s, 1, CHAR_LENGTH(v_s) - 1);
  END IF;
  IF v_s = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
  END IF;
  SET v_n = CHAR_LENGTH(v_s);

  -- ---- 書き方を読む
  IF p_with_day = 1 AND v_n = 8 AND v_s REGEXP '^[0-9]+$' THEN
    SET v_yv = CAST(SUBSTRING(v_s, 1, 4) AS UNSIGNED); SET v_mv = CAST(SUBSTRING(v_s, 5, 2) AS UNSIGNED); SET v_dv = CAST(SUBSTRING(v_s, 7, 2) AS UNSIGNED);
  ELSEIF p_with_day = 0 AND v_n = 6 AND v_s REGEXP '^[0-9]+$' THEN
    SET v_yv = CAST(SUBSTRING(v_s, 1, 4) AS UNSIGNED); SET v_mv = CAST(SUBSTRING(v_s, 5, 2) AS UNSIGNED);
  ELSE
    SET v_k = 0;
    SET v_i = 1;
    WHILE v_i <= 5 DO
      IF LEFT(v_s, 2) = ELT(v_i, '明治', '大正', '昭和', '平成', '令和') THEN SET v_era = v_i; SET v_k = 2; SET v_i = 9; END IF;
      SET v_i = v_i + 1;
    END WHILE;
    IF v_era = 0 THEN
      SET v_i = 1;
      WHILE v_i <= 5 DO
        IF LEFT(v_s, 1) = SUBSTRING('明大昭平令', v_i, 1) THEN SET v_era = v_i; SET v_k = 1; SET v_i = 9; END IF;
        SET v_i = v_i + 1;
      END WHILE;
    END IF;
    IF v_era = 0 AND v_s REGEXP '^[A-Za-z]' THEN
      SET v_i = 1;
      WHILE v_i <= 5 DO
        IF UPPER(LEFT(v_s, 1)) = SUBSTRING('MTSHR', v_i, 1) THEN SET v_era = v_i; SET v_k = 1; SET v_i = 9; END IF;
        SET v_i = v_i + 1;
      END WHILE;
    END IF;
    SET v_i = v_k + 1;
    IF v_era > 0 THEN
      IF SUBSTRING(v_s, v_i, 1) = '元' THEN
        SET v_gan = 1; SET v_yv = 1; SET v_ykind = 'g'; SET v_i = v_i + 1;
      ELSE
        SET v_t = _tx_read_num(v_s, v_i);
        IF v_t = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        SET v_tk = _tx_part(v_t, '|', 1);
        IF v_tk = 'a' AND CAST(_tx_part(v_t, '|', 3) AS SIGNED) > 3 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        SET v_ykind = v_tk; SET v_yv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
      END IF;
    ELSE
      SET v_t = _tx_read_num(v_s, v_i);
      IF v_t = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
      SET v_tk = _tx_part(v_t, '|', 1);
      SET v_tf = _tx_part(v_t, '|', 3);
      -- 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り
      IF v_tk = 'a' THEN
        IF CAST(v_tf AS SIGNED) <> 4 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
      ELSEIF NOT (v_tf = 'p4' OR v_tf = 'l1') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
      END IF;
      SET v_ykind = v_tk; SET v_yv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
    END IF;
    IF v_i > v_n THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
    SET v_sep = SUBSTRING(v_s, v_i, 1);
    IF v_sep = '年' THEN
      SET v_marker = 1;
    ELSEIF v_sep IN ('.', '/', '-') AND v_gan = 0 AND v_ykind = 'a' THEN
      SET v_marker = 0;
    ELSE
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
    END IF;
    SET v_i = v_i + 1;
    SET v_t = _tx_read_num(v_s, v_i);
    IF v_t = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
    SET v_tk = _tx_part(v_t, '|', 1);
    IF (v_tk = 'a' AND CAST(_tx_part(v_t, '|', 3) AS SIGNED) > 2) OR (v_marker = 0 AND v_tk <> 'a') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
    END IF;
    SET v_mv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
    IF v_marker = 1 THEN
      IF SUBSTRING(v_s, v_i, 1) <> '月' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
      SET v_i = v_i + 1;
      IF p_with_day = 1 THEN
        SET v_t = _tx_read_num(v_s, v_i);
        IF v_t = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        IF _tx_part(v_t, '|', 1) = 'a' AND CAST(_tx_part(v_t, '|', 3) AS SIGNED) > 2 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        SET v_dv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
        IF SUBSTRING(v_s, v_i, 1) <> '日' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        SET v_i = v_i + 1;
      END IF;
    ELSEIF p_with_day = 1 THEN
      IF SUBSTRING(v_s, v_i, 1) <> v_sep THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
      SET v_t = _tx_read_num(v_s, v_i + 1);
      IF v_t = '' OR _tx_part(v_t, '|', 1) <> 'a' OR CAST(_tx_part(v_t, '|', 3) AS SIGNED) > 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
      END IF;
      SET v_dv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
    END IF;
    IF v_i <> v_n + 1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
  END IF;

  -- ---- 意味を確かめる
  IF v_era > 0 THEN
    SET v_sy = ELT(v_era, 1868, 1912, 1926, 1989, 2019);
    SET v_start = ELT(v_era, 681932, 698189, 703450, 726110, 737180);
    SET v_end = IF(v_era = 5, NULL, ELT(v_era, 698188, 703449, 726109, 737179, 0));
  END IF;
  IF p_with_day = 1 THEN
    IF v_era = 0 THEN
      IF v_mv < 1 OR v_mv > 12 OR v_dv < 1 OR v_dv > _dx_dim(v_yv, v_mv) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 不正な値です';
      END IF;
      IF v_yv < 1 OR v_yv > 9999 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0011] 日付が範囲外です'; END IF;
      SET v_ord = _dx_to_ord(v_yv, v_mv, v_dv);
    ELSE
      IF v_yv < 1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0005] 不正な値です'; END IF;
      SET v_gy = v_sy + v_yv - 1;
      IF v_mv < 1 OR v_mv > 12 OR v_dv < 1 OR v_dv > _dx_dim(v_gy, v_mv) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 不正な値です';
      END IF;
      SET v_ord = _dx_to_ord(v_gy, v_mv, v_dv);
      IF v_ord < v_wmin THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 日付が範囲外です'; END IF;
      IF v_ord < v_start OR (v_end IS NOT NULL AND v_ord > v_end) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0004] 不正な値です'; END IF;
      IF v_ord > v_wmax THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 日付が範囲外です'; END IF;
    END IF;
    IF v_wd > 0 AND (v_ord - 1) % 7 + 1 <> v_wd THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DTEXT-0002] 不正な値です'; END IF;
    RETURN CAST(_dx_dt(v_ord) AS CHAR);
  END IF;
  -- 年月
  IF v_mv < 1 OR v_mv > 12 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0003] 不正な値です'; END IF;
  IF v_era = 0 THEN
    IF v_yv < 1 OR v_yv > 9999 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0011] 日付が範囲外です'; END IF;
    RETURN _dx_fmt_ym(v_yv, v_mv);
  END IF;
  IF v_yv < 1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0005] 不正な値です'; END IF;
  SET v_gy = v_sy + v_yv - 1;
  SET v_first = _dx_to_ord(v_gy, v_mv, 1);
  SET v_last = _dx_to_ord(v_gy, v_mv, _dx_dim(v_gy, v_mv));
  IF v_last < v_wmin THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 日付が範囲外です'; END IF;
  IF v_last < v_start OR (v_end IS NOT NULL AND v_first > v_end) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0004] 不正な値です'; END IF;
  IF v_first > v_wmax THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 日付が範囲外です'; END IF;
  RETURN _dx_fmt_ym(v_gy, v_mv);
END$$

-- 元号の年（元年は「元」）
DROP FUNCTION IF EXISTS _tx_era_year$$
CREATE FUNCTION _tx_era_year(p_ey INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN IF(p_ey = 1, '元', CAST(p_ey AS CHAR));
END$$

-- ---- 公開 ----

-- 西暦・和暦・漢数字・曜日つきの日付を読む
DROP FUNCTION IF EXISTS dates_text_parse_date$$
CREATE FUNCTION dates_text_parse_date(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_text IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_tx_parse(p_text, 1) AS DATE);
END$$

-- Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く
DROP FUNCTION IF EXISTS dates_text_format_date$$
CREATE FUNCTION dates_text_format_date(p_date DATE, p_pattern TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_dd INT;
  DECLARE v_wd INT;
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_len INT;
  DECLARE v_j INT;
  DECLARE v_t VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_tok VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_e INT;
  DECLARE v_ey INT;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_k INT;
  IF p_date IS NULL OR p_pattern IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  SET v_y = YEAR(p_date); SET v_m = MONTH(p_date); SET v_dd = DAY(p_date);
  SET v_wd = _dx_wd(p_date);
  SET v_len = CHAR_LENGTH(p_pattern);
  WHILE v_i <= v_len DO
    SET v_c = SUBSTRING(p_pattern, v_i, 1);
    IF v_c = '"' THEN
      SET v_j = LOCATE('"', SUBSTRING(p_pattern, v_i + 1));
      IF v_j = 0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DTEXT-0003] 不正な値です'; END IF;
      SET v_out = CONCAT(v_out, SUBSTRING(p_pattern, v_i + 1, v_j - 1));
      SET v_i = v_i + v_j + 1;
    ELSE
      SET v_tok = NULL;
      SET v_k = 1;
      WHILE v_k <= 16 DO
        SET v_t = ELT(v_k, 'yyyy', 'dddd', 'aaaa', 'ddd', 'ggg', 'aaa', 'yy', 'mm', 'dd', 'gg', 'ee', 'm', 'd', 'g', 'e', 'E');
        IF SUBSTRING(p_pattern, v_i, CHAR_LENGTH(v_t)) = v_t THEN SET v_tok = v_t; SET v_k = 99; END IF;
        SET v_k = v_k + 1;
      END WHILE;
      IF v_tok IS NULL THEN
        SET v_out = CONCAT(v_out, v_c);
        SET v_i = v_i + 1;
      ELSE
        SET v_i = v_i + CHAR_LENGTH(v_tok);
        IF v_tok = 'yyyy' THEN SET v_out = CONCAT(v_out, LPAD(v_y, 4, '0'));
        ELSEIF v_tok = 'yy' THEN SET v_out = CONCAT(v_out, LPAD(v_y % 100, 2, '0'));
        ELSEIF v_tok = 'm' THEN SET v_out = CONCAT(v_out, v_m);
        ELSEIF v_tok = 'mm' THEN SET v_out = CONCAT(v_out, LPAD(v_m, 2, '0'));
        ELSEIF v_tok = 'd' THEN SET v_out = CONCAT(v_out, v_dd);
        ELSEIF v_tok = 'dd' THEN SET v_out = CONCAT(v_out, LPAD(v_dd, 2, '0'));
        ELSEIF v_tok = 'dddd' THEN SET v_out = CONCAT(v_out, ELT(v_wd, 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'));
        ELSEIF v_tok = 'ddd' THEN SET v_out = CONCAT(v_out, ELT(v_wd, 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'));
        ELSEIF v_tok = 'aaaa' THEN SET v_out = CONCAT(v_out, SUBSTRING('月火水木金土日', v_wd, 1), '曜日');
        ELSEIF v_tok = 'aaa' THEN SET v_out = CONCAT(v_out, SUBSTRING('月火水木金土日', v_wd, 1));
        ELSE
          SET v_e = _dx_era_idx(p_date);
          SET v_ey = v_y - ELT(v_e, 1868, 1912, 1926, 1989, 2019) + 1;
          IF v_tok = 'ggg' THEN SET v_out = CONCAT(v_out, ELT(v_e, '明治', '大正', '昭和', '平成', '令和'));
          ELSEIF v_tok = 'gg' THEN SET v_out = CONCAT(v_out, SUBSTRING('明大昭平令', v_e, 1));
          ELSEIF v_tok = 'g' THEN SET v_out = CONCAT(v_out, SUBSTRING('MTSHR', v_e, 1));
          ELSEIF v_tok = 'e' THEN SET v_out = CONCAT(v_out, v_ey);
          ELSEIF v_tok = 'ee' THEN SET v_out = CONCAT(v_out, LPAD(v_ey, 2, '0'));
          ELSE SET v_out = CONCAT(v_out, _tx_era_year(v_ey));
          END IF;
        END IF;
      END IF;
    END IF;
  END WHILE;
  RETURN v_out;
END$$

-- 期間を文字にする。from が後なら INVALID
DROP FUNCTION IF EXISTS dates_text_format_range$$
CREATE FUNCTION dates_text_format_range(p_from DATE, p_to DATE, p_style INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  DECLARE v_ay INT; DECLARE v_am INT; DECLARE v_ad INT;
  DECLARE v_by INT; DECLARE v_bm INT; DECLARE v_bd INT;
  DECLARE v_ea INT; DECLARE v_eb INT; DECLARE v_eya INT; DECLARE v_eyb INT;
  DECLARE v_left TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_right TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_from IS NULL OR p_to IS NULL OR p_style IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_from);
  SET v_x = _dx_ord(p_to);
  IF p_style NOT IN (0, 1, 2, 3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 不正な値です'; END IF;
  IF p_from > p_to THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0007] 不正な値です'; END IF;
  SET v_ay = YEAR(p_from); SET v_am = MONTH(p_from); SET v_ad = DAY(p_from);
  SET v_by = YEAR(p_to); SET v_bm = MONTH(p_to); SET v_bd = DAY(p_to);
  IF p_style IN (0, 1) THEN
    SET v_left = CONCAT(v_ay, '年', v_am, '月', v_ad, '日');
    IF p_style = 1 AND p_from = p_to THEN RETURN v_left; END IF;
    IF p_style = 0 OR v_ay <> v_by THEN
      SET v_right = CONCAT(v_by, '年', v_bm, '月', v_bd, '日');
    ELSEIF v_am <> v_bm THEN
      SET v_right = CONCAT(v_bm, '月', v_bd, '日');
    ELSE
      SET v_right = CONCAT(v_bd, '日');
    END IF;
    RETURN CONCAT(v_left, '〜', v_right);
  END IF;
  SET v_ea = _dx_era_idx(p_from); SET v_eb = _dx_era_idx(p_to);
  SET v_eya = v_ay - ELT(v_ea, 1868, 1912, 1926, 1989, 2019) + 1;
  SET v_eyb = v_by - ELT(v_eb, 1868, 1912, 1926, 1989, 2019) + 1;
  SET v_left = CONCAT(ELT(v_ea, '明治', '大正', '昭和', '平成', '令和'), _tx_era_year(v_eya), '年', v_am, '月', v_ad, '日');
  IF p_style = 3 AND p_from = p_to THEN RETURN v_left; END IF;
  IF p_style = 2 OR v_ea <> v_eb OR v_eya <> v_eyb THEN
    SET v_right = CONCAT(ELT(v_eb, '明治', '大正', '昭和', '平成', '令和'), _tx_era_year(v_eyb), '年', v_bm, '月', v_bd, '日');
  ELSEIF v_am <> v_bm THEN
    SET v_right = CONCAT(v_bm, '月', v_bd, '日');
  ELSE
    SET v_right = CONCAT(v_bd, '日');
  END IF;
  RETURN CONCAT(v_left, '〜', v_right);
END$$

-- 年月を読んで YYYY-MM にする
DROP FUNCTION IF EXISTS dates_text_parse_year_month$$
CREATE FUNCTION dates_text_parse_year_month(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_text IS NULL THEN RETURN NULL; END IF;
  RETURN _tx_parse(p_text, 0);
END$$

-- YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号）
DROP FUNCTION IF EXISTS dates_text_format_year_month$$
CREATE FUNCTION dates_text_format_year_month(p_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_style INT) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_p INT;
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_last DATE;
  DECLARE v_e INT;
  DECLARE v_ey INT;
  IF p_ym IS NULL OR p_style IS NULL THEN RETURN NULL; END IF;
  SET v_p = _dx_parse_ym(p_ym);
  SET v_y = v_p DIV 100;
  SET v_m = v_p % 100;
  IF p_style = 0 THEN RETURN CONCAT(v_y, '年', v_m, '月'); END IF;
  IF p_style NOT IN (1, 2, 3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 不正な値です'; END IF;
  SET v_last = _dx_mk(v_y, v_m, _dx_dim(v_y, v_m));
  SET v_e = _dx_era_idx(v_last);
  SET v_ey = v_y - ELT(v_e, 1868, 1912, 1926, 1989, 2019) + 1;
  IF p_style = 1 THEN RETURN CONCAT(ELT(v_e, '明治', '大正', '昭和', '平成', '令和'), _tx_era_year(v_ey), '年', v_m, '月'); END IF;
  IF p_style = 2 THEN RETURN CONCAT(SUBSTRING('MTSHR', v_e, 1), v_ey, '.', v_m); END IF;
  RETURN CONCAT(SUBSTRING('MTSHR', v_e, 1), LPAD(v_ey, 2, '0'), '.', LPAD(v_m, 2, '0'));
END$$

DELIMITER ;

-- ==== 43_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 会社のカレンダーモジュール（dates_calendar: 文字で書いた定義から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧）
-- 手本は PostgreSQL 版（sql/postgres/src/）。エラーは SIGNAL SQLSTATE '45000'（RANGE / INVALID / PARSE。カレンダー定義の誤りは INVALID@場所）。
-- 引数の省略はできない（全引数を渡す）。一覧・表を返すものは JSON を返す関数と、_text（| と ; でつないだ文字列）の組。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部 ----
-- 依存: dates_calc（41_dates_calc.sql）が作る内部関数 _dx_* と、祝日の表 calendar_holiday（10_tables_dates_calendar.sql・93_data_dates_calendar.sql）だけを使う。

-- 区切り（1 文字）で分けた k 番目（1 始まり。無ければ ''）
DROP FUNCTION IF EXISTS _cal_part$$
CREATE FUNCTION _cal_part(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_sep VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_k INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_k > CHAR_LENGTH(p_s) - CHAR_LENGTH(REPLACE(p_s, p_sep, '')) + 1 THEN RETURN ''; END IF;
  RETURN SUBSTRING_INDEX(SUBSTRING_INDEX(p_s, p_sep, p_k), p_sep, -1);
END$$

-- 祝日の名前（祝日の表を引く。祝日でなければ NULL。1955〜2099 年の外は RANGE）
DROP FUNCTION IF EXISTS _cal_holiday_name$$
CREATE FUNCTION _cal_holiday_name(p_d DATE) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF YEAR(p_d) < 1955 OR YEAR(p_d) > 2099 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけです';
  END IF;
  RETURN (SELECT h.hname FROM hikarikit.calendar_holiday h WHERE h.hday = p_d);
END$$

-- 昇順で重複のない固定幅のキーの並び（, 区切り）にキーを足す
DROP FUNCTION IF EXISTS _cal_keys_add$$
CREATE FUNCTION _cal_keys_add(p_lst TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_k VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_w INT;
  DECLARE v_n INT;
  DECLARE v_i INT;
  DECLARE v_c VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_lst = '' THEN RETURN p_k; END IF;
  SET v_w = CHAR_LENGTH(p_k) + 1;
  SET v_n = (CHAR_LENGTH(p_lst) + 1) DIV v_w;
  SET v_c = SUBSTRING(p_lst, (v_n - 1) * v_w + 1, v_w - 1);
  IF v_c < p_k THEN RETURN CONCAT(p_lst, ',', p_k); END IF;
  SET v_i = 0;
  WHILE v_i < v_n DO
    SET v_c = SUBSTRING(p_lst, v_i * v_w + 1, v_w - 1);
    IF v_c = p_k THEN RETURN p_lst; END IF;
    IF v_c > p_k THEN
      RETURN CONCAT(SUBSTRING(p_lst, 1, v_i * v_w), p_k, ',', SUBSTRING(p_lst, v_i * v_w + 1));
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN CONCAT(p_lst, ',', p_k);
END$$

-- 月日（MM-DD）を読んでキーの 4 文字（MMDD）にする。誤りは INVALID@loc
DROP FUNCTION IF EXISTS _cal_md$$
CREATE FUNCTION _cal_md(p_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_nm VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_idx INT) RETURNS VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_m INT;
  DECLARE v_d INT;
  IF CHAR_LENGTH(p_t) <> 5 OR p_t NOT REGEXP '^[0-9]{2}-[0-9]{2}$' THEN
    DO _dx_invalid_at('HK-CAL-0005', CONCAT(p_nm, ':', p_idx), NULL);
  END IF;
  SET v_m = CAST(SUBSTRING(p_t, 1, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_t, 4, 2) AS UNSIGNED);
  IF v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(2000, v_m) THEN
    DO _dx_invalid_at('HK-CAL-0005', CONCAT(p_nm, ':', p_idx), NULL);
  END IF;
  RETURN CONCAT(SUBSTRING(p_t, 1, 2), SUBSTRING(p_t, 4, 2));
END$$

-- YYYY-MM-DD を読んでキーの 8 文字にする。誤りは NULL
DROP FUNCTION IF EXISTS _cal_iso$$
CREATE FUNCTION _cal_iso(p_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_d INT;
  IF CHAR_LENGTH(p_t) <> 10 OR p_t NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN RETURN NULL; END IF;
  SET v_y = CAST(SUBSTRING(p_t, 1, 4) AS UNSIGNED);
  SET v_m = CAST(SUBSTRING(p_t, 6, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_t, 9, 2) AS UNSIGNED);
  IF v_y < 1 OR v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(v_y, v_m) THEN RETURN NULL; END IF;
  RETURN CONCAT(SUBSTRING(p_t, 1, 4), SUBSTRING(p_t, 6, 2), SUBSTRING(p_t, 9, 2));
END$$

-- 定義を読んで検査し、決まった形（base=…;weekly=…;nth=…;yearly=…;holiday=…;dates=…;work=…）の文字列にする
DROP FUNCTION IF EXISTS _cal_normalize$$
CREATE FUNCTION _cal_normalize(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_nseg INT;
  DECLARE v_si INT DEFAULT 0;
  DECLARE v_seg TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_nm TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_val TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_eq INT;
  DECLARE v_seen TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT ',';
  DECLARE v_nit INT;
  DECLARE v_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_i INT;
  DECLARE v_k TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_base VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT 'none';
  DECLARE v_hol VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT 'none';
  DECLARE v_weekly TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_nth TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_yearly TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_dates TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_work TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_w INT;
  DECLARE v_head TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_b TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_p INT;
  DECLARE v_ka VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_kb VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_key VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_sec TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_n INT;
  DECLARE v_pa TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_pb TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_s = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(p_text, ' ', ''), CHAR(9 USING utf8mb4), ''), CHAR(13 USING utf8mb4), ''), CHAR(10 USING utf8mb4), ''), '　', '');
  SET v_nseg = IF(v_s = '', 0, CHAR_LENGTH(v_s) - CHAR_LENGTH(REPLACE(v_s, ';', '')) + 1);
  seg_loop: WHILE v_si < v_nseg DO
    SET v_si = v_si + 1;
    SET v_seg = _cal_part(v_s, ';', v_si);
    IF v_seg = '' THEN ITERATE seg_loop; END IF;
    SET v_eq = LOCATE('=', v_seg);
    IF v_eq = 0 THEN SET v_nm = v_seg; SET v_val = ''; ELSE SET v_nm = SUBSTRING(v_seg, 1, v_eq - 1); SET v_val = SUBSTRING(v_seg, v_eq + 1); END IF;
    IF v_nm NOT IN ('base', 'weekly', 'nth', 'yearly', 'holiday', 'dates', 'work') THEN DO _dx_invalid_at('HK-CAL-0001', v_nm, NULL); END IF;
    IF LOCATE(CONCAT(',', v_nm, ','), v_seen) > 0 THEN DO _dx_invalid_at('HK-CAL-0001', v_nm, NULL); END IF;
    SET v_seen = CONCAT(v_seen, v_nm, ',');
    IF v_eq = 0 THEN DO _dx_invalid_at('HK-CAL-0002', v_nm, NULL); END IF;
    IF v_nm = 'base' THEN
      IF v_val NOT IN ('none', 'std', 'bank', 'gov') THEN DO _dx_invalid_at('HK-CAL-0003', v_nm, NULL); END IF;
      SET v_base = v_val;
    ELSEIF v_nm = 'holiday' THEN
      IF v_val NOT IN ('jp', 'none') THEN DO _dx_invalid_at('HK-CAL-0003', v_nm, NULL); END IF;
      SET v_hol = v_val;
    ELSE
      SET v_nit = IF(v_val = '', 0, CHAR_LENGTH(v_val) - CHAR_LENGTH(REPLACE(v_val, ',', '')) + 1);
      SET v_i = 0;
      IF v_nm = 'weekly' THEN
        WHILE v_i < v_nit DO
          SET v_i = v_i + 1;
          SET v_w = FIND_IN_SET(_cal_part(v_val, ',', v_i), 'mon,tue,wed,thu,fri,sat,sun');
          IF v_w = 0 THEN DO _dx_invalid_at('HK-CAL-0004', CONCAT('weekly:', v_i), NULL); END IF;
          SET v_weekly = _cal_keys_add(v_weekly, CAST(v_w AS CHAR));
        END WHILE;
      ELSEIF v_nm = 'nth' THEN
        WHILE v_i < v_nit DO
          SET v_i = v_i + 1;
          SET v_t = _cal_part(v_val, ',', v_i);
          SET v_w = FIND_IN_SET(RIGHT(v_t, 3), 'mon,tue,wed,thu,fri,sat,sun');
          SET v_head = IF(CHAR_LENGTH(v_t) >= 3, LEFT(v_t, CHAR_LENGTH(v_t) - 3), '');
          IF CHAR_LENGTH(v_t) < 3 OR v_w = 0 OR v_head NOT IN ('1', '2', '3', '4', '5', '-1', '-2', '-3', '-4', '-5') THEN
            DO _dx_invalid_at('HK-CAL-0004', CONCAT('nth:', v_i), NULL);
          END IF;
          SET v_nth = _cal_keys_add(v_nth, CONCAT(v_w, LPAD(CAST(v_head AS SIGNED) + 10, 2, '0')));
        END WHILE;
      ELSEIF v_nm = 'yearly' THEN
        WHILE v_i < v_nit DO
          SET v_i = v_i + 1;
          SET v_t = _cal_part(v_val, ',', v_i);
          SET v_p = LOCATE('..', v_t);
          IF v_t = '' THEN DO _dx_invalid_at('HK-CAL-0005', CONCAT('yearly:', v_i), NULL); END IF;
          IF v_p = 0 THEN
            SET v_ka = _cal_md(v_t, 'yearly', v_i);
            SET v_kb = v_ka;
          ELSE
            SET v_pa = LEFT(v_t, v_p - 1);
            SET v_pb = SUBSTRING(v_t, v_p + 2);
            IF LOCATE('..', v_pb) > 0 THEN DO _dx_invalid_at('HK-CAL-0005', CONCAT('yearly:', v_i), NULL); END IF;
            SET v_ka = _cal_md(v_pa, 'yearly', v_i);
            SET v_kb = _cal_md(v_pb, 'yearly', v_i);
          END IF;
          SET v_yearly = _cal_keys_add(v_yearly, CONCAT(v_ka, v_kb));
        END WHILE;
      ELSE
        WHILE v_i < v_nit DO
          SET v_i = v_i + 1;
          SET v_t = _cal_part(v_val, ',', v_i);
          SET v_p = LOCATE('..', v_t);
          IF v_t = '' THEN DO _dx_invalid_at('HK-CAL-0006', CONCAT(v_nm, ':', v_i), NULL); END IF;
          IF v_p = 0 THEN
            SET v_ka = _cal_iso(v_t);
            SET v_kb = v_ka;
          ELSE
            SET v_pa = LEFT(v_t, v_p - 1);
            SET v_pb = SUBSTRING(v_t, v_p + 2);
            IF LOCATE('..', v_pb) > 0 THEN DO _dx_invalid_at('HK-CAL-0006', CONCAT(v_nm, ':', v_i), NULL); END IF;
            SET v_ka = _cal_iso(v_pa);
            SET v_kb = _cal_iso(v_pb);
          END IF;
          IF v_ka IS NULL OR v_kb IS NULL OR v_ka > v_kb THEN DO _dx_invalid_at('HK-CAL-0006', CONCAT(v_nm, ':', v_i), NULL); END IF;
          IF v_nm = 'dates' THEN SET v_dates = _cal_keys_add(v_dates, CONCAT(v_ka, v_kb));
          ELSE SET v_work = _cal_keys_add(v_work, CONCAT(v_ka, v_kb));
          END IF;
        END WHILE;
      END IF;
    END IF;
  END WHILE;
  -- 決まった形
  IF LOCATE(',base,', v_seen) > 0 THEN SET v_out = CONCAT(v_out, ';base=', v_base); END IF;
  IF v_weekly <> '' THEN
    SET v_sec = '';
    SET v_n = (CHAR_LENGTH(v_weekly) + 1) DIV 2;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_sec = CONCAT(v_sec, IF(v_i > 0, ',', ''), ELT(CAST(SUBSTRING(v_weekly, v_i * 2 + 1, 1) AS UNSIGNED), 'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'));
      SET v_i = v_i + 1;
    END WHILE;
    SET v_out = CONCAT(v_out, ';weekly=', v_sec);
  END IF;
  IF v_nth <> '' THEN
    SET v_sec = '';
    SET v_n = (CHAR_LENGTH(v_nth) + 1) DIV 4;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_key = SUBSTRING(v_nth, v_i * 4 + 1, 3);
      SET v_sec = CONCAT(v_sec, IF(v_i > 0, ',', ''), CAST(SUBSTRING(v_key, 2, 2) AS SIGNED) - 10,
                         ELT(CAST(SUBSTRING(v_key, 1, 1) AS UNSIGNED), 'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'));
      SET v_i = v_i + 1;
    END WHILE;
    SET v_out = CONCAT(v_out, ';nth=', v_sec);
  END IF;
  IF v_yearly <> '' THEN
    SET v_sec = '';
    SET v_n = (CHAR_LENGTH(v_yearly) + 1) DIV 9;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_key = SUBSTRING(v_yearly, v_i * 9 + 1, 8);
      SET v_a = CONCAT(SUBSTRING(v_key, 1, 2), '-', SUBSTRING(v_key, 3, 2));
      SET v_b = CONCAT(SUBSTRING(v_key, 5, 2), '-', SUBSTRING(v_key, 7, 2));
      SET v_sec = CONCAT(v_sec, IF(v_i > 0, ',', ''), v_a, IF(v_a = v_b, '', CONCAT('..', v_b)));
      SET v_i = v_i + 1;
    END WHILE;
    SET v_out = CONCAT(v_out, ';yearly=', v_sec);
  END IF;
  IF LOCATE(',holiday,', v_seen) > 0 THEN SET v_out = CONCAT(v_out, ';holiday=', v_hol); END IF;
  SET v_i = 1;
  WHILE v_i <= 2 DO
    SET v_k = IF(v_i = 1, v_dates, v_work);
    IF v_k <> '' THEN
      SET v_sec = '';
      SET v_n = (CHAR_LENGTH(v_k) + 1) DIV 17;
      SET v_w = 0;
      WHILE v_w < v_n DO
        SET v_key = SUBSTRING(v_k, v_w * 17 + 1, 16);
        SET v_a = CONCAT(SUBSTRING(v_key, 1, 4), '-', SUBSTRING(v_key, 5, 2), '-', SUBSTRING(v_key, 7, 2));
        SET v_b = CONCAT(SUBSTRING(v_key, 9, 4), '-', SUBSTRING(v_key, 13, 2), '-', SUBSTRING(v_key, 15, 2));
        SET v_sec = CONCAT(v_sec, IF(v_w > 0, ',', ''), v_a, IF(v_a = v_b, '', CONCAT('..', v_b)));
        SET v_w = v_w + 1;
      END WHILE;
      SET v_out = CONCAT(v_out, ';', IF(v_i = 1, 'dates', 'work'), '=', v_sec);
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN SUBSTRING(v_out, 2);
END$$

-- 決まった形の定義から、名前の節の値を取り出す（無ければ NULL）
DROP FUNCTION IF EXISTS _cal_sec$$
CREATE FUNCTION _cal_sec(p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_nm VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_p INT;
  DECLARE v_r TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_p = LOCATE(CONCAT(';', p_nm, '='), CONCAT(';', p_nc));
  IF v_p = 0 THEN RETURN NULL; END IF;
  SET v_r = SUBSTRING(CONCAT(';', p_nc), v_p + CHAR_LENGTH(p_nm) + 2);
  SET v_p = LOCATE(';', v_r);
  RETURN IF(v_p = 0, v_r, SUBSTRING(v_r, 1, v_p - 1));
END$$

-- 日付（YYYY-MM-DD）が範囲（, 区切りの `日付` か `日付..日付`）の中か
DROP FUNCTION IF EXISTS _cal_in_ranges$$
CREATE FUNCTION _cal_in_ranges(p_ds VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rs TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_r TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_p INT;
  IF p_rs IS NULL OR p_rs = '' THEN RETURN 0; END IF;
  SET v_n = CHAR_LENGTH(p_rs) - CHAR_LENGTH(REPLACE(p_rs, ',', '')) + 1;
  WHILE v_i < v_n DO
    SET v_i = v_i + 1;
    SET v_r = _cal_part(p_rs, ',', v_i);
    SET v_p = LOCATE('..', v_r);
    IF v_p = 0 THEN
      IF p_ds = v_r THEN RETURN 1; END IF;
    ELSEIF p_ds >= SUBSTRING(v_r, 1, v_p - 1) AND p_ds <= SUBSTRING(v_r, v_p + 2) THEN
      RETURN 1;
    END IF;
  END WHILE;
  RETURN 0;
END$$

-- 休みの理由（営業日なら NULL）。nc は決まった形の定義
DROP FUNCTION IF EXISTS _cal_reason$$
CREATE FUNCTION _cal_reason(p_d DATE, p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_ds VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_dd INT;
  DECLARE v_w INT;
  DECLARE v_base VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_uses INT;
  DECLARE v_h VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_k INT;
  DECLARE v_back INT;
  DECLARE v_it TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_nn INT;
  DECLARE v_wn VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_md VARCHAR(5) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_p INT;
  DECLARE v_a VARCHAR(5) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_b VARCHAR(5) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_n INT;
  DECLARE v_i INT;
  DECLARE v_wc VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_ds = DATE_FORMAT(p_d, '%Y-%m-%d');
  SET v_y = YEAR(p_d); SET v_m = MONTH(p_d); SET v_dd = DAY(p_d);
  SET v_base = IFNULL(_cal_sec(p_nc, 'base'), 'none');
  IF _cal_in_ranges(v_ds, _cal_sec(p_nc, 'work')) THEN RETURN NULL; END IF;
  SET v_uses = v_base <> 'none' OR IFNULL(_cal_sec(p_nc, 'holiday'), 'none') = 'jp';
  IF v_uses AND (v_y < 1955 OR v_y > 2099) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0001] 日付が範囲外です';
  END IF;
  SET v_w = (_dx_ord(p_d) - 1) % 7 + 1;
  IF v_base <> 'none' THEN
    IF v_w = 6 THEN RETURN '土曜'; END IF;
    IF v_w = 7 THEN RETURN '日曜'; END IF;
  END IF;
  IF v_uses THEN
    SET v_h = _cal_holiday_name(p_d);
    IF v_h IS NOT NULL THEN RETURN v_h; END IF;
  END IF;
  IF v_base = 'bank' AND ((v_m = 12 AND v_dd = 31) OR (v_m = 1 AND v_dd <= 3)) THEN RETURN '年末年始'; END IF;
  IF v_base = 'gov' AND ((v_m = 12 AND v_dd >= 29) OR (v_m = 1 AND v_dd <= 3)) THEN RETURN '年末年始'; END IF;
  SET v_wc = ELT(v_w, 'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun');
  SET v_s = _cal_sec(p_nc, 'weekly');
  IF v_s IS NOT NULL AND LOCATE(CONCAT(',', v_wc, ','), CONCAT(',', v_s, ',')) > 0 THEN RETURN '毎週'; END IF;
  SET v_s = _cal_sec(p_nc, 'nth');
  IF v_s IS NOT NULL THEN
    SET v_k = (v_dd - 1) DIV 7 + 1;
    SET v_back = (_dx_dim(v_y, v_m) - v_dd) DIV 7 + 1;
    SET v_n = CHAR_LENGTH(v_s) - CHAR_LENGTH(REPLACE(v_s, ',', '')) + 1;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_i = v_i + 1;
      SET v_it = _cal_part(v_s, ',', v_i);
      SET v_nn = CAST(LEFT(v_it, CHAR_LENGTH(v_it) - 3) AS SIGNED);
      SET v_wn = RIGHT(v_it, 3);
      IF v_wn = v_wc AND (v_k = v_nn OR v_back = -v_nn) THEN
        IF v_nn > 0 THEN RETURN CONCAT('第', v_nn, SUBSTRING('月火水木金土日', v_w, 1), '曜'); END IF;
        IF v_nn = -1 THEN RETURN CONCAT('最終', SUBSTRING('月火水木金土日', v_w, 1), '曜'); END IF;
        RETURN CONCAT('後ろから第', -v_nn, SUBSTRING('月火水木金土日', v_w, 1), '曜');
      END IF;
    END WHILE;
  END IF;
  SET v_s = _cal_sec(p_nc, 'yearly');
  IF v_s IS NOT NULL THEN
    SET v_md = DATE_FORMAT(p_d, '%m-%d');
    SET v_n = CHAR_LENGTH(v_s) - CHAR_LENGTH(REPLACE(v_s, ',', '')) + 1;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_i = v_i + 1;
      SET v_it = _cal_part(v_s, ',', v_i);
      SET v_p = LOCATE('..', v_it);
      SET v_a = IF(v_p = 0, v_it, SUBSTRING(v_it, 1, v_p - 1));
      SET v_b = IF(v_p = 0, v_it, SUBSTRING(v_it, v_p + 2));
      IF (v_a <= v_b AND v_md >= v_a AND v_md <= v_b) OR (v_a > v_b AND (v_md >= v_a OR v_md <= v_b)) THEN
        RETURN '毎年';
      END IF;
    END WHILE;
  END IF;
  IF _cal_in_ranges(v_ds, _cal_sec(p_nc, 'dates')) THEN RETURN '指定日'; END IF;
  RETURN NULL;
END$$

-- 通日 c の次（direction=1）か前（-1）の営業日の通日。3,700 日探して無ければ RANGE
DROP FUNCTION IF EXISTS _cal_step_o$$
CREATE FUNCTION _cal_step_o(p_c INT, p_direction INT, p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_c INT;
  DECLARE v_i INT DEFAULT 0;
  SET v_c = p_c;
  WHILE v_i < 3700 DO
    SET v_i = v_i + 1;
    SET v_c = v_c + p_direction;
    IF v_c < 1 OR v_c > 3652059 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
    END IF;
    IF _cal_reason(FROM_DAYS(v_c + 365), p_nc) IS NULL THEN RETURN v_c; END IF;
  END WHILE;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-CAL-0010] 日付が範囲外です';
  RETURN NULL;
END$$

DROP FUNCTION IF EXISTS _cal_step$$
CREATE FUNCTION _cal_step(p_d DATE, p_direction INT, p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN FROM_DAYS(_cal_step_o(_dx_ord(p_d), p_direction, p_nc) + 365);
END$$

-- 月の n 番目の営業日（k 負なら後ろから）。無ければ INVALID
DROP FUNCTION IF EXISTS _cal_nth_bd$$
CREATE FUNCTION _cal_nth_bd(p_y INT, p_m INT, p_k INT, p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_first INT;
  DECLARE v_dm INT;
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_c INT DEFAULT 0;
  DECLARE v_d DATE;
  IF p_k = 0 THEN DO _dx_invalid_at('HK-DATE-0010', NULL, NULL); END IF;
  DO _dx_need_month(p_m);
  DO _dx_need_year(p_y);
  SET v_first = _dx_to_ord(p_y, p_m, 1);
  SET v_dm = _dx_dim(p_y, p_m);
  WHILE v_i < v_dm DO
    SET v_d = FROM_DAYS(IF(p_k > 0, v_first + v_i, v_first + (v_dm - 1 - v_i)) + 365);
    IF _cal_reason(v_d, p_nc) IS NULL THEN
      SET v_c = v_c + 1;
      IF v_c = ABS(p_k) THEN RETURN v_d; END IF;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  DO _dx_invalid_at('HK-DATE-0012', NULL, NULL);
  RETURN NULL;
END$$

DROP FUNCTION IF EXISTS _cal_hm$$
CREATE FUNCTION _cal_hm(p_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_allow24 INT, p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_h INT;
  DECLARE v_mi INT;
  IF CHAR_LENGTH(p_t) <> 5 OR p_t NOT REGEXP '^[0-9]{2}:[0-9]{2}$' THEN DO _dx_invalid_at(p_code, NULL, NULL); END IF;
  SET v_h = CAST(SUBSTRING(p_t, 1, 2) AS UNSIGNED);
  SET v_mi = CAST(SUBSTRING(p_t, 4, 2) AS UNSIGNED);
  IF v_mi > 59 OR v_h > 24 OR (v_h = 24 AND (v_mi <> 0 OR NOT p_allow24)) THEN DO _dx_invalid_at(p_code, NULL, NULL); END IF;
  RETURN v_h * 60 + v_mi;
END$$

-- 営業時間の定義 `09:00-12:00,13:00-18:00` → '開始分-終了分,…'。誤りは INVALID
DROP FUNCTION IF EXISTS _cal_hours$$
CREATE FUNCTION _cal_hours(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_part TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a INT;
  DECLARE v_b INT;
  DECLARE v_last INT DEFAULT -1;
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_n INT;
  DECLARE v_i INT DEFAULT 0;
  IF p_text = '' THEN DO _dx_invalid_at('HK-CAL-0007', NULL, NULL); END IF;
  SET v_n = CHAR_LENGTH(p_text) - CHAR_LENGTH(REPLACE(p_text, ',', '')) + 1;
  WHILE v_i < v_n DO
    SET v_i = v_i + 1;
    SET v_part = _cal_part(p_text, ',', v_i);
    IF CHAR_LENGTH(v_part) <> 11 OR SUBSTRING(v_part, 6, 1) <> '-' THEN DO _dx_invalid_at('HK-CAL-0007', NULL, NULL); END IF;
    SET v_a = _cal_hm(SUBSTRING(v_part, 1, 5), 0, 'HK-CAL-0007');
    SET v_b = _cal_hm(SUBSTRING(v_part, 7, 5), 1, 'HK-CAL-0007');
    IF v_a >= v_b OR (v_last >= 0 AND v_a < v_last) THEN DO _dx_invalid_at('HK-CAL-0007', NULL, NULL); END IF;
    SET v_last = v_b;
    SET v_out = CONCAT(v_out, IF(v_out = '', '', ','), v_a, '-', v_b);
  END WHILE;
  RETURN v_out;
END$$

-- 日時 `YYYY-MM-DD HH:MM` を読む。戻りは 通日 * 10000 + 0 時からの分（形の誤りは INVALID）
DROP FUNCTION IF EXISTS _cal_dt$$
CREATE FUNCTION _cal_dt(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_iso VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF CHAR_LENGTH(p_s) <> 16 OR SUBSTRING(p_s, 11, 1) <> ' ' THEN DO _dx_invalid_at('HK-CAL-0008', NULL, NULL); END IF;
  SET v_iso = _cal_iso(SUBSTRING(p_s, 1, 10));
  IF v_iso IS NULL THEN
    -- 形の誤りと、存在しない日付で番号が分かれる（手本の parse_iso と同じ）
    IF SUBSTRING(p_s, 1, 10) NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN DO _dx_invalid('HK-CALC-0001', NULL); END IF;
    DO _dx_invalid('HK-COM-0002', NULL);
  END IF;
  RETURN _dx_to_ord(CAST(SUBSTRING(v_iso, 1, 4) AS UNSIGNED), CAST(SUBSTRING(v_iso, 5, 2) AS UNSIGNED), CAST(SUBSTRING(v_iso, 7, 2) AS UNSIGNED)) * 10000
         + _cal_hm(SUBSTRING(p_s, 12, 5), 0, 'HK-CAL-0008');
END$$

-- ---- 公開 ----

-- 定義を検査して決まった形に並べ直す。誤りは INVALID@場所
DROP FUNCTION IF EXISTS dates_calendar_normalize$$
CREATE FUNCTION dates_calendar_normalize(p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN _cal_normalize(p_calendar);
END$$

DROP FUNCTION IF EXISTS dates_calendar_is_business_day$$
CREATE FUNCTION dates_calendar_is_business_day(p_date DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  SET v_x = _dx_ord(p_date);
  RETURN _cal_reason(p_date, v_nc) IS NULL;
END$$

-- 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら NULL
DROP FUNCTION IF EXISTS dates_calendar_closed_reason$$
CREATE FUNCTION dates_calendar_closed_reason(p_date DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  SET v_x = _dx_ord(p_date);
  RETURN _cal_reason(p_date, v_nc);
END$$

DROP FUNCTION IF EXISTS dates_calendar_next_business_day$$
CREATE FUNCTION dates_calendar_next_business_day(p_date DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_date IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  RETURN _cal_step(p_date, 1, v_nc);
END$$

DROP FUNCTION IF EXISTS dates_calendar_prev_business_day$$
CREATE FUNCTION dates_calendar_prev_business_day(p_date DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_date IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  RETURN _cal_step(p_date, -1, v_nc);
END$$

-- n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）
DROP FUNCTION IF EXISTS dates_calendar_add_business_days$$
CREATE FUNCTION dates_calendar_add_business_days(p_date DATE, p_n INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_c INT;
  DECLARE v_i BIGINT DEFAULT 0;
  DECLARE v_cnt BIGINT;
  IF p_date IS NULL OR p_n IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  SET v_c = _dx_ord(p_date);
  SET v_cnt = ABS(CAST(p_n AS SIGNED));
  WHILE v_i < v_cnt DO
    SET v_c = _cal_step_o(v_c, IF(p_n >= 0, 1, -1), v_nc);
    SET v_i = v_i + 1;
  END WHILE;
  RETURN FROM_DAYS(v_c + 365);
END$$

-- 寄せ方 mode: 0 寄せない・1 翌営業日・2 前営業日・3 翌（月をまたぐなら前）・4 前（月をまたぐなら翌）
DROP FUNCTION IF EXISTS dates_calendar_adjust$$
CREATE FUNCTION dates_calendar_adjust(p_date DATE, p_mode INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_f DATE;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_mode IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  IF p_mode NOT IN (0, 1, 2, 3, 4) THEN DO _dx_invalid_at('HK-COM-0001', NULL, NULL); END IF;
  SET v_nc = _cal_normalize(p_calendar);
  IF p_mode = 0 OR _cal_reason(p_date, v_nc) IS NULL THEN RETURN p_date; END IF;
  IF p_mode = 1 THEN RETURN _cal_step(p_date, 1, v_nc); END IF;
  IF p_mode = 2 THEN RETURN _cal_step(p_date, -1, v_nc); END IF;
  IF p_mode = 3 THEN
    SET v_f = _cal_step(p_date, 1, v_nc);
    IF YEAR(v_f) = YEAR(p_date) AND MONTH(v_f) = MONTH(p_date) THEN RETURN v_f; END IF;
    RETURN _cal_step(p_date, -1, v_nc);
  END IF;
  SET v_f = _cal_step(p_date, -1, v_nc);
  IF YEAR(v_f) = YEAR(p_date) AND MONTH(v_f) = MONTH(p_date) THEN RETURN v_f; END IF;
  RETURN _cal_step(p_date, 1, v_nc);
END$$

-- 両端を含む営業日数。from が後なら負
DROP FUNCTION IF EXISTS dates_calendar_count_business_days$$
CREATE FUNCTION dates_calendar_count_business_days(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a INT;
  DECLARE v_b INT;
  DECLARE v_sign INT DEFAULT 1;
  DECLARE v_c INT;
  DECLARE v_k INT DEFAULT 0;
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_a = _dx_ord(p_from);
  SET v_b = _dx_ord(p_to);
  SET v_nc = _cal_normalize(p_calendar);
  IF v_a > v_b THEN SET v_c = v_a; SET v_a = v_b; SET v_b = v_c; SET v_sign = -1; END IF;
  SET v_c = v_a;
  WHILE v_c <= v_b DO
    IF _cal_reason(FROM_DAYS(v_c + 365), v_nc) IS NULL THEN SET v_k = v_k + 1; END IF;
    SET v_c = v_c + 1;
  END WHILE;
  RETURN v_k * v_sign;
END$$

-- 営業日の一覧・休みの日と理由の表（p_closed=0 営業日 / 1 休みの日）。p_json=1 なら JSON、0 なら 文字列
DROP FUNCTION IF EXISTS _cal_list$$
CREATE FUNCTION _cal_list(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_closed INT, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a INT;
  DECLARE v_b INT;
  DECLARE v_c INT;
  DECLARE v_k INT DEFAULT 0;
  DECLARE v_r VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_d VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_out LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_item TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_a = _dx_ord(p_from);
  SET v_b = _dx_ord(p_to);
  SET v_nc = _cal_normalize(p_calendar);
  SET v_c = v_a;
  WHILE v_c <= v_b DO
    SET v_d = CAST(FROM_DAYS(v_c + 365) AS CHAR);
    SET v_r = _cal_reason(FROM_DAYS(v_c + 365), v_nc);
    IF (p_closed = 0 AND v_r IS NULL) OR (p_closed = 1 AND v_r IS NOT NULL) THEN
      SET v_k = v_k + 1;
      IF v_k > 3700 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-CALC-0009] 日付が範囲外です';
      END IF;
      IF p_closed = 0 THEN
        SET v_item = IF(p_json = 1, CONCAT('"', v_d, '"'), v_d);
      ELSE
        SET v_item = IF(p_json = 1, CONCAT('{"day":"', v_d, '","reason":"', v_r, '"}'), CONCAT(v_d, '|', v_r));
      END IF;
      SET v_out = CONCAT(v_out, IF(v_k > 1, IF(p_json = 1, ',', ';'), ''), v_item);
    END IF;
    SET v_c = v_c + 1;
  END WHILE;
  IF p_closed = 0 AND p_json = 0 THEN SET v_out = REPLACE(v_out, ';', '|'); END IF;
  RETURN IF(p_json = 1, CONCAT('[', v_out, ']'), v_out);
END$$

DROP FUNCTION IF EXISTS dates_calendar_list_business_days$$
CREATE FUNCTION dates_calendar_list_business_days(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_cal_list(p_from, p_to, p_calendar, 0, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calendar_list_business_days_text$$
CREATE FUNCTION dates_calendar_list_business_days_text(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN _cal_list(p_from, p_to, p_calendar, 0, 0);
END$$

-- 休みの日と理由の表
DROP FUNCTION IF EXISTS dates_calendar_list_closed_days$$
CREATE FUNCTION dates_calendar_list_closed_days(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_cal_list(p_from, p_to, p_calendar, 1, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calendar_list_closed_days_text$$
CREATE FUNCTION dates_calendar_list_closed_days_text(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN _cal_list(p_from, p_to, p_calendar, 1, 0);
END$$

DROP FUNCTION IF EXISTS dates_calendar_business_days_in_month$$
CREATE FUNCTION dates_calendar_business_days_in_month(p_year INT, p_month INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_first INT;
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_dm INT;
  DECLARE v_k INT DEFAULT 0;
  IF p_year IS NULL OR p_month IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  DO _dx_need_month(p_month);
  DO _dx_need_year(p_year);
  SET v_first = _dx_to_ord(p_year, p_month, 1);
  SET v_dm = _dx_dim(p_year, p_month);
  WHILE v_i < v_dm DO
    IF _cal_reason(FROM_DAYS(v_first + v_i + 365), v_nc) IS NULL THEN SET v_k = v_k + 1; END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN v_k;
END$$

-- 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID
DROP FUNCTION IF EXISTS dates_calendar_nth_business_day$$
CREATE FUNCTION dates_calendar_nth_business_day(p_year INT, p_month INT, p_n INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_year IS NULL OR p_month IS NULL OR p_n IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  RETURN _cal_nth_bd(p_year, p_month, p_n, v_nc);
END$$

DROP FUNCTION IF EXISTS dates_calendar_last_business_day$$
CREATE FUNCTION dates_calendar_last_business_day(p_year INT, p_month INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_year IS NULL OR p_month IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  RETURN _cal_nth_bd(p_year, p_month, -1, v_nc);
END$$

-- 営業時間だけを数えて minutes 分後の日時（YYYY-MM-DD HH:MM）。hours は 09:00-12:00,13:00-18:00 の形
DROP FUNCTION IF EXISTS dates_calendar_add_business_minutes$$
CREATE FUNCTION dates_calendar_add_business_minutes(p_datetime TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_minutes INT, p_hours TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_dt BIGINT;
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_ph TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_np INT;
  DECLARE v_pi INT;
  DECLARE v_pr VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_day INT;
  DECLARE v_t INT;
  DECLARE v_rem BIGINT;
  DECLARE v_s INT;
  DECLARE v_e INT;
  DECLARE v_st INT;
  DECLARE v_mm INT;
  IF p_datetime IS NULL OR p_minutes IS NULL OR p_hours IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_dt = _cal_dt(p_datetime);
  IF p_minutes < 0 THEN DO _dx_invalid_at('HK-CAL-0009', NULL, NULL); END IF;
  SET v_ph = _cal_hours(p_hours);
  SET v_nc = _cal_normalize(p_calendar);
  SET v_np = CHAR_LENGTH(v_ph) - CHAR_LENGTH(REPLACE(v_ph, ',', '')) + 1;
  SET v_day = v_dt DIV 10000;
  SET v_t = v_dt % 10000;
  SET v_rem = p_minutes;
  IF _cal_reason(FROM_DAYS(v_day + 365), v_nc) IS NOT NULL THEN
    SET v_day = _cal_step_o(v_day, 1, v_nc);
    SET v_t = 0;
  END IF;
  main: LOOP
    SET v_pi = 0;
    WHILE v_pi < v_np DO
      SET v_pi = v_pi + 1;
      SET v_pr = _cal_part(v_ph, ',', v_pi);
      SET v_s = CAST(SUBSTRING_INDEX(v_pr, '-', 1) AS SIGNED);
      SET v_e = CAST(SUBSTRING_INDEX(v_pr, '-', -1) AS SIGNED);
      IF v_e > v_t THEN
        SET v_st = GREATEST(v_s, v_t);
        IF v_rem <= v_e - v_st THEN
          SET v_mm = v_st + v_rem;
          IF v_mm >= 1440 THEN
            SET v_day = v_day + 1;
            SET v_mm = v_mm - 1440;
            IF v_day > 3652059 THEN
              SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
            END IF;
          END IF;
          RETURN CONCAT(CAST(FROM_DAYS(v_day + 365) AS CHAR), ' ', LPAD(v_mm DIV 60, 2, '0'), ':', LPAD(v_mm % 60, 2, '0'));
        END IF;
        SET v_rem = v_rem - (v_e - v_st);
      END IF;
    END WHILE;
    SET v_day = _cal_step_o(v_day, 1, v_nc);
    SET v_t = 0;
  END LOOP;
END$$

-- 2 つの日時の間の営業時間（分）。from が後なら負
DROP FUNCTION IF EXISTS dates_calendar_business_minutes_between$$
CREATE FUNCTION dates_calendar_business_minutes_between(p_from TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_hours TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_fa BIGINT;
  DECLARE v_fb BIGINT;
  DECLARE v_ph TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_np INT;
  DECLARE v_pi INT;
  DECLARE v_pr VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a BIGINT;
  DECLARE v_b BIGINT;
  DECLARE v_sign INT DEFAULT 1;
  DECLARE v_n BIGINT;
  DECLARE v_lo INT;
  DECLARE v_hi INT;
  DECLARE v_total INT DEFAULT 0;
  IF p_from IS NULL OR p_to IS NULL OR p_hours IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_fa = _cal_dt(p_from);
  SET v_fb = _cal_dt(p_to);
  SET v_ph = _cal_hours(p_hours);
  SET v_nc = _cal_normalize(p_calendar);
  SET v_np = CHAR_LENGTH(v_ph) - CHAR_LENGTH(REPLACE(v_ph, ',', '')) + 1;
  IF v_fa > v_fb THEN SET v_a = v_fb; SET v_b = v_fa; SET v_sign = -1; ELSE SET v_a = v_fa; SET v_b = v_fb; END IF;
  SET v_n = v_a DIV 10000;
  WHILE v_n <= v_b DIV 10000 DO
    IF _cal_reason(FROM_DAYS(v_n + 365), v_nc) IS NULL THEN
      SET v_lo = IF(v_n = v_a DIV 10000, v_a % 10000, 0);
      SET v_hi = IF(v_n = v_b DIV 10000, v_b % 10000, 1440);
      SET v_pi = 0;
      WHILE v_pi < v_np DO
        SET v_pi = v_pi + 1;
        SET v_pr = _cal_part(v_ph, ',', v_pi);
        SET v_total = v_total + GREATEST(0, LEAST(CAST(SUBSTRING_INDEX(v_pr, '-', -1) AS SIGNED), v_hi) - GREATEST(CAST(SUBSTRING_INDEX(v_pr, '-', 1) AS SIGNED), v_lo));
      END WHILE;
    END IF;
    SET v_n = v_n + 1;
  END WHILE;
  RETURN v_total * v_sign;
END$$

-- ---- 祝日の一覧 ----

-- 祝日の表の from〜to の行（日付|名前）。p_json=1 なら JSON、0 なら 文字列
DROP FUNCTION IF EXISTS _cal_hol_rows$$
CREATE FUNCTION _cal_hol_rows(p_from DATE, p_to DATE, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_done INT DEFAULT 0;
  DECLARE v_d DATE;
  DECLARE v_nm VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_k INT DEFAULT 0;
  DECLARE v_out LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE cur CURSOR FOR SELECT h.hday, h.hname FROM hikarikit.calendar_holiday h WHERE h.hday BETWEEN p_from AND p_to ORDER BY h.hday;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
  OPEN cur;
  rd: LOOP
    FETCH cur INTO v_d, v_nm;
    IF v_done = 1 THEN LEAVE rd; END IF;
    SET v_k = v_k + 1;
    SET v_out = CONCAT(v_out, IF(v_k > 1, IF(p_json = 1, ',', ';'), ''),
                       IF(p_json = 1, CONCAT('{"day":"', CAST(v_d AS CHAR), '","name":"', v_nm, '"}'), CONCAT(CAST(v_d AS CHAR), '|', v_nm)));
  END LOOP;
  CLOSE cur;
  RETURN IF(p_json = 1, CONCAT('[', v_out, ']'), v_out);
END$$

DROP FUNCTION IF EXISTS dates_holidays_list_year$$
CREATE FUNCTION dates_holidays_list_year(p_year INT) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_year IS NULL THEN RETURN NULL; END IF;
  IF p_year < 1955 OR p_year > 2099 THEN DO _dx_range('HK-DATE-0001', NULL); END IF;
  RETURN CAST(_cal_hol_rows(_dx_mk(p_year, 1, 1), _dx_mk(p_year, 12, 31), 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_holidays_list_year_text$$
CREATE FUNCTION dates_holidays_list_year_text(p_year INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_year IS NULL THEN RETURN NULL; END IF;
  IF p_year < 1955 OR p_year > 2099 THEN DO _dx_range('HK-DATE-0001', NULL); END IF;
  RETURN _cal_hol_rows(_dx_mk(p_year, 1, 1), _dx_mk(p_year, 12, 31), 0);
END$$

-- 祝日の一覧（from〜to）の検査。年が 1955〜2099 の外・3,700 個を超える場合は RANGE
DROP FUNCTION IF EXISTS _cal_hol_check$$
CREATE FUNCTION _cal_hol_check(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  SET v_x = _dx_ord(p_from);
  SET v_x = _dx_ord(p_to);
  IF YEAR(p_from) < 1955 OR YEAR(p_from) > 2099 OR YEAR(p_to) < 1955 OR YEAR(p_to) > 2099 THEN
    DO _dx_range('HK-DATE-0001', NULL);
  END IF;
  IF (SELECT COUNT(*) FROM hikarikit.calendar_holiday h WHERE h.hday BETWEEN p_from AND p_to) > 3700 THEN
    DO _dx_range('HK-CALC-0009', NULL);
  END IF;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS dates_holidays_list_range$$
CREATE FUNCTION dates_holidays_list_range(p_from DATE, p_to DATE) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  SET v_x = _cal_hol_check(p_from, p_to);
  RETURN CAST(_cal_hol_rows(p_from, p_to, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_holidays_list_range_text$$
CREATE FUNCTION dates_holidays_list_range_text(p_from DATE, p_to DATE) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  SET v_x = _cal_hol_check(p_from, p_to);
  RETURN _cal_hol_rows(p_from, p_to, 0);
END$$

-- その日より後の最初の祝日（1 行）。2099 年を超えるなら RANGE
DROP FUNCTION IF EXISTS _cal_next_holiday$$
CREATE FUNCTION _cal_next_holiday(p_d DATE, p_json INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  DECLARE v_h DATE;
  DECLARE v_nm VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_x = _dx_ord(p_d);
  IF YEAR(p_d) < 1955 OR YEAR(p_d) > 2099 THEN DO _dx_range('HK-DATE-0001', NULL); END IF;
  SET v_h = (SELECT MIN(h.hday) FROM hikarikit.calendar_holiday h WHERE h.hday > p_d);
  IF v_h IS NULL THEN DO _dx_range('HK-DATE-0001', NULL); END IF;
  SET v_nm = (SELECT h.hname FROM hikarikit.calendar_holiday h WHERE h.hday = v_h);
  IF p_json = 1 THEN
    RETURN CONCAT('[{"day":"', CAST(v_h AS CHAR), '","name":"', v_nm, '"}]');
  END IF;
  RETURN CONCAT(CAST(v_h AS CHAR), '|', v_nm);
END$$

DROP FUNCTION IF EXISTS dates_holidays_next_holiday$$
CREATE FUNCTION dates_holidays_next_holiday(p_date DATE) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_cal_next_holiday(p_date, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_holidays_next_holiday_text$$
CREATE FUNCTION dates_holidays_next_holiday_text(p_date DATE) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN _cal_next_holiday(p_date, 0);
END$$

DELIMITER ;

-- ==== 93_data_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（MySQL）: 祝日の表（1955〜2099 年。dates_calendar 用）
-- tools/sql/gen_dates_ext.py で生成。手で編集しない。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;

DELETE FROM hikarikit.calendar_holiday;
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('1955-01-01', '元日'),
  ('1955-01-15', '成人の日'),
  ('1955-03-21', '春分の日'),
  ('1955-04-29', '天皇誕生日'),
  ('1955-05-03', '憲法記念日'),
  ('1955-05-05', 'こどもの日'),
  ('1955-09-24', '秋分の日'),
  ('1955-11-03', '文化の日'),
  ('1955-11-23', '勤労感謝の日'),
  ('1956-01-01', '元日'),
  ('1956-01-15', '成人の日'),
  ('1956-03-21', '春分の日'),
  ('1956-04-29', '天皇誕生日'),
  ('1956-05-03', '憲法記念日'),
  ('1956-05-05', 'こどもの日'),
  ('1956-09-23', '秋分の日'),
  ('1956-11-03', '文化の日'),
  ('1956-11-23', '勤労感謝の日'),
  ('1957-01-01', '元日'),
  ('1957-01-15', '成人の日'),
  ('1957-03-21', '春分の日'),
  ('1957-04-29', '天皇誕生日'),
  ('1957-05-03', '憲法記念日'),
  ('1957-05-05', 'こどもの日'),
  ('1957-09-23', '秋分の日'),
  ('1957-11-03', '文化の日'),
  ('1957-11-23', '勤労感謝の日'),
  ('1958-01-01', '元日'),
  ('1958-01-15', '成人の日'),
  ('1958-03-21', '春分の日'),
  ('1958-04-29', '天皇誕生日'),
  ('1958-05-03', '憲法記念日'),
  ('1958-05-05', 'こどもの日'),
  ('1958-09-23', '秋分の日'),
  ('1958-11-03', '文化の日'),
  ('1958-11-23', '勤労感謝の日'),
  ('1959-01-01', '元日'),
  ('1959-01-15', '成人の日'),
  ('1959-03-21', '春分の日'),
  ('1959-04-10', '結婚の儀'),
  ('1959-04-29', '天皇誕生日'),
  ('1959-05-03', '憲法記念日'),
  ('1959-05-05', 'こどもの日'),
  ('1959-09-24', '秋分の日'),
  ('1959-11-03', '文化の日'),
  ('1959-11-23', '勤労感謝の日'),
  ('1960-01-01', '元日'),
  ('1960-01-15', '成人の日'),
  ('1960-03-20', '春分の日'),
  ('1960-04-29', '天皇誕生日'),
  ('1960-05-03', '憲法記念日'),
  ('1960-05-05', 'こどもの日'),
  ('1960-09-23', '秋分の日'),
  ('1960-11-03', '文化の日'),
  ('1960-11-23', '勤労感謝の日'),
  ('1961-01-01', '元日'),
  ('1961-01-15', '成人の日'),
  ('1961-03-21', '春分の日'),
  ('1961-04-29', '天皇誕生日'),
  ('1961-05-03', '憲法記念日'),
  ('1961-05-05', 'こどもの日'),
  ('1961-09-23', '秋分の日'),
  ('1961-11-03', '文化の日'),
  ('1961-11-23', '勤労感謝の日'),
  ('1962-01-01', '元日'),
  ('1962-01-15', '成人の日'),
  ('1962-03-21', '春分の日'),
  ('1962-04-29', '天皇誕生日'),
  ('1962-05-03', '憲法記念日'),
  ('1962-05-05', 'こどもの日'),
  ('1962-09-23', '秋分の日'),
  ('1962-11-03', '文化の日'),
  ('1962-11-23', '勤労感謝の日'),
  ('1963-01-01', '元日'),
  ('1963-01-15', '成人の日'),
  ('1963-03-21', '春分の日'),
  ('1963-04-29', '天皇誕生日'),
  ('1963-05-03', '憲法記念日'),
  ('1963-05-05', 'こどもの日'),
  ('1963-09-24', '秋分の日'),
  ('1963-11-03', '文化の日'),
  ('1963-11-23', '勤労感謝の日'),
  ('1964-01-01', '元日'),
  ('1964-01-15', '成人の日'),
  ('1964-03-20', '春分の日'),
  ('1964-04-29', '天皇誕生日'),
  ('1964-05-03', '憲法記念日'),
  ('1964-05-05', 'こどもの日'),
  ('1964-09-23', '秋分の日'),
  ('1964-11-03', '文化の日'),
  ('1964-11-23', '勤労感謝の日'),
  ('1965-01-01', '元日'),
  ('1965-01-15', '成人の日'),
  ('1965-03-21', '春分の日'),
  ('1965-04-29', '天皇誕生日'),
  ('1965-05-03', '憲法記念日'),
  ('1965-05-05', 'こどもの日'),
  ('1965-09-23', '秋分の日'),
  ('1965-11-03', '文化の日'),
  ('1965-11-23', '勤労感謝の日'),
  ('1966-01-01', '元日'),
  ('1966-01-15', '成人の日'),
  ('1966-03-21', '春分の日'),
  ('1966-04-29', '天皇誕生日'),
  ('1966-05-03', '憲法記念日'),
  ('1966-05-05', 'こどもの日'),
  ('1966-09-15', '敬老の日'),
  ('1966-09-23', '秋分の日'),
  ('1966-10-10', '体育の日'),
  ('1966-11-03', '文化の日'),
  ('1966-11-23', '勤労感謝の日'),
  ('1967-01-01', '元日'),
  ('1967-01-15', '成人の日'),
  ('1967-02-11', '建国記念の日'),
  ('1967-03-21', '春分の日'),
  ('1967-04-29', '天皇誕生日'),
  ('1967-05-03', '憲法記念日'),
  ('1967-05-05', 'こどもの日'),
  ('1967-09-15', '敬老の日'),
  ('1967-09-24', '秋分の日'),
  ('1967-10-10', '体育の日'),
  ('1967-11-03', '文化の日'),
  ('1967-11-23', '勤労感謝の日'),
  ('1968-01-01', '元日'),
  ('1968-01-15', '成人の日'),
  ('1968-02-11', '建国記念の日'),
  ('1968-03-20', '春分の日'),
  ('1968-04-29', '天皇誕生日'),
  ('1968-05-03', '憲法記念日'),
  ('1968-05-05', 'こどもの日'),
  ('1968-09-15', '敬老の日'),
  ('1968-09-23', '秋分の日'),
  ('1968-10-10', '体育の日'),
  ('1968-11-03', '文化の日'),
  ('1968-11-23', '勤労感謝の日'),
  ('1969-01-01', '元日'),
  ('1969-01-15', '成人の日'),
  ('1969-02-11', '建国記念の日'),
  ('1969-03-21', '春分の日'),
  ('1969-04-29', '天皇誕生日'),
  ('1969-05-03', '憲法記念日'),
  ('1969-05-05', 'こどもの日'),
  ('1969-09-15', '敬老の日'),
  ('1969-09-23', '秋分の日'),
  ('1969-10-10', '体育の日'),
  ('1969-11-03', '文化の日'),
  ('1969-11-23', '勤労感謝の日'),
  ('1970-01-01', '元日'),
  ('1970-01-15', '成人の日'),
  ('1970-02-11', '建国記念の日'),
  ('1970-03-21', '春分の日'),
  ('1970-04-29', '天皇誕生日'),
  ('1970-05-03', '憲法記念日'),
  ('1970-05-05', 'こどもの日'),
  ('1970-09-15', '敬老の日'),
  ('1970-09-23', '秋分の日'),
  ('1970-10-10', '体育の日'),
  ('1970-11-03', '文化の日'),
  ('1970-11-23', '勤労感謝の日'),
  ('1971-01-01', '元日'),
  ('1971-01-15', '成人の日'),
  ('1971-02-11', '建国記念の日'),
  ('1971-03-21', '春分の日'),
  ('1971-04-29', '天皇誕生日'),
  ('1971-05-03', '憲法記念日'),
  ('1971-05-05', 'こどもの日'),
  ('1971-09-15', '敬老の日'),
  ('1971-09-24', '秋分の日'),
  ('1971-10-10', '体育の日'),
  ('1971-11-03', '文化の日'),
  ('1971-11-23', '勤労感謝の日'),
  ('1972-01-01', '元日'),
  ('1972-01-15', '成人の日'),
  ('1972-02-11', '建国記念の日'),
  ('1972-03-20', '春分の日'),
  ('1972-04-29', '天皇誕生日'),
  ('1972-05-03', '憲法記念日'),
  ('1972-05-05', 'こどもの日'),
  ('1972-09-15', '敬老の日'),
  ('1972-09-23', '秋分の日'),
  ('1972-10-10', '体育の日'),
  ('1972-11-03', '文化の日'),
  ('1972-11-23', '勤労感謝の日'),
  ('1973-01-01', '元日'),
  ('1973-01-15', '成人の日'),
  ('1973-02-11', '建国記念の日'),
  ('1973-03-21', '春分の日'),
  ('1973-04-29', '天皇誕生日'),
  ('1973-04-30', '休日'),
  ('1973-05-03', '憲法記念日'),
  ('1973-05-05', 'こどもの日'),
  ('1973-09-15', '敬老の日'),
  ('1973-09-23', '秋分の日'),
  ('1973-09-24', '休日'),
  ('1973-10-10', '体育の日'),
  ('1973-11-03', '文化の日'),
  ('1973-11-23', '勤労感謝の日'),
  ('1974-01-01', '元日'),
  ('1974-01-15', '成人の日'),
  ('1974-02-11', '建国記念の日'),
  ('1974-03-21', '春分の日'),
  ('1974-04-29', '天皇誕生日'),
  ('1974-05-03', '憲法記念日'),
  ('1974-05-05', 'こどもの日'),
  ('1974-05-06', '休日'),
  ('1974-09-15', '敬老の日'),
  ('1974-09-16', '休日'),
  ('1974-09-23', '秋分の日'),
  ('1974-10-10', '体育の日'),
  ('1974-11-03', '文化の日'),
  ('1974-11-04', '休日'),
  ('1974-11-23', '勤労感謝の日'),
  ('1975-01-01', '元日'),
  ('1975-01-15', '成人の日'),
  ('1975-02-11', '建国記念の日'),
  ('1975-03-21', '春分の日'),
  ('1975-04-29', '天皇誕生日'),
  ('1975-05-03', '憲法記念日'),
  ('1975-05-05', 'こどもの日'),
  ('1975-09-15', '敬老の日'),
  ('1975-09-24', '秋分の日'),
  ('1975-10-10', '体育の日'),
  ('1975-11-03', '文化の日'),
  ('1975-11-23', '勤労感謝の日'),
  ('1975-11-24', '休日'),
  ('1976-01-01', '元日'),
  ('1976-01-15', '成人の日'),
  ('1976-02-11', '建国記念の日'),
  ('1976-03-20', '春分の日'),
  ('1976-04-29', '天皇誕生日'),
  ('1976-05-03', '憲法記念日'),
  ('1976-05-05', 'こどもの日'),
  ('1976-09-15', '敬老の日'),
  ('1976-09-23', '秋分の日'),
  ('1976-10-10', '体育の日'),
  ('1976-10-11', '休日'),
  ('1976-11-03', '文化の日'),
  ('1976-11-23', '勤労感謝の日'),
  ('1977-01-01', '元日'),
  ('1977-01-15', '成人の日'),
  ('1977-02-11', '建国記念の日'),
  ('1977-03-21', '春分の日'),
  ('1977-04-29', '天皇誕生日'),
  ('1977-05-03', '憲法記念日'),
  ('1977-05-05', 'こどもの日'),
  ('1977-09-15', '敬老の日'),
  ('1977-09-23', '秋分の日'),
  ('1977-10-10', '体育の日'),
  ('1977-11-03', '文化の日'),
  ('1977-11-23', '勤労感謝の日'),
  ('1978-01-01', '元日'),
  ('1978-01-02', '休日'),
  ('1978-01-15', '成人の日'),
  ('1978-01-16', '休日'),
  ('1978-02-11', '建国記念の日'),
  ('1978-03-21', '春分の日'),
  ('1978-04-29', '天皇誕生日'),
  ('1978-05-03', '憲法記念日'),
  ('1978-05-05', 'こどもの日'),
  ('1978-09-15', '敬老の日'),
  ('1978-09-23', '秋分の日'),
  ('1978-10-10', '体育の日'),
  ('1978-11-03', '文化の日'),
  ('1978-11-23', '勤労感謝の日'),
  ('1979-01-01', '元日'),
  ('1979-01-15', '成人の日'),
  ('1979-02-11', '建国記念の日'),
  ('1979-02-12', '休日'),
  ('1979-03-21', '春分の日'),
  ('1979-04-29', '天皇誕生日'),
  ('1979-04-30', '休日'),
  ('1979-05-03', '憲法記念日'),
  ('1979-05-05', 'こどもの日'),
  ('1979-09-15', '敬老の日'),
  ('1979-09-24', '秋分の日'),
  ('1979-10-10', '体育の日'),
  ('1979-11-03', '文化の日'),
  ('1979-11-23', '勤労感謝の日'),
  ('1980-01-01', '元日'),
  ('1980-01-15', '成人の日'),
  ('1980-02-11', '建国記念の日'),
  ('1980-03-20', '春分の日'),
  ('1980-04-29', '天皇誕生日'),
  ('1980-05-03', '憲法記念日'),
  ('1980-05-05', 'こどもの日'),
  ('1980-09-15', '敬老の日'),
  ('1980-09-23', '秋分の日'),
  ('1980-10-10', '体育の日'),
  ('1980-11-03', '文化の日'),
  ('1980-11-23', '勤労感謝の日'),
  ('1980-11-24', '休日'),
  ('1981-01-01', '元日'),
  ('1981-01-15', '成人の日'),
  ('1981-02-11', '建国記念の日'),
  ('1981-03-21', '春分の日'),
  ('1981-04-29', '天皇誕生日'),
  ('1981-05-03', '憲法記念日'),
  ('1981-05-04', '休日'),
  ('1981-05-05', 'こどもの日'),
  ('1981-09-15', '敬老の日'),
  ('1981-09-23', '秋分の日'),
  ('1981-10-10', '体育の日'),
  ('1981-11-03', '文化の日'),
  ('1981-11-23', '勤労感謝の日'),
  ('1982-01-01', '元日'),
  ('1982-01-15', '成人の日'),
  ('1982-02-11', '建国記念の日'),
  ('1982-03-21', '春分の日'),
  ('1982-03-22', '休日'),
  ('1982-04-29', '天皇誕生日'),
  ('1982-05-03', '憲法記念日'),
  ('1982-05-05', 'こどもの日'),
  ('1982-09-15', '敬老の日'),
  ('1982-09-23', '秋分の日'),
  ('1982-10-10', '体育の日'),
  ('1982-10-11', '休日'),
  ('1982-11-03', '文化の日'),
  ('1982-11-23', '勤労感謝の日'),
  ('1983-01-01', '元日'),
  ('1983-01-15', '成人の日'),
  ('1983-02-11', '建国記念の日'),
  ('1983-03-21', '春分の日'),
  ('1983-04-29', '天皇誕生日'),
  ('1983-05-03', '憲法記念日'),
  ('1983-05-05', 'こどもの日'),
  ('1983-09-15', '敬老の日'),
  ('1983-09-23', '秋分の日'),
  ('1983-10-10', '体育の日'),
  ('1983-11-03', '文化の日'),
  ('1983-11-23', '勤労感謝の日'),
  ('1984-01-01', '元日'),
  ('1984-01-02', '休日'),
  ('1984-01-15', '成人の日'),
  ('1984-01-16', '休日'),
  ('1984-02-11', '建国記念の日'),
  ('1984-03-20', '春分の日'),
  ('1984-04-29', '天皇誕生日'),
  ('1984-04-30', '休日'),
  ('1984-05-03', '憲法記念日'),
  ('1984-05-05', 'こどもの日'),
  ('1984-09-15', '敬老の日'),
  ('1984-09-23', '秋分の日'),
  ('1984-09-24', '休日'),
  ('1984-10-10', '体育の日'),
  ('1984-11-03', '文化の日'),
  ('1984-11-23', '勤労感謝の日'),
  ('1985-01-01', '元日'),
  ('1985-01-15', '成人の日'),
  ('1985-02-11', '建国記念の日'),
  ('1985-03-21', '春分の日'),
  ('1985-04-29', '天皇誕生日'),
  ('1985-05-03', '憲法記念日'),
  ('1985-05-05', 'こどもの日'),
  ('1985-05-06', '休日'),
  ('1985-09-15', '敬老の日'),
  ('1985-09-16', '休日'),
  ('1985-09-23', '秋分の日'),
  ('1985-10-10', '体育の日'),
  ('1985-11-03', '文化の日'),
  ('1985-11-04', '休日'),
  ('1985-11-23', '勤労感謝の日'),
  ('1986-01-01', '元日'),
  ('1986-01-15', '成人の日'),
  ('1986-02-11', '建国記念の日'),
  ('1986-03-21', '春分の日'),
  ('1986-04-29', '天皇誕生日'),
  ('1986-05-03', '憲法記念日'),
  ('1986-05-05', 'こどもの日'),
  ('1986-09-15', '敬老の日'),
  ('1986-09-23', '秋分の日'),
  ('1986-10-10', '体育の日'),
  ('1986-11-03', '文化の日'),
  ('1986-11-23', '勤労感謝の日'),
  ('1986-11-24', '休日'),
  ('1987-01-01', '元日'),
  ('1987-01-15', '成人の日'),
  ('1987-02-11', '建国記念の日'),
  ('1987-03-21', '春分の日'),
  ('1987-04-29', '天皇誕生日'),
  ('1987-05-03', '憲法記念日'),
  ('1987-05-04', '休日'),
  ('1987-05-05', 'こどもの日'),
  ('1987-09-15', '敬老の日'),
  ('1987-09-23', '秋分の日'),
  ('1987-10-10', '体育の日'),
  ('1987-11-03', '文化の日'),
  ('1987-11-23', '勤労感謝の日'),
  ('1988-01-01', '元日'),
  ('1988-01-15', '成人の日'),
  ('1988-02-11', '建国記念の日'),
  ('1988-03-20', '春分の日'),
  ('1988-03-21', '休日'),
  ('1988-04-29', '天皇誕生日'),
  ('1988-05-03', '憲法記念日'),
  ('1988-05-04', '休日'),
  ('1988-05-05', 'こどもの日'),
  ('1988-09-15', '敬老の日'),
  ('1988-09-23', '秋分の日'),
  ('1988-10-10', '体育の日'),
  ('1988-11-03', '文化の日'),
  ('1988-11-23', '勤労感謝の日'),
  ('1989-01-01', '元日'),
  ('1989-01-02', '休日'),
  ('1989-01-15', '成人の日'),
  ('1989-01-16', '休日'),
  ('1989-02-11', '建国記念の日'),
  ('1989-02-24', '大喪の礼'),
  ('1989-03-21', '春分の日'),
  ('1989-04-29', 'みどりの日'),
  ('1989-05-03', '憲法記念日'),
  ('1989-05-04', '休日'),
  ('1989-05-05', 'こどもの日'),
  ('1989-09-15', '敬老の日'),
  ('1989-09-23', '秋分の日'),
  ('1989-10-10', '体育の日'),
  ('1989-11-03', '文化の日'),
  ('1989-11-23', '勤労感謝の日'),
  ('1989-12-23', '天皇誕生日'),
  ('1990-01-01', '元日'),
  ('1990-01-15', '成人の日'),
  ('1990-02-11', '建国記念の日'),
  ('1990-02-12', '休日'),
  ('1990-03-21', '春分の日'),
  ('1990-04-29', 'みどりの日'),
  ('1990-04-30', '休日'),
  ('1990-05-03', '憲法記念日'),
  ('1990-05-04', '休日'),
  ('1990-05-05', 'こどもの日'),
  ('1990-09-15', '敬老の日'),
  ('1990-09-23', '秋分の日'),
  ('1990-09-24', '休日'),
  ('1990-10-10', '体育の日'),
  ('1990-11-03', '文化の日'),
  ('1990-11-12', '即位礼正殿の儀'),
  ('1990-11-23', '勤労感謝の日'),
  ('1990-12-23', '天皇誕生日'),
  ('1990-12-24', '休日'),
  ('1991-01-01', '元日'),
  ('1991-01-15', '成人の日'),
  ('1991-02-11', '建国記念の日'),
  ('1991-03-21', '春分の日'),
  ('1991-04-29', 'みどりの日'),
  ('1991-05-03', '憲法記念日'),
  ('1991-05-04', '休日'),
  ('1991-05-05', 'こどもの日'),
  ('1991-05-06', '休日'),
  ('1991-09-15', '敬老の日'),
  ('1991-09-16', '休日'),
  ('1991-09-23', '秋分の日'),
  ('1991-10-10', '体育の日'),
  ('1991-11-03', '文化の日'),
  ('1991-11-04', '休日'),
  ('1991-11-23', '勤労感謝の日'),
  ('1991-12-23', '天皇誕生日'),
  ('1992-01-01', '元日'),
  ('1992-01-15', '成人の日'),
  ('1992-02-11', '建国記念の日'),
  ('1992-03-20', '春分の日'),
  ('1992-04-29', 'みどりの日'),
  ('1992-05-03', '憲法記念日'),
  ('1992-05-04', '休日'),
  ('1992-05-05', 'こどもの日'),
  ('1992-09-15', '敬老の日'),
  ('1992-09-23', '秋分の日'),
  ('1992-10-10', '体育の日'),
  ('1992-11-03', '文化の日'),
  ('1992-11-23', '勤労感謝の日'),
  ('1992-12-23', '天皇誕生日'),
  ('1993-01-01', '元日'),
  ('1993-01-15', '成人の日'),
  ('1993-02-11', '建国記念の日'),
  ('1993-03-20', '春分の日'),
  ('1993-04-29', 'みどりの日'),
  ('1993-05-03', '憲法記念日'),
  ('1993-05-04', '休日'),
  ('1993-05-05', 'こどもの日'),
  ('1993-06-09', '結婚の儀'),
  ('1993-09-15', '敬老の日'),
  ('1993-09-23', '秋分の日'),
  ('1993-10-10', '体育の日'),
  ('1993-10-11', '休日'),
  ('1993-11-03', '文化の日'),
  ('1993-11-23', '勤労感謝の日'),
  ('1993-12-23', '天皇誕生日'),
  ('1994-01-01', '元日'),
  ('1994-01-15', '成人の日'),
  ('1994-02-11', '建国記念の日'),
  ('1994-03-21', '春分の日'),
  ('1994-04-29', 'みどりの日'),
  ('1994-05-03', '憲法記念日'),
  ('1994-05-04', '休日'),
  ('1994-05-05', 'こどもの日'),
  ('1994-09-15', '敬老の日'),
  ('1994-09-23', '秋分の日'),
  ('1994-10-10', '体育の日'),
  ('1994-11-03', '文化の日'),
  ('1994-11-23', '勤労感謝の日'),
  ('1994-12-23', '天皇誕生日'),
  ('1995-01-01', '元日'),
  ('1995-01-02', '休日');
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('1995-01-15', '成人の日'),
  ('1995-01-16', '休日'),
  ('1995-02-11', '建国記念の日'),
  ('1995-03-21', '春分の日'),
  ('1995-04-29', 'みどりの日'),
  ('1995-05-03', '憲法記念日'),
  ('1995-05-04', '休日'),
  ('1995-05-05', 'こどもの日'),
  ('1995-09-15', '敬老の日'),
  ('1995-09-23', '秋分の日'),
  ('1995-10-10', '体育の日'),
  ('1995-11-03', '文化の日'),
  ('1995-11-23', '勤労感謝の日'),
  ('1995-12-23', '天皇誕生日'),
  ('1996-01-01', '元日'),
  ('1996-01-15', '成人の日'),
  ('1996-02-11', '建国記念の日'),
  ('1996-02-12', '休日'),
  ('1996-03-20', '春分の日'),
  ('1996-04-29', 'みどりの日'),
  ('1996-05-03', '憲法記念日'),
  ('1996-05-04', '休日'),
  ('1996-05-05', 'こどもの日'),
  ('1996-05-06', '休日'),
  ('1996-07-20', '海の日'),
  ('1996-09-15', '敬老の日'),
  ('1996-09-16', '休日'),
  ('1996-09-23', '秋分の日'),
  ('1996-10-10', '体育の日'),
  ('1996-11-03', '文化の日'),
  ('1996-11-04', '休日'),
  ('1996-11-23', '勤労感謝の日'),
  ('1996-12-23', '天皇誕生日'),
  ('1997-01-01', '元日'),
  ('1997-01-15', '成人の日'),
  ('1997-02-11', '建国記念の日'),
  ('1997-03-20', '春分の日'),
  ('1997-04-29', 'みどりの日'),
  ('1997-05-03', '憲法記念日'),
  ('1997-05-05', 'こどもの日'),
  ('1997-07-20', '海の日'),
  ('1997-07-21', '休日'),
  ('1997-09-15', '敬老の日'),
  ('1997-09-23', '秋分の日'),
  ('1997-10-10', '体育の日'),
  ('1997-11-03', '文化の日'),
  ('1997-11-23', '勤労感謝の日'),
  ('1997-11-24', '休日'),
  ('1997-12-23', '天皇誕生日'),
  ('1998-01-01', '元日'),
  ('1998-01-15', '成人の日'),
  ('1998-02-11', '建国記念の日'),
  ('1998-03-21', '春分の日'),
  ('1998-04-29', 'みどりの日'),
  ('1998-05-03', '憲法記念日'),
  ('1998-05-04', '休日'),
  ('1998-05-05', 'こどもの日'),
  ('1998-07-20', '海の日'),
  ('1998-09-15', '敬老の日'),
  ('1998-09-23', '秋分の日'),
  ('1998-10-10', '体育の日'),
  ('1998-11-03', '文化の日'),
  ('1998-11-23', '勤労感謝の日'),
  ('1998-12-23', '天皇誕生日'),
  ('1999-01-01', '元日'),
  ('1999-01-15', '成人の日'),
  ('1999-02-11', '建国記念の日'),
  ('1999-03-21', '春分の日'),
  ('1999-03-22', '休日'),
  ('1999-04-29', 'みどりの日'),
  ('1999-05-03', '憲法記念日'),
  ('1999-05-04', '休日'),
  ('1999-05-05', 'こどもの日'),
  ('1999-07-20', '海の日'),
  ('1999-09-15', '敬老の日'),
  ('1999-09-23', '秋分の日'),
  ('1999-10-10', '体育の日'),
  ('1999-10-11', '休日'),
  ('1999-11-03', '文化の日'),
  ('1999-11-23', '勤労感謝の日'),
  ('1999-12-23', '天皇誕生日'),
  ('2000-01-01', '元日'),
  ('2000-01-10', '成人の日'),
  ('2000-02-11', '建国記念の日'),
  ('2000-03-20', '春分の日'),
  ('2000-04-29', 'みどりの日'),
  ('2000-05-03', '憲法記念日'),
  ('2000-05-04', '休日'),
  ('2000-05-05', 'こどもの日'),
  ('2000-07-20', '海の日'),
  ('2000-09-15', '敬老の日'),
  ('2000-09-23', '秋分の日'),
  ('2000-10-09', '体育の日'),
  ('2000-11-03', '文化の日'),
  ('2000-11-23', '勤労感謝の日'),
  ('2000-12-23', '天皇誕生日'),
  ('2001-01-01', '元日'),
  ('2001-01-08', '成人の日'),
  ('2001-02-11', '建国記念の日'),
  ('2001-02-12', '休日'),
  ('2001-03-20', '春分の日'),
  ('2001-04-29', 'みどりの日'),
  ('2001-04-30', '休日'),
  ('2001-05-03', '憲法記念日'),
  ('2001-05-04', '休日'),
  ('2001-05-05', 'こどもの日'),
  ('2001-07-20', '海の日'),
  ('2001-09-15', '敬老の日'),
  ('2001-09-23', '秋分の日'),
  ('2001-09-24', '休日'),
  ('2001-10-08', '体育の日'),
  ('2001-11-03', '文化の日'),
  ('2001-11-23', '勤労感謝の日'),
  ('2001-12-23', '天皇誕生日'),
  ('2001-12-24', '休日'),
  ('2002-01-01', '元日'),
  ('2002-01-14', '成人の日'),
  ('2002-02-11', '建国記念の日'),
  ('2002-03-21', '春分の日'),
  ('2002-04-29', 'みどりの日'),
  ('2002-05-03', '憲法記念日'),
  ('2002-05-04', '休日'),
  ('2002-05-05', 'こどもの日'),
  ('2002-05-06', '休日'),
  ('2002-07-20', '海の日'),
  ('2002-09-15', '敬老の日'),
  ('2002-09-16', '休日'),
  ('2002-09-23', '秋分の日'),
  ('2002-10-14', '体育の日'),
  ('2002-11-03', '文化の日'),
  ('2002-11-04', '休日'),
  ('2002-11-23', '勤労感謝の日'),
  ('2002-12-23', '天皇誕生日'),
  ('2003-01-01', '元日'),
  ('2003-01-13', '成人の日'),
  ('2003-02-11', '建国記念の日'),
  ('2003-03-21', '春分の日'),
  ('2003-04-29', 'みどりの日'),
  ('2003-05-03', '憲法記念日'),
  ('2003-05-05', 'こどもの日'),
  ('2003-07-21', '海の日'),
  ('2003-09-15', '敬老の日'),
  ('2003-09-23', '秋分の日'),
  ('2003-10-13', '体育の日'),
  ('2003-11-03', '文化の日'),
  ('2003-11-23', '勤労感謝の日'),
  ('2003-11-24', '休日'),
  ('2003-12-23', '天皇誕生日'),
  ('2004-01-01', '元日'),
  ('2004-01-12', '成人の日'),
  ('2004-02-11', '建国記念の日'),
  ('2004-03-20', '春分の日'),
  ('2004-04-29', 'みどりの日'),
  ('2004-05-03', '憲法記念日'),
  ('2004-05-04', '休日'),
  ('2004-05-05', 'こどもの日'),
  ('2004-07-19', '海の日'),
  ('2004-09-20', '敬老の日'),
  ('2004-09-23', '秋分の日'),
  ('2004-10-11', '体育の日'),
  ('2004-11-03', '文化の日'),
  ('2004-11-23', '勤労感謝の日'),
  ('2004-12-23', '天皇誕生日'),
  ('2005-01-01', '元日'),
  ('2005-01-10', '成人の日'),
  ('2005-02-11', '建国記念の日'),
  ('2005-03-20', '春分の日'),
  ('2005-03-21', '休日'),
  ('2005-04-29', 'みどりの日'),
  ('2005-05-03', '憲法記念日'),
  ('2005-05-04', '休日'),
  ('2005-05-05', 'こどもの日'),
  ('2005-07-18', '海の日'),
  ('2005-09-19', '敬老の日'),
  ('2005-09-23', '秋分の日'),
  ('2005-10-10', '体育の日'),
  ('2005-11-03', '文化の日'),
  ('2005-11-23', '勤労感謝の日'),
  ('2005-12-23', '天皇誕生日'),
  ('2006-01-01', '元日'),
  ('2006-01-02', '休日'),
  ('2006-01-09', '成人の日'),
  ('2006-02-11', '建国記念の日'),
  ('2006-03-21', '春分の日'),
  ('2006-04-29', 'みどりの日'),
  ('2006-05-03', '憲法記念日'),
  ('2006-05-04', '休日'),
  ('2006-05-05', 'こどもの日'),
  ('2006-07-17', '海の日'),
  ('2006-09-18', '敬老の日'),
  ('2006-09-23', '秋分の日'),
  ('2006-10-09', '体育の日'),
  ('2006-11-03', '文化の日'),
  ('2006-11-23', '勤労感謝の日'),
  ('2006-12-23', '天皇誕生日'),
  ('2007-01-01', '元日'),
  ('2007-01-08', '成人の日'),
  ('2007-02-11', '建国記念の日'),
  ('2007-02-12', '休日'),
  ('2007-03-21', '春分の日'),
  ('2007-04-29', '昭和の日'),
  ('2007-04-30', '休日'),
  ('2007-05-03', '憲法記念日'),
  ('2007-05-04', 'みどりの日'),
  ('2007-05-05', 'こどもの日'),
  ('2007-07-16', '海の日'),
  ('2007-09-17', '敬老の日'),
  ('2007-09-23', '秋分の日'),
  ('2007-09-24', '休日'),
  ('2007-10-08', '体育の日'),
  ('2007-11-03', '文化の日'),
  ('2007-11-23', '勤労感謝の日'),
  ('2007-12-23', '天皇誕生日'),
  ('2007-12-24', '休日'),
  ('2008-01-01', '元日'),
  ('2008-01-14', '成人の日'),
  ('2008-02-11', '建国記念の日'),
  ('2008-03-20', '春分の日'),
  ('2008-04-29', '昭和の日'),
  ('2008-05-03', '憲法記念日'),
  ('2008-05-04', 'みどりの日'),
  ('2008-05-05', 'こどもの日'),
  ('2008-05-06', '休日'),
  ('2008-07-21', '海の日'),
  ('2008-09-15', '敬老の日'),
  ('2008-09-23', '秋分の日'),
  ('2008-10-13', '体育の日'),
  ('2008-11-03', '文化の日'),
  ('2008-11-23', '勤労感謝の日'),
  ('2008-11-24', '休日'),
  ('2008-12-23', '天皇誕生日'),
  ('2009-01-01', '元日'),
  ('2009-01-12', '成人の日'),
  ('2009-02-11', '建国記念の日'),
  ('2009-03-20', '春分の日'),
  ('2009-04-29', '昭和の日'),
  ('2009-05-03', '憲法記念日'),
  ('2009-05-04', 'みどりの日'),
  ('2009-05-05', 'こどもの日'),
  ('2009-05-06', '休日'),
  ('2009-07-20', '海の日'),
  ('2009-09-21', '敬老の日'),
  ('2009-09-22', '休日'),
  ('2009-09-23', '秋分の日'),
  ('2009-10-12', '体育の日'),
  ('2009-11-03', '文化の日'),
  ('2009-11-23', '勤労感謝の日'),
  ('2009-12-23', '天皇誕生日'),
  ('2010-01-01', '元日'),
  ('2010-01-11', '成人の日'),
  ('2010-02-11', '建国記念の日'),
  ('2010-03-21', '春分の日'),
  ('2010-03-22', '休日'),
  ('2010-04-29', '昭和の日'),
  ('2010-05-03', '憲法記念日'),
  ('2010-05-04', 'みどりの日'),
  ('2010-05-05', 'こどもの日'),
  ('2010-07-19', '海の日'),
  ('2010-09-20', '敬老の日'),
  ('2010-09-23', '秋分の日'),
  ('2010-10-11', '体育の日'),
  ('2010-11-03', '文化の日'),
  ('2010-11-23', '勤労感謝の日'),
  ('2010-12-23', '天皇誕生日'),
  ('2011-01-01', '元日'),
  ('2011-01-10', '成人の日'),
  ('2011-02-11', '建国記念の日'),
  ('2011-03-21', '春分の日'),
  ('2011-04-29', '昭和の日'),
  ('2011-05-03', '憲法記念日'),
  ('2011-05-04', 'みどりの日'),
  ('2011-05-05', 'こどもの日'),
  ('2011-07-18', '海の日'),
  ('2011-09-19', '敬老の日'),
  ('2011-09-23', '秋分の日'),
  ('2011-10-10', '体育の日'),
  ('2011-11-03', '文化の日'),
  ('2011-11-23', '勤労感謝の日'),
  ('2011-12-23', '天皇誕生日'),
  ('2012-01-01', '元日'),
  ('2012-01-02', '休日'),
  ('2012-01-09', '成人の日'),
  ('2012-02-11', '建国記念の日'),
  ('2012-03-20', '春分の日'),
  ('2012-04-29', '昭和の日'),
  ('2012-04-30', '休日'),
  ('2012-05-03', '憲法記念日'),
  ('2012-05-04', 'みどりの日'),
  ('2012-05-05', 'こどもの日'),
  ('2012-07-16', '海の日'),
  ('2012-09-17', '敬老の日'),
  ('2012-09-22', '秋分の日'),
  ('2012-10-08', '体育の日'),
  ('2012-11-03', '文化の日'),
  ('2012-11-23', '勤労感謝の日'),
  ('2012-12-23', '天皇誕生日'),
  ('2012-12-24', '休日'),
  ('2013-01-01', '元日'),
  ('2013-01-14', '成人の日'),
  ('2013-02-11', '建国記念の日'),
  ('2013-03-20', '春分の日'),
  ('2013-04-29', '昭和の日'),
  ('2013-05-03', '憲法記念日'),
  ('2013-05-04', 'みどりの日'),
  ('2013-05-05', 'こどもの日'),
  ('2013-05-06', '休日'),
  ('2013-07-15', '海の日'),
  ('2013-09-16', '敬老の日'),
  ('2013-09-23', '秋分の日'),
  ('2013-10-14', '体育の日'),
  ('2013-11-03', '文化の日'),
  ('2013-11-04', '休日'),
  ('2013-11-23', '勤労感謝の日'),
  ('2013-12-23', '天皇誕生日'),
  ('2014-01-01', '元日'),
  ('2014-01-13', '成人の日'),
  ('2014-02-11', '建国記念の日'),
  ('2014-03-21', '春分の日'),
  ('2014-04-29', '昭和の日'),
  ('2014-05-03', '憲法記念日'),
  ('2014-05-04', 'みどりの日'),
  ('2014-05-05', 'こどもの日'),
  ('2014-05-06', '休日'),
  ('2014-07-21', '海の日'),
  ('2014-09-15', '敬老の日'),
  ('2014-09-23', '秋分の日'),
  ('2014-10-13', '体育の日'),
  ('2014-11-03', '文化の日'),
  ('2014-11-23', '勤労感謝の日'),
  ('2014-11-24', '休日'),
  ('2014-12-23', '天皇誕生日'),
  ('2015-01-01', '元日'),
  ('2015-01-12', '成人の日'),
  ('2015-02-11', '建国記念の日'),
  ('2015-03-21', '春分の日'),
  ('2015-04-29', '昭和の日'),
  ('2015-05-03', '憲法記念日'),
  ('2015-05-04', 'みどりの日'),
  ('2015-05-05', 'こどもの日'),
  ('2015-05-06', '休日'),
  ('2015-07-20', '海の日'),
  ('2015-09-21', '敬老の日'),
  ('2015-09-22', '休日'),
  ('2015-09-23', '秋分の日'),
  ('2015-10-12', '体育の日'),
  ('2015-11-03', '文化の日'),
  ('2015-11-23', '勤労感謝の日'),
  ('2015-12-23', '天皇誕生日'),
  ('2016-01-01', '元日'),
  ('2016-01-11', '成人の日'),
  ('2016-02-11', '建国記念の日'),
  ('2016-03-20', '春分の日'),
  ('2016-03-21', '休日'),
  ('2016-04-29', '昭和の日'),
  ('2016-05-03', '憲法記念日'),
  ('2016-05-04', 'みどりの日'),
  ('2016-05-05', 'こどもの日'),
  ('2016-07-18', '海の日'),
  ('2016-08-11', '山の日'),
  ('2016-09-19', '敬老の日'),
  ('2016-09-22', '秋分の日'),
  ('2016-10-10', '体育の日'),
  ('2016-11-03', '文化の日'),
  ('2016-11-23', '勤労感謝の日'),
  ('2016-12-23', '天皇誕生日'),
  ('2017-01-01', '元日'),
  ('2017-01-02', '休日'),
  ('2017-01-09', '成人の日'),
  ('2017-02-11', '建国記念の日'),
  ('2017-03-20', '春分の日'),
  ('2017-04-29', '昭和の日'),
  ('2017-05-03', '憲法記念日'),
  ('2017-05-04', 'みどりの日'),
  ('2017-05-05', 'こどもの日'),
  ('2017-07-17', '海の日'),
  ('2017-08-11', '山の日'),
  ('2017-09-18', '敬老の日'),
  ('2017-09-23', '秋分の日'),
  ('2017-10-09', '体育の日'),
  ('2017-11-03', '文化の日'),
  ('2017-11-23', '勤労感謝の日'),
  ('2017-12-23', '天皇誕生日'),
  ('2018-01-01', '元日'),
  ('2018-01-08', '成人の日'),
  ('2018-02-11', '建国記念の日'),
  ('2018-02-12', '休日'),
  ('2018-03-21', '春分の日'),
  ('2018-04-29', '昭和の日'),
  ('2018-04-30', '休日'),
  ('2018-05-03', '憲法記念日'),
  ('2018-05-04', 'みどりの日'),
  ('2018-05-05', 'こどもの日'),
  ('2018-07-16', '海の日'),
  ('2018-08-11', '山の日'),
  ('2018-09-17', '敬老の日'),
  ('2018-09-23', '秋分の日'),
  ('2018-09-24', '休日'),
  ('2018-10-08', '体育の日'),
  ('2018-11-03', '文化の日'),
  ('2018-11-23', '勤労感謝の日'),
  ('2018-12-23', '天皇誕生日'),
  ('2018-12-24', '休日'),
  ('2019-01-01', '元日'),
  ('2019-01-14', '成人の日'),
  ('2019-02-11', '建国記念の日'),
  ('2019-03-21', '春分の日'),
  ('2019-04-29', '昭和の日'),
  ('2019-04-30', '休日'),
  ('2019-05-01', '休日（祝日扱い）'),
  ('2019-05-02', '休日'),
  ('2019-05-03', '憲法記念日'),
  ('2019-05-04', 'みどりの日'),
  ('2019-05-05', 'こどもの日'),
  ('2019-05-06', '休日'),
  ('2019-07-15', '海の日'),
  ('2019-08-11', '山の日'),
  ('2019-08-12', '休日'),
  ('2019-09-16', '敬老の日'),
  ('2019-09-23', '秋分の日'),
  ('2019-10-14', '体育の日（スポーツの日）'),
  ('2019-10-22', '休日（祝日扱い）'),
  ('2019-11-03', '文化の日'),
  ('2019-11-04', '休日'),
  ('2019-11-23', '勤労感謝の日'),
  ('2020-01-01', '元日'),
  ('2020-01-13', '成人の日'),
  ('2020-02-11', '建国記念の日'),
  ('2020-02-23', '天皇誕生日'),
  ('2020-02-24', '休日'),
  ('2020-03-20', '春分の日'),
  ('2020-04-29', '昭和の日'),
  ('2020-05-03', '憲法記念日'),
  ('2020-05-04', 'みどりの日'),
  ('2020-05-05', 'こどもの日'),
  ('2020-05-06', '休日'),
  ('2020-07-23', '海の日'),
  ('2020-07-24', 'スポーツの日'),
  ('2020-08-10', '山の日'),
  ('2020-09-21', '敬老の日'),
  ('2020-09-22', '秋分の日'),
  ('2020-11-03', '文化の日'),
  ('2020-11-23', '勤労感謝の日'),
  ('2021-01-01', '元日'),
  ('2021-01-11', '成人の日'),
  ('2021-02-11', '建国記念の日'),
  ('2021-02-23', '天皇誕生日'),
  ('2021-03-20', '春分の日'),
  ('2021-04-29', '昭和の日'),
  ('2021-05-03', '憲法記念日'),
  ('2021-05-04', 'みどりの日'),
  ('2021-05-05', 'こどもの日'),
  ('2021-07-22', '海の日'),
  ('2021-07-23', 'スポーツの日'),
  ('2021-08-08', '山の日'),
  ('2021-08-09', '休日'),
  ('2021-09-20', '敬老の日'),
  ('2021-09-23', '秋分の日'),
  ('2021-11-03', '文化の日'),
  ('2021-11-23', '勤労感謝の日'),
  ('2022-01-01', '元日'),
  ('2022-01-10', '成人の日'),
  ('2022-02-11', '建国記念の日'),
  ('2022-02-23', '天皇誕生日'),
  ('2022-03-21', '春分の日'),
  ('2022-04-29', '昭和の日'),
  ('2022-05-03', '憲法記念日'),
  ('2022-05-04', 'みどりの日'),
  ('2022-05-05', 'こどもの日'),
  ('2022-07-18', '海の日'),
  ('2022-08-11', '山の日'),
  ('2022-09-19', '敬老の日'),
  ('2022-09-23', '秋分の日'),
  ('2022-10-10', 'スポーツの日'),
  ('2022-11-03', '文化の日'),
  ('2022-11-23', '勤労感謝の日'),
  ('2023-01-01', '元日'),
  ('2023-01-02', '休日'),
  ('2023-01-09', '成人の日'),
  ('2023-02-11', '建国記念の日'),
  ('2023-02-23', '天皇誕生日'),
  ('2023-03-21', '春分の日'),
  ('2023-04-29', '昭和の日'),
  ('2023-05-03', '憲法記念日'),
  ('2023-05-04', 'みどりの日'),
  ('2023-05-05', 'こどもの日'),
  ('2023-07-17', '海の日'),
  ('2023-08-11', '山の日'),
  ('2023-09-18', '敬老の日'),
  ('2023-09-23', '秋分の日'),
  ('2023-10-09', 'スポーツの日'),
  ('2023-11-03', '文化の日'),
  ('2023-11-23', '勤労感謝の日'),
  ('2024-01-01', '元日'),
  ('2024-01-08', '成人の日'),
  ('2024-02-11', '建国記念の日'),
  ('2024-02-12', '休日'),
  ('2024-02-23', '天皇誕生日'),
  ('2024-03-20', '春分の日'),
  ('2024-04-29', '昭和の日'),
  ('2024-05-03', '憲法記念日');
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('2024-05-04', 'みどりの日'),
  ('2024-05-05', 'こどもの日'),
  ('2024-05-06', '休日'),
  ('2024-07-15', '海の日'),
  ('2024-08-11', '山の日'),
  ('2024-08-12', '休日'),
  ('2024-09-16', '敬老の日'),
  ('2024-09-22', '秋分の日'),
  ('2024-09-23', '休日'),
  ('2024-10-14', 'スポーツの日'),
  ('2024-11-03', '文化の日'),
  ('2024-11-04', '休日'),
  ('2024-11-23', '勤労感謝の日'),
  ('2025-01-01', '元日'),
  ('2025-01-13', '成人の日'),
  ('2025-02-11', '建国記念の日'),
  ('2025-02-23', '天皇誕生日'),
  ('2025-02-24', '休日'),
  ('2025-03-20', '春分の日'),
  ('2025-04-29', '昭和の日'),
  ('2025-05-03', '憲法記念日'),
  ('2025-05-04', 'みどりの日'),
  ('2025-05-05', 'こどもの日'),
  ('2025-05-06', '休日'),
  ('2025-07-21', '海の日'),
  ('2025-08-11', '山の日'),
  ('2025-09-15', '敬老の日'),
  ('2025-09-23', '秋分の日'),
  ('2025-10-13', 'スポーツの日'),
  ('2025-11-03', '文化の日'),
  ('2025-11-23', '勤労感謝の日'),
  ('2025-11-24', '休日'),
  ('2026-01-01', '元日'),
  ('2026-01-12', '成人の日'),
  ('2026-02-11', '建国記念の日'),
  ('2026-02-23', '天皇誕生日'),
  ('2026-03-20', '春分の日'),
  ('2026-04-29', '昭和の日'),
  ('2026-05-03', '憲法記念日'),
  ('2026-05-04', 'みどりの日'),
  ('2026-05-05', 'こどもの日'),
  ('2026-05-06', '休日'),
  ('2026-07-20', '海の日'),
  ('2026-08-11', '山の日'),
  ('2026-09-21', '敬老の日'),
  ('2026-09-22', '休日'),
  ('2026-09-23', '秋分の日'),
  ('2026-10-12', 'スポーツの日'),
  ('2026-11-03', '文化の日'),
  ('2026-11-23', '勤労感謝の日'),
  ('2027-01-01', '元日'),
  ('2027-01-11', '成人の日'),
  ('2027-02-11', '建国記念の日'),
  ('2027-02-23', '天皇誕生日'),
  ('2027-03-21', '春分の日'),
  ('2027-03-22', '休日'),
  ('2027-04-29', '昭和の日'),
  ('2027-05-03', '憲法記念日'),
  ('2027-05-04', 'みどりの日'),
  ('2027-05-05', 'こどもの日'),
  ('2027-07-19', '海の日'),
  ('2027-08-11', '山の日'),
  ('2027-09-20', '敬老の日'),
  ('2027-09-23', '秋分の日'),
  ('2027-10-11', 'スポーツの日'),
  ('2027-11-03', '文化の日'),
  ('2027-11-23', '勤労感謝の日'),
  ('2028-01-01', '元日'),
  ('2028-01-10', '成人の日'),
  ('2028-02-11', '建国記念の日'),
  ('2028-02-23', '天皇誕生日'),
  ('2028-03-20', '春分の日'),
  ('2028-04-29', '昭和の日'),
  ('2028-05-03', '憲法記念日'),
  ('2028-05-04', 'みどりの日'),
  ('2028-05-05', 'こどもの日'),
  ('2028-07-17', '海の日'),
  ('2028-08-11', '山の日'),
  ('2028-09-18', '敬老の日'),
  ('2028-09-22', '秋分の日'),
  ('2028-10-09', 'スポーツの日'),
  ('2028-11-03', '文化の日'),
  ('2028-11-23', '勤労感謝の日'),
  ('2029-01-01', '元日'),
  ('2029-01-08', '成人の日'),
  ('2029-02-11', '建国記念の日'),
  ('2029-02-12', '休日'),
  ('2029-02-23', '天皇誕生日'),
  ('2029-03-20', '春分の日'),
  ('2029-04-29', '昭和の日'),
  ('2029-04-30', '休日'),
  ('2029-05-03', '憲法記念日'),
  ('2029-05-04', 'みどりの日'),
  ('2029-05-05', 'こどもの日'),
  ('2029-07-16', '海の日'),
  ('2029-08-11', '山の日'),
  ('2029-09-17', '敬老の日'),
  ('2029-09-23', '秋分の日'),
  ('2029-09-24', '休日'),
  ('2029-10-08', 'スポーツの日'),
  ('2029-11-03', '文化の日'),
  ('2029-11-23', '勤労感謝の日'),
  ('2030-01-01', '元日'),
  ('2030-01-14', '成人の日'),
  ('2030-02-11', '建国記念の日'),
  ('2030-02-23', '天皇誕生日'),
  ('2030-03-20', '春分の日'),
  ('2030-04-29', '昭和の日'),
  ('2030-05-03', '憲法記念日'),
  ('2030-05-04', 'みどりの日'),
  ('2030-05-05', 'こどもの日'),
  ('2030-05-06', '休日'),
  ('2030-07-15', '海の日'),
  ('2030-08-11', '山の日'),
  ('2030-08-12', '休日'),
  ('2030-09-16', '敬老の日'),
  ('2030-09-23', '秋分の日'),
  ('2030-10-14', 'スポーツの日'),
  ('2030-11-03', '文化の日'),
  ('2030-11-04', '休日'),
  ('2030-11-23', '勤労感謝の日'),
  ('2031-01-01', '元日'),
  ('2031-01-13', '成人の日'),
  ('2031-02-11', '建国記念の日'),
  ('2031-02-23', '天皇誕生日'),
  ('2031-02-24', '休日'),
  ('2031-03-21', '春分の日'),
  ('2031-04-29', '昭和の日'),
  ('2031-05-03', '憲法記念日'),
  ('2031-05-04', 'みどりの日'),
  ('2031-05-05', 'こどもの日'),
  ('2031-05-06', '休日'),
  ('2031-07-21', '海の日'),
  ('2031-08-11', '山の日'),
  ('2031-09-15', '敬老の日'),
  ('2031-09-23', '秋分の日'),
  ('2031-10-13', 'スポーツの日'),
  ('2031-11-03', '文化の日'),
  ('2031-11-23', '勤労感謝の日'),
  ('2031-11-24', '休日'),
  ('2032-01-01', '元日'),
  ('2032-01-12', '成人の日'),
  ('2032-02-11', '建国記念の日'),
  ('2032-02-23', '天皇誕生日'),
  ('2032-03-20', '春分の日'),
  ('2032-04-29', '昭和の日'),
  ('2032-05-03', '憲法記念日'),
  ('2032-05-04', 'みどりの日'),
  ('2032-05-05', 'こどもの日'),
  ('2032-07-19', '海の日'),
  ('2032-08-11', '山の日'),
  ('2032-09-20', '敬老の日'),
  ('2032-09-21', '休日'),
  ('2032-09-22', '秋分の日'),
  ('2032-10-11', 'スポーツの日'),
  ('2032-11-03', '文化の日'),
  ('2032-11-23', '勤労感謝の日'),
  ('2033-01-01', '元日'),
  ('2033-01-10', '成人の日'),
  ('2033-02-11', '建国記念の日'),
  ('2033-02-23', '天皇誕生日'),
  ('2033-03-20', '春分の日'),
  ('2033-03-21', '休日'),
  ('2033-04-29', '昭和の日'),
  ('2033-05-03', '憲法記念日'),
  ('2033-05-04', 'みどりの日'),
  ('2033-05-05', 'こどもの日'),
  ('2033-07-18', '海の日'),
  ('2033-08-11', '山の日'),
  ('2033-09-19', '敬老の日'),
  ('2033-09-23', '秋分の日'),
  ('2033-10-10', 'スポーツの日'),
  ('2033-11-03', '文化の日'),
  ('2033-11-23', '勤労感謝の日'),
  ('2034-01-01', '元日'),
  ('2034-01-02', '休日'),
  ('2034-01-09', '成人の日'),
  ('2034-02-11', '建国記念の日'),
  ('2034-02-23', '天皇誕生日'),
  ('2034-03-20', '春分の日'),
  ('2034-04-29', '昭和の日'),
  ('2034-05-03', '憲法記念日'),
  ('2034-05-04', 'みどりの日'),
  ('2034-05-05', 'こどもの日'),
  ('2034-07-17', '海の日'),
  ('2034-08-11', '山の日'),
  ('2034-09-18', '敬老の日'),
  ('2034-09-23', '秋分の日'),
  ('2034-10-09', 'スポーツの日'),
  ('2034-11-03', '文化の日'),
  ('2034-11-23', '勤労感謝の日'),
  ('2035-01-01', '元日'),
  ('2035-01-08', '成人の日'),
  ('2035-02-11', '建国記念の日'),
  ('2035-02-12', '休日'),
  ('2035-02-23', '天皇誕生日'),
  ('2035-03-21', '春分の日'),
  ('2035-04-29', '昭和の日'),
  ('2035-04-30', '休日'),
  ('2035-05-03', '憲法記念日'),
  ('2035-05-04', 'みどりの日'),
  ('2035-05-05', 'こどもの日'),
  ('2035-07-16', '海の日'),
  ('2035-08-11', '山の日'),
  ('2035-09-17', '敬老の日'),
  ('2035-09-23', '秋分の日'),
  ('2035-09-24', '休日'),
  ('2035-10-08', 'スポーツの日'),
  ('2035-11-03', '文化の日'),
  ('2035-11-23', '勤労感謝の日'),
  ('2036-01-01', '元日'),
  ('2036-01-14', '成人の日'),
  ('2036-02-11', '建国記念の日'),
  ('2036-02-23', '天皇誕生日'),
  ('2036-03-20', '春分の日'),
  ('2036-04-29', '昭和の日'),
  ('2036-05-03', '憲法記念日'),
  ('2036-05-04', 'みどりの日'),
  ('2036-05-05', 'こどもの日'),
  ('2036-05-06', '休日'),
  ('2036-07-21', '海の日'),
  ('2036-08-11', '山の日'),
  ('2036-09-15', '敬老の日'),
  ('2036-09-22', '秋分の日'),
  ('2036-10-13', 'スポーツの日'),
  ('2036-11-03', '文化の日'),
  ('2036-11-23', '勤労感謝の日'),
  ('2036-11-24', '休日'),
  ('2037-01-01', '元日'),
  ('2037-01-12', '成人の日'),
  ('2037-02-11', '建国記念の日'),
  ('2037-02-23', '天皇誕生日'),
  ('2037-03-20', '春分の日'),
  ('2037-04-29', '昭和の日'),
  ('2037-05-03', '憲法記念日'),
  ('2037-05-04', 'みどりの日'),
  ('2037-05-05', 'こどもの日'),
  ('2037-05-06', '休日'),
  ('2037-07-20', '海の日'),
  ('2037-08-11', '山の日'),
  ('2037-09-21', '敬老の日'),
  ('2037-09-22', '休日'),
  ('2037-09-23', '秋分の日'),
  ('2037-10-12', 'スポーツの日'),
  ('2037-11-03', '文化の日'),
  ('2037-11-23', '勤労感謝の日'),
  ('2038-01-01', '元日'),
  ('2038-01-11', '成人の日'),
  ('2038-02-11', '建国記念の日'),
  ('2038-02-23', '天皇誕生日'),
  ('2038-03-20', '春分の日'),
  ('2038-04-29', '昭和の日'),
  ('2038-05-03', '憲法記念日'),
  ('2038-05-04', 'みどりの日'),
  ('2038-05-05', 'こどもの日'),
  ('2038-07-19', '海の日'),
  ('2038-08-11', '山の日'),
  ('2038-09-20', '敬老の日'),
  ('2038-09-23', '秋分の日'),
  ('2038-10-11', 'スポーツの日'),
  ('2038-11-03', '文化の日'),
  ('2038-11-23', '勤労感謝の日'),
  ('2039-01-01', '元日'),
  ('2039-01-10', '成人の日'),
  ('2039-02-11', '建国記念の日'),
  ('2039-02-23', '天皇誕生日'),
  ('2039-03-21', '春分の日'),
  ('2039-04-29', '昭和の日'),
  ('2039-05-03', '憲法記念日'),
  ('2039-05-04', 'みどりの日'),
  ('2039-05-05', 'こどもの日'),
  ('2039-07-18', '海の日'),
  ('2039-08-11', '山の日'),
  ('2039-09-19', '敬老の日'),
  ('2039-09-23', '秋分の日'),
  ('2039-10-10', 'スポーツの日'),
  ('2039-11-03', '文化の日'),
  ('2039-11-23', '勤労感謝の日'),
  ('2040-01-01', '元日'),
  ('2040-01-02', '休日'),
  ('2040-01-09', '成人の日'),
  ('2040-02-11', '建国記念の日'),
  ('2040-02-23', '天皇誕生日'),
  ('2040-03-20', '春分の日'),
  ('2040-04-29', '昭和の日'),
  ('2040-04-30', '休日'),
  ('2040-05-03', '憲法記念日'),
  ('2040-05-04', 'みどりの日'),
  ('2040-05-05', 'こどもの日'),
  ('2040-07-16', '海の日'),
  ('2040-08-11', '山の日'),
  ('2040-09-17', '敬老の日'),
  ('2040-09-22', '秋分の日'),
  ('2040-10-08', 'スポーツの日'),
  ('2040-11-03', '文化の日'),
  ('2040-11-23', '勤労感謝の日'),
  ('2041-01-01', '元日'),
  ('2041-01-14', '成人の日'),
  ('2041-02-11', '建国記念の日'),
  ('2041-02-23', '天皇誕生日'),
  ('2041-03-20', '春分の日'),
  ('2041-04-29', '昭和の日'),
  ('2041-05-03', '憲法記念日'),
  ('2041-05-04', 'みどりの日'),
  ('2041-05-05', 'こどもの日'),
  ('2041-05-06', '休日'),
  ('2041-07-15', '海の日'),
  ('2041-08-11', '山の日'),
  ('2041-08-12', '休日'),
  ('2041-09-16', '敬老の日'),
  ('2041-09-23', '秋分の日'),
  ('2041-10-14', 'スポーツの日'),
  ('2041-11-03', '文化の日'),
  ('2041-11-04', '休日'),
  ('2041-11-23', '勤労感謝の日'),
  ('2042-01-01', '元日'),
  ('2042-01-13', '成人の日'),
  ('2042-02-11', '建国記念の日'),
  ('2042-02-23', '天皇誕生日'),
  ('2042-02-24', '休日'),
  ('2042-03-20', '春分の日'),
  ('2042-04-29', '昭和の日'),
  ('2042-05-03', '憲法記念日'),
  ('2042-05-04', 'みどりの日'),
  ('2042-05-05', 'こどもの日'),
  ('2042-05-06', '休日'),
  ('2042-07-21', '海の日'),
  ('2042-08-11', '山の日'),
  ('2042-09-15', '敬老の日'),
  ('2042-09-23', '秋分の日'),
  ('2042-10-13', 'スポーツの日'),
  ('2042-11-03', '文化の日'),
  ('2042-11-23', '勤労感謝の日'),
  ('2042-11-24', '休日'),
  ('2043-01-01', '元日'),
  ('2043-01-12', '成人の日'),
  ('2043-02-11', '建国記念の日'),
  ('2043-02-23', '天皇誕生日'),
  ('2043-03-21', '春分の日'),
  ('2043-04-29', '昭和の日'),
  ('2043-05-03', '憲法記念日'),
  ('2043-05-04', 'みどりの日'),
  ('2043-05-05', 'こどもの日'),
  ('2043-05-06', '休日'),
  ('2043-07-20', '海の日'),
  ('2043-08-11', '山の日'),
  ('2043-09-21', '敬老の日'),
  ('2043-09-22', '休日'),
  ('2043-09-23', '秋分の日'),
  ('2043-10-12', 'スポーツの日'),
  ('2043-11-03', '文化の日'),
  ('2043-11-23', '勤労感謝の日'),
  ('2044-01-01', '元日'),
  ('2044-01-11', '成人の日'),
  ('2044-02-11', '建国記念の日'),
  ('2044-02-23', '天皇誕生日'),
  ('2044-03-20', '春分の日'),
  ('2044-03-21', '休日'),
  ('2044-04-29', '昭和の日'),
  ('2044-05-03', '憲法記念日'),
  ('2044-05-04', 'みどりの日'),
  ('2044-05-05', 'こどもの日'),
  ('2044-07-18', '海の日'),
  ('2044-08-11', '山の日'),
  ('2044-09-19', '敬老の日'),
  ('2044-09-22', '秋分の日'),
  ('2044-10-10', 'スポーツの日'),
  ('2044-11-03', '文化の日'),
  ('2044-11-23', '勤労感謝の日'),
  ('2045-01-01', '元日'),
  ('2045-01-02', '休日'),
  ('2045-01-09', '成人の日'),
  ('2045-02-11', '建国記念の日'),
  ('2045-02-23', '天皇誕生日'),
  ('2045-03-20', '春分の日'),
  ('2045-04-29', '昭和の日'),
  ('2045-05-03', '憲法記念日'),
  ('2045-05-04', 'みどりの日'),
  ('2045-05-05', 'こどもの日'),
  ('2045-07-17', '海の日'),
  ('2045-08-11', '山の日'),
  ('2045-09-18', '敬老の日'),
  ('2045-09-22', '秋分の日'),
  ('2045-10-09', 'スポーツの日'),
  ('2045-11-03', '文化の日'),
  ('2045-11-23', '勤労感謝の日'),
  ('2046-01-01', '元日'),
  ('2046-01-08', '成人の日'),
  ('2046-02-11', '建国記念の日'),
  ('2046-02-12', '休日'),
  ('2046-02-23', '天皇誕生日'),
  ('2046-03-20', '春分の日'),
  ('2046-04-29', '昭和の日'),
  ('2046-04-30', '休日'),
  ('2046-05-03', '憲法記念日'),
  ('2046-05-04', 'みどりの日'),
  ('2046-05-05', 'こどもの日'),
  ('2046-07-16', '海の日'),
  ('2046-08-11', '山の日'),
  ('2046-09-17', '敬老の日'),
  ('2046-09-23', '秋分の日'),
  ('2046-09-24', '休日'),
  ('2046-10-08', 'スポーツの日'),
  ('2046-11-03', '文化の日'),
  ('2046-11-23', '勤労感謝の日'),
  ('2047-01-01', '元日'),
  ('2047-01-14', '成人の日'),
  ('2047-02-11', '建国記念の日'),
  ('2047-02-23', '天皇誕生日'),
  ('2047-03-21', '春分の日'),
  ('2047-04-29', '昭和の日'),
  ('2047-05-03', '憲法記念日'),
  ('2047-05-04', 'みどりの日'),
  ('2047-05-05', 'こどもの日'),
  ('2047-05-06', '休日'),
  ('2047-07-15', '海の日'),
  ('2047-08-11', '山の日'),
  ('2047-08-12', '休日'),
  ('2047-09-16', '敬老の日'),
  ('2047-09-23', '秋分の日'),
  ('2047-10-14', 'スポーツの日'),
  ('2047-11-03', '文化の日'),
  ('2047-11-04', '休日'),
  ('2047-11-23', '勤労感謝の日'),
  ('2048-01-01', '元日'),
  ('2048-01-13', '成人の日'),
  ('2048-02-11', '建国記念の日'),
  ('2048-02-23', '天皇誕生日'),
  ('2048-02-24', '休日'),
  ('2048-03-20', '春分の日'),
  ('2048-04-29', '昭和の日'),
  ('2048-05-03', '憲法記念日'),
  ('2048-05-04', 'みどりの日'),
  ('2048-05-05', 'こどもの日'),
  ('2048-05-06', '休日'),
  ('2048-07-20', '海の日'),
  ('2048-08-11', '山の日'),
  ('2048-09-21', '敬老の日'),
  ('2048-09-22', '秋分の日'),
  ('2048-10-12', 'スポーツの日'),
  ('2048-11-03', '文化の日'),
  ('2048-11-23', '勤労感謝の日'),
  ('2049-01-01', '元日'),
  ('2049-01-11', '成人の日'),
  ('2049-02-11', '建国記念の日'),
  ('2049-02-23', '天皇誕生日'),
  ('2049-03-20', '春分の日'),
  ('2049-04-29', '昭和の日'),
  ('2049-05-03', '憲法記念日'),
  ('2049-05-04', 'みどりの日'),
  ('2049-05-05', 'こどもの日'),
  ('2049-07-19', '海の日'),
  ('2049-08-11', '山の日'),
  ('2049-09-20', '敬老の日'),
  ('2049-09-21', '休日'),
  ('2049-09-22', '秋分の日'),
  ('2049-10-11', 'スポーツの日'),
  ('2049-11-03', '文化の日'),
  ('2049-11-23', '勤労感謝の日'),
  ('2050-01-01', '元日'),
  ('2050-01-10', '成人の日'),
  ('2050-02-11', '建国記念の日'),
  ('2050-02-23', '天皇誕生日'),
  ('2050-03-20', '春分の日'),
  ('2050-03-21', '休日'),
  ('2050-04-29', '昭和の日'),
  ('2050-05-03', '憲法記念日'),
  ('2050-05-04', 'みどりの日'),
  ('2050-05-05', 'こどもの日'),
  ('2050-07-18', '海の日'),
  ('2050-08-11', '山の日'),
  ('2050-09-19', '敬老の日'),
  ('2050-09-23', '秋分の日'),
  ('2050-10-10', 'スポーツの日'),
  ('2050-11-03', '文化の日'),
  ('2050-11-23', '勤労感謝の日'),
  ('2051-01-01', '元日'),
  ('2051-01-02', '休日'),
  ('2051-01-09', '成人の日'),
  ('2051-02-11', '建国記念の日'),
  ('2051-02-23', '天皇誕生日'),
  ('2051-03-21', '春分の日'),
  ('2051-04-29', '昭和の日'),
  ('2051-05-03', '憲法記念日'),
  ('2051-05-04', 'みどりの日'),
  ('2051-05-05', 'こどもの日'),
  ('2051-07-17', '海の日'),
  ('2051-08-11', '山の日'),
  ('2051-09-18', '敬老の日'),
  ('2051-09-23', '秋分の日'),
  ('2051-10-09', 'スポーツの日'),
  ('2051-11-03', '文化の日'),
  ('2051-11-23', '勤労感謝の日'),
  ('2052-01-01', '元日'),
  ('2052-01-08', '成人の日'),
  ('2052-02-11', '建国記念の日'),
  ('2052-02-12', '休日'),
  ('2052-02-23', '天皇誕生日'),
  ('2052-03-20', '春分の日'),
  ('2052-04-29', '昭和の日');
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('2052-05-03', '憲法記念日'),
  ('2052-05-04', 'みどりの日'),
  ('2052-05-05', 'こどもの日'),
  ('2052-05-06', '休日'),
  ('2052-07-15', '海の日'),
  ('2052-08-11', '山の日'),
  ('2052-08-12', '休日'),
  ('2052-09-16', '敬老の日'),
  ('2052-09-22', '秋分の日'),
  ('2052-09-23', '休日'),
  ('2052-10-14', 'スポーツの日'),
  ('2052-11-03', '文化の日'),
  ('2052-11-04', '休日'),
  ('2052-11-23', '勤労感謝の日'),
  ('2053-01-01', '元日'),
  ('2053-01-13', '成人の日'),
  ('2053-02-11', '建国記念の日'),
  ('2053-02-23', '天皇誕生日'),
  ('2053-02-24', '休日'),
  ('2053-03-20', '春分の日'),
  ('2053-04-29', '昭和の日'),
  ('2053-05-03', '憲法記念日'),
  ('2053-05-04', 'みどりの日'),
  ('2053-05-05', 'こどもの日'),
  ('2053-05-06', '休日'),
  ('2053-07-21', '海の日'),
  ('2053-08-11', '山の日'),
  ('2053-09-15', '敬老の日'),
  ('2053-09-22', '秋分の日'),
  ('2053-10-13', 'スポーツの日'),
  ('2053-11-03', '文化の日'),
  ('2053-11-23', '勤労感謝の日'),
  ('2053-11-24', '休日'),
  ('2054-01-01', '元日'),
  ('2054-01-12', '成人の日'),
  ('2054-02-11', '建国記念の日'),
  ('2054-02-23', '天皇誕生日'),
  ('2054-03-20', '春分の日'),
  ('2054-04-29', '昭和の日'),
  ('2054-05-03', '憲法記念日'),
  ('2054-05-04', 'みどりの日'),
  ('2054-05-05', 'こどもの日'),
  ('2054-05-06', '休日'),
  ('2054-07-20', '海の日'),
  ('2054-08-11', '山の日'),
  ('2054-09-21', '敬老の日'),
  ('2054-09-22', '休日'),
  ('2054-09-23', '秋分の日'),
  ('2054-10-12', 'スポーツの日'),
  ('2054-11-03', '文化の日'),
  ('2054-11-23', '勤労感謝の日'),
  ('2055-01-01', '元日'),
  ('2055-01-11', '成人の日'),
  ('2055-02-11', '建国記念の日'),
  ('2055-02-23', '天皇誕生日'),
  ('2055-03-21', '春分の日'),
  ('2055-03-22', '休日'),
  ('2055-04-29', '昭和の日'),
  ('2055-05-03', '憲法記念日'),
  ('2055-05-04', 'みどりの日'),
  ('2055-05-05', 'こどもの日'),
  ('2055-07-19', '海の日'),
  ('2055-08-11', '山の日'),
  ('2055-09-20', '敬老の日'),
  ('2055-09-23', '秋分の日'),
  ('2055-10-11', 'スポーツの日'),
  ('2055-11-03', '文化の日'),
  ('2055-11-23', '勤労感謝の日'),
  ('2056-01-01', '元日'),
  ('2056-01-10', '成人の日'),
  ('2056-02-11', '建国記念の日'),
  ('2056-02-23', '天皇誕生日'),
  ('2056-03-20', '春分の日'),
  ('2056-04-29', '昭和の日'),
  ('2056-05-03', '憲法記念日'),
  ('2056-05-04', 'みどりの日'),
  ('2056-05-05', 'こどもの日'),
  ('2056-07-17', '海の日'),
  ('2056-08-11', '山の日'),
  ('2056-09-18', '敬老の日'),
  ('2056-09-22', '秋分の日'),
  ('2056-10-09', 'スポーツの日'),
  ('2056-11-03', '文化の日'),
  ('2056-11-23', '勤労感謝の日'),
  ('2057-01-01', '元日'),
  ('2057-01-08', '成人の日'),
  ('2057-02-11', '建国記念の日'),
  ('2057-02-12', '休日'),
  ('2057-02-23', '天皇誕生日'),
  ('2057-03-20', '春分の日'),
  ('2057-04-29', '昭和の日'),
  ('2057-04-30', '休日'),
  ('2057-05-03', '憲法記念日'),
  ('2057-05-04', 'みどりの日'),
  ('2057-05-05', 'こどもの日'),
  ('2057-07-16', '海の日'),
  ('2057-08-11', '山の日'),
  ('2057-09-17', '敬老の日'),
  ('2057-09-22', '秋分の日'),
  ('2057-10-08', 'スポーツの日'),
  ('2057-11-03', '文化の日'),
  ('2057-11-23', '勤労感謝の日'),
  ('2058-01-01', '元日'),
  ('2058-01-14', '成人の日'),
  ('2058-02-11', '建国記念の日'),
  ('2058-02-23', '天皇誕生日'),
  ('2058-03-20', '春分の日'),
  ('2058-04-29', '昭和の日'),
  ('2058-05-03', '憲法記念日'),
  ('2058-05-04', 'みどりの日'),
  ('2058-05-05', 'こどもの日'),
  ('2058-05-06', '休日'),
  ('2058-07-15', '海の日'),
  ('2058-08-11', '山の日'),
  ('2058-08-12', '休日'),
  ('2058-09-16', '敬老の日'),
  ('2058-09-23', '秋分の日'),
  ('2058-10-14', 'スポーツの日'),
  ('2058-11-03', '文化の日'),
  ('2058-11-04', '休日'),
  ('2058-11-23', '勤労感謝の日'),
  ('2059-01-01', '元日'),
  ('2059-01-13', '成人の日'),
  ('2059-02-11', '建国記念の日'),
  ('2059-02-23', '天皇誕生日'),
  ('2059-02-24', '休日'),
  ('2059-03-20', '春分の日'),
  ('2059-04-29', '昭和の日'),
  ('2059-05-03', '憲法記念日'),
  ('2059-05-04', 'みどりの日'),
  ('2059-05-05', 'こどもの日'),
  ('2059-05-06', '休日'),
  ('2059-07-21', '海の日'),
  ('2059-08-11', '山の日'),
  ('2059-09-15', '敬老の日'),
  ('2059-09-23', '秋分の日'),
  ('2059-10-13', 'スポーツの日'),
  ('2059-11-03', '文化の日'),
  ('2059-11-23', '勤労感謝の日'),
  ('2059-11-24', '休日'),
  ('2060-01-01', '元日'),
  ('2060-01-12', '成人の日'),
  ('2060-02-11', '建国記念の日'),
  ('2060-02-23', '天皇誕生日'),
  ('2060-03-20', '春分の日'),
  ('2060-04-29', '昭和の日'),
  ('2060-05-03', '憲法記念日'),
  ('2060-05-04', 'みどりの日'),
  ('2060-05-05', 'こどもの日'),
  ('2060-07-19', '海の日'),
  ('2060-08-11', '山の日'),
  ('2060-09-20', '敬老の日'),
  ('2060-09-21', '休日'),
  ('2060-09-22', '秋分の日'),
  ('2060-10-11', 'スポーツの日'),
  ('2060-11-03', '文化の日'),
  ('2060-11-23', '勤労感謝の日'),
  ('2061-01-01', '元日'),
  ('2061-01-10', '成人の日'),
  ('2061-02-11', '建国記念の日'),
  ('2061-02-23', '天皇誕生日'),
  ('2061-03-20', '春分の日'),
  ('2061-03-21', '休日'),
  ('2061-04-29', '昭和の日'),
  ('2061-05-03', '憲法記念日'),
  ('2061-05-04', 'みどりの日'),
  ('2061-05-05', 'こどもの日'),
  ('2061-07-18', '海の日'),
  ('2061-08-11', '山の日'),
  ('2061-09-19', '敬老の日'),
  ('2061-09-22', '秋分の日'),
  ('2061-10-10', 'スポーツの日'),
  ('2061-11-03', '文化の日'),
  ('2061-11-23', '勤労感謝の日'),
  ('2062-01-01', '元日'),
  ('2062-01-02', '休日'),
  ('2062-01-09', '成人の日'),
  ('2062-02-11', '建国記念の日'),
  ('2062-02-23', '天皇誕生日'),
  ('2062-03-20', '春分の日'),
  ('2062-04-29', '昭和の日'),
  ('2062-05-03', '憲法記念日'),
  ('2062-05-04', 'みどりの日'),
  ('2062-05-05', 'こどもの日'),
  ('2062-07-17', '海の日'),
  ('2062-08-11', '山の日'),
  ('2062-09-18', '敬老の日'),
  ('2062-09-23', '秋分の日'),
  ('2062-10-09', 'スポーツの日'),
  ('2062-11-03', '文化の日'),
  ('2062-11-23', '勤労感謝の日'),
  ('2063-01-01', '元日'),
  ('2063-01-08', '成人の日'),
  ('2063-02-11', '建国記念の日'),
  ('2063-02-12', '休日'),
  ('2063-02-23', '天皇誕生日'),
  ('2063-03-20', '春分の日'),
  ('2063-04-29', '昭和の日'),
  ('2063-04-30', '休日'),
  ('2063-05-03', '憲法記念日'),
  ('2063-05-04', 'みどりの日'),
  ('2063-05-05', 'こどもの日'),
  ('2063-07-16', '海の日'),
  ('2063-08-11', '山の日'),
  ('2063-09-17', '敬老の日'),
  ('2063-09-23', '秋分の日'),
  ('2063-09-24', '休日'),
  ('2063-10-08', 'スポーツの日'),
  ('2063-11-03', '文化の日'),
  ('2063-11-23', '勤労感謝の日'),
  ('2064-01-01', '元日'),
  ('2064-01-14', '成人の日'),
  ('2064-02-11', '建国記念の日'),
  ('2064-02-23', '天皇誕生日'),
  ('2064-03-20', '春分の日'),
  ('2064-04-29', '昭和の日'),
  ('2064-05-03', '憲法記念日'),
  ('2064-05-04', 'みどりの日'),
  ('2064-05-05', 'こどもの日'),
  ('2064-05-06', '休日'),
  ('2064-07-21', '海の日'),
  ('2064-08-11', '山の日'),
  ('2064-09-15', '敬老の日'),
  ('2064-09-22', '秋分の日'),
  ('2064-10-13', 'スポーツの日'),
  ('2064-11-03', '文化の日'),
  ('2064-11-23', '勤労感謝の日'),
  ('2064-11-24', '休日'),
  ('2065-01-01', '元日'),
  ('2065-01-12', '成人の日'),
  ('2065-02-11', '建国記念の日'),
  ('2065-02-23', '天皇誕生日'),
  ('2065-03-20', '春分の日'),
  ('2065-04-29', '昭和の日'),
  ('2065-05-03', '憲法記念日'),
  ('2065-05-04', 'みどりの日'),
  ('2065-05-05', 'こどもの日'),
  ('2065-05-06', '休日'),
  ('2065-07-20', '海の日'),
  ('2065-08-11', '山の日'),
  ('2065-09-21', '敬老の日'),
  ('2065-09-22', '秋分の日'),
  ('2065-10-12', 'スポーツの日'),
  ('2065-11-03', '文化の日'),
  ('2065-11-23', '勤労感謝の日'),
  ('2066-01-01', '元日'),
  ('2066-01-11', '成人の日'),
  ('2066-02-11', '建国記念の日'),
  ('2066-02-23', '天皇誕生日'),
  ('2066-03-20', '春分の日'),
  ('2066-04-29', '昭和の日'),
  ('2066-05-03', '憲法記念日'),
  ('2066-05-04', 'みどりの日'),
  ('2066-05-05', 'こどもの日'),
  ('2066-07-19', '海の日'),
  ('2066-08-11', '山の日'),
  ('2066-09-20', '敬老の日'),
  ('2066-09-23', '秋分の日'),
  ('2066-10-11', 'スポーツの日'),
  ('2066-11-03', '文化の日'),
  ('2066-11-23', '勤労感謝の日'),
  ('2067-01-01', '元日'),
  ('2067-01-10', '成人の日'),
  ('2067-02-11', '建国記念の日'),
  ('2067-02-23', '天皇誕生日'),
  ('2067-03-20', '春分の日'),
  ('2067-03-21', '休日'),
  ('2067-04-29', '昭和の日'),
  ('2067-05-03', '憲法記念日'),
  ('2067-05-04', 'みどりの日'),
  ('2067-05-05', 'こどもの日'),
  ('2067-07-18', '海の日'),
  ('2067-08-11', '山の日'),
  ('2067-09-19', '敬老の日'),
  ('2067-09-23', '秋分の日'),
  ('2067-10-10', 'スポーツの日'),
  ('2067-11-03', '文化の日'),
  ('2067-11-23', '勤労感謝の日'),
  ('2068-01-01', '元日'),
  ('2068-01-02', '休日'),
  ('2068-01-09', '成人の日'),
  ('2068-02-11', '建国記念の日'),
  ('2068-02-23', '天皇誕生日'),
  ('2068-03-20', '春分の日'),
  ('2068-04-29', '昭和の日'),
  ('2068-04-30', '休日'),
  ('2068-05-03', '憲法記念日'),
  ('2068-05-04', 'みどりの日'),
  ('2068-05-05', 'こどもの日'),
  ('2068-07-16', '海の日'),
  ('2068-08-11', '山の日'),
  ('2068-09-17', '敬老の日'),
  ('2068-09-22', '秋分の日'),
  ('2068-10-08', 'スポーツの日'),
  ('2068-11-03', '文化の日'),
  ('2068-11-23', '勤労感謝の日'),
  ('2069-01-01', '元日'),
  ('2069-01-14', '成人の日'),
  ('2069-02-11', '建国記念の日'),
  ('2069-02-23', '天皇誕生日'),
  ('2069-03-20', '春分の日'),
  ('2069-04-29', '昭和の日'),
  ('2069-05-03', '憲法記念日'),
  ('2069-05-04', 'みどりの日'),
  ('2069-05-05', 'こどもの日'),
  ('2069-05-06', '休日'),
  ('2069-07-15', '海の日'),
  ('2069-08-11', '山の日'),
  ('2069-08-12', '休日'),
  ('2069-09-16', '敬老の日'),
  ('2069-09-22', '秋分の日'),
  ('2069-09-23', '休日'),
  ('2069-10-14', 'スポーツの日'),
  ('2069-11-03', '文化の日'),
  ('2069-11-04', '休日'),
  ('2069-11-23', '勤労感謝の日'),
  ('2070-01-01', '元日'),
  ('2070-01-13', '成人の日'),
  ('2070-02-11', '建国記念の日'),
  ('2070-02-23', '天皇誕生日'),
  ('2070-02-24', '休日'),
  ('2070-03-20', '春分の日'),
  ('2070-04-29', '昭和の日'),
  ('2070-05-03', '憲法記念日'),
  ('2070-05-04', 'みどりの日'),
  ('2070-05-05', 'こどもの日'),
  ('2070-05-06', '休日'),
  ('2070-07-21', '海の日'),
  ('2070-08-11', '山の日'),
  ('2070-09-15', '敬老の日'),
  ('2070-09-23', '秋分の日'),
  ('2070-10-13', 'スポーツの日'),
  ('2070-11-03', '文化の日'),
  ('2070-11-23', '勤労感謝の日'),
  ('2070-11-24', '休日'),
  ('2071-01-01', '元日'),
  ('2071-01-12', '成人の日'),
  ('2071-02-11', '建国記念の日'),
  ('2071-02-23', '天皇誕生日'),
  ('2071-03-20', '春分の日'),
  ('2071-04-29', '昭和の日'),
  ('2071-05-03', '憲法記念日'),
  ('2071-05-04', 'みどりの日'),
  ('2071-05-05', 'こどもの日'),
  ('2071-05-06', '休日'),
  ('2071-07-20', '海の日'),
  ('2071-08-11', '山の日'),
  ('2071-09-21', '敬老の日'),
  ('2071-09-22', '休日'),
  ('2071-09-23', '秋分の日'),
  ('2071-10-12', 'スポーツの日'),
  ('2071-11-03', '文化の日'),
  ('2071-11-23', '勤労感謝の日'),
  ('2072-01-01', '元日'),
  ('2072-01-11', '成人の日'),
  ('2072-02-11', '建国記念の日'),
  ('2072-02-23', '天皇誕生日'),
  ('2072-03-20', '春分の日'),
  ('2072-03-21', '休日'),
  ('2072-04-29', '昭和の日'),
  ('2072-05-03', '憲法記念日'),
  ('2072-05-04', 'みどりの日'),
  ('2072-05-05', 'こどもの日'),
  ('2072-07-18', '海の日'),
  ('2072-08-11', '山の日'),
  ('2072-09-19', '敬老の日'),
  ('2072-09-22', '秋分の日'),
  ('2072-10-10', 'スポーツの日'),
  ('2072-11-03', '文化の日'),
  ('2072-11-23', '勤労感謝の日'),
  ('2073-01-01', '元日'),
  ('2073-01-02', '休日'),
  ('2073-01-09', '成人の日'),
  ('2073-02-11', '建国記念の日'),
  ('2073-02-23', '天皇誕生日'),
  ('2073-03-20', '春分の日'),
  ('2073-04-29', '昭和の日'),
  ('2073-05-03', '憲法記念日'),
  ('2073-05-04', 'みどりの日'),
  ('2073-05-05', 'こどもの日'),
  ('2073-07-17', '海の日'),
  ('2073-08-11', '山の日'),
  ('2073-09-18', '敬老の日'),
  ('2073-09-22', '秋分の日'),
  ('2073-10-09', 'スポーツの日'),
  ('2073-11-03', '文化の日'),
  ('2073-11-23', '勤労感謝の日'),
  ('2074-01-01', '元日'),
  ('2074-01-08', '成人の日'),
  ('2074-02-11', '建国記念の日'),
  ('2074-02-12', '休日'),
  ('2074-02-23', '天皇誕生日'),
  ('2074-03-20', '春分の日'),
  ('2074-04-29', '昭和の日'),
  ('2074-04-30', '休日'),
  ('2074-05-03', '憲法記念日'),
  ('2074-05-04', 'みどりの日'),
  ('2074-05-05', 'こどもの日'),
  ('2074-07-16', '海の日'),
  ('2074-08-11', '山の日'),
  ('2074-09-17', '敬老の日'),
  ('2074-09-23', '秋分の日'),
  ('2074-09-24', '休日'),
  ('2074-10-08', 'スポーツの日'),
  ('2074-11-03', '文化の日'),
  ('2074-11-23', '勤労感謝の日'),
  ('2075-01-01', '元日'),
  ('2075-01-14', '成人の日'),
  ('2075-02-11', '建国記念の日'),
  ('2075-02-23', '天皇誕生日'),
  ('2075-03-20', '春分の日'),
  ('2075-04-29', '昭和の日'),
  ('2075-05-03', '憲法記念日'),
  ('2075-05-04', 'みどりの日'),
  ('2075-05-05', 'こどもの日'),
  ('2075-05-06', '休日'),
  ('2075-07-15', '海の日'),
  ('2075-08-11', '山の日'),
  ('2075-08-12', '休日'),
  ('2075-09-16', '敬老の日'),
  ('2075-09-23', '秋分の日'),
  ('2075-10-14', 'スポーツの日'),
  ('2075-11-03', '文化の日'),
  ('2075-11-04', '休日'),
  ('2075-11-23', '勤労感謝の日'),
  ('2076-01-01', '元日'),
  ('2076-01-13', '成人の日'),
  ('2076-02-11', '建国記念の日'),
  ('2076-02-23', '天皇誕生日'),
  ('2076-02-24', '休日'),
  ('2076-03-20', '春分の日'),
  ('2076-04-29', '昭和の日'),
  ('2076-05-03', '憲法記念日'),
  ('2076-05-04', 'みどりの日'),
  ('2076-05-05', 'こどもの日'),
  ('2076-05-06', '休日'),
  ('2076-07-20', '海の日'),
  ('2076-08-11', '山の日'),
  ('2076-09-21', '敬老の日'),
  ('2076-09-22', '秋分の日'),
  ('2076-10-12', 'スポーツの日'),
  ('2076-11-03', '文化の日'),
  ('2076-11-23', '勤労感謝の日'),
  ('2077-01-01', '元日'),
  ('2077-01-11', '成人の日'),
  ('2077-02-11', '建国記念の日'),
  ('2077-02-23', '天皇誕生日'),
  ('2077-03-20', '春分の日'),
  ('2077-04-29', '昭和の日'),
  ('2077-05-03', '憲法記念日'),
  ('2077-05-04', 'みどりの日'),
  ('2077-05-05', 'こどもの日'),
  ('2077-07-19', '海の日'),
  ('2077-08-11', '山の日'),
  ('2077-09-20', '敬老の日'),
  ('2077-09-21', '休日'),
  ('2077-09-22', '秋分の日'),
  ('2077-10-11', 'スポーツの日'),
  ('2077-11-03', '文化の日'),
  ('2077-11-23', '勤労感謝の日'),
  ('2078-01-01', '元日'),
  ('2078-01-10', '成人の日'),
  ('2078-02-11', '建国記念の日'),
  ('2078-02-23', '天皇誕生日'),
  ('2078-03-20', '春分の日'),
  ('2078-03-21', '休日'),
  ('2078-04-29', '昭和の日'),
  ('2078-05-03', '憲法記念日'),
  ('2078-05-04', 'みどりの日'),
  ('2078-05-05', 'こどもの日'),
  ('2078-07-18', '海の日'),
  ('2078-08-11', '山の日'),
  ('2078-09-19', '敬老の日'),
  ('2078-09-22', '秋分の日'),
  ('2078-10-10', 'スポーツの日'),
  ('2078-11-03', '文化の日'),
  ('2078-11-23', '勤労感謝の日'),
  ('2079-01-01', '元日'),
  ('2079-01-02', '休日'),
  ('2079-01-09', '成人の日'),
  ('2079-02-11', '建国記念の日'),
  ('2079-02-23', '天皇誕生日'),
  ('2079-03-20', '春分の日'),
  ('2079-04-29', '昭和の日'),
  ('2079-05-03', '憲法記念日'),
  ('2079-05-04', 'みどりの日'),
  ('2079-05-05', 'こどもの日'),
  ('2079-07-17', '海の日'),
  ('2079-08-11', '山の日'),
  ('2079-09-18', '敬老の日'),
  ('2079-09-23', '秋分の日'),
  ('2079-10-09', 'スポーツの日'),
  ('2079-11-03', '文化の日'),
  ('2079-11-23', '勤労感謝の日'),
  ('2080-01-01', '元日'),
  ('2080-01-08', '成人の日'),
  ('2080-02-11', '建国記念の日'),
  ('2080-02-12', '休日'),
  ('2080-02-23', '天皇誕生日'),
  ('2080-03-20', '春分の日');
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('2080-04-29', '昭和の日'),
  ('2080-05-03', '憲法記念日'),
  ('2080-05-04', 'みどりの日'),
  ('2080-05-05', 'こどもの日'),
  ('2080-05-06', '休日'),
  ('2080-07-15', '海の日'),
  ('2080-08-11', '山の日'),
  ('2080-08-12', '休日'),
  ('2080-09-16', '敬老の日'),
  ('2080-09-22', '秋分の日'),
  ('2080-09-23', '休日'),
  ('2080-10-14', 'スポーツの日'),
  ('2080-11-03', '文化の日'),
  ('2080-11-04', '休日'),
  ('2080-11-23', '勤労感謝の日'),
  ('2081-01-01', '元日'),
  ('2081-01-13', '成人の日'),
  ('2081-02-11', '建国記念の日'),
  ('2081-02-23', '天皇誕生日'),
  ('2081-02-24', '休日'),
  ('2081-03-20', '春分の日'),
  ('2081-04-29', '昭和の日'),
  ('2081-05-03', '憲法記念日'),
  ('2081-05-04', 'みどりの日'),
  ('2081-05-05', 'こどもの日'),
  ('2081-05-06', '休日'),
  ('2081-07-21', '海の日'),
  ('2081-08-11', '山の日'),
  ('2081-09-15', '敬老の日'),
  ('2081-09-22', '秋分の日'),
  ('2081-10-13', 'スポーツの日'),
  ('2081-11-03', '文化の日'),
  ('2081-11-23', '勤労感謝の日'),
  ('2081-11-24', '休日'),
  ('2082-01-01', '元日'),
  ('2082-01-12', '成人の日'),
  ('2082-02-11', '建国記念の日'),
  ('2082-02-23', '天皇誕生日'),
  ('2082-03-20', '春分の日'),
  ('2082-04-29', '昭和の日'),
  ('2082-05-03', '憲法記念日'),
  ('2082-05-04', 'みどりの日'),
  ('2082-05-05', 'こどもの日'),
  ('2082-05-06', '休日'),
  ('2082-07-20', '海の日'),
  ('2082-08-11', '山の日'),
  ('2082-09-21', '敬老の日'),
  ('2082-09-22', '秋分の日'),
  ('2082-10-12', 'スポーツの日'),
  ('2082-11-03', '文化の日'),
  ('2082-11-23', '勤労感謝の日'),
  ('2083-01-01', '元日'),
  ('2083-01-11', '成人の日'),
  ('2083-02-11', '建国記念の日'),
  ('2083-02-23', '天皇誕生日'),
  ('2083-03-20', '春分の日'),
  ('2083-04-29', '昭和の日'),
  ('2083-05-03', '憲法記念日'),
  ('2083-05-04', 'みどりの日'),
  ('2083-05-05', 'こどもの日'),
  ('2083-07-19', '海の日'),
  ('2083-08-11', '山の日'),
  ('2083-09-20', '敬老の日'),
  ('2083-09-23', '秋分の日'),
  ('2083-10-11', 'スポーツの日'),
  ('2083-11-03', '文化の日'),
  ('2083-11-23', '勤労感謝の日'),
  ('2084-01-01', '元日'),
  ('2084-01-10', '成人の日'),
  ('2084-02-11', '建国記念の日'),
  ('2084-02-23', '天皇誕生日'),
  ('2084-03-20', '春分の日'),
  ('2084-04-29', '昭和の日'),
  ('2084-05-03', '憲法記念日'),
  ('2084-05-04', 'みどりの日'),
  ('2084-05-05', 'こどもの日'),
  ('2084-07-17', '海の日'),
  ('2084-08-11', '山の日'),
  ('2084-09-18', '敬老の日'),
  ('2084-09-22', '秋分の日'),
  ('2084-10-09', 'スポーツの日'),
  ('2084-11-03', '文化の日'),
  ('2084-11-23', '勤労感謝の日'),
  ('2085-01-01', '元日'),
  ('2085-01-08', '成人の日'),
  ('2085-02-11', '建国記念の日'),
  ('2085-02-12', '休日'),
  ('2085-02-23', '天皇誕生日'),
  ('2085-03-20', '春分の日'),
  ('2085-04-29', '昭和の日'),
  ('2085-04-30', '休日'),
  ('2085-05-03', '憲法記念日'),
  ('2085-05-04', 'みどりの日'),
  ('2085-05-05', 'こどもの日'),
  ('2085-07-16', '海の日'),
  ('2085-08-11', '山の日'),
  ('2085-09-17', '敬老の日'),
  ('2085-09-22', '秋分の日'),
  ('2085-10-08', 'スポーツの日'),
  ('2085-11-03', '文化の日'),
  ('2085-11-23', '勤労感謝の日'),
  ('2086-01-01', '元日'),
  ('2086-01-14', '成人の日'),
  ('2086-02-11', '建国記念の日'),
  ('2086-02-23', '天皇誕生日'),
  ('2086-03-20', '春分の日'),
  ('2086-04-29', '昭和の日'),
  ('2086-05-03', '憲法記念日'),
  ('2086-05-04', 'みどりの日'),
  ('2086-05-05', 'こどもの日'),
  ('2086-05-06', '休日'),
  ('2086-07-15', '海の日'),
  ('2086-08-11', '山の日'),
  ('2086-08-12', '休日'),
  ('2086-09-16', '敬老の日'),
  ('2086-09-22', '秋分の日'),
  ('2086-09-23', '休日'),
  ('2086-10-14', 'スポーツの日'),
  ('2086-11-03', '文化の日'),
  ('2086-11-04', '休日'),
  ('2086-11-23', '勤労感謝の日'),
  ('2087-01-01', '元日'),
  ('2087-01-13', '成人の日'),
  ('2087-02-11', '建国記念の日'),
  ('2087-02-23', '天皇誕生日'),
  ('2087-02-24', '休日'),
  ('2087-03-20', '春分の日'),
  ('2087-04-29', '昭和の日'),
  ('2087-05-03', '憲法記念日'),
  ('2087-05-04', 'みどりの日'),
  ('2087-05-05', 'こどもの日'),
  ('2087-05-06', '休日'),
  ('2087-07-21', '海の日'),
  ('2087-08-11', '山の日'),
  ('2087-09-15', '敬老の日'),
  ('2087-09-23', '秋分の日'),
  ('2087-10-13', 'スポーツの日'),
  ('2087-11-03', '文化の日'),
  ('2087-11-23', '勤労感謝の日'),
  ('2087-11-24', '休日'),
  ('2088-01-01', '元日'),
  ('2088-01-12', '成人の日'),
  ('2088-02-11', '建国記念の日'),
  ('2088-02-23', '天皇誕生日'),
  ('2088-03-20', '春分の日'),
  ('2088-04-29', '昭和の日'),
  ('2088-05-03', '憲法記念日'),
  ('2088-05-04', 'みどりの日'),
  ('2088-05-05', 'こどもの日'),
  ('2088-07-19', '海の日'),
  ('2088-08-11', '山の日'),
  ('2088-09-20', '敬老の日'),
  ('2088-09-21', '休日'),
  ('2088-09-22', '秋分の日'),
  ('2088-10-11', 'スポーツの日'),
  ('2088-11-03', '文化の日'),
  ('2088-11-23', '勤労感謝の日'),
  ('2089-01-01', '元日'),
  ('2089-01-10', '成人の日'),
  ('2089-02-11', '建国記念の日'),
  ('2089-02-23', '天皇誕生日'),
  ('2089-03-20', '春分の日'),
  ('2089-03-21', '休日'),
  ('2089-04-29', '昭和の日'),
  ('2089-05-03', '憲法記念日'),
  ('2089-05-04', 'みどりの日'),
  ('2089-05-05', 'こどもの日'),
  ('2089-07-18', '海の日'),
  ('2089-08-11', '山の日'),
  ('2089-09-19', '敬老の日'),
  ('2089-09-22', '秋分の日'),
  ('2089-10-10', 'スポーツの日'),
  ('2089-11-03', '文化の日'),
  ('2089-11-23', '勤労感謝の日'),
  ('2090-01-01', '元日'),
  ('2090-01-02', '休日'),
  ('2090-01-09', '成人の日'),
  ('2090-02-11', '建国記念の日'),
  ('2090-02-23', '天皇誕生日'),
  ('2090-03-20', '春分の日'),
  ('2090-04-29', '昭和の日'),
  ('2090-05-03', '憲法記念日'),
  ('2090-05-04', 'みどりの日'),
  ('2090-05-05', 'こどもの日'),
  ('2090-07-17', '海の日'),
  ('2090-08-11', '山の日'),
  ('2090-09-18', '敬老の日'),
  ('2090-09-22', '秋分の日'),
  ('2090-10-09', 'スポーツの日'),
  ('2090-11-03', '文化の日'),
  ('2090-11-23', '勤労感謝の日'),
  ('2091-01-01', '元日'),
  ('2091-01-08', '成人の日'),
  ('2091-02-11', '建国記念の日'),
  ('2091-02-12', '休日'),
  ('2091-02-23', '天皇誕生日'),
  ('2091-03-20', '春分の日'),
  ('2091-04-29', '昭和の日'),
  ('2091-04-30', '休日'),
  ('2091-05-03', '憲法記念日'),
  ('2091-05-04', 'みどりの日'),
  ('2091-05-05', 'こどもの日'),
  ('2091-07-16', '海の日'),
  ('2091-08-11', '山の日'),
  ('2091-09-17', '敬老の日'),
  ('2091-09-23', '秋分の日'),
  ('2091-09-24', '休日'),
  ('2091-10-08', 'スポーツの日'),
  ('2091-11-03', '文化の日'),
  ('2091-11-23', '勤労感謝の日'),
  ('2092-01-01', '元日'),
  ('2092-01-14', '成人の日'),
  ('2092-02-11', '建国記念の日'),
  ('2092-02-23', '天皇誕生日'),
  ('2092-03-19', '春分の日'),
  ('2092-04-29', '昭和の日'),
  ('2092-05-03', '憲法記念日'),
  ('2092-05-04', 'みどりの日'),
  ('2092-05-05', 'こどもの日'),
  ('2092-05-06', '休日'),
  ('2092-07-21', '海の日'),
  ('2092-08-11', '山の日'),
  ('2092-09-15', '敬老の日'),
  ('2092-09-22', '秋分の日'),
  ('2092-10-13', 'スポーツの日'),
  ('2092-11-03', '文化の日'),
  ('2092-11-23', '勤労感謝の日'),
  ('2092-11-24', '休日'),
  ('2093-01-01', '元日'),
  ('2093-01-12', '成人の日'),
  ('2093-02-11', '建国記念の日'),
  ('2093-02-23', '天皇誕生日'),
  ('2093-03-20', '春分の日'),
  ('2093-04-29', '昭和の日'),
  ('2093-05-03', '憲法記念日'),
  ('2093-05-04', 'みどりの日'),
  ('2093-05-05', 'こどもの日'),
  ('2093-05-06', '休日'),
  ('2093-07-20', '海の日'),
  ('2093-08-11', '山の日'),
  ('2093-09-21', '敬老の日'),
  ('2093-09-22', '秋分の日'),
  ('2093-10-12', 'スポーツの日'),
  ('2093-11-03', '文化の日'),
  ('2093-11-23', '勤労感謝の日'),
  ('2094-01-01', '元日'),
  ('2094-01-11', '成人の日'),
  ('2094-02-11', '建国記念の日'),
  ('2094-02-23', '天皇誕生日'),
  ('2094-03-20', '春分の日'),
  ('2094-04-29', '昭和の日'),
  ('2094-05-03', '憲法記念日'),
  ('2094-05-04', 'みどりの日'),
  ('2094-05-05', 'こどもの日'),
  ('2094-07-19', '海の日'),
  ('2094-08-11', '山の日'),
  ('2094-09-20', '敬老の日'),
  ('2094-09-21', '休日'),
  ('2094-09-22', '秋分の日'),
  ('2094-10-11', 'スポーツの日'),
  ('2094-11-03', '文化の日'),
  ('2094-11-23', '勤労感謝の日'),
  ('2095-01-01', '元日'),
  ('2095-01-10', '成人の日'),
  ('2095-02-11', '建国記念の日'),
  ('2095-02-23', '天皇誕生日'),
  ('2095-03-20', '春分の日'),
  ('2095-03-21', '休日'),
  ('2095-04-29', '昭和の日'),
  ('2095-05-03', '憲法記念日'),
  ('2095-05-04', 'みどりの日'),
  ('2095-05-05', 'こどもの日'),
  ('2095-07-18', '海の日'),
  ('2095-08-11', '山の日'),
  ('2095-09-19', '敬老の日'),
  ('2095-09-23', '秋分の日'),
  ('2095-10-10', 'スポーツの日'),
  ('2095-11-03', '文化の日'),
  ('2095-11-23', '勤労感謝の日'),
  ('2096-01-01', '元日'),
  ('2096-01-02', '休日'),
  ('2096-01-09', '成人の日'),
  ('2096-02-11', '建国記念の日'),
  ('2096-02-23', '天皇誕生日'),
  ('2096-03-19', '春分の日'),
  ('2096-04-29', '昭和の日'),
  ('2096-04-30', '休日'),
  ('2096-05-03', '憲法記念日'),
  ('2096-05-04', 'みどりの日'),
  ('2096-05-05', 'こどもの日'),
  ('2096-07-16', '海の日'),
  ('2096-08-11', '山の日'),
  ('2096-09-17', '敬老の日'),
  ('2096-09-22', '秋分の日'),
  ('2096-10-08', 'スポーツの日'),
  ('2096-11-03', '文化の日'),
  ('2096-11-23', '勤労感謝の日'),
  ('2097-01-01', '元日'),
  ('2097-01-14', '成人の日'),
  ('2097-02-11', '建国記念の日'),
  ('2097-02-23', '天皇誕生日'),
  ('2097-03-20', '春分の日'),
  ('2097-04-29', '昭和の日'),
  ('2097-05-03', '憲法記念日'),
  ('2097-05-04', 'みどりの日'),
  ('2097-05-05', 'こどもの日'),
  ('2097-05-06', '休日'),
  ('2097-07-15', '海の日'),
  ('2097-08-11', '山の日'),
  ('2097-08-12', '休日'),
  ('2097-09-16', '敬老の日'),
  ('2097-09-22', '秋分の日'),
  ('2097-09-23', '休日'),
  ('2097-10-14', 'スポーツの日'),
  ('2097-11-03', '文化の日'),
  ('2097-11-04', '休日'),
  ('2097-11-23', '勤労感謝の日'),
  ('2098-01-01', '元日'),
  ('2098-01-13', '成人の日'),
  ('2098-02-11', '建国記念の日'),
  ('2098-02-23', '天皇誕生日'),
  ('2098-02-24', '休日'),
  ('2098-03-20', '春分の日'),
  ('2098-04-29', '昭和の日'),
  ('2098-05-03', '憲法記念日'),
  ('2098-05-04', 'みどりの日'),
  ('2098-05-05', 'こどもの日'),
  ('2098-05-06', '休日'),
  ('2098-07-21', '海の日'),
  ('2098-08-11', '山の日'),
  ('2098-09-15', '敬老の日'),
  ('2098-09-22', '秋分の日'),
  ('2098-10-13', 'スポーツの日'),
  ('2098-11-03', '文化の日'),
  ('2098-11-23', '勤労感謝の日'),
  ('2098-11-24', '休日'),
  ('2099-01-01', '元日'),
  ('2099-01-12', '成人の日'),
  ('2099-02-11', '建国記念の日'),
  ('2099-02-23', '天皇誕生日'),
  ('2099-03-20', '春分の日'),
  ('2099-04-29', '昭和の日'),
  ('2099-05-03', '憲法記念日'),
  ('2099-05-04', 'みどりの日'),
  ('2099-05-05', 'こどもの日'),
  ('2099-05-06', '休日'),
  ('2099-07-20', '海の日'),
  ('2099-08-11', '山の日'),
  ('2099-09-21', '敬老の日'),
  ('2099-09-22', '休日'),
  ('2099-09-23', '秋分の日'),
  ('2099-10-12', 'スポーツの日'),
  ('2099-11-03', '文化の日'),
  ('2099-11-23', '勤労感謝の日');

