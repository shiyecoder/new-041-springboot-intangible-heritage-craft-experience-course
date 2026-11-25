package com.craft.studio.controller;

import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.service.OrderService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/** 分成结算（需求文档 3.3 分成结算，作者 70% / 工坊 30%） */
@RestController
@RequestMapping("/api/settlement")
public class SettlementController {

    @Autowired private OrderService orderService;

    @GetMapping("/page")
    public Result<PageResult<Map<String, Object>>> page(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) Integer status,
                                                        @RequestParam(required = false) String keyword) {
        return Result.ok(orderService.settlePage(page, size, status, keyword));
    }

    @GetMapping("/summary")
    public Result<Map<String, Object>> summary() {
        return Result.ok(orderService.settleSummary());
    }

    /** 标记已结算（线下打款后回填单号） */
    @PutMapping("/{id}/settle")
    @OpLog(module = "分成结算", action = "结算打款")
    public Result<Void> settle(@PathVariable Long id) {
        UserContext.requireRole("operator");
        orderService.settle(id);
        return Result.ok();
    }
}
