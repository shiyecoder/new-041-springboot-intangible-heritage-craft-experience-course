package com.craft.studio.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.craft.studio.common.BizException;
import com.craft.studio.common.PageResult;
import com.craft.studio.entity.CraftCourse;
import com.craft.studio.entity.CourseSlot;
import com.craft.studio.entity.SysUser;
import com.craft.studio.mapper.CraftCourseMapper;
import com.craft.studio.mapper.CourseSlotMapper;
import com.craft.studio.mapper.SysUserMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * 课程与时段的读写。
 *
 * 时段状态由这里的 recomputeStatus 统一维护，避免多处各写一套判断：
 * 0 可约 / 1 已满（booked ≥ capacity）/ 2 已结束（end_time 早于当前时间）。
 */
@Service
public class CourseService {

    private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("yyyyMMdd");
    private static final DateTimeFormatter MONTH = DateTimeFormatter.ofPattern("yyyy-MM");

    @Autowired private CraftCourseMapper courseMapper;
    @Autowired private CourseSlotMapper slotMapper;
    @Autowired private SysUserMapper userMapper;

    /** 管理端课程分页：工艺、难度、状态、关键字 */
    public PageResult<Map<String, Object>> page(int page, int size, String keyword, String craftType,
                                                Integer difficulty, Integer status) {
        QueryWrapper<CraftCourse> w = new QueryWrapper<>();
        if (keyword != null && !keyword.isEmpty()) w.like("name", keyword);
        if (craftType != null && !craftType.isEmpty()) w.eq("craft_type", craftType);
        if (difficulty != null) w.eq("difficulty", difficulty);
        if (status != null) w.eq("status", status);
        w.orderByDesc("create_time");
        Page<CraftCourse> p = courseMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (CraftCourse c : p.getRecords()) rows.add(view(c));
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /** 门户课程清单：按工艺、难度、最长时长筛选（需求文档 3.1 课程浏览） */
    public List<Map<String, Object>> publicList(String craftType, Integer difficulty, Integer maxDuration, String keyword) {
        QueryWrapper<CraftCourse> w = new QueryWrapper<CraftCourse>().eq("status", 1);
        if (craftType != null && !craftType.isEmpty()) w.eq("craft_type", craftType);
        if (difficulty != null) w.eq("difficulty", difficulty);
        if (maxDuration != null && maxDuration > 0) w.le("duration", maxDuration);
        if (keyword != null && !keyword.isEmpty()) w.like("name", keyword);
        w.orderByAsc("material_fee");
        List<Map<String, Object>> list = new ArrayList<>();
        for (CraftCourse c : courseMapper.selectList(w)) {
            Map<String, Object> m = view(c);
            // 卡片上直接给出最近一个可约时段，学员不用点进去才知道有没有场
            CourseSlot next = nextOpenSlot(c.getId());
            m.put("nextSlot", next == null ? null : slotView(next, c));
            list.add(m);
        }
        return list;
    }

    public CraftCourse get(Long id) {
        CraftCourse c = courseMapper.selectById(id);
        if (c == null) throw new BizException(404, "课程不存在");
        return c;
    }

    public Map<String, Object> detail(Long id) {
        CraftCourse c = get(id);
        Map<String, Object> m = view(c);
        m.put("slots", availableSlots(id, null));
        return m;
    }

    /** 可约时段：按月查询，只返回未结束且未满的场次（需求文档 5.3 /api/slot/available） */
    public List<Map<String, Object>> availableSlots(Long courseId, String month) {
        CraftCourse c = get(courseId);
        QueryWrapper<CourseSlot> w = new QueryWrapper<CourseSlot>().eq("course_id", courseId);
        if (month != null && !month.isEmpty()) {
            LocalDate start = LocalDate.parse(month + "-01");
            w.ge("start_time", start.atStartOfDay())
             .lt("start_time", start.plusMonths(1).atStartOfDay());
        } else {
            w.ge("start_time", LocalDateTime.now().withHour(0).withMinute(0).withSecond(0));
        }
        w.orderByAsc("start_time");
        List<Map<String, Object>> list = new ArrayList<>();
        for (CourseSlot s : slotMapper.selectList(w)) {
            if (s.getStatus() != null && s.getStatus() == 2) continue;
            if (s.getStartTime().isBefore(LocalDateTime.now())) continue;
            list.add(slotView(s, c));
        }
        return list;
    }

    public List<Map<String, Object>> publicSlots(Long courseId, String month) {
        return availableSlots(courseId, month);
    }

    public CourseSlot nextOpenSlot(Long courseId) {
        QueryWrapper<CourseSlot> w = new QueryWrapper<CourseSlot>()
                .eq("course_id", courseId)
                .eq("status", 0)
                .ge("start_time", LocalDateTime.now())
                .orderByAsc("start_time")
                .last("limit 1");
        return slotMapper.selectOne(w);
    }

    /** 重算单个时段状态：容量与时间两个维度 */
    public void recomputeStatus(Long slotId) {
        CourseSlot s = slotMapper.selectById(slotId);
        if (s == null) return;
        CraftCourse c = courseMapper.selectById(s.getCourseId());
        int cap = c == null || c.getCapacity() == null ? 0 : c.getCapacity();
        int status;
        if (s.getEndTime() != null && s.getEndTime().isBefore(LocalDateTime.now())) status = 2;
        else if (cap > 0 && s.getBooked() != null && s.getBooked() >= cap) status = 1;
        else status = 0;
        CourseSlot upd = new CourseSlot();
        upd.setId(slotId);
        upd.setStatus(status);
        slotMapper.updateById(upd);
    }

    /** 选课时段的业务校验：必须存在、可约、未开始、未满 */
    public CourseSlot requireBookable(Long slotId, int qty) {
        CourseSlot s = slotMapper.selectById(slotId);
        if (s == null) throw new BizException(404, "时段不存在");
        if (s.getStartTime().isBefore(LocalDateTime.now())) throw new BizException("该时段已开始，不可再约");
        if (s.getStatus() != null && s.getStatus() == 2) throw new BizException("该时段已结束");
        CraftCourse c = get(s.getCourseId());
        int remain = c.getCapacity() - (s.getBooked() == null ? 0 : s.getBooked());
        if (qty > remain) throw new BizException("该时段仅剩 " + Math.max(remain, 0) + " 个名额");
        return s;
    }

    @Transactional
    public CraftCourse save(CraftCourse body) {
        if (body.getName() == null || body.getName().trim().isEmpty()) throw new BizException("请填写课程名称");
        if (body.getCraftType() == null || body.getCraftType().isEmpty()) throw new BizException("请选择工艺类型");
        if (body.getDuration() == null || body.getDuration() <= 0) throw new BizException("请填写课程时长");
        if (body.getMaterialFee() == null) throw new BizException("请填写材料费");
        if (body.getCapacity() == null || body.getCapacity() <= 0) throw new BizException("请填写每场人数");
        if (body.getInheritorId() == null) throw new BizException("请选择授课传承人");
        if (body.getDifficulty() == null) body.setDifficulty(1);
        if (body.getStatus() == null) body.setStatus(1);
        if (body.getId() == null) {
            body.setCourseNo("CRS-" + LocalDate.now().format(DAY) + "-" +
                    String.format("%03d", (courseMapper.selectCount(null) % 999) + 1));
            courseMapper.insert(body);
        } else {
            courseMapper.updateById(body);
        }
        return body;
    }

    /** 管理端时段分页：按课程、传承人、状态过滤 */
    public PageResult<Map<String, Object>> slotPage(int page, int size, Long courseId, Long inheritorId,
                                                    Integer status, String month) {
        QueryWrapper<CourseSlot> w = new QueryWrapper<>();
        if (courseId != null) w.eq("course_id", courseId);
        if (inheritorId != null) {
            List<Long> ids = ownCourseIds(inheritorId);
            if (ids.isEmpty()) return PageResult.of(new ArrayList<>(), 0, page, size);
            w.in("course_id", ids);
        }
        if (status != null) w.eq("status", status);
        if (month != null && !month.isEmpty()) {
            LocalDate start = LocalDate.parse(month + "-01");
            w.ge("start_time", start.atStartOfDay()).lt("start_time", start.plusMonths(1).atStartOfDay());
        }
        w.orderByAsc("start_time");
        Page<CourseSlot> p = slotMapper.selectPage(new Page<>(page, size), w);
        List<Map<String, Object>> rows = new ArrayList<>();
        for (CourseSlot s : p.getRecords()) {
            CraftCourse c = courseMapper.selectById(s.getCourseId());
            Map<String, Object> m = slotView(s, c);
            m.put("courseId", s.getCourseId());
            m.put("courseName", c == null ? "-" : c.getName());
            m.put("craftType", c == null ? null : c.getCraftType());
            rows.add(m);
        }
        return PageResult.of(rows, p.getTotal(), p.getCurrent(), p.getSize());
    }

    /** 传承人自己的课程 id 列表 */
    public List<Long> ownCourseIds(Long inheritorId) {
        List<Long> ids = new ArrayList<>();
        for (CraftCourse c : courseMapper.selectList(new QueryWrapper<CraftCourse>().eq("inheritor_id", inheritorId))) {
            ids.add(c.getId());
        }
        return ids;
    }

    @Transactional
    public CourseSlot saveSlot(Map<String, Object> body, Long operatorId, String roleCode) {
        Object idObj = body.get("id");
        Long id = idObj == null ? null : Long.valueOf(String.valueOf(idObj));
        Long courseId = Long.valueOf(String.valueOf(body.get("courseId")));
        CraftCourse c = get(courseId);
        if ("inheritor".equals(roleCode) && !c.getInheritorId().equals(operatorId)) {
            throw new BizException(403, "只能维护自己课程的档期");
        }
        String start = String.valueOf(body.get("startTime"));
        String end = String.valueOf(body.get("endTime"));
        if (start.isEmpty() || end.isEmpty()) throw new BizException("请选择开始与结束时间");
        LocalDateTime st = LocalDateTime.parse(start.replace(" ", "T"));
        LocalDateTime et = LocalDateTime.parse(end.replace(" ", "T"));
        if (!et.isAfter(st)) throw new BizException("结束时间必须晚于开始时间");
        CourseSlot s = new CourseSlot();
        s.setCourseId(courseId);
        s.setStartTime(st);
        s.setEndTime(et);
        s.setRemark(body.get("remark") == null ? null : String.valueOf(body.get("remark")));
        if (id == null) {
            if (st.isBefore(LocalDateTime.now())) throw new BizException("不能开设过去时间的场次");
            s.setBooked(0);
            s.setStatus(0);
            slotMapper.insert(s);
        } else {
            s.setId(id);
            slotMapper.updateById(s);
        }
        recomputeStatus(id == null ? s.getId() : id);
        return slotMapper.selectById(s.getId() == null ? id : s.getId());
    }

    /** 课程卡片视图：带上授课传承人姓名，避免前端再查一次 */
    public Map<String, Object> view(CraftCourse c) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", c.getId());
        m.put("courseNo", c.getCourseNo());
        m.put("name", c.getName());
        m.put("craftType", c.getCraftType());
        m.put("difficulty", c.getDifficulty());
        m.put("difficultyText", difficultyText(c.getDifficulty()));
        m.put("duration", c.getDuration());
        m.put("materialFee", c.getMaterialFee());
        m.put("capacity", c.getCapacity());
        m.put("inheritorId", c.getInheritorId());
        SysUser u = c.getInheritorId() == null ? null : userMapper.selectById(c.getInheritorId());
        m.put("inheritorName", u == null ? "-" : u.getRealName());
        m.put("cover", c.getCover());
        m.put("intro", c.getIntro());
        m.put("status", c.getStatus());
        m.put("createTime", c.getCreateTime());
        return m;
    }

    public Map<String, Object> slotView(CourseSlot s, CraftCourse c) {
        Map<String, Object> m = new LinkedHashMap<>();
        int cap = c == null || c.getCapacity() == null ? 0 : c.getCapacity();
        int booked = s.getBooked() == null ? 0 : s.getBooked();
        m.put("id", s.getId());
        m.put("startTime", s.getStartTime());
        m.put("endTime", s.getEndTime());
        m.put("booked", booked);
        m.put("capacity", cap);
        m.put("remain", Math.max(cap - booked, 0));
        m.put("status", s.getStatus());
        m.put("remark", s.getRemark());
        return m;
    }

    /** 月份工具：给统计接口用 */
    public static String monthOf(LocalDate d) { return d.format(MONTH); }

    /** 难度文案：1 入门 2 进阶 3 高阶 */
    public static String difficultyText(Integer d) {
        if (d == null) return "入门";
        switch (d) {
            case 2: return "进阶";
            case 3: return "高阶";
            default: return "入门";
        }
    }
}
