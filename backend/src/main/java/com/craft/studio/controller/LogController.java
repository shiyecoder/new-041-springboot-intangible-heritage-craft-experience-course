package com.craft.studio.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.entity.SysOperationLog;
import com.craft.studio.mapper.SysOperationLogMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

/** 操作日志（需求文档 6：关键写操作入 sys_operation_log） */
@RestController
@RequestMapping("/api/log")
public class LogController {

    @Autowired private SysOperationLogMapper logMapper;

    @GetMapping("/list")
    public Result<PageResult<SysOperationLog>> list(@RequestParam(defaultValue = "1") int page,
                                                    @RequestParam(defaultValue = "10") int size,
                                                    @RequestParam(required = false) String module,
                                                    @RequestParam(required = false) String keyword) {
        UserContext.requireRole("operator");
        QueryWrapper<SysOperationLog> w = new QueryWrapper<>();
        if (module != null && !module.isEmpty()) w.eq("module", module);
        if (keyword != null && !keyword.isEmpty()) {
            w.and(x -> x.like("action", keyword).or().like("operator_name", keyword).or().like("request_uri", keyword));
        }
        w.orderByDesc("create_time");
        return Result.ok(PageResult.of(logMapper.selectPage(new Page<>(page, size), w)));
    }
}
