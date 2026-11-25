package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.SysMenu;
import org.apache.ibatis.annotations.Mapper;

/** 菜单数据访问 */
@Mapper
public interface SysMenuMapper extends BaseMapper<SysMenu> {
}
