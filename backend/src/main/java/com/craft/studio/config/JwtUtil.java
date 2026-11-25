package com.craft.studio.config;

import com.craft.studio.common.BizException;
import com.craft.studio.common.LoginUser;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.SignatureAlgorithm;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;

/**
 * JWT 签发与解析（HS256，需求文档 2.1 鉴权）
 * 令牌里带 roleCode，前端据此决定进管理端还是门户端。
 */
@Component
public class JwtUtil {

    @Value("${app.jwt.secret}")
    private String secret;

    @Value("${app.jwt.expire-seconds:86400}")
    private long expireSeconds;

    private SecretKey key() {
        return Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
    }

    public String create(LoginUser u) {
        Date now = new Date();
        Date exp = new Date(now.getTime() + expireSeconds * 1000);
        return Jwts.builder()
                .setSubject(String.valueOf(u.getId()))
                .claim("username", u.getUsername())
                .claim("realName", u.getRealName())
                .claim("roleCode", u.getRoleCode())
                .claim("craftType", u.getCraftType())
                .setIssuedAt(now)
                .setExpiration(exp)
                .signWith(key(), SignatureAlgorithm.HS256)
                .compact();
    }

    public LoginUser parse(String token) {
        try {
            Claims c = Jwts.parserBuilder().setSigningKey(key()).build()
                    .parseClaimsJws(token).getBody();
            return new LoginUser(
                    Long.valueOf(c.getSubject()),
                    (String) c.get("username"),
                    (String) c.get("realName"),
                    (String) c.get("roleCode"),
                    (String) c.get("craftType"));
        } catch (Exception e) {
            throw new BizException(401, "登录已失效，请重新登录");
        }
    }
}
