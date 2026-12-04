package com.example.vms_backend.repository;

import com.example.vms_backend.model.Driver;
import com.example.vms_backend.model.DriverStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;

import java.util.List;

public interface DriverRepository extends JpaRepository<Driver, Long>, JpaSpecificationExecutor<Driver> {
    boolean existsByLicenseNumberIgnoreCase(String licenseNumber);
    long countByStatus(DriverStatus status);
    List<Driver> findAllByOrderByNameAsc();
}
