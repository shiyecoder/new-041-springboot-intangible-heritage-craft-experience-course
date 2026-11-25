package com.craft.studio.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.craft.studio.common.BizException;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.entity.SysMenu;
import com.craft.studio.entity.SysRole;
import com.craft.studio.entity.SysRoleMenu;
import com.craft.studio.mapper.SysMenuMapper;
import com.craft.studio.mapper.SysRoleMapper;
import com.craft.studio.mapper.SysRoleMenuMapper;
import com.craft.studio.service.AuthService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.*;

/** 角色管理与「为角色分配菜单」（需求文档硬性要求 8） */
@RestController
@RequestMapping("/api/role")
public class RoleController {

    @Autowired private SysRoleMapper roleMapper;
    @Autowired private SysMenuMapper menuMapper;
    @Autowired private SysRoleMenuMapper roleMenuMapper;
    @Autowired private AuthService authService;

    @GetMapping("/list")
    public Result<List<Map<String, Object>>> list() {
        UserContext.requireRole("operator");
        List<Map<String, Object>> rows = new ArrayList<>();
        for (SysRole r : roleMapper.selectList(new QueryWrapper<SysRole>().orderByAsc("id"))) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("id", r.getId());
            m.put("code", r.getCode());
            m.put("name", r.getName());
            m.put("permissions", r.getPermissions());
            m.put("remark", r.getRemark());
            m.put("createTime", r.getCreateTime());
            m.put("menuCount", roleMenuMapper.selectCount(new QueryWrapper<SysRoleMenu>().eq("role_id", r.getId())));
            rows.add(m);
        }
        return Result.ok(rows);
    }

    @PostMapping
    @OpLog(module = "角色管理", action = "新增角色")
    public Result<SysRole> add(@RequestBody SysRole body) {
        UserContext.requireRole("operator");
        if (body.getCode() == null || body.getCode().trim().isEmpty()) throw new BizException("请填写角色编码");
        if (roleMapper.selectCount(new QueryWrapper<SysRole>().eq("code", body.getCode())) > 0) {
            throw new BizException("角色编码已存在");
        }
        roleMapper.insert(body);
        return Result.ok(body);
    }

    @PutMapping("/{id}")
    @OpLog(module = "角色管理", action = "修改角色")
    public Result<Void> update(@PathVariable Long id, @RequestBody SysRole body) {
        UserContext.requireRole("operator");
        body.setId(id);
        roleMapper.updateById(body);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "角色管理", action = "删除角色")
    public Result<Void> remove(@PathVariable Long id) {
        UserContext.requireRole("operator");
        SysRole r = roleMapper.selectById(id);
        if (r != null && ("operator".equals(r.getCode()) || "inheritor".equals(r.getCode())
                || "student".equals(r.getCode()))) {
            throw new BizException("内置角色不能删除");
        }
        roleMenuMapper.delete(new QueryWrapper<SysRoleMenu>().eq("role_id", id));
        roleMapper.deleteById(id);
        return Result.ok();
    }

    /** 角色已有菜单 id 列表 */
    @GetMapping("/{id}/menus")
    public Result<List<Long>> menus(@PathVariable Long id) {
        UserContext.requireRole("operator");
        List<Long> ids = new ArrayList<>();
        for (SysRoleMenu rel : roleMenuMapper.selectList(new QueryWrapper<SysRoleMenu>().eq("role_id", id))) {
            ids.add(rel.getMenuId());
        }
        return Result.ok(ids);
    }

    /** 分配菜单：先清后插，保证幂等 */
    @PutMapping("/{id}/menus")
    @OpLog(module = "角色管理", action = "分配菜单")
    public Result<Void> assign(@PathVariable Long id, @RequestBody Map<String, List<Long>> body) {
        UserContext.requireRole("operator");
        if (roleMapper.selectById(id) == null) throw new BizException(404, "角色不存在");
        List<Long> menuIds = body.getOrDefault("menuIds", new ArrayList<>());
        roleMenuMapper.delete(new QueryWrapper<SysRoleMenu>().eq("role_id", id));
        for (Long mid : menuIds) {
            SysRoleMenu rel = new SysRoleMenu();
            rel.setRoleId(id);
            rel.setMenuId(mid);
            roleMenuMapper.insert(rel);
        }
        return Result.ok();
    }

    /** 菜单树（分配菜单弹窗用，含隐藏项，但菜单管理自身不给分配） */
    @GetMapping("/menu-tree")
    public Result<List<Map<String, Object>>> menuTree() {
        UserContext.requireRole("operator");
        List<SysMenu> all = menuMapper.selectList(new QueryWrapper<SysMenu>()
                .orderByAsc("sort").orderByAsc("id"));
        Map<Long, Map<String, Object>> nodeMap = new LinkedHashMap<>();
        for (SysMenu m : all) {
            if ("/menus".equals(m.getPath())) continue;
            nodeMap.put(m.getId(), treeNode(m));
        }
        List<Map<String, Object>> roots = new ArrayList<>();
        for (SysMenu m : all) {
            if ("/menus".equals(m.getPath())) continue;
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

    private Map<String, Object> treeNode(SysMenu m) {
        Map<String, Object> n = new LinkedHashMap<>();
        n.put("id", m.getId());
        n.put("label", m.getName());
        n.put("path", m.getPath());
        n.put("children", new ArrayList<Map<String, Object>>());
        return n;
    }
}
