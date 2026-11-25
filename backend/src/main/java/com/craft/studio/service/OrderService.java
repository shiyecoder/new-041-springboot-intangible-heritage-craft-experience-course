package com.craft.studio.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.BizException;
import com.craft.studio.common.PageResult;
import com.craft.studio.common.UserContext;
import com.craft.studio.entity.Artwork;
import com.craft.studio.entity.ArtworkOrder;
import com.craft.studio.entity.Settlement;
import com.craft.studio.entity.SysUser;
import com.craft.studio.mapper.ArtworkMapper;
import com.craft.studio.mapper.ArtworkOrderMapper;
import com.craft.studio.mapper.SettlementMapper;
import com.craft.studio.mapper.SysUserMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * 作品订单与分成结算。
 *
 * 订单状态机：0 待付 → 1 已付 → 2 已发货 → 3 已完成。
 * 完成后自动生成结算单：作者 70%、工坊 30%（需求文档 3.3 / 3.4 第 2 条），
 * 比例读 app.author-share-rate，避免硬编码在多处。
 */
@Service
public class OrderService {

    private static final DateTimeFormatter TS = DateTimeFormatter.ofPattern("yyyyMMddHHmmss");

    @Autowired private ArtworkOrderMapper orderMapper;
    @Autowired private ArtworkMapper artworkMapper;
    @Autowired private SettlementMapper settlementMapper;
    @Autowired private SysUserMapper userMapper;

    @Value("${app.author-share-rate:0.70}")
    private BigDecimal authorShareRate;

    /** 购买作品（需求文档 5.3 POST /api/artwork/order） */
    @Transactional
    public Map<String, Object> create(Long artworkId) {
        Artwork a = artworkMapper.selectById(artworkId);
        if (a == null) throw new BizException(404, "作品不存在");
        if (a.getStatus() == null || a.getStatus() != 1) throw new BizException("该作品当前不在售");
        if (Objects.equals(a.getAuthorId(), UserContext.id())) throw new BizException("不能购买自己的作品");
        long active = orderMapper.selectCount(new QueryWrapper<ArtworkOrder>()
                .eq("artwork_id", artworkId).in("status", 0, 1, 2));
        if (active > 0) throw new BizException("该作品已有进行中的订单，暂不可购买");

        SysUser buyer = userMapper.selectById(UserContext.id());
        BigDecimal amount = a.getPrice() == null ? a.getConsignPrice() : a.getPrice();
        if (amount == null) throw new BizException("该作品尚未定价");

        ArtworkOrder o = new ArtworkOrder();
        o.setOrderNo("AO" + LocalDateTime.now().format(TS) + String.format("%02d", new Random().nextInt(100)));
        o.setArtworkId(artworkId);
        o.setArtworkTitle(a.getTitle());
        o.setArtworkImage(firstImage(a.getImages()));
        o.setBuyerId(UserContext.id());
        o.setBuyerName(buyer == null ? UserContext.name() : buyer.getRealName());
        o.setAmount(amount);
        o.setAuthorShare(amount.multiply(authorShareRate).setScale(2, RoundingMode.HALF_UP));
        o.setPlatformShare(amount.subtract(o.getAuthorShare()));
        o.setStatus(0);
        orderMapper.insert(o);

        Map<String, Object> r = new LinkedHashMap<>();
        r.put("id", o.getId());
        r.put("orderNo", o.getOrderNo());
        r.put("amount", o.getAmount());
        r.put("authorShare", o.getAuthorShare());
        r.put("platformShare", o.getPlatformShare());
        return r;
    }

    /** 付款：订单转已付，作品置为已售，避免重复成交 */
    @Transactional
    public void pay(Long id) {
        ArtworkOrder o = require(id);
        if (o.getStatus() != 0) throw new BizException("只有待付款订单可以支付");
        if (!Objects.equals(o.getBuyerId(), UserContext.id()) && !UserContext.isOperator()) {
            throw new BizException(403, "只能支付自己的订单");
        }
        ArtworkOrder upd = new ArtworkOrder();
        upd.setId(id);
        upd.setStatus(1);
        upd.setPayTime(LocalDateTime.now());
        orderMapper.updateById(upd);

        Artwork au = new Artwork();
        au.setId(o.getArtworkId());
        au.setStatus(2);
        artworkMapper.updateById(au);
    }

    /** 发货：工坊运营填快递单号 */
    @Transactional
    public void ship(Long id, String expressNo) {
        UserContext.requireRole("operator");
        ArtworkOrder o = require(id);
        if (o.getStatus() != 1) throw new BizException("只有已付款订单可以发货");
        if (expressNo == null || expressNo.trim().isEmpty()) throw new BizException("请填写快递单号");
        ArtworkOrder upd = new ArtworkOrder();
        upd.setId(id);
        upd.setStatus(2);
        upd.setShipTime(LocalDateTime.now());
        upd.setExpressNo(expressNo.trim());
        orderMapper.updateById(upd);
    }

    /** 确认完成：生成分成结算单（待结算） */
    @Transactional
    public Map<String, Object> finish(Long id) {
        ArtworkOrder o = require(id);
        if (o.getStatus() != 2) throw new BizException("只有已发货订单可以确认完成");
        if (!Objects.equals(o.getBuyerId(), UserContext.id()) && !UserContext.isOperator()) {
            throw new BizException(403, "无权操作该订单");
        }
        ArtworkOrder upd = new ArtworkOrder();
        upd.setId(id);
        upd.setStatus(3);
        upd.setFinishTime(LocalDateTime.now());
        orderMapper.updateById(upd);

        Artwork a = artworkMapper.selectById(o.getArtworkId());
        Settlement s = new Settlement();
        s.setSettleNo("ST" + LocalDateTime.now().format(TS) + String.format("%02d", new Random().nextInt(100)));
        s.setOrderId(o.getId());
        s.setOrderNo(o.getOrderNo());
        s.setAuthorId(a == null ? null : a.getAuthorId());
        s.setAuthorName(a == null ? "-" : a.getAuthorName());
        s.setAuthorAmount(o.getAuthorShare());
        s.setWorkshopAmount(o.getPlatformShare());
        s.setStatus(0);
        settlementMapper.insert(s);

        Map<String, Object> r = new LinkedHashMap<>();
        r.put("ok", true);
        r.put("settleNo", s.getSettleNo());
        return r;
    }

    /** 管理端订单分页 */
    public PageResult<Map<String, Object>> page(int page, int size, String keyword, Integer status) {
        QueryWrapper<ArtworkOrder> w = new QueryWrapper<>();
        if (keyword != null && !keyword.isEmpty()) {
            w.and(x -> x.like("order_no", keyword).or().like("artwork_title", keyword).or().like("buyer_name", keyword));
        }
        if (status != null) w.eq("status", status);
        w.orderByDesc("create_time");
        Page<ArtworkOrder> p = orderMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (ArtworkOrder o : p.getRecords()) rows.add(view(o));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /** 我买到的作品 */
    public PageResult<Map<String, Object>> mine(int page, int size, Integer status) {
        QueryWrapper<ArtworkOrder> w = new QueryWrapper<ArtworkOrder>().eq("buyer_id", UserContext.id());
        if (status != null) w.eq("status", status);
        w.orderByDesc("create_time");
        Page<ArtworkOrder> p = orderMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (ArtworkOrder o : p.getRecords()) rows.add(view(o));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    public Map<String, Object> detail(Long id) {
        ArtworkOrder o = require(id);
        if (UserContext.isStudent() && !Objects.equals(o.getBuyerId(), UserContext.id())
                && !Objects.equals(artworkAuthorId(o.getArtworkId()), UserContext.id())) {
            throw new BizException(403, "无权查看该订单");
        }
        return view(o);
    }

    /** 结算单分页 */
    public PageResult<Map<String, Object>> settlePage(int page, int size, Integer status, String keyword) {
        QueryWrapper<Settlement> w = new QueryWrapper<>();
        if (status != null) w.eq("status", status);
        if (keyword != null && !keyword.isEmpty()) {
            w.and(x -> x.like("settle_no", keyword).or().like("order_no", keyword).or().like("author_name", keyword));
        }
        w.orderByDesc("create_time");
        Page<Settlement> p = settlementMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Settlement s : p.getRecords()) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("id", s.getId());
            m.put("settleNo", s.getSettleNo());
            m.put("orderNo", s.getOrderNo());
            m.put("authorId", s.getAuthorId());
            m.put("authorName", s.getAuthorName());
            m.put("authorAmount", s.getAuthorAmount());
            m.put("workshopAmount", s.getWorkshopAmount());
            m.put("total", s.getAuthorAmount() == null || s.getWorkshopAmount() == null
                    ? null : s.getAuthorAmount().add(s.getWorkshopAmount()));
            m.put("status", s.getStatus());
            m.put("statusText", s.getStatus() != null && s.getStatus() == 1 ? "已结算" : "待结算");
            m.put("settleTime", s.getSettleTime());
            m.put("createTime", s.getCreateTime());
            rows.add(m);
        }
        Map<String, Object> sum = new LinkedHashMap<>();
        BigDecimal pending = BigDecimal.ZERO, done = BigDecimal.ZERO;
        for (Settlement s : settlementMapper.selectList(null)) {
            if (s.getAuthorAmount() == null) continue;
            if (s.getStatus() != null && s.getStatus() == 1) done = done.add(s.getAuthorAmount());
            else pending = pending.add(s.getAuthorAmount());
        }
        sum.put("pending", pending);
        sum.put("done", done);
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /** 标记结算完成（线下打款后回填） */
    @Transactional
    public void settle(Long id) {
        UserContext.requireRole("operator");
        Settlement s = settlementMapper.selectById(id);
        if (s == null) throw new BizException(404, "结算单不存在");
        if (s.getStatus() != null && s.getStatus() == 1) throw new BizException("该结算单已结算");
        Settlement upd = new Settlement();
        upd.setId(id);
        upd.setStatus(1);
        upd.setSettleTime(LocalDateTime.now());
        settlementMapper.updateById(upd);
    }

    /** 结算汇总：待结算 / 已结算金额，页面顶部两个数字 */
    public Map<String, Object> settleSummary() {
        BigDecimal pending = BigDecimal.ZERO, done = BigDecimal.ZERO;
        for (Settlement s : settlementMapper.selectList(null)) {
            if (s.getAuthorAmount() == null) continue;
            if (s.getStatus() != null && s.getStatus() == 1) done = done.add(s.getAuthorAmount());
            else pending = pending.add(s.getAuthorAmount());
        }
        Map<String, Object> r = new LinkedHashMap<>();
        r.put("pending", pending);
        r.put("done", done);
        return r;
    }

    private Long artworkAuthorId(Long artworkId) {
        Artwork a = artworkMapper.selectById(artworkId);
        return a == null ? null : a.getAuthorId();
    }

    private ArtworkOrder require(Long id) {
        ArtworkOrder o = orderMapper.selectById(id);
        if (o == null) throw new BizException(404, "订单不存在");
        return o;
    }

    private String firstImage(String images) {
        if (images == null || images.isEmpty()) return null;
        return images.split(",")[0];
    }

    public String statusText(Integer s) {
        if (s == null) return "-";
        switch (s) {
            case 0: return "待付款";
            case 1: return "已付款";
            case 2: return "已发货";
            case 3: return "已完成";
            default: return "未知";
        }
    }

    private Map<String, Object> view(ArtworkOrder o) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", o.getId());
        m.put("orderNo", o.getOrderNo());
        m.put("artworkId", o.getArtworkId());
        m.put("artworkTitle", o.getArtworkTitle());
        m.put("artworkImage", o.getArtworkImage());
        m.put("buyerId", o.getBuyerId());
        m.put("buyerName", o.getBuyerName());
        m.put("amount", o.getAmount());
        m.put("authorShare", o.getAuthorShare());
        m.put("platformShare", o.getPlatformShare());
        m.put("status", o.getStatus());
        m.put("statusText", statusText(o.getStatus()));
        m.put("payTime", o.getPayTime());
        m.put("shipTime", o.getShipTime());
        m.put("expressNo", o.getExpressNo());
        m.put("finishTime", o.getFinishTime());
        m.put("createTime", o.getCreateTime());
        Artwork a = o.getArtworkId() == null ? null : artworkMapper.selectById(o.getArtworkId());
        m.put("authorName", a == null ? "-" : a.getAuthorName());
        m.put("craftType", a == null ? null : a.getCraftType());
        m.put("today", LocalDate.now().toString());
        return m;
    }
}
