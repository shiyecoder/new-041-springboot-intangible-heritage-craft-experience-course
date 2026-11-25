package com.craft.studio.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.BizException;
import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.entity.SysNotice;
import com.craft.studio.mapper.SysNoticeMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDateTime;
import java.util.List;

/** 公告（需求文档 4.3 sys_notice、5.2 GET /api/notice/list） */
@RestController
@RequestMapping("/api/notice")
public class NoticeController {

    @Autowired private SysNoticeMapper noticeMapper;

    @GetMapping("/list")
    public Result<PageResult<SysNotice>> list(@RequestParam(defaultValue = "1") int page,
                                              @RequestParam(defaultValue = "10") int size,
                                              @RequestParam(required = false) Integer status,
                                              @RequestParam(required = false) String keyword) {
        QueryWrapper<SysNotice> w = new QueryWrapper<>();
        if (status != null) w.eq("publish_status", status);
        if (keyword != null && !keyword.isEmpty()) w.like("title", keyword);
        w.orderByDesc("create_time");
        return Result.ok(PageResult.of(noticeMapper.selectPage(new Page<>(page, size), w)));
    }

    /** 门户首屏取最新已发布公告 */
    @GetMapping("/latest")
    public Result<List<SysNotice>> latest() {
        return Result.ok(noticeMapper.selectList(new QueryWrapper<SysNotice>()
                .eq("publish_status", 1).orderByDesc("publish_at").last("limit 4")));
    }

    @GetMapping("/{id}")
    public Result<SysNotice> detail(@PathVariable Long id) {
        return Result.ok(noticeMapper.selectById(id));
    }

    @PostMapping
    @OpLog(module = "公告管理", action = "新增公告")
    public Result<SysNotice> add(@RequestBody SysNotice body) {
        UserContext.requireRole("operator");
        if (body.getTitle() == null || body.getTitle().trim().isEmpty()) throw new BizException("请填写公告标题");
        if (body.getContent() == null || body.getContent().trim().isEmpty()) throw new BizException("请填写公告正文");
        if (body.getPublishStatus() == null) body.setPublishStatus(0);
        if (body.getPublishStatus() == 1) body.setPublishAt(LocalDateTime.now());
        body.setCreateBy(UserContext.id());
        noticeMapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "公告管理", action = "修改公告")
    public Result<SysNotice> update(@PathVariable Long id, @RequestBody SysNotice body) {
        UserContext.requireRole("operator");
        body.setId(id);
        if (body.getPublishStatus() != null && body.getPublishStatus() == 1 && body.getPublishAt() == null) {
            body.setPublishAt(LocalDateTime.now());
        }
        noticeMapper.updateById(body);
        return Result.ok(body);
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "公告管理", action = "删除公告")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("operator");
        noticeMapper.deleteById(id);
        return Result.ok();
    }
}
