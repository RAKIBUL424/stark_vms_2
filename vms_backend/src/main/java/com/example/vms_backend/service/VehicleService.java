package com.example.vms_backend.service;

import com.example.vms_backend.dto.DriverSummary;
import com.example.vms_backend.dto.PageResponse;
import com.example.vms_backend.dto.VehicleResponse;
import com.example.vms_backend.dto.VehicleRequest;
import com.example.vms_backend.exception.ResourceNotFoundException;
import com.example.vms_backend.model.Driver;
import com.example.vms_backend.model.ExpiryStatus;
import com.example.vms_backend.model.MaintenanceRecord;
import com.example.vms_backend.model.Vehicle;
import com.example.vms_backend.model.VehicleStatus;
import com.example.vms_backend.repository.DriverRepository;
import com.example.vms_backend.repository.MaintenanceRecordRepository;
import com.example.vms_backend.repository.VehicleDocumentRepository;
import com.example.vms_backend.repository.VehicleDocumentRepository.DocumentMetadataProjection;
import com.example.vms_backend.repository.VehicleRepository;
import jakarta.persistence.criteria.Join;
import jakarta.persistence.criteria.JoinType;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;

@Service
public class VehicleService {
    private static final Set<String> ALLOWED_SORT_FIELDS = Set.of("id", "vehicleNumber", "make", "model", "vehicleYear", "status");

    private final VehicleRepository vehicleRepository;
    private final DriverRepository driverRepository;
    private final VehicleDocumentRepository documentRepository;
    private final MaintenanceRecordRepository maintenanceRepository;

    public VehicleService(
            VehicleRepository vehicleRepository,
            DriverRepository driverRepository,
            VehicleDocumentRepository documentRepository,
            MaintenanceRecordRepository maintenanceRepository) {
        this.vehicleRepository = vehicleRepository;
        this.driverRepository = driverRepository;
        this.documentRepository = documentRepository;
        this.maintenanceRepository = maintenanceRepository;
    }

    public VehicleResponse toResponse(Vehicle v) {
        VehicleResponse res = new VehicleResponse();
        res.setId(v.getId());
        res.setVehicleNumber(v.getVehicleNumber());
        res.setMake(v.getMake());
        res.setModel(v.getModel());
        res.setVehicleYear(v.getVehicleYear());
        res.setStatus(v.getStatus() != null ? v.getStatus() : VehicleStatus.ACTIVE);

        if (v.getDriver() != null) {
            Driver d = v.getDriver();
            res.setDriver(new DriverSummary(d.getId(), d.getName(), d.getLicenseNumber(), d.getPhone(), d.getStatus()));
        }

        List<DocumentMetadataProjection> docs = documentRepository.findMetadataByVehicleId(v.getId());
        long expired = 0;
        long expiringSoon = 0;
        for (DocumentMetadataProjection doc : docs) {
            ExpiryStatus es = VehicleDocumentService.computeExpiryStatus(doc.getExpiryDate());
            if (es == ExpiryStatus.EXPIRED) expired++;
            else if (es == ExpiryStatus.EXPIRING_SOON) expiringSoon++;
        }
        res.setDocumentCount(docs.size());
        res.setExpiredDocumentCount(expired);
        res.setExpiringSoonDocumentCount(expiringSoon);

        List<MaintenanceRecord> maintRecords = maintenanceRepository.findByVehicleIdOrderByMaintenanceDateDescIdDesc(v.getId());
        res.setMaintenanceCount(maintRecords.size());
        BigDecimal totalCost = maintRecords.stream()
                .map(MaintenanceRecord::getCost)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        res.setTotalMaintenanceCost(totalCost);
        LocalDate lastDate = maintRecords.isEmpty() ? null : maintRecords.get(0).getMaintenanceDate();
        res.setLastMaintenanceDate(lastDate);

        return res;
    }

    @Transactional(readOnly = true)
    public PageResponse<VehicleResponse> searchVehicles(
            String search,
            VehicleStatus status,
            String make,
            Long driverId,
            Boolean assigned,
            int page,
            int size,
            String sortBy,
            String sortDir) {
        int safePage = Math.max(page, 0);
        int safeSize = Math.min(Math.max(size, 1), 100);
        String sortField = ALLOWED_SORT_FIELDS.contains(sortBy) ? sortBy : "id";
        Sort.Direction direction = "asc".equalsIgnoreCase(sortDir) ? Sort.Direction.ASC : Sort.Direction.DESC;
        Pageable pageable = PageRequest.of(safePage, safeSize, Sort.by(direction, sortField));

        Specification<Vehicle> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();

            if (status != null) {
                predicates.add(cb.equal(root.get("status"), status));
            }
            if (StringUtils.hasText(make)) {
                predicates.add(cb.equal(cb.lower(root.get("make")), make.trim().toLowerCase(Locale.ROOT)));
            }
            if (driverId != null) {
                predicates.add(cb.equal(root.get("driver").get("id"), driverId));
            }
            if (assigned != null) {
                if (assigned) {
                    predicates.add(cb.isNotNull(root.get("driver")));
                } else {
                    predicates.add(cb.isNull(root.get("driver")));
                }
            }
            if (StringUtils.hasText(search)) {
                String pattern = "%" + search.trim().toLowerCase(Locale.ROOT) + "%";
                Join<Vehicle, Driver> driverJoin = root.join("driver", JoinType.LEFT);
                predicates.add(cb.or(
                        cb.like(cb.lower(root.get("vehicleNumber")), pattern),
                        cb.like(cb.lower(root.get("make")), pattern),
                        cb.like(cb.lower(root.get("model")), pattern),
                        cb.like(cb.lower(cb.coalesce(driverJoin.get("name"), "")), pattern),
                        cb.like(cb.lower(cb.coalesce(driverJoin.get("phone"), "")), pattern),
                        cb.like(cb.lower(cb.coalesce(driverJoin.get("licenseNumber"), "")), pattern)
                ));
            }

            return cb.and(predicates.toArray(new Predicate[0]));
        };

        Page<VehicleResponse> result = vehicleRepository.findAll(spec, pageable).map(this::toResponse);
        return PageResponse.from(result);
    }

    @Transactional(readOnly = true)
    public VehicleResponse getById(Long id) {
        Vehicle v = vehicleRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Vehicle not found with id: " + id));
        return toResponse(v);
    }

    @Transactional(readOnly = true)
    public List<String> getDistinctMakes() {
        return vehicleRepository.findDistinctMakes();
    }

    @Transactional
    public VehicleResponse create(VehicleRequest request) {
        String num = request.getVehicleNumber().trim().toUpperCase(Locale.ROOT);
        if (vehicleRepository.existsByVehicleNumberIgnoreCase(num)) {
            throw new IllegalArgumentException("Vehicle number already exists");
        }
        Vehicle v = new Vehicle();
        v.setVehicleNumber(num);
        v.setMake(request.getMake().trim());
        v.setModel(request.getModel().trim());
        v.setVehicleYear(request.getVehicleYear());
        v.setStatus(request.getStatus() != null ? request.getStatus() : VehicleStatus.ACTIVE);

        if (request.getDriverId() != null) {
            Driver driver = driverRepository.findById(request.getDriverId())
                    .orElseThrow(() -> new ResourceNotFoundException("Driver not found with id: " + request.getDriverId()));
            v.setDriver(driver);
        }

        return toResponse(vehicleRepository.save(v));
    }

    @Transactional
    public VehicleResponse update(Long id, VehicleRequest request) {
        Vehicle vehicle = vehicleRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Vehicle not found with id: " + id));
        String num = request.getVehicleNumber().trim().toUpperCase(Locale.ROOT);
        if (!vehicle.getVehicleNumber().equalsIgnoreCase(num) &&
                vehicleRepository.existsByVehicleNumberIgnoreCase(num)) {
            throw new IllegalArgumentException("Vehicle number already exists");
        }
        vehicle.setVehicleNumber(num);
        vehicle.setMake(request.getMake().trim());
        vehicle.setModel(request.getModel().trim());
        vehicle.setVehicleYear(request.getVehicleYear());
        if (request.getStatus() != null) {
            vehicle.setStatus(request.getStatus());
        }
        if (request.getDriverId() != null) {
            Driver driver = driverRepository.findById(request.getDriverId())
                    .orElseThrow(() -> new ResourceNotFoundException("Driver not found with id: " + request.getDriverId()));
            vehicle.setDriver(driver);
        } else {
            vehicle.setDriver(null);
        }

        return toResponse(vehicleRepository.save(vehicle));
    }

    @Transactional
    public VehicleResponse updateStatus(Long id, VehicleStatus status) {
        Vehicle vehicle = vehicleRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Vehicle not found with id: " + id));
        vehicle.setStatus(status);
        return toResponse(vehicleRepository.save(vehicle));
    }

    @Transactional
    public VehicleResponse assignDriver(Long id, Long driverId) {
        Vehicle vehicle = vehicleRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Vehicle not found with id: " + id));
        if (driverId == null) {
            vehicle.setDriver(null);
        } else {
            Driver driver = driverRepository.findById(driverId)
                    .orElseThrow(() -> new ResourceNotFoundException("Driver not found with id: " + driverId));
            vehicle.setDriver(driver);
        }
        return toResponse(vehicleRepository.save(vehicle));
    }

    @Transactional
    public void delete(Long id) {
        if (!vehicleRepository.existsById(id)) {
            throw new ResourceNotFoundException("Vehicle not found with id: " + id);
        }
        vehicleRepository.deleteById(id);
    }
}
