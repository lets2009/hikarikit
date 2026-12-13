Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Money

    ''' <summary>端数処理の方法。数値は C 版・Java 版・COBOL 版などと同じ</summary>
    Public Enum Rounding

        ''' <summary>切り捨て（0 に近いほうへ。-1.5 → -1）</summary>
        Down = 0

        ''' <summary>四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）</summary>
        HalfUp = 1

        ''' <summary>切り上げ（0 から遠いほうへ。-1.2 → -2）</summary>
        Up = 2

        ''' <summary>銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）</summary>
        HalfEven = 3
    End Enum

End Namespace
