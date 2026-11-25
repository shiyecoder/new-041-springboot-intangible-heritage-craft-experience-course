package com.craft.studio.controller;

import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.entity.CraftCourse;
import com.craft.studio.mapper.CraftCourseMapper;
import com.craft.studio.service.CourseService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.*;

/** 体验课程（需求文档 5.3 /api/course/**） */
@RestController
@RequestMapping("/api/course")
public class CourseController {

    @Autowired private CourseService courseService;
    @Autowired private CraftCourseMapper courseMapper;

    /** 管理端分页 */
    @GetMapping("/page")
    public Result<PageResult<Map<String, Object>>> page(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) String craftType,
                                                        @RequestParam(required = false) Integer difficulty,
                                                        @RequestParam(required = false) Integer status) {
        return Result.ok(courseService.page(page, size, keyword, craftType, difficulty, status));
    }

    /** 课程列表（需求文档 5.3 GET /api/course/list） */
    @GetMapping("/list")
    public Result<List<Map<String, Object>>> list(@RequestParam(required = false) String craftType,
                                                  @RequestParam(required = false) Integer difficulty,
                                                  @RequestParam(required = false) Integer maxDuration,
                                                  @RequestParam(required = false) String keyword) {
        return Result.ok(courseService.publicList(craftType, difficulty, maxDuration, keyword));
    }

    /** 工艺类型去重清单，供筛选下拉用 */
    @GetMapping("/types")
    public Result<List<String>> types() {
        List<String> list = new ArrayList<>();
        for (CraftCourse c : courseMapper.selectList(null)) {
            if (!list.contains(c.getCraftType())) list.add(c.getCraftType());
        }
        return Result.ok(list);
    }

    @GetMapping("/{id}")
    public Result<Map<String, Object>> detail(@PathVariable Long id) {
        return Result.ok(courseService.detail(id));
    }

    @PostMapping
    @OpLog(module = "课程管理", action = "新增课程")
    public Result<CraftCourse> add(@RequestBody CraftCourse body) {
        UserContext.requireRole("operator");
        return Result.ok(courseService.save(body));
    }

    @PutMapping("/{id}")
    @OpLog(module = "课程管理", action = "修改课程")
    public Result<CraftCourse> update(@PathVariable Long id, @RequestBody CraftCourse body) {
        UserContext.requireRole("operator");
        body.setId(id);
        return Result.ok(courseService.save(body));
    }

    @PutMapping("/{id}/status")
    @OpLog(module = "课程管理", action = "课程上下架")
    public Result<Void> status(@PathVariable Long id, @RequestParam Integer status) {
        UserContext.requireRole("operator");
        CraftCourse c = new CraftCourse();
        c.setId(id);
        c.setStatus(status);
        courseMapper.updateById(c);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "课程管理", action = "删除课程")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("operator");
        courseMapper.deleteById(id);
        return Result.ok();
    }
}
