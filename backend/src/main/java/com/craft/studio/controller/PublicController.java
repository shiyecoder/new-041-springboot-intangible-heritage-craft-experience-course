package com.craft.studio.controller;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.craft.studio.common.Result;
import com.craft.studio.entity.Artwork;
import com.craft.studio.entity.CraftCourse;
import com.craft.studio.entity.Material;
import com.craft.studio.entity.SysNotice;
import com.craft.studio.entity.SysUser;
import com.craft.studio.mapper.*;
import com.craft.studio.service.ArtworkService;
import com.craft.studio.service.CourseService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.*;

import java.util.*;

/**
 * 门户公开接口：首页聚合、课程、作品墙、公告。
 * 这些接口不要求登录，方便游客先浏览再注册（需求文档 1.3 游客/学员）。
 */
@RestController
@RequestMapping("/api/public")
public class PublicController {

    @Autowired private CraftCourseMapper courseMapper;
    @Autowired private ArtworkMapper artworkMapper;
    @Autowired private SysNoticeMapper noticeMapper;
    @Autowired private SysUserMapper userMapper;
    @Autowired private MaterialMapper materialMapper;
    @Autowired private CourseService courseService;
    @Autowired private ArtworkService artworkService;

    @Value("${app.studio-name:云染非遗工坊}")
    private String studioName;

    /** 首页聚合：工坊概览 + 课程 + 作品墙 + 公告 */
    @GetMapping("/home")
    public Result<Map<String, Object>> home() {
        Map<String, Object> r = new LinkedHashMap<>();
        Map<String, Object> overview = new LinkedHashMap<>();
        overview.put("studioName", studioName);
        overview.put("courseTotal", courseMapper.selectCount(new QueryWrapper<CraftCourse>().eq("status", 1)));
        overview.put("inheritorTotal", userMapper.selectCount(new QueryWrapper<SysUser>().eq("role_code", "inheritor")));
        overview.put("artworkTotal", artworkMapper.selectCount(new QueryWrapper<Artwork>()));
        overview.put("craftTypes", new ArrayList<>(craftSet()));
        overview.put("tags", Arrays.asList("草木染", "手捏陶", "竹丝编", "木刻", "剪纸"));
        r.put("overview", overview);

        List<Map<String, Object>> courses = courseService.publicList(null, null, null, null);
        r.put("courses", courses.size() > 8 ? courses.subList(0, 8) : courses);

        List<Map<String, Object>> arts = new ArrayList<>();
        for (Artwork a : artworkMapper.selectList(new QueryWrapper<Artwork>()
                .ne("status", 2).orderByDesc("likes").last("limit 10"))) {
            arts.add(artworkService.view(a, false));
        }
        r.put("artworks", arts);
        r.put("notices", noticeMapper.selectList(new QueryWrapper<SysNotice>()
                .eq("publish_status", 1).orderByDesc("publish_at").last("limit 4")));
        r.put("materials", materialMapper.selectList(new QueryWrapper<Material>()
                .eq("status", 1).orderByAsc("price").last("limit 6")));
        return Result.ok(r);
    }

    /** 课程清单，可按工艺 / 难度 / 最长时长筛（需求文档 3.1） */
    @GetMapping("/courses")
    public Result<List<Map<String, Object>>> courses(@RequestParam(required = false) String craftType,
                                                     @RequestParam(required = false) Integer difficulty,
                                                     @RequestParam(required = false) Integer maxDuration,
                                                     @RequestParam(required = false) String keyword) {
        return Result.ok(courseService.publicList(craftType, difficulty, maxDuration, keyword));
    }

    @GetMapping("/course/{id}")
    public Result<Map<String, Object>> course(@PathVariable Long id) {
        return Result.ok(courseService.detail(id));
    }

    /** 作品墙（无需登录也能看） */
    @GetMapping("/artworks")
    public Result<Map<String, Object>> artworks(@RequestParam(defaultValue = "1") int page,
                                                @RequestParam(defaultValue = "20") int size,
                                                @RequestParam(required = false) String craftType,
                                                @RequestParam(required = false) String sort) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("page", artworkService.wall(craftType, sort, page, size));
        m.put("craftTypes", new ArrayList<>(craftSet()));
        return Result.ok(m);
    }

    @GetMapping("/artwork/{id}")
    public Result<Map<String, Object>> artwork(@PathVariable Long id) {
        return Result.ok(artworkService.detail(id));
    }

    @GetMapping("/notices")
    public Result<List<SysNotice>> notices() {
        return Result.ok(noticeMapper.selectList(new QueryWrapper<SysNotice>()
                .eq("publish_status", 1).orderByDesc("publish_at")));
    }

    /** 全站工艺类型集合，来自在售课程 + 作品，保证筛选条不出现空选项 */
    private Set<String> craftSet() {
        Set<String> set = new LinkedHashSet<>();
        for (CraftCourse c : courseMapper.selectList(null)) set.add(c.getCraftType());
        for (Artwork a : artworkMapper.selectList(null)) set.add(a.getCraftType());
        return set;
    }
}
