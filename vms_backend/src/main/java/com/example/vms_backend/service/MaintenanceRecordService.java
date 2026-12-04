package com.example.vms_backend.service;

import com.example.vms_backend.dto.MaintenanceRecordRequest;
import com.example.vms_backend.dto.MaintenanceRecordResponse;
import com.example.vms_backend.dto.PageResponse;
import com.example.vms_backend.exception.ResourceNotFoundException;
import com.example.vms_backend.model.MaintenanceRecord;
import com.example.vms_backend.model.MaintenanceType;
import com.example.vms_backend.model.Vehicle;
import com.example.vms_backend.repository.MaintenanceRecordRepository;
import com.example.vms_backend.repository.VehicleRepository;
import jakarta.persistence.criteria.Join;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

@Service
public class MaintenanceRecordService {
    private final MaintenanceRecordRepository maintenanceRepository;
    private final VehicleRepository vehicleRepository;

    public MaintenanceRecordService(MaintenanceRecordRepository maintenanceRepository, VehicleRepository vehicleRepository) {
        this.maintenanceRepository = maintenanceRepository;
        this.vehicleRepository = vehicleRepository;
    }

    public MaintenanceRecordResponse toResponse(MaintenanceRecord r) {
        MaintenanceRecordResponse res = new MaintenanceRecordResponse();
        res.setId(r.getId());
        res.setVehicleId(r.getVehicle().getId());
        res.setVehicleNumber(r.getVehicle().getVehicleNumber());
        res.setVehicleMake(r.getVehicle().getMake());
        res.setVehicleModel(r.getVehicle().getModel());
        res.setMaintenanceDate(r.getMaintenanceDate());
        res.setMaintenanceType(r.getMaintenanceType());
        res.setCost(r.getCost());
        res.setWorkshopVendor(r.getWorkshopVendor());
        res.setOdometerReading(r.getOdometerReading());
        res.setNotes(r.getNotes());
        res.setCreatedAt(r.getCreatedAt());
        return res;
    }

    @Transactional(readOnly = true)
    public List<MaintenanceRecordResponse> getByVehicleId(Long vehicleId) {
        if (!vehicleRepository.existsById(vehicleId)) {
            throw new ResourceNotFoundException("Vehicle not found with id: " + vehicleId);
        }
        return maintenanceRepository.findByVehicleIdOrderByMaintenanceDateDescIdDesc(vehicleId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public PageResponse<MaintenanceRecordResponse> getAll(
            Long vehicleId,
            MaintenanceType type,
            String search,
            int page,
            int size) {
        int safePage = Math.max(page, 0);
        int safeSize = Math.min(Math.max(size, 1), 100);
        Pageable pageable = PageRequest.of(safePage, safeSize, Sort.by(Sort.Order.desc("maintenanceDate"), Sort.Order.desc("id")));

        Specification<MaintenanceRecord> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            Join<MaintenanceRecord, Vehicle> vehicleJoin = root.join("vehicle");

            if (vehicleId != null) {
                predicates.add(cb.equal(vehicleJoin.get("id"), vehicleId));
            }
            if (type != null) {
                predicates.add(cb.equal(root.get("maintenanceType"), type));
            }
            if (StringUtils.hasText(search)) {
                String pattern = "%" + search.trim().toLowerCase(Locale.ROOT) + "%";
                predicates.add(cb.or(
                        cb.like(cb.lower(vehicleJoin.get("vehicleNumber")), pattern),
                        cb.like(cb.lower(vehicleJoin.get("make")), pattern),
                        cb.like(cb.lower(vehicleJoin.get("model")), pattern),
                        cb.like(cb.lower(root.get("workshopVendor")), pattern),
                        cb.like(cb.lower(cb.coalesce(root.get("notes"), "")), pattern)
                ));
            }
            return cb.and(predicates.toArray(new Predicate[0]));
        };

        Page<MaintenanceRecordResponse> result = maintenanceRepository.findAll(spec, pageable).map(this::toResponse);
        return PageResponse.from(result);
    }

    @Transactional
    public MaintenanceRecordResponse create(Long vehicleId, MaintenanceRecordRequest request) {
        Vehicle vehicle = vehicleRepository.findById(vehicleId)
                .orElseThrow(() -> new ResourceNotFoundException("Vehicle not found with id: " + vehicleId));

        MaintenanceRecord record = new MaintenanceRecord();
        record.setVehicle(vehicle);
        applyRequest(record, request);

        return toResponse(maintenanceRepository.save(record));
    }

    @Transactional
    public MaintenanceRecordResponse update(Long id, MaintenanceRecordRequest request) {
        MaintenanceRecord record = maintenanceRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Maintenance record not found with id: " + id));
        applyRequest(record, request);
        return toResponse(maintenanceRepository.save(record));
    }

    @Transactional
    public void delete(Long id) {
        if (!maintenanceRepository.existsById(id)) {
            throw new ResourceNotFoundException("Maintenance record not found with id: " + id);
        }
        maintenanceRepository.deleteById(id);
    }

    private void applyRequest(MaintenanceRecord record, MaintenanceRecordRequest request) {
        record.setMaintenanceDate(request.getMaintenanceDate());
        record.setMaintenanceType(request.getMaintenanceType());
        record.setCost(request.getCost());
        record.setWorkshopVendor(request.getWorkshopVendor().trim());
        record.setOdometerReading(request.getOdometerReading());
        record.setNotes(request.getNotes() != null && !request.getNotes().trim().isEmpty() ? request.getNotes().trim() : null);
    }
}
