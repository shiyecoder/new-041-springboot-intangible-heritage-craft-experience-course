package com.craft.studio.config;

import com.craft.studio.common.LoginUser;
import com.craft.studio.common.UserContext;
import com.craft.studio.entity.SysOperationLog;
import com.craft.studio.mapper.SysOperationLogMapper;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Around;
import org.aspectj.lang.annotation.Aspect;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;

import javax.servlet.http.HttpServletRequest;
import java.time.LocalDateTime;
import java.util.Arrays;

/** 通过 AOP 记录后台写操作，便于审计与问题追溯 */
@Aspect
@Component
public class OperationLogAspect {

    private static final Logger log = LoggerFactory.getLogger(OperationLogAspect.class);

    @Autowired
    private SysOperationLogMapper logMapper;

    private final ObjectMapper om = new ObjectMapper();

    @Around("@annotation(opLog)")
    public Object around(ProceedingJoinPoint pjp, OpLog opLog) throws Throwable {
        long start = System.currentTimeMillis();
        Object ret = pjp.proceed();
        try {
            ServletRequestAttributes attrs = (ServletRequestAttributes) RequestContextHolder.getRequestAttributes();
            SysOperationLog l = new SysOperationLog();
            LoginUser u = UserContext.get();
            l.setOperatorId(u == null ? null : u.getId());
            l.setOperatorName(u == null ? "匿名" : u.getRealName());
            l.setModule(opLog.module());
            l.setAction(opLog.action());
            if (attrs != null) {
                HttpServletRequest req = attrs.getRequest();
                l.setRequestUri(req.getRequestURI());
                l.setRequestMethod(req.getMethod());
                l.setIp(clientIp(req));
            }
            // 入参快照（截断，避免日志膨胀）
            String params = "";
            try {
                params = om.writeValueAsString(Arrays.stream(pjp.getArgs())
                        .filter(a -> a != null
                                && !(a instanceof javax.servlet.ServletRequest)
                                && !(a instanceof javax.servlet.ServletResponse))
                        .toArray());
            } catch (Exception ignore) { }
            l.setParams(params.length() > 1500 ? params.substring(0, 1500) : params);
            l.setCostMs((int) (System.currentTimeMillis() - start));
            l.setCreateTime(LocalDateTime.now());
            logMapper.insert(l);
        } catch (Exception e) {
            log.warn("操作日志写入失败：{}", e.getMessage());
        }
        return ret;
    }

    private String clientIp(HttpServletRequest req) {
        String[] keys = {"X-Forwarded-For", "X-Real-IP", "Proxy-Client-IP"};
        for (String k : keys) {
            String v = req.getHeader(k);
            if (v != null && !v.isEmpty() && !"unknown".equalsIgnoreCase(v)) {
                return v.split(",")[0].trim();
            }
        }
        return req.getRemoteAddr();
    }
}
