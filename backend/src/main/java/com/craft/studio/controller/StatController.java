package com.craft.studio.controller;

import com.craft.studio.common.Result;
import com.craft.studio.service.StatService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/** 统计接口：运营看板、课程统计、各角色工作台 */
@RestController
@RequestMapping("/api/stat")
public class StatController {

    @Autowired private StatService statService;

    /** 运营看板：6 个 KPI + 6 组图表 */
    @GetMapping("/dashboard")
    public Result<Map<String, Object>> dashboard() {
        com.craft.studio.common.UserContext.requireRole("operator");
        return Result.ok(statService.dashboard());
    }

    /** 课程统计（需求文档 5.3 GET /api/stat/course）：报名数、核销率 */
    @GetMapping("/course")
    public Result<Map<String, Object>> course(@RequestParam(required = false) String month) {
        return Result.ok(statService.courseStat(month));
    }

    /** 工作台数字：三种角色各一套 */
    @GetMapping("/workbench")
    public Result<Map<String, Object>> workbench() {
        return Result.ok(statService.workbench());
    }
}
