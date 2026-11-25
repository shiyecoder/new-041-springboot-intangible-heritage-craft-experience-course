package com.craft.studio.controller;

import com.craft.studio.common.Result;
import org.springframework.web.bind.annotation.*;

import java.util.*;

/** 字典：工艺类型、难度、各种状态文案（需求文档 5.2 GET /api/dict/{type}） */
@RestController
@RequestMapping("/api/dict")
public class DictController {

    private static final Map<String, List<Map<String, Object>>> DICT = new LinkedHashMap<>();

    static {
        DICT.put("craftType", items("扎染", "扎染", "陶艺", "陶艺", "竹编", "竹编", "木作", "木作", "剪纸", "剪纸"));
        DICT.put("difficulty", nums(new String[]{"入门", "进阶", "高阶"}));
        DICT.put("courseStatus", pairs(new String[]{"1", "可约"}, new String[]{"0", "停售"}));
        DICT.put("slotStatus", pairs(new String[]{"0", "可约"}, new String[]{"1", "已满"}, new String[]{"2", "已结束"}));
        DICT.put("bookingStatus", pairs(new String[]{"0", "待上课"}, new String[]{"1", "已核销"},
                new String[]{"2", "已取消"}, new String[]{"3", "爽约"}));
        DICT.put("artworkStatus", pairs(new String[]{"0", "展示中"}, new String[]{"1", "在售"}, new String[]{"2", "已售出"}));
        DICT.put("consignStatus", pairs(new String[]{"0", "未申请"}, new String[]{"1", "待审核"},
                new String[]{"2", "已通过"}, new String[]{"3", "已驳回"}));
        DICT.put("orderStatus", pairs(new String[]{"0", "待付款"}, new String[]{"1", "已付款"},
                new String[]{"2", "已发货"}, new String[]{"3", "已完成"}));
        DICT.put("settleStatus", pairs(new String[]{"0", "待结算"}, new String[]{"1", "已结算"}));
        DICT.put("noticeStatus", pairs(new String[]{"0", "草稿"}, new String[]{"1", "已发布"}, new String[]{"2", "已下线"}));
        DICT.put("roleCode", items("operator", "工坊运营", "inheritor", "传承人", "student", "学员"));
    }

    private static List<Map<String, Object>> items(String... kv) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (int i = 0; i + 1 < kv.length; i += 2) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("value", kv[i]);
            m.put("label", kv[i + 1]);
            list.add(m);
        }
        return list;
    }

    private static List<Map<String, Object>> nums(String[] labels) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (int i = 0; i < labels.length; i++) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("value", i + 1);
            m.put("label", labels[i]);
            list.add(m);
        }
        return list;
    }

    private static List<Map<String, Object>> pairs(String[]... kv) {
        List<Map<String, Object>> list = new ArrayList<>();
        for (String[] p : kv) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("value", Integer.parseInt(p[0]));
            m.put("label", p[1]);
            list.add(m);
        }
        return list;
    }

    @GetMapping("/{type}")
    public Result<List<Map<String, Object>>> one(@PathVariable String type) {
        return Result.ok(DICT.getOrDefault(type, new ArrayList<>()));
    }

    @GetMapping("/all")
    public Result<Map<String, List<Map<String, Object>>>> all() {
        return Result.ok(DICT);
    }
}
