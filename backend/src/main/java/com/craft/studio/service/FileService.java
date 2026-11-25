package com.craft.studio.service;

import com.craft.studio.common.BizException;
import com.craft.studio.common.UserContext;
import com.craft.studio.entity.SysFile;
import com.craft.studio.mapper.SysFileMapper;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.File;
import java.io.IOException;
import java.nio.file.Paths;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;

/**
 * 本地上传：文件存到项目根 uploads/<bizType>/yyyyMMdd/，库里记相对路径。
 * 校验扩展名与 MIME（需求文档 6：上传校验扩展名与 MIME），不信任前端声明的类型。
 */
@Service
public class FileService {

    private static final Set<String> ALLOWED_EXT = new HashSet<>(Arrays.asList(
            "jpg", "jpeg", "png", "webp", "gif", "pdf", "doc", "docx"));
    private static final Set<String> ALLOWED_MIME = new HashSet<>(Arrays.asList(
            "image/jpeg", "image/png", "image/webp", "image/gif",
            "application/pdf", "application/msword",
            "application/vnd.openxmlformats-officedocument.wordprocessingml.document"));

    @Autowired private SysFileMapper fileMapper;

    @Value("${app.upload-dir:./uploads}")
    private String uploadDir;

    public Map<String, Object> upload(MultipartFile file, String bizType) {
        if (file == null || file.isEmpty()) throw new BizException("请选择要上传的文件");
        String origin = file.getOriginalFilename() == null ? "file" : file.getOriginalFilename();
        String ext = origin.contains(".") ? origin.substring(origin.lastIndexOf('.') + 1).toLowerCase() : "";
        if (!ALLOWED_EXT.contains(ext)) throw new BizException("只支持 jpg/png/webp/gif/pdf/doc/docx");
        String mime = file.getContentType() == null ? "" : file.getContentType();
        if (!mime.isEmpty() && !ALLOWED_MIME.contains(mime)) throw new BizException("文件类型不被允许：" + mime);
        if (file.getSize() > 20L * 1024 * 1024) throw new BizException("单个文件不能超过 20MB");

        String type = bizType == null || bizType.isEmpty() ? "common" : bizType.replaceAll("[^a-zA-Z]", "");
        String day = LocalDate.now().format(DateTimeFormatter.ofPattern("yyyyMMdd"));
        String name = UUID.randomUUID().toString().replace("-", "").substring(0, 16) + "." + ext;
        File dir = Paths.get(uploadDir, type, day).toAbsolutePath().normalize().toFile();
        if (!dir.exists() && !dir.mkdirs()) throw new BizException("上传目录创建失败");
        File dest = new File(dir, name);
        try {
            file.transferTo(dest);
        } catch (IOException e) {
            throw new BizException("文件保存失败：" + e.getMessage());
        }

        String url = "/uploads/" + type + "/" + day + "/" + name;
        SysFile sf = new SysFile();
        sf.setBizType(type);
        sf.setOriginName(origin);
        sf.setStoragePath(url);
        sf.setFileSize(file.getSize());
        sf.setMimeType(mime);
        sf.setUploaderId(UserContext.id());
        sf.setCreateTime(LocalDateTime.now());
        fileMapper.insert(sf);

        Map<String, Object> r = new LinkedHashMap<>();
        r.put("fileId", sf.getId());
        r.put("url", url);
        r.put("name", origin);
        return r;
    }
}
