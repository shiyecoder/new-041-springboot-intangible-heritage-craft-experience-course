package com.craft.studio.controller;

import com.craft.studio.common.Result;
import com.craft.studio.common.UserContext;
import com.craft.studio.service.AuthService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.Map;

/** 登录、注册、个人资料、修改密码（需求文档 5.2） */
@RestController
@RequestMapping("/api/auth")
public class AuthController {

    @Autowired private AuthService authService;

    /** 账号密码登录，返回 JWT 与菜单权限 */
    @PostMapping("/login")
    public Result<Map<String, Object>> login(@RequestBody Map<String, String> body) {
        return Result.ok(authService.login(body.get("username"), body.get("password")));
    }

    /** 学员自助注册 */
    @PostMapping("/register")
    public Result<Map<String, Object>> register(@RequestBody Map<String, String> body) {
        return Result.ok(authService.register(body));
    }

    @PostMapping("/logout")
    public Result<Void> logout() {
        // 无状态 JWT，前端清掉本地令牌即可
        return Result.ok();
    }

    @GetMapping("/profile")
    public Result<Map<String, Object>> profile() {
        return Result.ok(authService.profile(UserContext.id()));
    }

    @PutMapping("/profile")
    public Result<Void> updateProfile(@RequestBody Map<String, String> body) {
        authService.updateProfile(UserContext.id(), body);
        return Result.ok();
    }

    @PutMapping("/password")
    public Result<Map<String, Object>> password(@RequestBody Map<String, String> body) {
        authService.changePassword(UserContext.id(), body.get("oldPassword"), body.get("newPassword"));
        Map<String, Object> m = new HashMap<>();
        m.put("ok", true);
        return Result.ok(m);
    }
}
