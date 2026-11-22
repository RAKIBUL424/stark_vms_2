package com.example.vms_backend.config;

import com.zaxxer.hikari.HikariDataSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;
import org.springframework.util.StringUtils;

import javax.sql.DataSource;
import java.net.URI;

@Configuration
public class DataSourceConfig {
    private static final Logger log = LoggerFactory.getLogger(DataSourceConfig.class);

    @Bean
    @Primary
    public DataSource dataSource(
            @Value("${SPRING_DATASOURCE_URL:${DATABASE_URL:}}") String rawUrl,
            @Value("${SPRING_DATASOURCE_USERNAME:${POSTGRES_USER:}}") String rawUsername,
            @Value("${SPRING_DATASOURCE_PASSWORD:${POSTGRES_PASSWORD:}}") String rawPassword) {

        String jdbcUrl = rawUrl != null ? rawUrl.trim() : "";
        String username = rawUsername != null ? rawUsername.trim() : "";
        String password = rawPassword != null ? rawPassword.trim() : "";
        String driverClassName = "org.postgresql.Driver";

        // Handle Render / Heroku / Cloud style postgres:// or postgresql:// URLs
        if (StringUtils.hasText(jdbcUrl) && (jdbcUrl.startsWith("postgres://") || jdbcUrl.startsWith("postgresql://"))) {
            try {
                log.info("Detected standard URI database connection string from cloud environment. Converting to JDBC format...");
                URI uri = URI.create(jdbcUrl);
                
                String host = uri.getHost();
                int port = uri.getPort() > 0 ? uri.getPort() : 5432;
                String path = uri.getPath(); // includes leading slash e.g. /vmsdb
                
                jdbcUrl = "jdbc:postgresql://" + host + ":" + port + path;

                if (uri.getUserInfo() != null) {
                    String[] userInfo = uri.getUserInfo().split(":");
                    if (userInfo.length > 0 && StringUtils.hasText(userInfo[0])) {
                        username = userInfo[0];
                    }
                    if (userInfo.length > 1 && StringUtils.hasText(userInfo[1])) {
                        password = userInfo[1];
                    }
                }
                log.info("Converted to JDBC URL: jdbc:postgresql://{}:{}{}", host, port, path);
            } catch (Exception e) {
                log.error("Failed to parse database URI: {}", e.getMessage());
            }
        }

        // If no URL provided at all, fallback to in-memory H2 database
        if (!StringUtils.hasText(jdbcUrl)) {
            log.info("No database URL provided. Defaulting to in-memory H2 database.");
            jdbcUrl = "jdbc:h2:mem:vmsdb;DB_CLOSE_DELAY=-1;DB_CLOSE_ON_EXIT=FALSE";
            driverClassName = "org.h2.Driver";
            if (!StringUtils.hasText(username)) username = "sa";
            if (!StringUtils.hasText(password)) password = "";
        } else if (jdbcUrl.startsWith("jdbc:h2:")) {
            driverClassName = "org.h2.Driver";
            if (!StringUtils.hasText(username)) username = "sa";
            if (!StringUtils.hasText(password)) password = "";
        }

        // Ensure URL strictly starts with jdbc:
        if (!jdbcUrl.startsWith("jdbc:")) {
            jdbcUrl = "jdbc:" + jdbcUrl;
        }

        HikariDataSource dataSource = new HikariDataSource();
        dataSource.setJdbcUrl(jdbcUrl);
        dataSource.setUsername(username);
        dataSource.setPassword(password);
        dataSource.setDriverClassName(driverClassName);

        return dataSource;
    }
}
