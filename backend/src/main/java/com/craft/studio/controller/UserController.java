package com.craft.studio.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.BizException;
import com.craft.studio.common.PageResult;
import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.config.OpLog;
import com.craft.studio.entity.SysUser;
import com.craft.studio.mapper.SysUserMapper;
import com.craft.studio.service.AuthService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/** 账号管理：工坊运营维护全部账号，含重置密码 */
@RestController
@RequestMapping("/api/user")
public class UserController {

    @Autowired private SysUserMapper userMapper;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private AuthService authService;

    @GetMapping("/list")
    public Result<PageResult<Map<String, Object>>> list(@RequestParam(defaultValue = "1") int page,
                                                        @RequestParam(defaultValue = "10") int size,
                                                        @RequestParam(required = false) String keyword,
                                                        @RequestParam(required = false) String roleCode,
                                                        @RequestParam(required = false) Integer status) {
        UserContext.requireRole("operator");
        QueryWrapper<SysUser> w = new QueryWrapper<>();
        if (keyword != null && !keyword.isEmpty()) {
            w.and(x -> x.like("username", keyword).or().like("real_name", keyword).or().like("phone", keyword));
        }
        if (roleCode != null && !roleCode.isEmpty()) w.eq("role_code", roleCode);
        if (status != null) w.eq("status", status);
        w.orderByAsc("role_code").orderByDesc("create_time");
        Page<SysUser> p = userMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (SysUser u : p.getRecords()) rows.add(authService.publicUser(u));
        return Result.ok(PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize()));
    }

    /** 传承人下拉：排期与课程表单要用 */
    @GetMapping("/inheritors")
    public Result<List<Map<String, Object>>> inheritors() {
        List<Map<String, Object>> rows = new ArrayList<>();
        for (SysUser u : userMapper.selectList(new QueryWrapper<SysUser>()
                .eq("role_code", "inheritor").eq("status", 1))) {
            rows.add(authService.publicUser(u));
        }
        return Result.ok(rows);
    }

    @PostMapping
    @OpLog(module = "账号管理", action = "新增账号")
    public Result<Map<String, Object>> add(@RequestBody Map<String, String> body) {
        UserContext.requireRole("operator");
        String username = body.get("username");
        if (username == null || username.trim().length() < 3) throw new BizException("账号至少 3 位");
        if (userMapper.selectCount(new QueryWrapper<SysUser>().eq("username", username.trim())) > 0) {
            throw new BizException("该账号已存在");
        }
        String phone = body.get("phone");
        if (phone != null && !phone.isEmpty()
                && userMapper.selectCount(new QueryWrapper<SysUser>().eq("phone", phone)) > 0) {
            throw new BizException("该手机号已被使用");
        }
        SysUser u = new SysUser();
        u.setUsername(username.trim());
        u.setPassword(passwordEncoder.encode(
                body.get("password") == null || body.get("password").isEmpty() ? "123456" : body.get("password")));
        u.setRealName(body.getOrDefault("realName", username));
        u.setPhone(phone);
        u.setAvatar(body.getOrDefault("avatar", "/uploads/seed/avatar/01.jpg"));
        u.setRoleCode(body.getOrDefault("roleCode", "inheritor"));
        u.setCraftType(body.get("craftType"));
        u.setTitle("inheritor".equals(u.getRoleCode()) ? "传承人" : "工坊运营");
        u.setStatus(1);
        userMapper.insert(u);
        return Result.ok(authService.publicUser(u));
    }

    @PutMapping("/{id}")
    @OpLog(module = "账号管理", action = "修改账号")
    public Result<Void> update(@PathVariable Long id, @RequestBody Map<String, String> body) {
        UserContext.requireRole("operator");
        SysUser u = new SysUser();
        u.setId(id);
        if (body.get("realName") != null) u.setRealName(body.get("realName"));
        if (body.get("phone") != null && !body.get("phone").isEmpty()) u.setPhone(body.get("phone"));
        if (body.get("roleCode") != null) u.setRoleCode(body.get("roleCode"));
        if (body.get("craftType") != null) u.setCraftType(body.get("craftType"));
        if (body.get("avatar") != null && !body.get("avatar").isEmpty()) u.setAvatar(body.get("avatar"));
        if (body.get("status") != null) u.setStatus(Integer.parseInt(body.get("status")));
        userMapper.updateById(u);
        return Result.ok();
    }

    /** 重置密码为 123456 */
    @PutMapping("/{id}/reset-password")
    @OpLog(module = "账号管理", action = "重置密码")
    public Result<Void> reset(@PathVariable Long id) {
        UserContext.requireRole("operator");
        SysUser u = new SysUser();
        u.setId(id);
        u.setPassword(passwordEncoder.encode("123456"));
        userMapper.updateById(u);
        return Result.ok();
    }

    @DeleteMapping("/{id}")
    @OpLog(module = "账号管理", action = "禁用账号")
    public Result<Void> disable(@PathVariable Long id) {
        UserContext.requireRole("operator");
        if (id.equals(UserContext.id())) throw new BizException("不能禁用当前登录账号");
        SysUser u = new SysUser();
        u.setId(id);
        u.setStatus(0);
        userMapper.updateById(u);
        return Result.ok();
    }
}
