package com.example.vms_backend.dto;

import com.example.vms_backend.model.VehicleStatus;
import jakarta.validation.constraints.NotNull;

public class VehicleStatusRequest {
    @NotNull
    private VehicleStatus status;

    public VehicleStatus getStatus() { return status; }
    public void setStatus(VehicleStatus status) { this.status = status; }
}
