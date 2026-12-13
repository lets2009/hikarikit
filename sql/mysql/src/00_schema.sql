-- JP Hikari Kit SQL 版（MySQL 8.0 以上）: データベースの作成
-- MariaDB は対象外（ストアド関数の書き方・JSON・文字コードの扱いが異なる）。
-- 文字は utf8mb4・照合順序は utf8mb4_0900_bin（全角・半角や大文字・小文字を区別して比べるため）。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
CREATE DATABASE IF NOT EXISTS hikarikit DEFAULT CHARACTER SET utf8mb4 DEFAULT COLLATE utf8mb4_0900_bin;
