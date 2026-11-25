package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.CraftCourse;
import org.apache.ibatis.annotations.Mapper;

/** 体验课程数据访问 */
@Mapper
public interface CraftCourseMapper extends BaseMapper<CraftCourse> {
}
