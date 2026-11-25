package com.craft.studio.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.BizException;
import com.craft.studio.common.PageResult;
import com.craft.studio.common.UserContext;
import com.craft.studio.entity.*;
import com.craft.studio.mapper.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * 约课全流程：报价 → 下单 → 到店核销 → 取消 / 爽约。
 *
 * 三条关键业务规则（需求文档 3.4）在这里集中实现：
 * 1) 时段满员不可再约（容量校验 + 事务内回写 booked）；
 * 2) 爽约 2 次以上限制约课 30 天（按手机号统计近 30 天 status=3 的条数）；
 * 3) 开课前 24 小时可全额取消，之后扣 30% 材料损耗。
 */
@Service
public class BookingService {

    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMdd");

    @Autowired private BookingMapper bookingMapper;
    @Autowired private BookingMaterialMapper bookingMaterialMapper;
    @Autowired private CourseSlotMapper slotMapper;
    @Autowired private CraftCourseMapper courseMapper;
    @Autowired private MaterialMapper materialMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private CourseService courseService;

    @Value("${app.no-show-limit:2}")
    private int noShowLimit;

    @Value("${app.no-show-window-days:30}")
    private int noShowWindowDays;

    @Value("${app.free-cancel-hours:24}")
    private int freeCancelHours;

    /** 报价：课时费 + 加购材料包，前端在确认页展示（不落库） */
    public Map<String, Object> quote(Long slotId, Integer qty, List<Map<String, Object>> materials) {
        CourseSlot slot = courseService.requireBookable(slotId, qty == null ? 1 : qty);
        CraftCourse c = courseService.get(slot.getCourseId());
        int n = qty == null || qty < 1 ? 1 : qty;
        BigDecimal fee = c.getMaterialFee().multiply(BigDecimal.valueOf(n));
        BigDecimal extra = BigDecimal.ZERO;
        List<Map<String, Object>> items = new ArrayList<>();
        if (materials != null) {
            for (Map<String, Object> it : materials) {
                Long mid = Long.valueOf(String.valueOf(it.get("materialId")));
                int q = it.get("qty") == null ? 1 : Integer.parseInt(String.valueOf(it.get("qty")));
                Material m = materialMapper.selectById(mid);
                if (m == null || m.getStatus() == null || m.getStatus() == 0) continue;
                BigDecimal amt = m.getPrice().multiply(BigDecimal.valueOf(q));
                extra = extra.add(amt);
                Map<String, Object> x = new LinkedHashMap<>();
                x.put("materialId", mid);
                x.put("materialName", m.getName());
                x.put("qty", q);
                x.put("amount", amt);
                items.add(x);
            }
        }
        Map<String, Object> r = new LinkedHashMap<>();
        r.put("slotId", slotId);
        r.put("courseId", c.getId());
        r.put("courseName", c.getName());
        r.put("startTime", slot.getStartTime());
        r.put("qty", n);
        r.put("materialFee", fee);
        r.put("extraFee", extra);
        r.put("amount", fee.add(extra));
        r.put("items", items);
        return r;
    }

    /** 约课下单（需求文档 5.3 POST /api/booking） */
    @Transactional
    public Map<String, Object> create(Long slotId, String studentName, String phone, Integer qty,
                                      List<Map<String, Object>> materials, String remark) {
        if (slotId == null) throw new BizException("请选择上课时段");
        if (phone == null || !phone.matches("1\\d{10}")) throw new BizException("请填写 11 位手机号");
        if (studentName == null || studentName.trim().isEmpty()) throw new BizException("请填写学员姓名");
        int n = qty == null || qty < 1 ? 1 : qty;

        // 规则 2：爽约限制
        long noShow = bookingMapper.selectCount(new QueryWrapper<Booking>()
                .eq("phone", phone.trim())
                .eq("status", 3)
                .ge("create_time", LocalDateTime.now().minusDays(noShowWindowDays)));
        if (noShow >= noShowLimit) {
            throw new BizException("该手机号近 " + noShowWindowDays + " 天爽约 " + noShow
                    + " 次，暂停约课 " + noShowWindowDays + " 天");
        }

        // 规则 1：容量校验（requireBookable 内已判断剩余名额）
        CourseSlot slot = courseService.requireBookable(slotId, n);

        // 同一时段同一手机号不允许重复占位
        long dup = bookingMapper.selectCount(new QueryWrapper<Booking>()
                .eq("slot_id", slotId).eq("phone", phone.trim()).in("status", 0, 1));
        if (dup > 0) throw new BizException("该手机号已约过这个时段");

        CraftCourse c = courseService.get(slot.getCourseId());
        BigDecimal fee = c.getMaterialFee().multiply(BigDecimal.valueOf(n));
        BigDecimal extra = BigDecimal.ZERO;
        List<Map<String, Object>> items = new ArrayList<>();
        if (materials != null) {
            for (Map<String, Object> it : materials) {
                Long mid = Long.valueOf(String.valueOf(it.get("materialId")));
                int q = it.get("qty") == null ? 1 : Integer.parseInt(String.valueOf(it.get("qty")));
                Material m = materialMapper.selectById(mid);
                if (m == null || m.getStatus() == null || m.getStatus() == 0) continue;
                if (m.getStock() != null && m.getStock() < q) {
                    throw new BizException("材料包「" + m.getName() + "」库存不足");
                }
                extra = extra.add(m.getPrice().multiply(BigDecimal.valueOf(q)));
                Map<String, Object> x = new LinkedHashMap<>();
                x.put("materialId", mid);
                x.put("materialName", m.getName());
                x.put("qty", q);
                x.put("amount", m.getPrice().multiply(BigDecimal.valueOf(q)));
                items.add(x);
            }
        }

        Booking b = new Booking();
        b.setBookingNo(nextNo());
        b.setSlotId(slotId);
        b.setCourseId(c.getId());
        b.setInheritorId(c.getInheritorId());
        b.setStudentId(UserContext.id());
        b.setStudentName(studentName.trim());
        b.setPhone(phone.trim());
        b.setQty(n);
        b.setMaterialFee(fee);
        b.setExtraFee(extra);
        b.setAmount(fee.add(extra));
        b.setStatus(0);
        b.setRemark(remark);
        bookingMapper.insert(b);

        for (Map<String, Object> it : items) {
            BookingMaterial bm = new BookingMaterial();
            bm.setBookingId(b.getId());
            bm.setMaterialId((Long) it.get("materialId"));
            bm.setMaterialName((String) it.get("materialName"));
            bm.setQty((Integer) it.get("qty"));
            bm.setAmount((BigDecimal) it.get("amount"));
            bm.setCreateTime(LocalDateTime.now());
            bookingMaterialMapper.insert(bm);
            // 材料包出库：库存与销量一起走
            Material m = materialMapper.selectById((Long) it.get("materialId"));
            Material upd = new Material();
            upd.setId(m.getId());
            upd.setStock(Math.max(0, (m.getStock() == null ? 0 : m.getStock()) - (Integer) it.get("qty")));
            materialMapper.updateById(upd);
        }

        // 回写时段报名数并重算状态（满员后 status 变 1，后续约课会被拦）
        int booked = (slot.getBooked() == null ? 0 : slot.getBooked()) + n;
        CourseSlot su = new CourseSlot();
        su.setId(slotId);
        su.setBooked(booked);
        slotMapper.updateById(su);
        courseService.recomputeStatus(slotId);

        Map<String, Object> r = new LinkedHashMap<>();
        r.put("id", b.getId());
        r.put("bookingNo", b.getBookingNo());
        r.put("amount", b.getAmount());
        r.put("status", 0);
        r.put("startTime", slot.getStartTime());
        return r;
    }

    /** 到店核销（需求文档 5.3 POST /api/booking/{no}/verify），运营与传承人都可操作 */
    @Transactional
    public Map<String, Object> verify(String bookingNo) {
        Booking b = bookingMapper.selectOne(new QueryWrapper<Booking>().eq("booking_no", bookingNo.trim()));
        if (b == null) throw new BizException(404, "约课号不存在");
        if (b.getStatus() == 1) throw new BizException("该约课已核销，请勿重复操作");
        if (b.getStatus() == 2) throw new BizException("该约课已取消，不能核销");
        if (b.getStatus() == 3) throw new BizException("该约课已标记爽约，不能核销");
        Booking upd = new Booking();
        upd.setId(b.getId());
        upd.setStatus(1);
        upd.setVerifyTime(LocalDateTime.now());
        upd.setVerifyBy(UserContext.id());
        bookingMapper.updateById(upd);
        Map<String, Object> r = new LinkedHashMap<>();
        r.put("ok", true);
        r.put("bookingNo", b.getBookingNo());
        r.put("verifyTime", upd.getVerifyTime());
        r.put("studentName", b.getStudentName());
        return r;
    }

    /** 取消：开课前 24 小时全额退，之后扣 30% 材料损耗 */
    @Transactional
    public Map<String, Object> cancel(Long id, String reason) {
        Booking b = bookingMapper.selectById(id);
        if (b == null) throw new BizException(404, "约课记录不存在");
        if (b.getStatus() != 0) throw new BizException("只有待上课的约课可以取消");
        CourseSlot slot = slotMapper.selectById(b.getSlotId());
        if (slot != null && slot.getStartTime().isBefore(LocalDateTime.now())) {
            throw new BizException("课程已开始，不能取消");
        }
        String note = cancelNote(slot);
        Booking upd = new Booking();
        upd.setId(id);
        upd.setStatus(2);
        upd.setCancelReason(reason == null || reason.isEmpty() ? "学员取消" : reason);
        bookingMapper.updateById(upd);

        if (slot != null) {
            CourseSlot su = new CourseSlot();
            su.setId(slot.getId());
            su.setBooked(Math.max(0, (slot.getBooked() == null ? 0 : slot.getBooked()) - (b.getQty() == null ? 1 : b.getQty())));
            slotMapper.updateById(su);
            courseService.recomputeStatus(slot.getId());
        }
        Map<String, Object> r = new LinkedHashMap<>();
        r.put("ok", true);
        r.put("note", note);
        return r;
    }

    /** 取消前的退款口径预览，前端在确认框里先告诉用户扣多少 */
    public Map<String, Object> cancelPreview(Long id) {
        Booking b = bookingMapper.selectById(id);
        if (b == null) throw new BizException(404, "约课记录不存在");
        CourseSlot slot = slotMapper.selectById(b.getSlotId());
        Map<String, Object> r = new LinkedHashMap<>();
        r.put("note", cancelNote(slot));
        r.put("amount", b.getAmount());
        return r;
    }

    private String cancelNote(CourseSlot slot) {
        if (slot == null) return "取消成功";
        long hours = java.time.Duration.between(LocalDateTime.now(), slot.getStartTime()).toHours();
        if (hours >= freeCancelHours) {
            return "距开课 " + hours + " 小时，可全额退款 " + freeCancelHours + " 小时内到账";
        }
        return "距开课不足 " + freeCancelHours + " 小时，退还 70%，扣 30% 作为材料损耗";
    }

    /** 标记爽约（运营/传承人操作），计入爽约统计 */
    @Transactional
    public void noShow(Long id, String remark) {
        Booking b = bookingMapper.selectById(id);
        if (b == null) throw new BizException(404, "约课记录不存在");
        if (b.getStatus() == 1) throw new BizException("已核销的记录不能标记爽约");
        if (b.getStatus() != 0) throw new BizException("只有待上课的记录可以标记爽约");
        Booking upd = new Booking();
        upd.setId(id);
        upd.setStatus(3);
        upd.setRemark(remark);
        bookingMapper.updateById(upd);
    }

    /** 管理端约课分页 */
    public PageResult<Map<String, Object>> page(int page, int size, String keyword, Long courseId,
                                                Integer status, Long inheritorId,
                                                String startDate, String endDate) {
        QueryWrapper<Booking> w = new QueryWrapper<>();
        if (keyword != null && !keyword.isEmpty()) {
            w.and(x -> x.like("booking_no", keyword).or().like("student_name", keyword).or().like("phone", keyword));
        }
        if (courseId != null) w.eq("course_id", courseId);
        if (status != null) w.eq("status", status);
        if (inheritorId != null) w.eq("inheritor_id", inheritorId);
        if (startDate != null && !startDate.isEmpty()) w.ge("create_time", startDate + " 00:00:00");
        if (endDate != null && !endDate.isEmpty()) w.le("create_time", endDate + " 23:59:59");
        w.orderByDesc("create_time");
        Page<Booking> p = bookingMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Booking b : p.getRecords()) rows.add(view(b, true));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /** 学员「我的约课」 */
    public PageResult<Map<String, Object>> mine(int page, int size, Integer status) {
        QueryWrapper<Booking> w = new QueryWrapper<Booking>()
                .eq("student_id", UserContext.id());
        if (status != null) w.eq("status", status);
        w.orderByDesc("create_time");
        Page<Booking> p = bookingMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (Booking b : p.getRecords()) rows.add(view(b, false));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    public Map<String, Object> detail(Long id) {
        Booking b = bookingMapper.selectById(id);
        if (b == null) throw new BizException(404, "约课记录不存在");
        // 学员只能看自己的记录，越权直接 403（需求文档 6：接口防越权）
        if (UserContext.isStudent() && !Objects.equals(b.getStudentId(), UserContext.id())) {
            throw new BizException(403, "无权查看他人的约课记录");
        }
        Map<String, Object> m = view(b, true);
        List<Map<String, Object>> items = new ArrayList<>();
        for (BookingMaterial bm : bookingMaterialMapper.selectList(
                new QueryWrapper<BookingMaterial>().eq("booking_id", b.getId()))) {
            Map<String, Object> x = new LinkedHashMap<>();
            x.put("materialName", bm.getMaterialName());
            x.put("qty", bm.getQty());
            x.put("amount", bm.getAmount());
            items.add(x);
        }
        m.put("materials", items);
        return m;
    }

    /** 约课视图：把课程名、传承人、时段、状态文案一次拼好 */
    public Map<String, Object> view(Booking b, boolean withDetail) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", b.getId());
        m.put("bookingNo", b.getBookingNo());
        m.put("studentName", b.getStudentName());
        m.put("phone", b.getPhone());
        m.put("qty", b.getQty());
        m.put("amount", b.getAmount());
        m.put("materialFee", b.getMaterialFee());
        m.put("extraFee", b.getExtraFee());
        m.put("status", b.getStatus());
        m.put("statusText", statusText(b.getStatus()));
        m.put("verifyTime", b.getVerifyTime());
        m.put("cancelReason", b.getCancelReason());
        m.put("remark", b.getRemark());
        m.put("createTime", b.getCreateTime());
        m.put("courseId", b.getCourseId());
        CraftCourse c = b.getCourseId() == null ? null : courseMapper.selectById(b.getCourseId());
        m.put("courseName", c == null ? "-" : c.getName());
        m.put("craftType", c == null ? null : c.getCraftType());
        m.put("cover", c == null ? null : c.getCover());
        m.put("duration", c == null ? null : c.getDuration());
        SysUser inheritor = b.getInheritorId() == null ? null : userMapper.selectById(b.getInheritorId());
        m.put("inheritorName", inheritor == null ? "-" : inheritor.getRealName());
        CourseSlot slot = b.getSlotId() == null ? null : slotMapper.selectById(b.getSlotId());
        m.put("startTime", slot == null ? null : slot.getStartTime());
        m.put("endTime", slot == null ? null : slot.getEndTime());
        if (withDetail) {
            SysUser stu = b.getStudentId() == null ? null : userMapper.selectById(b.getStudentId());
            m.put("studentAvatar", stu == null ? null : stu.getAvatar());
        }
        return m;
    }

    public String statusText(Integer s) {
        if (s == null) return "-";
        switch (s) {
            case 0: return "待上课";
            case 1: return "已核销";
            case 2: return "已取消";
            case 3: return "爽约";
            default: return "未知";
        }
    }

    /** 约课号：BK + 日期 + 当日流水（唯一） */
    private String nextNo() {
        String day = LocalDate.now().format(DAY);
        long today = bookingMapper.selectCount(new QueryWrapper<Booking>()
                .likeRight("booking_no", "BK" + day));
        return "BK" + day + String.format("%03d", today + 1);
    }
}
