// Package hkencoding は文字コードの変換モジュール（encoding）: UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。
//
// フォルダ名は encoding（モジュールの id）、パッケージ名は標準の encoding と紛れないよう hkencoding。
// CP932・EBCDIC の表は tables.go（tools/embed_encoding.py の生成物。手で編集しない）で、実行時に data/ は読まない。
// 言語・OS の文字コード変換機能は使わない。位置は文字列なら「文字（コードポイント）の 0 始まり」、バイト列なら「バイトの 0 始まり」。
// 設計書 docs/encoding-design.md・説明書 docs/encoding.md、手本は Python 版 python/hikarikit/encoding/。
package hkencoding
