package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.Material;
import org.apache.ibatis.annotations.Mapper;

/** 材料包数据访问 */
@Mapper
public interface MaterialMapper extends BaseMapper<Material> {
}
