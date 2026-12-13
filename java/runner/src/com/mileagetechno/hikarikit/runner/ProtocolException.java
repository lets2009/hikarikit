package com.mileagetechno.hikarikit.runner;

/** 取り決め違反（引数の形・数の誤り）。!PROTOCOL で返す。 */
final class ProtocolException extends Exception {
    private static final long serialVersionUID = 1L;

    ProtocolException(String message) {
        super(message);
    }
}
