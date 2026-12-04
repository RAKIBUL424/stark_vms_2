package com.example.vms_backend.dto;

import com.example.vms_backend.model.VehicleStatus;

import java.math.BigDecimal;
import java.time.LocalDate;

public class VehicleResponse {
    private Long id;
    private String vehicleNumber;
    private String make;
    private String model;
    private Integer vehicleYear;
    private VehicleStatus status;
    private DriverSummary driver;
    private long documentCount;
    private long expiredDocumentCount;
    private long expiringSoonDocumentCount;
    private long maintenanceCount;
    private BigDecimal totalMaintenanceCost;
    private LocalDate lastMaintenanceDate;

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getVehicleNumber() { return vehicleNumber; }
    public void setVehicleNumber(String vehicleNumber) { this.vehicleNumber = vehicleNumber; }

    public String getMake() { return make; }
    public void setMake(String make) { this.make = make; }

    public String getModel() { return model; }
    public void setModel(String model) { this.model = model; }

    public Integer getVehicleYear() { return vehicleYear; }
    public void setVehicleYear(Integer vehicleYear) { this.vehicleYear = vehicleYear; }

    public VehicleStatus getStatus() { return status; }
    public void setStatus(VehicleStatus status) { this.status = status; }

    public DriverSummary getDriver() { return driver; }
    public void setDriver(DriverSummary driver) { this.driver = driver; }

    public long getDocumentCount() { return documentCount; }
    public void setDocumentCount(long documentCount) { this.documentCount = documentCount; }

    public long getExpiredDocumentCount() { return expiredDocumentCount; }
    public void setExpiredDocumentCount(long expiredDocumentCount) { this.expiredDocumentCount = expiredDocumentCount; }

    public long getExpiringSoonDocumentCount() { return expiringSoonDocumentCount; }
    public void setExpiringSoonDocumentCount(long expiringSoonDocumentCount) { this.expiringSoonDocumentCount = expiringSoonDocumentCount; }

    public long getMaintenanceCount() { return maintenanceCount; }
    public void setMaintenanceCount(long maintenanceCount) { this.maintenanceCount = maintenanceCount; }

    public BigDecimal getTotalMaintenanceCost() { return totalMaintenanceCost; }
    public void setTotalMaintenanceCost(BigDecimal totalMaintenanceCost) { this.totalMaintenanceCost = totalMaintenanceCost; }

    public LocalDate getLastMaintenanceDate() { return lastMaintenanceDate; }
    public void setLastMaintenanceDate(LocalDate lastMaintenanceDate) { this.lastMaintenanceDate = lastMaintenanceDate; }
}
