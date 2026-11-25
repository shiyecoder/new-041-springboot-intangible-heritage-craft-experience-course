package com.craft.studio.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.craft.studio.entity.ArtworkLike;
import org.apache.ibatis.annotations.Mapper;

/** 作品点赞数据访问 */
@Mapper
public interface ArtworkLikeMapper extends BaseMapper<ArtworkLike> {
}
