package com.example.vms_backend.dto;

import com.example.vms_backend.model.VehicleStatus;

public class VehicleSummary {
    private Long id;
    private String vehicleNumber;
    private String make;
    private String model;
    private Integer vehicleYear;
    private VehicleStatus status;

    public VehicleSummary() {}

    public VehicleSummary(Long id, String vehicleNumber, String make, String model, Integer vehicleYear, VehicleStatus status) {
        this.id = id;
        this.vehicleNumber = vehicleNumber;
        this.make = make;
        this.model = model;
        this.vehicleYear = vehicleYear;
        this.status = status;
    }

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
}
