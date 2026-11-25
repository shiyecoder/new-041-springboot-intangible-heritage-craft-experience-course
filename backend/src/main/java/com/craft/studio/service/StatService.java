package com.craft.studio.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.craft.studio.common.UserContext;
import com.craft.studio.entity.*;
import com.craft.studio.mapper.*;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * 统计口径集中在 Service，前端只负责画图。
 *
 * 数据量在演示级别（万行以内），这里按「取当月/近 6 月原始行 → 内存聚合」的方式算，
 * 好处是口径只有一处、不依赖数据库方言；真实生产应换成按月预聚合的统计表。
 */
@Service
public class StatService {

    private static final DateTimeFormatter YM = DateTimeFormatter.ofPattern("yyyy-MM");

    @Autowired private BookingMapper bookingMapper;
    @Autowired private CraftCourseMapper courseMapper;
    @Autowired private CourseSlotMapper slotMapper;
    @Autowired private ArtworkMapper artworkMapper;
    @Autowired private ArtworkOrderMapper orderMapper;
    @Autowired private MaterialUseMapper materialUseMapper;
    @Autowired private SettlementMapper settlementMapper;
    @Autowired private SysUserMapper userMapper;

    /** 运营看板：6 个 KPI + 6 组图表数据（需求文档硬性要求 2） */
    public Map<String, Object> dashboard() {
        LocalDate today = LocalDate.now();
        YearMonth thisMonth = YearMonth.from(today);
        LocalDateTime monthStart = thisMonth.atDay(1).atStartOfDay();
        LocalDateTime monthEnd = thisMonth.atEndOfMonth().atTime(23, 59, 59);

        List<Booking> all = bookingMapper.selectList(null);
        List<ArtworkOrder> orders = orderMapper.selectList(null);
        List<MaterialUse> uses = materialUseMapper.selectList(null);

        // ---- KPI ----
        int monthBookings = 0, monthVerified = 0, monthNoShow = 0;
        BigDecimal monthCourseIncome = BigDecimal.ZERO;
        for (Booking b : all) {
            if (b.getCreateTime() == null || b.getCreateTime().isBefore(monthStart) || b.getCreateTime().isAfter(monthEnd)) continue;
            if (b.getStatus() != null && b.getStatus() == 2) continue;
            monthBookings += b.getQty() == null ? 1 : b.getQty();
            if (b.getStatus() != null && b.getStatus() == 1) monthVerified += b.getQty() == null ? 1 : b.getQty();
            if (b.getStatus() != null && b.getStatus() == 3) monthNoShow++;
            if (b.getAmount() != null) monthCourseIncome = monthCourseIncome.add(b.getAmount());
        }
        BigDecimal monthArtAmount = BigDecimal.ZERO;
        int monthArtSold = 0;
        for (ArtworkOrder o : orders) {
            if (o.getCreateTime() == null || o.getCreateTime().isBefore(monthStart)) continue;
            if (o.getStatus() != null && o.getStatus() >= 1) {
                monthArtSold++;
                monthArtAmount = monthArtAmount.add(o.getAmount() == null ? BigDecimal.ZERO : o.getAmount());
            }
        }
        BigDecimal monthCost = BigDecimal.ZERO;
        for (MaterialUse u : uses) {
            if (u.getCreateTime() == null || u.getCreateTime().isBefore(monthStart)) continue;
            if (u.getCost() != null) monthCost = monthCost.add(u.getCost());
        }
        BigDecimal pendingSettle = BigDecimal.ZERO;
        for (Settlement s : settlementMapper.selectList(null)) {
            if (s.getAuthorAmount() == null) continue;
            if (s.getStatus() == null || s.getStatus() == 0) pendingSettle = pendingSettle.add(s.getAuthorAmount());
        }

        // 核销率按「课已经上完的约课」算，而不是按下单时间算：
        // 否则本月刚约的课还没到日子，核销率会被稀释成一个没意义的数字。
        Map<Long, LocalDateTime> slotStart = new HashMap<>();
        for (CourseSlot sl : slotMapper.selectList(null)) slotStart.put(sl.getId(), sl.getStartTime());
        int endedBookings = 0, verifiedEnded = 0;
        LocalDateTime now = LocalDateTime.now();
        for (Booking b : all) {
            LocalDateTime st = slotStart.get(b.getSlotId());
            if (st == null || st.isAfter(now)) continue;
            if (b.getStatus() != null && b.getStatus() == 2) continue;   // 已取消不计入
            int q = b.getQty() == null ? 1 : b.getQty();
            endedBookings += q;
            if (b.getStatus() != null && b.getStatus() == 1) verifiedEnded += q;
        }
        int verifyRate = endedBookings == 0 ? 0 : (int) Math.round(verifiedEnded * 100.0 / endedBookings);

        Map<String, Object> kpi = new LinkedHashMap<>();
        kpi.put("monthBookings", monthBookings);
        kpi.put("verifyRate", verifyRate);
        kpi.put("courseIncome", monthCourseIncome);
        kpi.put("artworkSold", monthArtSold);
        kpi.put("artworkAmount", monthArtAmount);
        kpi.put("pendingSettle", pendingSettle);
        kpi.put("materialCost", monthCost);
        kpi.put("costRate", monthCourseIncome.compareTo(BigDecimal.ZERO) == 0 ? 0
                : monthCost.multiply(BigDecimal.valueOf(100)).divide(monthCourseIncome, 1, java.math.RoundingMode.HALF_UP));

        // ---- 图 1：近 6 个月约课人次 ----
        List<String> months = new ArrayList<>();
        List<Integer> bookingSeries = new ArrayList<>();
        List<Integer> verifySeries = new ArrayList<>();
        for (int i = 5; i >= 0; i--) {
            YearMonth ym = thisMonth.minusMonths(i);
            months.add(ym.getMonthValue() + "月");
            int cnt = 0, ver = 0, total = 0;
            for (Booking b : all) {
                if (b.getCreateTime() == null) continue;
                if (!YearMonth.from(b.getCreateTime()).equals(ym)) continue;
                if (b.getStatus() != null && b.getStatus() == 2) continue;
                int q = b.getQty() == null ? 1 : b.getQty();
                cnt += q;
                // 核销率只统计「课已上完」的约课，与顶部 KPI 同一口径，
                // 否则本月刚约还没到日子的课会把曲线最后一段拉成 0%。
                LocalDateTime st = slotStart.get(b.getSlotId());
                if (st == null || st.isAfter(now)) continue;
                total += q;
                if (b.getStatus() != null && b.getStatus() == 1) ver += q;
            }
            bookingSeries.add(cnt);
            verifySeries.add(total == 0 ? 0 : (int) Math.round(ver * 100.0 / total));
        }

        // ---- 图 3：工艺类型占比（按在册课程） ----
        Map<String, Integer> craftCount = new LinkedHashMap<>();
        for (CraftCourse c : courseMapper.selectList(null)) {
            craftCount.merge(c.getCraftType(), 1, Integer::sum);
        }
        List<Map<String, Object>> craftPie = new ArrayList<>();
        for (Map.Entry<String, Integer> e : craftCount.entrySet()) {
            Map<String, Object> x = new LinkedHashMap<>();
            x.put("name", e.getKey());
            x.put("value", e.getValue());
            craftPie.add(x);
        }

        // ---- 图 4：课程报名排行 Top5 ----
        Map<Long, Integer> courseCount = new HashMap<>();
        for (Booking b : all) {
            if (b.getStatus() != null && b.getStatus() == 2) continue;
            if (b.getCreateTime() == null || !YearMonth.from(b.getCreateTime()).equals(thisMonth)) continue;
            courseCount.merge(b.getCourseId(), b.getQty() == null ? 1 : b.getQty(), Integer::sum);
        }
        List<Map.Entry<Long, Integer>> rank = new ArrayList<>(courseCount.entrySet());
        rank.sort((a, b) -> b.getValue() - a.getValue());
        List<Map<String, Object>> courseRank = new ArrayList<>();
        for (int i = 0; i < Math.min(5, rank.size()); i++) {
            CraftCourse c = courseMapper.selectById(rank.get(i).getKey());
            Map<String, Object> x = new LinkedHashMap<>();
            x.put("name", c == null ? "已删除课程" : c.getName());
            x.put("value", rank.get(i).getValue());
            courseRank.add(x);
        }

        // ---- 图 5：材料成本构成（按材料包所属工艺） ----
        Map<String, BigDecimal> costByCraft = new LinkedHashMap<>();
        for (MaterialUse u : uses) {
            if (u.getCost() == null) continue;
            if (u.getCreateTime() == null || u.getCreateTime().isBefore(monthStart)) continue;
            CraftCourse c = u.getCourseId() == null ? null : courseMapper.selectById(u.getCourseId());
            String key = c == null ? "其他" : c.getCraftType();
            costByCraft.merge(key, u.getCost(), BigDecimal::add);
        }
        List<Map<String, Object>> costChart = new ArrayList<>();
        for (Map.Entry<String, BigDecimal> e : costByCraft.entrySet()) {
            Map<String, Object> x = new LinkedHashMap<>();
            x.put("name", e.getKey());
            x.put("value", e.getValue());
            costChart.add(x);
        }

        // ---- 图 6：近 6 个月作品成交额 ----
        List<BigDecimal> artSeries = new ArrayList<>();
        for (int i = 5; i >= 0; i--) {
            YearMonth ym = thisMonth.minusMonths(i);
            BigDecimal sum = BigDecimal.ZERO;
            for (ArtworkOrder o : orders) {
                if (o.getCreateTime() == null) continue;
                if (!YearMonth.from(o.getCreateTime()).equals(ym)) continue;
                if (o.getStatus() == null || o.getStatus() < 1) continue;
                sum = sum.add(o.getAmount() == null ? BigDecimal.ZERO : o.getAmount());
            }
            artSeries.add(sum);
        }

        Map<String, Object> charts = new LinkedHashMap<>();
        charts.put("months", months);
        charts.put("bookings", bookingSeries);
        charts.put("verifyRate", verifySeries);
        charts.put("craftPie", craftPie);
        charts.put("courseRank", courseRank);
        charts.put("materialCost", costChart);
        charts.put("artworkAmount", artSeries);

        // ---- 待办 ----
        Map<String, Object> todo = new LinkedHashMap<>();
        todo.put("todaySlots", slotMapper.selectCount(new QueryWrapper<CourseSlot>()
                .ge("start_time", today.atStartOfDay())
                .lt("start_time", today.plusDays(1).atStartOfDay())));
        todo.put("pendingVerify", bookingMapper.selectCount(new QueryWrapper<Booking>().eq("status", 0)));
        todo.put("pendingConsign", artworkMapper.selectCount(new QueryWrapper<Artwork>().eq("consign_status", 1)));
        todo.put("pendingShip", orderMapper.selectCount(new QueryWrapper<ArtworkOrder>().eq("status", 1)));
        todo.put("pendingSettle", settlementMapper.selectCount(new QueryWrapper<Settlement>().eq("status", 0)));
        todo.put("monthNoShow", monthNoShow);

        Map<String, Object> r = new LinkedHashMap<>();
        r.put("kpi", kpi);
        r.put("charts", charts);
        r.put("todo", todo);
        return r;
    }

    /** 课程统计（需求文档 5.3 GET /api/stat/course）：报名数、核销率、按课程明细 */
    public Map<String, Object> courseStat(String month) {
        YearMonth ym = month == null || month.isEmpty() ? YearMonth.now() : YearMonth.parse(month);
        LocalDateTime start = ym.atDay(1).atStartOfDay();
        LocalDateTime end = ym.atEndOfMonth().atTime(23, 59, 59);

        List<Booking> list = bookingMapper.selectList(new QueryWrapper<Booking>()
                .ge("create_time", start).le("create_time", end).ne("status", 2));
        Map<Long, int[]> agg = new LinkedHashMap<>();
        for (Booking b : list) {
            int[] v = agg.computeIfAbsent(b.getCourseId(), k -> new int[3]);
            int qty = b.getQty() == null ? 1 : b.getQty();
            v[0] += qty;
            if (b.getStatus() != null && b.getStatus() == 1) v[1] += qty;
            if (b.getStatus() != null && b.getStatus() == 3) v[2]++;
        }
        List<Map<String, Object>> rows = new ArrayList<>();
        int total = 0, verified = 0;
        for (Map.Entry<Long, int[]> e : agg.entrySet()) {
            CraftCourse c = courseMapper.selectById(e.getKey());
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("courseId", e.getKey());
            m.put("courseName", c == null ? "已删除课程" : c.getName());
            m.put("craftType", c == null ? "-" : c.getCraftType());
            m.put("bookings", e.getValue()[0]);
            m.put("verified", e.getValue()[1]);
            m.put("noShow", e.getValue()[2]);
            m.put("verifyRate", e.getValue()[0] == 0 ? 0
                    : (int) Math.round(e.getValue()[1] * 100.0 / e.getValue()[0]));
            rows.add(m);
            total += e.getValue()[0];
            verified += e.getValue()[1];
        }
        rows.sort((a, b) -> (int) b.get("bookings") - (int) a.get("bookings"));

        Map<String, Object> r = new LinkedHashMap<>();
        r.put("month", ym.format(YM));
        r.put("bookings", total);
        r.put("verified", verified);
        r.put("verifyRate", total == 0 ? 0 : (int) Math.round(verified * 100.0 / total));
        r.put("rows", rows);
        return r;
    }

    /** 各角色工作台数字：侧边栏角标与首页提示用 */
    public Map<String, Object> workbench() {
        Map<String, Object> r = new LinkedHashMap<>();
        LocalDate today = LocalDate.now();
        if (UserContext.isOperator()) {
            r.put("pendingVerify", bookingMapper.selectCount(new QueryWrapper<Booking>()
                    .eq("status", 0)
                    .ge("create_time", today.minusDays(1).atStartOfDay())));
            r.put("pendingConsign", artworkMapper.selectCount(new QueryWrapper<Artwork>().eq("consign_status", 1)));
            r.put("pendingShip", orderMapper.selectCount(new QueryWrapper<ArtworkOrder>().eq("status", 1)));
            r.put("pendingSettle", settlementMapper.selectCount(new QueryWrapper<Settlement>().eq("status", 0)));
            r.put("todaySlots", slotMapper.selectCount(new QueryWrapper<CourseSlot>()
                    .ge("start_time", today.atStartOfDay())
                    .lt("start_time", today.plusDays(1).atStartOfDay())));
            r.put("students", userMapper.selectCount(new QueryWrapper<SysUser>().eq("role_code", "student")));
        } else if (UserContext.isInheritor()) {
            List<Long> courseIds = new ArrayList<>();
            for (CraftCourse c : courseMapper.selectList(new QueryWrapper<CraftCourse>()
                    .eq("inheritor_id", UserContext.id()))) {
                courseIds.add(c.getId());
            }
            long todayLessons = courseIds.isEmpty() ? 0 : slotMapper.selectCount(new QueryWrapper<CourseSlot>()
                    .in("course_id", courseIds)
                    .ge("start_time", today.atStartOfDay())
                    .lt("start_time", today.plusDays(1).atStartOfDay()));
            long pending = bookingMapper.selectCount(new QueryWrapper<Booking>()
                    .eq("inheritor_id", UserContext.id()).eq("status", 0));
            // 待点评：自己课上产出、还没打星的作品
            List<Long> bookingIds = new ArrayList<>();
            for (Booking b : bookingMapper.selectList(new QueryWrapper<Booking>()
                    .eq("inheritor_id", UserContext.id()))) {
                bookingIds.add(b.getId());
            }
            long awaitingReview = bookingIds.isEmpty() ? 0
                    : artworkMapper.selectCount(new QueryWrapper<Artwork>()
                        .in("booking_id", bookingIds).isNull("rating"));
            r.put("todaySlots", todayLessons);
            r.put("pendingVerify", pending);
            r.put("pendingReview", awaitingReview);
            r.put("myCourses", courseIds.size());
        } else {
            long upcoming = bookingMapper.selectCount(new QueryWrapper<Booking>()
                    .eq("student_id", UserContext.id()).eq("status", 0));
            long myArtworks = artworkMapper.selectCount(new QueryWrapper<Artwork>()
                    .eq("author_id", UserContext.id()));
            long myOrders = orderMapper.selectCount(new QueryWrapper<ArtworkOrder>()
                    .eq("buyer_id", UserContext.id()));
            r.put("upcoming", upcoming);
            r.put("myArtworks", myArtworks);
            r.put("myOrders", myOrders);
        }
        return r;
    }
}
