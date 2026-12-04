package com.example.vms_backend.controller;

import com.example.vms_backend.dto.MaintenanceRecordRequest;
import com.example.vms_backend.dto.MaintenanceRecordResponse;
import com.example.vms_backend.dto.PageResponse;
import com.example.vms_backend.model.MaintenanceType;
import com.example.vms_backend.service.MaintenanceRecordService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
public class MaintenanceController {
    private final MaintenanceRecordService maintenanceService;

    public MaintenanceController(MaintenanceRecordService maintenanceService) {
        this.maintenanceService = maintenanceService;
    }

    @GetMapping("/api/vehicles/{vehicleId}/maintenance")
    public List<MaintenanceRecordResponse> getVehicleMaintenance(@PathVariable Long vehicleId) {
        return maintenanceService.getByVehicleId(vehicleId);
    }

    @PostMapping("/api/vehicles/{vehicleId}/maintenance")
    public ResponseEntity<MaintenanceRecordResponse> createMaintenance(
            @PathVariable Long vehicleId,
            @Valid @RequestBody MaintenanceRecordRequest request) {
        return ResponseEntity.ok(maintenanceService.create(vehicleId, request));
    }

    @GetMapping("/api/maintenance")
    public PageResponse<MaintenanceRecordResponse> getAllMaintenance(
            @RequestParam(required = false) Long vehicleId,
            @RequestParam(required = false) MaintenanceType type,
            @RequestParam(required = false) String search,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size) {
        return maintenanceService.getAll(vehicleId, type, search, page, size);
    }

    @PutMapping("/api/maintenance/{id}")
    public ResponseEntity<MaintenanceRecordResponse> updateMaintenance(
            @PathVariable Long id,
            @Valid @RequestBody MaintenanceRecordRequest request) {
        return ResponseEntity.ok(maintenanceService.update(id, request));
    }

    @DeleteMapping("/api/maintenance/{id}")
    public ResponseEntity<Void> deleteMaintenance(@PathVariable Long id) {
        maintenanceService.delete(id);
        return ResponseEntity.noContent().build();
    }
}
