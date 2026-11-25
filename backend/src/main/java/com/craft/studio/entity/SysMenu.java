package com.craft.studio.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 菜单：侧边栏按角色动态获取（需求文档硬性要求 8）
 * visible=0 的菜单不出现在侧边栏，也不能分配给其它角色
 */
@Data
@TableName("sys_menu")
public class SysMenu {

    @TableId(type = IdType.AUTO)
    private Long id;

    /** 上级菜单，0 为根 */
    private Long parentId;

    private String name;

    /** 前端路由路径 */
    private String path;

    /** 图标标识，前端 Icon 组件按名映射 */
    private String icon;

    private Integer sort;

    /** 1 显示 0 隐藏（菜单管理自身隐藏） */
    private Integer visible;

    private LocalDateTime createTime;
}
