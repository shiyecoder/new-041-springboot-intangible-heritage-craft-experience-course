package com.craft.studio.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.BizException;
import com.craft.studio.common.PageResult;
import com.craft.studio.common.UserContext;
import com.craft.studio.entity.*;
import com.craft.studio.mapper.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.*;

/**
 * 作品线：上传 → 作品墙 → 申请寄售 → 工坊审核定价 → 传承人点评。
 *
 * 寄售状态机（artwork.consign_status）：
 * 0 未申请 →（作者提交定价）→ 1 待审核 →（工坊通过）→ 2 已通过（status=1 在售）
 *                                      └（工坊驳回）→ 3 已驳回（for_sale 归 0，可重新申请）
 */
@Service
public class ArtworkService {

    @Autowired private ArtworkMapper artworkMapper;
    @Autowired private ArtworkLikeMapper likeMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private BookingMapper bookingMapper;
    @Autowired private CraftCourseMapper courseMapper;

    /** 上传作品（需求文档 5.3 POST /api/artwork） */
    @Transactional
    public Map<String, Object> create(Long authorId, String title, List<String> images, String craftType,
                                      Integer usedMinutes, Long bookingId, String remark) {
        if (title == null || title.trim().isEmpty()) throw new BizException("请填写作品名称");
        if (images == null || images.isEmpty()) throw new BizException("请至少上传一张作品照片");
        if (craftType == null || craftType.isEmpty()) throw new BizException("请选择工艺类型");
        SysUser author = userMapper.selectById(authorId);
        if (author == null) throw new BizException(401, "账号不存在");

        Artwork a = new Artwork();
        a.setBookingId(bookingId);
        a.setAuthorId(authorId);
        a.setAuthorName(author.getRealName());
        a.setTitle(title.trim());
        a.setImages(String.join(",", images));
        a.setCraftType(craftType);
        a.setUsedMinutes(usedMinutes);
        a.setForSale(0);
        a.setConsignStatus(0);
        a.setStatus(0);
        a.setLikes(0);
        a.setRemark(remark);
        artworkMapper.insert(a);

        Map<String, Object> r = new LinkedHashMap<>();
        r.put("id", a.getId());
        r.put("title", a.getTitle());
        return r;
    }

    /** 作者申请寄售并定价（需求文档 5.3 PUT /api/artwork/{id}/consign） */
    @Transactional
    public void consign(Long id, BigDecimal price) {
        Artwork a = artworkMapper.selectById(id);
        if (a == null) throw new BizException(404, "作品不存在");
        if (!Objects.equals(a.getAuthorId(), UserContext.id())) throw new BizException(403, "只能寄售自己的作品");
        if (a.getConsignStatus() != null && a.getConsignStatus() == 1) throw new BizException("该作品已在审核中");
        if (a.getConsignStatus() != null && a.getConsignStatus() == 2) throw new BizException("该作品已在售");
        if (a.getStatus() != null && a.getStatus() == 2) throw new BizException("该作品已售出，不能再次寄售");
        if (price == null || price.compareTo(BigDecimal.ZERO) <= 0) throw new BizException("请填写寄售价格");

        Artwork upd = new Artwork();
        upd.setId(id);
        upd.setForSale(1);
        upd.setConsignStatus(1);
        upd.setConsignPrice(price);
        artworkMapper.updateById(upd);
    }

    /** 工坊审核：通过则按工坊定价上架，驳回则退回归还作者 */
    @Transactional
    public void review(Long id, boolean pass, BigDecimal price, String reason) {
        UserContext.requireRole("operator");
        Artwork a = artworkMapper.selectById(id);
        if (a == null) throw new BizException(404, "作品不存在");
        if (a.getConsignStatus() == null || a.getConsignStatus() != 1) {
            throw new BizException("只有待审核的作品可以审核");
        }
        Artwork upd = new Artwork();
        upd.setId(id);
        if (pass) {
            BigDecimal finalPrice = price != null && price.compareTo(BigDecimal.ZERO) > 0 ? price : a.getConsignPrice();
            if (finalPrice == null || finalPrice.compareTo(BigDecimal.ZERO) <= 0) {
                throw new BizException("通过审核必须给出上架价");
            }
            upd.setConsignStatus(2);
            upd.setPrice(finalPrice);
            upd.setStatus(1);
        } else {
            upd.setConsignStatus(3);
            upd.setForSale(0);
            upd.setRemark(reason);
        }
        artworkMapper.updateById(upd);
    }

    /** 点赞 / 取消点赞：同一用户对同一作品只保留一条 */
    @Transactional
    public Map<String, Object> toggleLike(Long artworkId) {
        Artwork a = artworkMapper.selectById(artworkId);
        if (a == null) throw new BizException(404, "作品不存在");
        Long uid = UserContext.id();
        ArtworkLike exist = likeMapper.selectOne(new QueryWrapper<ArtworkLike>()
                .eq("artwork_id", artworkId).eq("user_id", uid));
        boolean liked;
        int likes = a.getLikes() == null ? 0 : a.getLikes();
        if (exist != null) {
            likeMapper.deleteById(exist.getId());
            likes = Math.max(0, likes - 1);
            liked = false;
        } else {
            ArtworkLike l = new ArtworkLike();
            l.setArtworkId(artworkId);
            l.setUserId(uid);
            l.setCreateTime(LocalDateTime.now());
            likeMapper.insert(l);
            likes = likes + 1;
            liked = true;
        }
        Artwork upd = new Artwork();
        upd.setId(artworkId);
        upd.setLikes(likes);
        artworkMapper.updateById(upd);
        Map<String, Object> r = new LinkedHashMap<>();
        r.put("liked", liked);
        r.put("likes", likes);
        return r;
    }

    /** 作品墙：按工艺与热度展示，公开可看（需求文档 3.2） */
    public PageResult<Map<String, Object>> wall(String craftType, String sort, int page, int size) {
        QueryWrapper<Artwork> w = new QueryWrapper<Artwork>().ne("status", 2);
        if (craftType != null && !craftType.isEmpty()) w.eq("craft_type", craftType);
        if ("latest".equals(sort)) w.orderByDesc("create_time");
        else if ("sale".equals(sort)) { w.eq("status", 1).orderByDesc("create_time"); }
        else w.orderByDesc("likes").orderByDesc("create_time");
        Page<Artwork> p = artworkMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Artwork a : p.getRecords()) rows.add(view(a, false));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /** 我的作品 */
    public PageResult<Map<String, Object>> mine(int page, int size, Integer consignStatus) {
        QueryWrapper<Artwork> w = new QueryWrapper<Artwork>().eq("author_id", UserContext.id());
        if (consignStatus != null) w.eq("consign_status", consignStatus);
        w.orderByDesc("create_time");
        Page<Artwork> p = artworkMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Artwork a : p.getRecords()) rows.add(view(a, true));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /** 管理端作品分页：可按寄售状态、工艺、关键字筛 */
    public PageResult<Map<String, Object>> page(int page, int size, String keyword, String craftType,
                                                Integer consignStatus, Integer status) {
        QueryWrapper<Artwork> w = new QueryWrapper<>();
        if (keyword != null && !keyword.isEmpty()) w.and(x -> x.like("title", keyword).or().like("author_name", keyword));
        if (craftType != null && !craftType.isEmpty()) w.eq("craft_type", craftType);
        if (consignStatus != null) w.eq("consign_status", consignStatus);
        if (status != null) w.eq("status", status);
        w.orderByDesc("create_time");
        Page<Artwork> p = artworkMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Artwork a : p.getRecords()) rows.add(view(a, true));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /**
     * 传承人点评列表：只取自己课上产生的作品（booking.inheritor_id = 我），
     * 需求文档 1.3 传承人职责含「点评作品」。
     */
    public PageResult<Map<String, Object>> reviewList(int page, int size, Integer rated) {
        List<Long> bookingIds = new ArrayList<>();
        for (Booking b : bookingMapper.selectList(new QueryWrapper<Booking>()
                .eq("inheritor_id", UserContext.id()))) {
            bookingIds.add(b.getId());
        }
        if (bookingIds.isEmpty()) return PageResult.of(new ArrayList<>(), 0, page, size);
        QueryWrapper<Artwork> w = new QueryWrapper<Artwork>().in("booking_id", bookingIds);
        if (rated != null) {
            if (rated == 1) w.isNotNull("rating");
            else w.isNull("rating");
        }
        w.orderByDesc("create_time");
        Page<Artwork> p = artworkMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Artwork a : p.getRecords()) rows.add(view(a, true));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /** 传承人点评：1-5 星 + 一句评语 */
    @Transactional
    public void comment(Long id, Integer rating, String comment) {
        Artwork a = artworkMapper.selectById(id);
        if (a == null) throw new BizException(404, "作品不存在");
        if (rating == null || rating < 1 || rating > 5) throw new BizException("请给 1-5 星评分");
        Artwork upd = new Artwork();
        upd.setId(id);
        upd.setRating(rating);
        upd.setComment(comment);
        upd.setReviewBy(UserContext.id());
        upd.setReviewTime(LocalDateTime.now());
        artworkMapper.updateById(upd);
    }

    public Map<String, Object> detail(Long id) {
        Artwork a = artworkMapper.selectById(id);
        if (a == null) throw new BizException(404, "作品不存在");
        Map<String, Object> m = view(a, true);
        Long uid = UserContext.id();
        m.put("liked", uid != null && likeMapper.selectCount(new QueryWrapper<ArtworkLike>()
                .eq("artwork_id", id).eq("user_id", uid)) > 0);
        if (a.getBookingId() != null) {
            Booking b = bookingMapper.selectById(a.getBookingId());
            if (b != null) {
                CraftCourse c = courseMapper.selectById(b.getCourseId());
                m.put("sourceCourse", c == null ? null : c.getName());
                m.put("sourceTime", b.getCreateTime());
            }
        }
        return m;
    }

    /** 作品视图：拆图片数组、给状态文案 */
    public Map<String, Object> view(Artwork a, boolean withAuthor) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", a.getId());
        m.put("title", a.getTitle());
        List<String> imgs = new ArrayList<>();
        if (a.getImages() != null && !a.getImages().isEmpty()) {
            imgs.addAll(Arrays.asList(a.getImages().split(",")));
        }
        m.put("images", imgs);
        m.put("cover", imgs.isEmpty() ? null : imgs.get(0));
        m.put("craftType", a.getCraftType());
        m.put("usedMinutes", a.getUsedMinutes());
        m.put("authorId", a.getAuthorId());
        m.put("authorName", a.getAuthorName());
        m.put("forSale", a.getForSale());
        m.put("consignStatus", a.getConsignStatus());
        m.put("consignStatusText", consignText(a.getConsignStatus()));
        m.put("consignPrice", a.getConsignPrice());
        m.put("price", a.getPrice());
        m.put("status", a.getStatus());
        m.put("statusText", statusText(a.getStatus()));
        m.put("likes", a.getLikes());
        m.put("rating", a.getRating());
        m.put("comment", a.getComment());
        m.put("reviewTime", a.getReviewTime());
        m.put("remark", a.getRemark());
        m.put("createTime", a.getCreateTime());
        m.put("bookingId", a.getBookingId());
        if (withAuthor && a.getAuthorId() != null) {
            SysUser u = userMapper.selectById(a.getAuthorId());
            m.put("authorAvatar", u == null ? null : u.getAvatar());
            m.put("authorPhone", u == null ? null : u.getPhone());
        }
        return m;
    }

    public String consignText(Integer s) {
        if (s == null) return "未申请";
        switch (s) {
            case 0: return "未申请";
            case 1: return "待审核";
            case 2: return "已通过";
            case 3: return "已驳回";
            default: return "未知";
        }
    }

    public String statusText(Integer s) {
        if (s == null) return "-";
        switch (s) {
            case 0: return "展示中";
            case 1: return "在售";
            case 2: return "已售出";
            default: return "未知";
        }
    }
}
