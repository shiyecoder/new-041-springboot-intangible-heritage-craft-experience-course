package com.craft.studio.controller;

import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.entity.CourseSlot;
import com.craft.studio.mapper.CourseSlotMapper;
import com.craft.studio.service.CourseService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/** 开课时段 / 排期（需求文档 3.3 排期管理、5.3 /api/slot/available） */
@RestController
@RequestMapping("/api/slot")
public class SlotController {

    @Autowired private CourseService courseService;
    @Autowired private CourseSlotMapper slotMapper;

    /** 可约时段（需求文档 5.3） */
    @GetMapping("/available")
    public Result<List<Map<String, Object>>> available(@RequestParam Long courseId,
                                                       @RequestParam(required = false) String month) {
        return Result.ok(courseService.availableSlots(courseId, month));
    }

    /** 管理端时段分页；传承人只看自己的课 */
    @GetMapping("/page")
    public Result<PageResult<Map<String, Object>>> page(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) Long courseId,
                                                        @RequestParam(required = false) Integer status,
                                                        @RequestParam(required = false) String month) {
        Long inheritorId = UserContext.isInheritor() ? UserContext.id() : null;
        return Result.ok(courseService.slotPage(page, size, courseId, inheritorId, status, month));
    }

    @PostMapping
    @OpLog(module = "排期管理", action = "新增场次")
    public Result<CourseSlot> add(@RequestBody Map<String, Object> body) {
        return Result.ok(courseService.saveSlot(body, UserContext.id(), UserContext.role()));
    }

    @PutMapping("/{id}")
    @OpLog(module = "排期管理", action = "调整场次")
    public Result<CourseSlot> update(@PathVariable Long id, @RequestBody Map<String, Object> body) {
        body.put("id", id);
        return Result.ok(courseService.saveSlot(body, UserContext.id(), UserContext.role()));
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "排期管理", action = "删除场次")
    public Result<Void> remove(@PathVariable Long id) {
        CourseSlot s = slotMapper.selectById(id);
        if (s != null && s.getBooked() != null && s.getBooked() > 0) {
            throw new com.craft.studio.common.BizException("该场次已有学员报名，不能删除");
        }
        slotMapper.deleteById(id);
        return Result.ok();
    }

    /** 手动重算状态：满员 / 已结束，便于排期页纠正历史数据 */
    @PutMapping("/{id}/recompute")
    public Result<Void> recompute(@PathVariable Long id) {
        courseService.recomputeStatus(id);
        return Result.ok();
    }
}
