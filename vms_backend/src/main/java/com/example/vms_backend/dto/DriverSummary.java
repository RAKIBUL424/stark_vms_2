package com.example.vms_backend.dto;

import com.example.vms_backend.model.DriverStatus;

public class DriverSummary {
    private Long id;
    private String name;
    private String licenseNumber;
    private String phone;
    private DriverStatus status;

    public DriverSummary() {}

    public DriverSummary(Long id, String name, String licenseNumber, String phone, DriverStatus status) {
        this.id = id;
        this.name = name;
        this.licenseNumber = licenseNumber;
        this.phone = phone;
        this.status = status;
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getLicenseNumber() { return licenseNumber; }
    public void setLicenseNumber(String licenseNumber) { this.licenseNumber = licenseNumber; }

    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }

    public DriverStatus getStatus() { return status; }
    public void setStatus(DriverStatus status) { this.status = status; }
}
