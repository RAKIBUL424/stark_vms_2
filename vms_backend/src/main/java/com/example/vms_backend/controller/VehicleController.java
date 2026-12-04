package com.example.vms_backend.controller;

import com.example.vms_backend.dto.AssignDriverRequest;
import com.example.vms_backend.dto.PageResponse;
import com.example.vms_backend.dto.VehicleRequest;
import com.example.vms_backend.dto.VehicleResponse;
import com.example.vms_backend.dto.VehicleStatusRequest;
import com.example.vms_backend.model.VehicleStatus;
import com.example.vms_backend.service.VehicleService;
import jakarta.validation.Valid;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/vehicles")
public class VehicleController {
    private final VehicleService vehicleService;

    public VehicleController(VehicleService vehicleService) {
        this.vehicleService = vehicleService;
    }

    @GetMapping
    public PageResponse<VehicleResponse> getAll(
            @RequestParam(required = false) String search,
            @RequestParam(required = false) VehicleStatus status,
            @RequestParam(required = false) String make,
            @RequestParam(required = false) Long driverId,
            @RequestParam(required = false) Boolean assigned,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "10") int size,
            @RequestParam(defaultValue = "id") String sortBy,
            @RequestParam(defaultValue = "desc") String sortDir) {
        return vehicleService.searchVehicles(search, status, make, driverId, assigned, page, size, sortBy, sortDir);
    }

    @GetMapping("/makes")
    public List<String> getDistinctMakes() {
        return vehicleService.getDistinctMakes();
    }

    @GetMapping("/{id}")
    public ResponseEntity<VehicleResponse> getById(@PathVariable Long id) {
        return ResponseEntity.ok(vehicleService.getById(id));
    }

    @PostMapping
    public ResponseEntity<VehicleResponse> create(@Valid @RequestBody VehicleRequest request) {
        return ResponseEntity.ok(vehicleService.create(request));
    }

    @PutMapping("/{id}")
    public ResponseEntity<VehicleResponse> update(@PathVariable Long id, @Valid @RequestBody VehicleRequest request) {
        return ResponseEntity.ok(vehicleService.update(id, request));
    }

    @PatchMapping("/{id}/status")
    public ResponseEntity<VehicleResponse> updateStatus(@PathVariable Long id, @Valid @RequestBody VehicleStatusRequest request) {
        return ResponseEntity.ok(vehicleService.updateStatus(id, request.getStatus()));
    }

    @PutMapping("/{id}/assign-driver")
    public ResponseEntity<VehicleResponse> assignDriver(@PathVariable Long id, @RequestBody(required = false) AssignDriverRequest request) {
        Long driverId = request != null ? request.getDriverId() : null;
        return ResponseEntity.ok(vehicleService.assignDriver(id, driverId));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable Long id) {
        vehicleService.delete(id);
        return ResponseEntity.noContent().build();
    }
}
