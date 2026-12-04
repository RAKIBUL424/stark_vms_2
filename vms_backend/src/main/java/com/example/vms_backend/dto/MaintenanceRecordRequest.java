package com.example.vms_backend.dto;

import com.example.vms_backend.model.MaintenanceType;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

public class MaintenanceRecordRequest {
    @NotNull
    private LocalDate maintenanceDate;

    @NotNull
    private MaintenanceType maintenanceType;

    @NotNull
    @DecimalMin("0.0")
    private BigDecimal cost;

    @NotBlank
    @Size(max = 150)
    private String workshopVendor;

    @Min(0)
    private Integer odometerReading;

    @Size(max = 1000)
    private String notes;

    public LocalDate getMaintenanceDate() { return maintenanceDate; }
    public void setMaintenanceDate(LocalDate maintenanceDate) { this.maintenanceDate = maintenanceDate; }

    public MaintenanceType getMaintenanceType() { return maintenanceType; }
    public void setMaintenanceType(MaintenanceType maintenanceType) { this.maintenanceType = maintenanceType; }

    public BigDecimal getCost() { return cost; }
    public void setCost(BigDecimal cost) { this.cost = cost; }

    public String getWorkshopVendor() { return workshopVendor; }
    public void setWorkshopVendor(String workshopVendor) { this.workshopVendor = workshopVendor; }

    public Integer getOdometerReading() { return odometerReading; }
    public void setOdometerReading(Integer odometerReading) { this.odometerReading = odometerReading; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }
}
