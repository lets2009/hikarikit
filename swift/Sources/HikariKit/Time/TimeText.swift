// 時刻モジュールの共通の読み取り（内部用）

enum TimeText {
    /// 全角の英数字を半角にして、前後の空白（半角の空白・タブ・CR・LF）を取る
    static func read(_ text: String) -> Cps {
        Txt.stripWs(cps(Bz.fullwidthAsciiToHalf(text)))
    }
}
