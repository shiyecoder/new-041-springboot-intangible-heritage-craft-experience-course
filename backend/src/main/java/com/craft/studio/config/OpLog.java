package com.craft.studio.config;

import java.lang.annotation.*;

/** 后台写操作审计注解（需求文档 6：关键写操作入 sys_operation_log） */
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
@Documented
public @interface OpLog {
    String module();
    String action();
}
