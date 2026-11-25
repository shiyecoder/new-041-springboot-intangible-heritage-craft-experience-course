package com.craft.studio.common;

/**
 * 统一响应结构：{ code, message, data }
 * 业务失败一律用 4xx + 明确 message，不用 200 包裹错误（需求文档 5.1）。
 */
public class Result<T> {
    private int code;
    private String message;
    private T data;

    public Result() {}

    public Result(int code, String message, T data) {
        this.code = code;
        this.message = message;
        this.data = data;
    }

    public static <T> Result<T> ok(T data) { return new Result<>(200, "success", data); }
    public static <T> Result<T> ok() { return new Result<>(200, "success", null); }
    public static <T> Result<T> fail(int code, String message) { return new Result<>(code, message, null); }

    public int getCode() { return code; }
    public void setCode(int code) { this.code = code; }
    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }
    public T getData() { return data; }
    public void setData(T data) { this.data = data; }
}
