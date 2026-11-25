package com.craft.studio.common;

/**
 * 当前请求的登录用户上下文（ThreadLocal）
 *
 * 角色口径与需求文档 1.3 一致：
 * operator 工坊运营 / inheritor 传承人 / student 学员（游客）
 */
public class UserContext {
    private static final ThreadLocal<LoginUser> HOLDER = new ThreadLocal<>();

    public static void set(LoginUser u) { HOLDER.set(u); }
    public static LoginUser get() { return HOLDER.get(); }
    public static Long id() { LoginUser u = HOLDER.get(); return u == null ? null : u.getId(); }
    public static String role() { LoginUser u = HOLDER.get(); return u == null ? null : u.getRoleCode(); }
    public static String name() { LoginUser u = HOLDER.get(); return u == null ? "" : u.getRealName(); }
    public static void clear() { HOLDER.remove(); }

    /** 角色校验，不匹配抛 403 */
    public static void requireRole(String... roles) {
        String r = role();
        for (String x : roles) {
            if (x.equals(r)) return;
        }
        throw new BizException(403, "无权访问该资源");
    }

    public static boolean isOperator() { return "operator".equals(role()); }
    public static boolean isInheritor() { return "inheritor".equals(role()); }
    public static boolean isStudent() { return "student".equals(role()); }

    /** 后台两种角色（工坊运营 / 传承人）走管理端布局 */
    public static boolean isBackOffice() { return isOperator() || isInheritor(); }
}
