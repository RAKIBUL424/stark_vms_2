package com.example.vms_backend.dto;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

public class DashboardSummaryResponse {
    private long totalVehicles;
    private long activeVehicles;
    private long inactiveVehicles;
    private long maintenanceVehicles;
    private long assignedVehicles;
    private long unassignedVehicles;

    private long totalDrivers;
    private long activeDrivers;

    private long totalDocuments;
    private long expiredDocuments;
    private long expiringSoonDocuments;
    private long validDocuments;

    private long totalMaintenanceRecords;
    private BigDecimal totalMaintenanceCost;
    private BigDecimal monthlyMaintenanceCost;

    private Map<String, Long> makeDistribution;
    private Map<String, BigDecimal> maintenanceCostByType;
    private List<String> distinctMakes;
    private List<VehicleDocumentResponse> upcomingExpiringDocuments;
    private List<MaintenanceRecordResponse> recentMaintenance;

    public long getTotalVehicles() { return totalVehicles; }
    public void setTotalVehicles(long totalVehicles) { this.totalVehicles = totalVehicles; }

    public long getActiveVehicles() { return activeVehicles; }
    public void setActiveVehicles(long activeVehicles) { this.activeVehicles = activeVehicles; }

    public long getInactiveVehicles() { return inactiveVehicles; }
    public void setInactiveVehicles(long inactiveVehicles) { this.inactiveVehicles = inactiveVehicles; }

    public long getMaintenanceVehicles() { return maintenanceVehicles; }
    public void setMaintenanceVehicles(long maintenanceVehicles) { this.maintenanceVehicles = maintenanceVehicles; }

    public long getAssignedVehicles() { return assignedVehicles; }
    public void setAssignedVehicles(long assignedVehicles) { this.assignedVehicles = assignedVehicles; }

    public long getUnassignedVehicles() { return unassignedVehicles; }
    public void setUnassignedVehicles(long unassignedVehicles) { this.unassignedVehicles = unassignedVehicles; }

    public long getTotalDrivers() { return totalDrivers; }
    public void setTotalDrivers(long totalDrivers) { this.totalDrivers = totalDrivers; }

    public long getActiveDrivers() { return activeDrivers; }
    public void setActiveDrivers(long activeDrivers) { this.activeDrivers = activeDrivers; }

    public long getTotalDocuments() { return totalDocuments; }
    public void setTotalDocuments(long totalDocuments) { this.totalDocuments = totalDocuments; }

    public long getExpiredDocuments() { return expiredDocuments; }
    public void setExpiredDocuments(long expiredDocuments) { this.expiredDocuments = expiredDocuments; }

    public long getExpiringSoonDocuments() { return expiringSoonDocuments; }
    public void setExpiringSoonDocuments(long expiringSoonDocuments) { this.expiringSoonDocuments = expiringSoonDocuments; }

    public long getValidDocuments() { return validDocuments; }
    public void setValidDocuments(long validDocuments) { this.validDocuments = validDocuments; }

    public long getTotalMaintenanceRecords() { return totalMaintenanceRecords; }
    public void setTotalMaintenanceRecords(long totalMaintenanceRecords) { this.totalMaintenanceRecords = totalMaintenanceRecords; }

    public BigDecimal getTotalMaintenanceCost() { return totalMaintenanceCost; }
    public void setTotalMaintenanceCost(BigDecimal totalMaintenanceCost) { this.totalMaintenanceCost = totalMaintenanceCost; }

    public BigDecimal getMonthlyMaintenanceCost() { return monthlyMaintenanceCost; }
    public void setMonthlyMaintenanceCost(BigDecimal monthlyMaintenanceCost) { this.monthlyMaintenanceCost = monthlyMaintenanceCost; }

    public Map<String, Long> getMakeDistribution() { return makeDistribution; }
    public void setMakeDistribution(Map<String, Long> makeDistribution) { this.makeDistribution = makeDistribution; }

    public Map<String, BigDecimal> getMaintenanceCostByType() { return maintenanceCostByType; }
    public void setMaintenanceCostByType(Map<String, BigDecimal> maintenanceCostByType) { this.maintenanceCostByType = maintenanceCostByType; }

    public List<String> getDistinctMakes() { return distinctMakes; }
    public void setDistinctMakes(List<String> distinctMakes) { this.distinctMakes = distinctMakes; }

    public List<VehicleDocumentResponse> getUpcomingExpiringDocuments() { return upcomingExpiringDocuments; }
    public void setUpcomingExpiringDocuments(List<VehicleDocumentResponse> upcomingExpiringDocuments) { this.upcomingExpiringDocuments = upcomingExpiringDocuments; }

    public List<MaintenanceRecordResponse> getRecentMaintenance() { return recentMaintenance; }
    public void setRecentMaintenance(List<MaintenanceRecordResponse> recentMaintenance) { this.recentMaintenance = recentMaintenance; }
}
