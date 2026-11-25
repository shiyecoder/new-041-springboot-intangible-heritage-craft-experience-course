package com.craft.studio.controller;

import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.service.BookingService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/** 约课（需求文档 3.1、5.3 /api/booking/**） */
@RestController
@RequestMapping("/api/booking")
public class BookingController {

    @Autowired private BookingService bookingService;

    /** 报价：不落库，确认页展示用 */
    @PostMapping("/quote")
    public Result<Map<String, Object>> quote(@RequestBody Map<String, Object> body) {
        Long slotId = Long.valueOf(String.valueOf(body.get("slotId")));
        Integer qty = body.get("qty") == null ? 1 : Integer.parseInt(String.valueOf(body.get("qty")));
        @SuppressWarnings("unchecked")
        List<Map<String, Object>> materials = (List<Map<String, Object>>) body.get("materials");
        return Result.ok(bookingService.quote(slotId, qty, materials));
    }

    /** 约课下单（需求文档 5.3 POST /api/booking） */
    @PostMapping
    @OpLog(module = "课程约课", action = "学员约课")
    public Result<Map<String, Object>> create(@RequestBody Map<String, Object> body) {
        Long slotId = Long.valueOf(String.valueOf(body.get("slotId")));
        Integer qty = body.get("qty") == null ? 1 : Integer.parseInt(String.valueOf(body.get("qty")));
        @SuppressWarnings("unchecked")
        List<Map<String, Object>> materials = (List<Map<String, Object>>) body.get("materials");
        return Result.ok(bookingService.create(slotId,
                (String) body.get("studentName"),
                (String) body.get("phone"),
                qty, materials,
                (String) body.get("remark")));
    }

    /** 到店核销（需求文档 5.3 POST /api/booking/{no}/verify） */
    @PostMapping("/{no}/verify")
    @OpLog(module = "授课核销", action = "到店核销")
    public Result<Map<String, Object>> verify(@PathVariable String no) {
        UserContext.requireRole("operator", "inheritor");
        return Result.ok(bookingService.verify(no));
    }

    @PutMapping("/{id}/cancel")
    @OpLog(module = "课程约课", action = "取消约课")
    public Result<Map<String, Object>> cancel(@PathVariable Long id, @RequestBody(required = false) Map<String, String> body) {
        return Result.ok(bookingService.cancel(id, body == null ? null : body.get("reason")));
    }

    @GetMapping("/{id}/cancel-preview")
    public Result<Map<String, Object>> cancelPreview(@PathVariable Long id) {
        return Result.ok(bookingService.cancelPreview(id));
    }

    @PutMapping("/{id}/no-show")
    @OpLog(module = "授课核销", action = "标记爽约")
    public Result<Void> noShow(@PathVariable Long id, @RequestBody(required = false) Map<String, String> body) {
        UserContext.requireRole("operator", "inheritor");
        bookingService.noShow(id, body == null ? null : body.get("remark"));
        return Result.ok();
    }

    @GetMapping("/page")
    public Result<PageResult<Map<String, Object>>> page(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) Long courseId,
                                                        @RequestParam(required = false) Integer status,
                                                        @RequestParam(required = false) String startDate,
                                                        @RequestParam(required = false) String endDate) {
        Long inheritorId = UserContext.isInheritor() ? UserContext.id() : null;
        return Result.ok(bookingService.page(page, size, keyword, courseId, status, inheritorId, startDate, endDate));
    }

    @GetMapping("/mine")
    public Result<PageResult<Map<String, Object>>> mine(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) Integer status) {
        return Result.ok(bookingService.mine(page, size, status));
    }

    @GetMapping("/{id}")
    public Result<Map<String, Object>> detail(@PathVariable Long id) {
        return Result.ok(bookingService.detail(id));
    }
}
