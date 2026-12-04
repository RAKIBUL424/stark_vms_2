package com.example.vms_backend.dto;

import com.example.vms_backend.model.DriverStatus;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

public class DriverResponse {
    private Long id;
    private String name;
    private String licenseNumber;
    private LocalDate licenseExpiryDate;
    private String phone;
    private String email;
    private String address;
    private DriverStatus status;
    private String notes;
    private LocalDateTime createdAt;
    private boolean licenseExpired;
    private boolean licenseExpiringSoon;
    private List<VehicleSummary> assignedVehicles = new ArrayList<>();

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getLicenseNumber() { return licenseNumber; }
    public void setLicenseNumber(String licenseNumber) { this.licenseNumber = licenseNumber; }

    public LocalDate getLicenseExpiryDate() { return licenseExpiryDate; }
    public void setLicenseExpiryDate(LocalDate licenseExpiryDate) { this.licenseExpiryDate = licenseExpiryDate; }

    public String getPhone() { return phone; }
    public void setPhone(String phone) { this.phone = phone; }

    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }

    public String getAddress() { return address; }
    public void setAddress(String address) { this.address = address; }

    public DriverStatus getStatus() { return status; }
    public void setStatus(DriverStatus status) { this.status = status; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }

    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }

    public boolean isLicenseExpired() { return licenseExpired; }
    public void setLicenseExpired(boolean licenseExpired) { this.licenseExpired = licenseExpired; }

    public boolean isLicenseExpiringSoon() { return licenseExpiringSoon; }
    public void setLicenseExpiringSoon(boolean licenseExpiringSoon) { this.licenseExpiringSoon = licenseExpiringSoon; }

    public List<VehicleSummary> getAssignedVehicles() { return assignedVehicles; }
    public void setAssignedVehicles(List<VehicleSummary> assignedVehicles) { this.assignedVehicles = assignedVehicles; }
}
