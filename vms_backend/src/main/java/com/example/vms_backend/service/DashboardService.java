package com.example.vms_backend.service;

import com.example.vms_backend.dto.DashboardSummaryResponse;
import com.example.vms_backend.dto.MaintenanceRecordResponse;
import com.example.vms_backend.dto.VehicleDocumentResponse;
import com.example.vms_backend.model.DriverStatus;
import com.example.vms_backend.model.ExpiryStatus;
import com.example.vms_backend.model.MaintenanceRecord;
import com.example.vms_backend.model.Vehicle;
import com.example.vms_backend.model.VehicleStatus;
import com.example.vms_backend.repository.DriverRepository;
import com.example.vms_backend.repository.MaintenanceRecordRepository;
import com.example.vms_backend.repository.VehicleDocumentRepository;
import com.example.vms_backend.repository.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class DashboardService {
    private final VehicleRepository vehicleRepository;
    private final DriverRepository driverRepository;
    private final VehicleDocumentRepository documentRepository;
    private final MaintenanceRecordRepository maintenanceRepository;
    private final VehicleDocumentService documentService;
    private final MaintenanceRecordService maintenanceService;

    public DashboardService(
            VehicleRepository vehicleRepository,
            DriverRepository driverRepository,
            VehicleDocumentRepository documentRepository,
            MaintenanceRecordRepository maintenanceRepository,
            VehicleDocumentService documentService,
            MaintenanceRecordService maintenanceService) {
        this.vehicleRepository = vehicleRepository;
        this.driverRepository = driverRepository;
        this.documentRepository = documentRepository;
        this.maintenanceRepository = maintenanceRepository;
        this.documentService = documentService;
        this.maintenanceService = maintenanceService;
    }

    @Transactional(readOnly = true)
    public DashboardSummaryResponse getSummary() {
        DashboardSummaryResponse summary = new DashboardSummaryResponse();

        // Vehicle counts
        long totalVehicles = vehicleRepository.count();
        long activeVehicles = vehicleRepository.countByStatus(VehicleStatus.ACTIVE);
        long inactiveVehicles = vehicleRepository.countByStatus(VehicleStatus.INACTIVE);
        long maintenanceVehicles = vehicleRepository.countByStatus(VehicleStatus.MAINTENANCE);
        long assignedVehicles = vehicleRepository.countByDriverIsNotNull();

        summary.setTotalVehicles(totalVehicles);
        summary.setActiveVehicles(activeVehicles);
        summary.setInactiveVehicles(inactiveVehicles);
        summary.setMaintenanceVehicles(maintenanceVehicles);
        summary.setAssignedVehicles(assignedVehicles);
        summary.setUnassignedVehicles(Math.max(0, totalVehicles - assignedVehicles));

        // Driver counts
        summary.setTotalDrivers(driverRepository.count());
        summary.setActiveDrivers(driverRepository.countByStatus(DriverStatus.ACTIVE));

        // Document counts and alerts
        List<VehicleDocumentResponse> allDocs = documentRepository.findAllMetadata().stream()
                .map(documentService::toResponse)
                .toList();
        long expired = 0;
        long expiringSoon = 0;
        long valid = 0;
        for (VehicleDocumentResponse doc : allDocs) {
            if (doc.getExpiryStatus() == ExpiryStatus.EXPIRED) expired++;
            else if (doc.getExpiryStatus() == ExpiryStatus.EXPIRING_SOON) expiringSoon++;
            else if (doc.getExpiryStatus() == ExpiryStatus.VALID) valid++;
        }
        summary.setTotalDocuments(allDocs.size());
        summary.setExpiredDocuments(expired);
        summary.setExpiringSoonDocuments(expiringSoon);
        summary.setValidDocuments(valid);

        List<VehicleDocumentResponse> alertDocs = allDocs.stream()
                .filter(d -> d.getExpiryStatus() == ExpiryStatus.EXPIRED || d.getExpiryStatus() == ExpiryStatus.EXPIRING_SOON)
                .limit(10)
                .toList();
        summary.setUpcomingExpiringDocuments(alertDocs);

        // Maintenance statistics
        List<MaintenanceRecord> allMaint = maintenanceRepository.findAll();
        summary.setTotalMaintenanceRecords(allMaint.size());
        summary.setTotalMaintenanceCost(maintenanceRepository.sumTotalCost());
        LocalDate monthStart = LocalDate.now().withDayOfMonth(1);
        summary.setMonthlyMaintenanceCost(maintenanceRepository.sumCostFromDate(monthStart));

        Map<String, BigDecimal> costByType = new LinkedHashMap<>();
        for (MaintenanceRecord m : allMaint) {
            String key = m.getMaintenanceType().name();
            costByType.merge(key, m.getCost(), BigDecimal::add);
        }
        summary.setMaintenanceCostByType(costByType);

        List<MaintenanceRecordResponse> recentMaint = maintenanceRepository.findTop5ByOrderByMaintenanceDateDescIdDesc()
                .stream()
                .map(maintenanceService::toResponse)
                .toList();
        summary.setRecentMaintenance(recentMaint);

        // Make distribution & distinct makes
        Map<String, Long> makeDist = new LinkedHashMap<>();
        for (Vehicle v : vehicleRepository.findAll()) {
            if (v.getMake() != null && !v.getMake().trim().isEmpty()) {
                makeDist.merge(v.getMake().trim(), 1L, Long::sum);
            }
        }
        summary.setMakeDistribution(makeDist);
        summary.setDistinctMakes(vehicleRepository.findDistinctMakes());

        return summary;
    }
}
