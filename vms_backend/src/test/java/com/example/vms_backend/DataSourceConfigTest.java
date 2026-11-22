package com.example.vms_backend;

import com.example.vms_backend.config.DataSourceConfig;
import com.zaxxer.hikari.HikariDataSource;
import org.junit.jupiter.api.Test;

import javax.sql.DataSource;

import static org.junit.jupiter.api.Assertions.*;

class DataSourceConfigTest {

    private final DataSourceConfig config = new DataSourceConfig();

    @Test
    void testRenderPostgresUriConversion() {
        String renderUri = "postgres://vms_admin:secretPass123@dpg-c12345.oregon-postgres.render.com:5432/vmsdb";
        DataSource ds = config.dataSource(renderUri, "", "");

        assertInstanceOf(HikariDataSource.class, ds);
        HikariDataSource hds = (HikariDataSource) ds;

        assertEquals("jdbc:postgresql://dpg-c12345.oregon-postgres.render.com:5432/vmsdb", hds.getJdbcUrl());
        assertEquals("vms_admin", hds.getUsername());
        assertEquals("secretPass123", hds.getPassword());
        assertEquals("org.postgresql.Driver", hds.getDriverClassName());
    }

    @Test
    void testRenderPostgresqlWithoutPort() {
        String renderUri = "postgresql://myuser:mypass@render-db-host/proddb";
        DataSource ds = config.dataSource(renderUri, "", "");

        HikariDataSource hds = (HikariDataSource) ds;
        assertEquals("jdbc:postgresql://render-db-host:5432/proddb", hds.getJdbcUrl());
        assertEquals("myuser", hds.getUsername());
        assertEquals("mypass", hds.getPassword());
    }

    @Test
    void testFallbackToH2WhenEmpty() {
        DataSource ds = config.dataSource("", "", "");

        HikariDataSource hds = (HikariDataSource) ds;
        assertTrue(hds.getJdbcUrl().startsWith("jdbc:h2:"));
        assertEquals("sa", hds.getUsername());
        assertEquals("org.h2.Driver", hds.getDriverClassName());
    }
}
