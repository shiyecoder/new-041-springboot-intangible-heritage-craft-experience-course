package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.BookingMaterial;
import org.apache.ibatis.annotations.Mapper;

/** 约课加购材料数据访问 */
@Mapper
public interface BookingMaterialMapper extends BaseMapper<BookingMaterial> {
}
