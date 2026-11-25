package com.craft.studio.controller;

import com.craft.studio.common.Result;
import com.craft.studio.service.FileService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.Map;

/** 通用文件上传（需求文档 5.2 POST /api/file/upload） */
@RestController
@RequestMapping("/api/file")
public class FileController {

    @Autowired private FileService fileService;

    @PostMapping("/upload")
    public Result<Map<String, Object>> upload(@RequestParam("file") MultipartFile file,
                                              @RequestParam(required = false) String bizType) {
        return Result.ok(fileService.upload(file, bizType));
    }
}
