package com.craft.studio.controller;

import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.service.ArtworkService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

/** 作品：上传、作品墙、寄售、审核、点赞、点评（需求文档 3.2、5.3） */
@RestController
@RequestMapping("/api/artwork")
public class ArtworkController {

    @Autowired private ArtworkService artworkService;

    /** 上传作品（需求文档 5.3 POST /api/artwork） */
    @PostMapping
    @OpLog(module = "作品墙", action = "上传作品")
    public Result<Map<String, Object>> create(@RequestBody Map<String, Object> body) {
        @SuppressWarnings("unchecked")
        List<String> images = (List<String>) body.get("images");
        Long bookingId = body.get("bookingId") == null ? null : Long.valueOf(String.valueOf(body.get("bookingId")));
        Integer used = body.get("usedMinutes") == null ? null : Integer.parseInt(String.valueOf(body.get("usedMinutes")));
        return Result.ok(artworkService.create(UserContext.id(), (String) body.get("title"), images,
                (String) body.get("craftType"), used, bookingId, (String) body.get("remark")));
    }

    /** 作品墙：公开排序，按工艺与热度（需求文档 3.2） */
    @GetMapping("/wall")
    public Result<PageResult<Map<String, Object>>> wall(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "20") int size,
                                                        @RequestParam(required = false) String craftType,
                                                        @RequestParam(required = false) String sort) {
        return Result.ok(artworkService.wall(craftType, sort, page, size));
    }

    @GetMapping("/mine")
    public Result<PageResult<Map<String, Object>>> mine(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) Integer consignStatus) {
        return Result.ok(artworkService.mine(page, size, consignStatus));
    }

    @GetMapping("/page")
    public Result<PageResult<Map<String, Object>>> page(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) String craftType,
                                                        @RequestParam(required = false) Integer consignStatus,
                                                        @RequestParam(required = false) Integer status) {
        return Result.ok(artworkService.page(page, size, keyword, craftType, consignStatus, status));
    }

    /** 传承人待点评列表 */
    @GetMapping("/review-list")
    public Result<PageResult<Map<String, Object>>> reviewList(@RequestParam(defaultValue = "1") int page,
                                                              @RequestParam(defaultValue = "10") int size,
                                                              @RequestParam(required = false) Integer rated) {
        UserContext.requireRole("inheritor", "operator");
        return Result.ok(artworkService.reviewList(page, size, rated));
    }

    /** 申请寄售并定价（需求文档 5.3 PUT /api/artwork/{id}/consign） */
    @PutMapping("/{id}/consign")
    @OpLog(module = "作品寄售", action = "申请寄售")
    public Result<Void> consign(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        BigDecimal price = new BigDecimal(String.valueOf(body.get("price")));
        artworkService.consign(id, price);
        return Result.ok();
    }

    /** 工坊审核定价（需求文档 3.4 第 2 条） */
    @PutMapping("/{id}/review")
    @OpLog(module = "作品审核", action = "寄售审核")
    public Result<Void> review(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        boolean pass = body.get("pass") == null || Boolean.parseBoolean(String.valueOf(body.get("pass")));
        BigDecimal price = body.get("price") == null ? null : new BigDecimal(String.valueOf(body.get("price")));
        artworkService.review(id, pass, price, body.get("reason") == null ? null : String.valueOf(body.get("reason")));
        return Result.ok();
    }

    /** 传承人点评（1-5 星 + 评语） */
    @PutMapping("/{id}/comment")
    @OpLog(module = "作品点评", action = "传承人点评")
    public Result<Void> comment(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        Integer rating = body.get("rating") == null ? null : Integer.parseInt(String.valueOf(body.get("rating")));
        artworkService.comment(id, rating, body.get("comment") == null ? null : String.valueOf(body.get("comment")));
        return Result.ok();
    }

    @PostMapping("/{id}/like")
    public Result<Map<String, Object>> like(@PathVariable Long id) {
        return Result.ok(artworkService.toggleLike(id));
    }

    @GetMapping("/{id}")
    public Result<Map<String, Object>> detail(@PathVariable Long id) {
        return Result.ok(artworkService.detail(id));
    }
}
