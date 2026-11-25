package com.craft.studio.controller;

import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.config.OpLog;
import com.craft.studio.service.OrderService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/**
 * 作品订单（需求文档 5.3 POST /api/artwork/order）。
 * 路径按文档放在 /api/artwork/order 下，避免和 /api/artwork/{id} 抢匹配。
 */
@RestController
@RequestMapping("/api/artwork/order")
public class OrderController {

    @Autowired private OrderService orderService;

    /** 购买作品 */
    @PostMapping
    @OpLog(module = "作品订单", action = "下单购买")
    public Result<Map<String, Object>> create(@RequestBody Map<String, Object> body) {
        Long artworkId = Long.valueOf(String.valueOf(body.get("artworkId")));
        return Result.ok(orderService.create(artworkId));
    }

    @PostMapping("/{id}/pay")
    @OpLog(module = "作品订单", action = "支付订单")
    public Result<Void> pay(@PathVariable Long id) {
        orderService.pay(id);
        return Result.ok();
    }

    @PostMapping("/{id}/ship")
    @OpLog(module = "作品订单", action = "订单发货")
    public Result<Void> ship(@PathVariable Long id, @RequestBody Map<String, String> body) {
        orderService.ship(id, body.get("expressNo"));
        return Result.ok();
    }

    @PostMapping("/{id}/finish")
    @OpLog(module = "作品订单", action = "确认完成")
    public Result<Map<String, Object>> finish(@PathVariable Long id) {
        return Result.ok(orderService.finish(id));
    }

    @GetMapping("/page")
    public Result<PageResult<Map<String, Object>>> page(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) Integer status) {
        return Result.ok(orderService.page(page, size, keyword, status));
    }

    /** 我买到的作品 */
    @GetMapping("/mine")
    public Result<PageResult<Map<String, Object>>> mine(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) Integer status) {
        return Result.ok(orderService.mine(page, size, status));
    }

    @GetMapping("/{id}")
    public Result<Map<String, Object>> detail(@PathVariable Long id) {
        return Result.ok(orderService.detail(id));
    }
}
