package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.CourseSlot;
import org.apache.ibatis.annotations.Mapper;

/** 开课时段数据访问 */
@Mapper
public interface CourseSlotMapper extends BaseMapper<CourseSlot> {
}
