package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.Booking;
import org.apache.ibatis.annotations.Mapper;

/** 约课记录数据访问 */
@Mapper
public interface BookingMapper extends BaseMapper<Booking> {
}
