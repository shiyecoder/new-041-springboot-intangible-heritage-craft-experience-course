package com.craft.studio.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.BizException;
import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.entity.CraftCourse;
import com.craft.studio.entity.CourseSlot;
import com.craft.studio.entity.Material;
import com.craft.studio.entity.MaterialUse;
import com.craft.studio.mapper.CraftCourseMapper;
import com.craft.studio.mapper.CourseSlotMapper;
import com.craft.studio.mapper.MaterialMapper;
import com.craft.studio.mapper.MaterialUseMapper;
import com.craft.studio.service.CourseService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;

/** 课堂材料消耗登记与按课程统计（需求文档 3.3 材料成本） */
@RestController
@RequestMapping("/api/material-use")
public class MaterialUseController {

    @Autowired private MaterialUseMapper useMapper;
    @Autowired private MaterialMapper materialMapper;
    @Autowired private CraftCourseMapper courseMapper;
    @Autowired private CourseSlotMapper slotMapper;
    @Autowired private CourseService courseService;

    @GetMapping("/page")
    public Result<PageResult<Map<String, Object>>> page(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) Long courseId) {
        QueryWrapper<MaterialUse> w = new QueryWrapper<>();
        if (courseId != null) w.eq("course_id", courseId);
        if (UserContext.isInheritor()) {
            List<Long> ids = courseService.ownCourseIds(UserContext.id());
            if (ids.isEmpty()) return Result.ok(PageResult.of(new ArrayList<>(), 0, page, size));
            w.in("course_id", ids);
        }
        w.orderByDesc("create_time");
        Page<MaterialUse> p = useMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (MaterialUse u : p.getRecords()) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("id", u.getId());
            m.put("courseId", u.getCourseId());
            CraftCourse c = u.getCourseId() == null ? null : courseMapper.selectById(u.getCourseId());
            m.put("courseName", c == null ? "-" : c.getName());
            m.put("craftType", c == null ? "-" : c.getCraftType());
            m.put("materialName", u.getMaterialName());
            m.put("qty", u.getQty());
            m.put("cost", u.getCost());
            m.put("recorderName", u.getRecorderName());
            m.put("remark", u.getRemark());
            m.put("createTime", u.getCreateTime());
            rows.add(m);
        }
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    /** 按课程汇总材料成本：一个课程一行，含场次与人均成本 */
    @GetMapping("/summary")
    public Result<List<Map<String, Object>>> summary(@RequestParam(required = false) String month) {
        List<MaterialUse> all = useMapper.selectList(null);
        Map<Long, BigDecimal> costMap = new LinkedHashMap<>();
        Map<Long, Integer> qtyMap = new LinkedHashMap<>();
        for (MaterialUse u : all) {
            if (month != null && !month.isEmpty() && u.getCreateTime() != null
                    && !u.getCreateTime().toString().startsWith(month)) continue;
            if (UserContext.isInheritor()) {
                CraftCourse c = courseMapper.selectById(u.getCourseId());
                if (c == null || !Objects.equals(c.getInheritorId(), UserContext.id())) continue;
            }
            costMap.merge(u.getCourseId(), u.getCost() == null ? BigDecimal.ZERO : u.getCost(), BigDecimal::add);
            qtyMap.merge(u.getCourseId(), u.getQty() == null ? 0 : u.getQty(), Integer::sum);
        }
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Map.Entry<Long, BigDecimal> e : costMap.entrySet()) {
            CraftCourse c = courseMapper.selectById(e.getKey());
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("courseId", e.getKey());
            m.put("courseName", c == null ? "已删除课程" : c.getName());
            m.put("craftType", c == null ? "-" : c.getCraftType());
            m.put("cost", e.getValue());
            m.put("qty", qtyMap.getOrDefault(e.getKey(), 0));
            long slots = slotMapper.selectCount(new QueryWrapper<CourseSlot>().eq("course_id", e.getKey()));
            m.put("slots", slots);
            m.put("avgCost", slots == 0 ? BigDecimal.ZERO
                    : e.getValue().divide(BigDecimal.valueOf(slots), 2, java.math.RoundingMode.HALF_UP));
            rows.add(m);
        }
        rows.sort((a, b) -> ((BigDecimal) b.get("cost")).compareTo((BigDecimal) a.get("cost")));
        return Result.ok(rows);
    }

    /** 登记一次课堂材料消耗（传承人授课后录入） */
    @PostMapping
    @OpLog(module = "材料消耗", action = "登记材料消耗")
    public Result<MaterialUse> add(@RequestBody Map<String, Object> body) {
        UserContext.requireRole("operator", "inheritor");
        Long courseId = Long.valueOf(String.valueOf(body.get("courseId")));
        Long materialId = Long.valueOf(String.valueOf(body.get("materialId")));
        int qty = body.get("qty") == null ? 1 : Integer.parseInt(String.valueOf(body.get("qty")));
        if (qty <= 0) throw new BizException("消耗数量必须大于 0");
        Material m = materialMapper.selectById(materialId);
        if (m == null) throw new BizException(404, "材料包不存在");
        CraftCourse c = courseMapper.selectById(courseId);
        if (c == null) throw new BizException(404, "课程不存在");
        if (UserContext.isInheritor() && !Objects.equals(c.getInheritorId(), UserContext.id())) {
            throw new BizException(403, "只能登记自己课程的材料消耗");
        }
        MaterialUse u = new MaterialUse();
        u.setCourseId(courseId);
        u.setSlotId(body.get("slotId") == null ? null : Long.valueOf(String.valueOf(body.get("slotId"))));
        u.setMaterialId(materialId);
        u.setMaterialName(m.getName());
        u.setQty(qty);
        u.setCost(m.getUnitCost().multiply(BigDecimal.valueOf(qty)));
        u.setRecorderId(UserContext.id());
        u.setRecorderName(UserContext.name());
        u.setRemark(body.get("remark") == null ? null : String.valueOf(body.get("remark")));
        u.setCreateTime(LocalDateTime.now());
        useMapper.insert(u);

        // 消耗同时扣库存，避免库存与台账两张皮
        Material upd = new Material();
        upd.setId(materialId);
        upd.setStock(Math.max(0, (m.getStock() == null ? 0 : m.getStock()) - qty));
        materialMapper.updateById(upd);
        return Result.ok(u);
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "材料消耗", action = "撤销材料消耗")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("operator");
        useMapper.deleteById(id);
        return Result.ok();
    }
}
