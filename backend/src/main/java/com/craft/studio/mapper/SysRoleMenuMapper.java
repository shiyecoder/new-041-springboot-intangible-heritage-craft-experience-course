package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.SysRoleMenu;
import org.apache.ibatis.annotations.Mapper;

/** 角色菜单关联数据访问 */
@Mapper
public interface SysRoleMenuMapper extends BaseMapper<SysRoleMenu> {
}
