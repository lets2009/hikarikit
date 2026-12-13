<?php

declare(strict_types=1);

// JP Hikari Kit は 64 ビット整数（PHP_INT_SIZE = 8）を前提にしています。
// 32 ビット版の PHP では、金額・税金などの桁あふれを検出できないため、読み込み時に止めます。
if (PHP_INT_SIZE !== 8) {
    throw new \RuntimeException('JP Hikari Kit には 64 ビット版の PHP が必要です（PHP_INT_SIZE=' . PHP_INT_SIZE . '）');
}
