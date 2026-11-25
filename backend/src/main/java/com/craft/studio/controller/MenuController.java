package com.craft.studio.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.craft.studio.common.BizException;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.entity.SysMenu;
import com.craft.studio.entity.SysRoleMenu;
import com.craft.studio.mapper.SysMenuMapper;
import com.craft.studio.mapper.SysRoleMenuMapper;
import com.craft.studio.service.AuthService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.*;

/**
 * 菜单管理 + 当前角色可见菜单。
 *
 * 注意：菜单管理自身（/menus）在 sys_menu 里 visible=0，
 * 既不出现在侧边栏，也不能分配给其它角色，只有运营直接访问路由才能看到（硬性要求 12）。
 */
@RestController
@RequestMapping("/api/menu")
public class MenuController {

    @Autowired private SysMenuMapper menuMapper;
    @Autowired private SysRoleMenuMapper roleMenuMapper;
    @Autowired private AuthService authService;

    /** 当前登录人可见菜单（前端侧边栏据此渲染） */
    @GetMapping("/routes")
    public Result<List<Map<String, Object>>> routes() {
        return Result.ok(authService.menus(UserContext.role()));
    }

    /** 全量菜单树（菜单管理页，含隐藏项） */
    @GetMapping("/tree")
    public Result<List<Map<String, Object>>> tree() {
        UserContext.requireRole("operator");
        List<SysMenu> all = menuMapper.selectList(new QueryWrapper<SysMenu>()
                .orderByAsc("sort").orderByAsc("id"));
        Map<Long, Map<String, Object>> nodeMap = new LinkedHashMap<>();
        for (SysMenu m : all) nodeMap.put(m.getId(), authService.node(m));
        List<Map<String, Object>> roots = new ArrayList<>();
        for (SysMenu m : all) {
            Map<String, Object> n = nodeMap.get(m.getId());
            if (m.getParentId() == null || m.getParentId() == 0) roots.add(n);
            else {
                Map<String, Object> p = nodeMap.get(m.getParentId());
                if (p == null) roots.add(n);
                else {
                    @SuppressWarnings("unchecked")
                    List<Map<String, Object>> kids = (List<Map<String, Object>>) p.get("children");
                    kids.add(n);
                }
            }
        }
        return Result.ok(roots);
    }

    @PostMapping
    @OpLog(module = "菜单管理", action = "新增菜单")
    public Result<SysMenu> add(@RequestBody SysMenu body) {
        UserContext.requireRole("operator");
        if (body.getName() == null || body.getName().trim().isEmpty()) throw new BizException("请填写菜单名称");
        if (body.getParentId() == null) body.setParentId(0L);
        if (body.getSort() == null) body.setSort(99);
        if (body.getVisible() == null) body.setVisible(1);
        menuMapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "菜单管理", action = "修改菜单")
    public Result<Void> update(@PathVariable Long id, @RequestBody SysMenu body) {
        UserContext.requireRole("operator");
        body.setId(id);
        menuMapper.updateById(body);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "菜单管理", action = "删除菜单")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("operator");
        if (menuMapper.selectCount(new QueryWrapper<SysMenu>().eq("parent_id", id)) > 0) {
            throw new BizException("请先删除子菜单");
        }
        roleMenuMapper.delete(new QueryWrapper<SysRoleMenu>().eq("menu_id", id));
        menuMapper.deleteById(id);
        return Result.ok();
    }
}
