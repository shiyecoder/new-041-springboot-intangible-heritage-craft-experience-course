package com.craft.studio.service;

import com.alibaba.fastjson2.JSON;
import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.craft.studio.common.BizException;
import com.craft.studio.common.LoginUser;
import com.craft.studio.config.JwtUtil;
import com.craft.studio.entity.SysMenu;
import com.craft.studio.entity.SysRole;
import com.craft.studio.entity.SysRoleMenu;
import com.craft.studio.entity.SysUser;
import com.craft.studio.mapper.SysMenuMapper;
import com.craft.studio.mapper.SysRoleMapper;
import com.craft.studio.mapper.SysRoleMenuMapper;
import com.craft.studio.mapper.SysUserMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.*;

/**
 * 登录、注册、资料与菜单权限。
 *
 * 权限点与菜单都按角色从库里取：sys_role.permissions 存权限点 JSON，
 * sys_role_menu 存角色可见菜单，前端侧边栏据此渲染（需求文档硬性要求 8）。
 */
@Service
public class AuthService {

    @Autowired private SysUserMapper userMapper;
    @Autowired private SysRoleMapper roleMapper;
    @Autowired private SysMenuMapper menuMapper;
    @Autowired private SysRoleMenuMapper roleMenuMapper;
    @Autowired private PasswordEncoder passwordEncoder;
    @Autowired private JwtUtil jwtUtil;

    /** 账号密码登录，返回 token + 用户信息 + 权限点 + 菜单 */
    public Map<String, Object> login(String username, String password) {
        if (username == null || password == null) throw new BizException("请输入账号与密码");
        SysUser u = userMapper.selectOne(new QueryWrapper<SysUser>().eq("username", username.trim()));
        if (u == null) throw new BizException(401, "账号或密码不正确");
        if (u.getStatus() != null && u.getStatus() == 0) throw new BizException(403, "账号已被禁用，请联系工坊运营");
        if (!passwordEncoder.matches(password, u.getPassword())) {
            throw new BizException(401, "账号或密码不正确");
        }
        SysUser upd = new SysUser();
        upd.setId(u.getId());
        upd.setLastLoginAt(LocalDateTime.now());
        userMapper.updateById(upd);

        LoginUser lu = new LoginUser(u.getId(), u.getUsername(), u.getRealName(), u.getRoleCode(), u.getCraftType());
        Map<String, Object> data = new HashMap<>();
        data.put("token", jwtUtil.create(lu));
        data.put("userInfo", publicUser(u));
        data.put("permissions", permissions(u.getRoleCode()));
        data.put("menus", menus(u.getRoleCode()));
        return data;
    }

    /** 学员自助注册（需求文档 1.3：游客/学员浏览课程、约课、上传作品、购买） */
    public Map<String, Object> register(Map<String, String> body) {
        String username = trim(body.get("username"));
        if (username.length() < 4) throw new BizException("账号至少 4 位");
        String phone = trim(body.get("phone"));
        if (!phone.matches("1\\d{10}")) throw new BizException("请填写 11 位手机号");
        String pwd = trim(body.get("password"));
        if (pwd.length() < 6) throw new BizException("密码至少 6 位");
        if (userMapper.selectCount(new QueryWrapper<SysUser>().eq("username", username)) > 0) {
            throw new BizException("该账号已被注册");
        }
        if (userMapper.selectCount(new QueryWrapper<SysUser>().eq("phone", phone)) > 0) {
            throw new BizException("该手机号已被注册");
        }
        SysUser u = new SysUser();
        u.setUsername(username);
        u.setPassword(passwordEncoder.encode(pwd));
        u.setRealName(trim(body.getOrDefault("realName", "学员")));
        u.setPhone(phone);
        u.setRoleCode("student");
        u.setTitle("学员");
        u.setAvatar("/uploads/seed/avatar/01.jpg");
        u.setStatus(1);
        userMapper.insert(u);
        return publicUser(u);
    }

    /** 当前登录人资料 + 权限 + 菜单（前端刷新页面时调用） */
    public Map<String, Object> profile(Long userId) {
        SysUser u = userMapper.selectById(userId);
        if (u == null) throw new BizException(401, "账号不存在");
        Map<String, Object> data = publicUser(u);
        data.put("permissions", permissions(u.getRoleCode()));
        data.put("menus", menus(u.getRoleCode()));
        return data;
    }

    public void updateProfile(Long userId, Map<String, String> body) {
        SysUser u = new SysUser();
        u.setId(userId);
        if (body.get("realName") != null) u.setRealName(trim(body.get("realName")));
        String phone = trim(body.get("phone"));
        if (!phone.isEmpty()) {
            Long dup = userMapper.selectCount(new QueryWrapper<SysUser>()
                    .eq("phone", phone).ne("id", userId));
            if (dup != null && dup > 0) throw new BizException("该手机号已被其他账号使用");
            u.setPhone(phone);
        }
        if (body.get("avatar") != null && !body.get("avatar").isEmpty()) {
            u.setAvatar(body.get("avatar"));
        }
        if (body.get("craftType") != null) u.setCraftType(body.get("craftType"));
        userMapper.updateById(u);
    }

    public void changePassword(Long userId, String oldPwd, String newPwd) {
        SysUser u = userMapper.selectById(userId);
        if (u == null) throw new BizException(401, "账号不存在");
        if (!passwordEncoder.matches(oldPwd == null ? "" : oldPwd, u.getPassword())) {
            throw new BizException("原密码不正确");
        }
        if (newPwd == null || newPwd.length() < 6) throw new BizException("新密码至少 6 位");
        SysUser upd = new SysUser();
        upd.setId(userId);
        upd.setPassword(passwordEncoder.encode(newPwd));
        userMapper.updateById(upd);
    }

    /** 角色权限点（JSON 数组字符串 → List） */
    public List<String> permissions(String roleCode) {
        SysRole r = roleMapper.selectOne(new QueryWrapper<SysRole>().eq("code", roleCode));
        if (r == null || r.getPermissions() == null || r.getPermissions().isEmpty()) return new ArrayList<>();
        try {
            return JSON.parseArray(r.getPermissions(), String.class);
        } catch (Exception e) {
            return new ArrayList<>();
        }
    }

    /** 按角色取菜单树：[{id,name,path,icon,children:[...]}] */
    public List<Map<String, Object>> menus(String roleCode) {
        SysRole r = roleMapper.selectOne(new QueryWrapper<SysRole>().eq("code", roleCode));
        if (r == null) return new ArrayList<>();
        List<SysRoleMenu> rels = roleMenuMapper.selectList(
                new QueryWrapper<SysRoleMenu>().eq("role_id", r.getId()));
        if (rels.isEmpty()) return new ArrayList<>();
        List<Long> ids = new ArrayList<>();
        for (SysRoleMenu rel : rels) ids.add(rel.getMenuId());
        List<SysMenu> all = menuMapper.selectList(new QueryWrapper<SysMenu>()
                .in("id", ids).eq("visible", 1).orderByAsc("sort"));
        Map<Long, Map<String, Object>> nodeMap = new LinkedHashMap<>();
        for (SysMenu m : all) nodeMap.put(m.getId(), node(m));
        List<Map<String, Object>> roots = new ArrayList<>();
        for (SysMenu m : all) {
            Map<String, Object> n = nodeMap.get(m.getId());
            if (m.getParentId() == null || m.getParentId() == 0) {
                roots.add(n);
            } else {
                Map<String, Object> p = nodeMap.get(m.getParentId());
                if (p == null) roots.add(n);
                else {
                    @SuppressWarnings("unchecked")
                    List<Map<String, Object>> kids = (List<Map<String, Object>>) p.get("children");
                    kids.add(n);
                }
            }
        }
        return roots;
    }

    public Map<String, Object> node(SysMenu m) {
        Map<String, Object> n = new LinkedHashMap<>();
        n.put("id", m.getId());
        n.put("parentId", m.getParentId());
        n.put("name", m.getName());
        n.put("path", m.getPath());
        n.put("icon", m.getIcon());
        n.put("sort", m.getSort());
        n.put("visible", m.getVisible());
        n.put("children", new ArrayList<Map<String, Object>>());
        return n;
    }

    /** 对外输出的用户字段（不含密码） */
    public Map<String, Object> publicUser(SysUser u) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", u.getId());
        m.put("username", u.getUsername());
        m.put("realName", u.getRealName());
        m.put("phone", u.getPhone());
        m.put("avatar", u.getAvatar());
        m.put("roleCode", u.getRoleCode());
        m.put("craftType", u.getCraftType());
        m.put("title", u.getTitle());
        m.put("status", u.getStatus());
        m.put("lastLoginAt", u.getLastLoginAt());
        m.put("createTime", u.getCreateTime());
        return m;
    }

    private String trim(String s) { return s == null ? "" : s.trim(); }
}
