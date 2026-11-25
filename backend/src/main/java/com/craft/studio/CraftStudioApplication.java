package com.craft.studio;

import org.mybatis.spring.annotation.MapperScan;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * 非遗手工艺体验课程与作品展销系统 · 启动类
 *
 * 端口 8082（通道 3），数据库 new_041，上传目录 ./uploads。
 * 角色：工坊运营 operator / 传承人 inheritor / 学员 student。
 */
@SpringBootApplication
@MapperScan("com.craft.studio.mapper")
public class CraftStudioApplication {
    public static void main(String[] args) {
        SpringApplication.run(CraftStudioApplication.class, args);
    }
}
