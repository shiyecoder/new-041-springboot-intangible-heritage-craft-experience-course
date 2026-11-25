package com.craft.studio.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.BizException;
import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.entity.Material;
import com.craft.studio.mapper.MaterialMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

/** 材料包：可加购带走，也是材料成本核算的基准（需求文档 3.1 / 3.3） */
@RestController
@RequestMapping("/api/material")
public class MaterialController {

    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMdd");

    @Autowired private MaterialMapper materialMapper;

    @GetMapping("/page")
    public Result<PageResult<Material>> page(@RequestParam(defaultValue = "1") int page,
                                             @RequestParam(defaultValue = "10") int size,
                                             @RequestParam(required = false) String keyword,
                                             @RequestParam(required = false) String craftType,
                                             @RequestParam(required = false) Integer status) {
        QueryWrapper<Material> w = new QueryWrapper<>();
        if (keyword != null && !keyword.isEmpty()) w.like("name", keyword);
        if (craftType != null && !craftType.isEmpty()) w.eq("craft_type", craftType);
        if (status != null) w.eq("status", status);
        w.orderByDesc("create_time");
        return Result.ok(PageResult.of(materialMapper.selectPage(new Page<>(page, size), w)));
    }

    /** 上架材料包清单，约课页加购用 */
    @GetMapping("/list")
    public Result<List<Material>> list(@RequestParam(required = false) String craftType) {
        QueryWrapper<Material> w = new QueryWrapper<Material>().eq("status", 1);
        if (craftType != null && !craftType.isEmpty()) w.eq("craft_type", craftType);
        w.orderByAsc("price");
        return Result.ok(materialMapper.selectList(w));
    }

    @GetMapping("/{id}")
    public Result<Material> detail(@PathVariable Long id) {
        return Result.ok(materialMapper.selectById(id));
    }

    @PostMapping
    @OpLog(module = "材料包", action = "新增材料包")
    public Result<Material> add(@RequestBody Material body) {
        UserContext.requireRole("operator");
        if (body.getName() == null || body.getName().trim().isEmpty()) throw new BizException("请填写材料包名称");
        if (body.getPrice() == null) throw new BizException("请填写售价");
        if (body.getUnitCost() == null) throw new BizException("请填写成本单价");
        if (body.getStock() == null) body.setStock(0);
        if (body.getStatus() == null) body.setStatus(1);
        if (body.getMaterialNo() == null || body.getMaterialNo().isEmpty()) {
            body.setMaterialNo("MT-" + LocalDate.now().format(DAY) + "-" +
                    String.format("%03d", (materialMapper.selectCount(null) % 999) + 1));
        }
        materialMapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "材料包", action = "修改材料包")
    public Result<Material> update(@PathVariable Long id, @RequestBody Material body) {
        UserContext.requireRole("operator");
        body.setId(id);
        materialMapper.updateById(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}/stock")
    @OpLog(module = "材料包", action = "材料入库")
    public Result<Void> stock(@PathVariable Long id, @RequestParam Integer delta) {
        UserContext.requireRole("operator");
        Material m = materialMapper.selectById(id);
        if (m == null) throw new BizException(404, "材料包不存在");
        Material upd = new Material();
        upd.setId(id);
        upd.setStock(Math.max(0, (m.getStock() == null ? 0 : m.getStock()) + delta));
        materialMapper.updateById(upd);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "材料包", action = "下架材料包")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("operator");
        Material upd = new Material();
        upd.setId(id);
        upd.setStatus(0);
        materialMapper.updateById(upd);
        return Result.ok();
    }

    /** 工艺类型去重，筛选用 */
    @GetMapping("/types")
    public Result<List<String>> types() {
        List<String> list = new ArrayList<>();
        for (Material m : materialMapper.selectList(null)) {
            if (!list.contains(m.getCraftType())) list.add(m.getCraftType());
        }
        return Result.ok(list);
    }
}
