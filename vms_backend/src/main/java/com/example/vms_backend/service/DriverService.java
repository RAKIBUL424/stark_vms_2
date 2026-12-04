package com.example.vms_backend.service;

import com.example.vms_backend.dto.DriverRequest;
import com.example.vms_backend.dto.DriverResponse;
import com.example.vms_backend.dto.DriverSummary;
import com.example.vms_backend.dto.PageResponse;
import com.example.vms_backend.dto.VehicleSummary;
import com.example.vms_backend.exception.ResourceNotFoundException;
import com.example.vms_backend.model.Driver;
import com.example.vms_backend.model.DriverStatus;
import com.example.vms_backend.model.Vehicle;
import com.example.vms_backend.repository.DriverRepository;
import com.example.vms_backend.repository.VehicleRepository;
import jakarta.persistence.criteria.Predicate;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;

@Service
public class DriverService {
    private static final Set<String> ALLOWED_SORT_FIELDS = Set.of("id", "name", "licenseNumber", "licenseExpiryDate", "status");

    private final DriverRepository driverRepository;
    private final VehicleRepository vehicleRepository;

    public DriverService(DriverRepository driverRepository, VehicleRepository vehicleRepository) {
        this.driverRepository = driverRepository;
        this.vehicleRepository = vehicleRepository;
    }

    public DriverSummary toSummary(Driver d) {
        if (d == null) return null;
        return new DriverSummary(d.getId(), d.getName(), d.getLicenseNumber(), d.getPhone(), d.getStatus());
    }

    public DriverResponse toResponse(Driver d) {
        DriverResponse res = new DriverResponse();
        res.setId(d.getId());
        res.setName(d.getName());
        res.setLicenseNumber(d.getLicenseNumber());
        res.setLicenseExpiryDate(d.getLicenseExpiryDate());
        res.setPhone(d.getPhone());
        res.setEmail(d.getEmail());
        res.setAddress(d.getAddress());
        res.setStatus(d.getStatus());
        res.setNotes(d.getNotes());
        res.setCreatedAt(d.getCreatedAt());

        if (d.getLicenseExpiryDate() != null) {
            LocalDate today = LocalDate.now();
            res.setLicenseExpired(d.getLicenseExpiryDate().isBefore(today));
            res.setLicenseExpiringSoon(!d.getLicenseExpiryDate().isBefore(today)
                    && !d.getLicenseExpiryDate().isAfter(today.plusDays(30)));
        }

        List<VehicleSummary> assigned = vehicleRepository.findByDriverId(d.getId()).stream()
                .map(v -> new VehicleSummary(v.getId(), v.getVehicleNumber(), v.getMake(), v.getModel(), v.getVehicleYear(), v.getStatus()))
                .toList();
        res.setAssignedVehicles(assigned);
        return res;
    }

    @Transactional(readOnly = true)
    public PageResponse<DriverResponse> getDrivers(
            String search,
            DriverStatus status,
            int page,
            int size,
            String sortBy,
            String sortDir) {
        int safePage = Math.max(page, 0);
        int safeSize = Math.min(Math.max(size, 1), 100);
        String sortField = ALLOWED_SORT_FIELDS.contains(sortBy) ? sortBy : "name";
        Sort.Direction direction = "desc".equalsIgnoreCase(sortDir) ? Sort.Direction.DESC : Sort.Direction.ASC;
        Pageable pageable = PageRequest.of(safePage, safeSize, Sort.by(direction, sortField));

        Specification<Driver> spec = (root, query, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            if (status != null) {
                predicates.add(cb.equal(root.get("status"), status));
            }
            if (StringUtils.hasText(search)) {
                String pattern = "%" + search.trim().toLowerCase(Locale.ROOT) + "%";
                predicates.add(cb.or(
                        cb.like(cb.lower(root.get("name")), pattern),
                        cb.like(cb.lower(root.get("licenseNumber")), pattern),
                        cb.like(cb.lower(root.get("phone")), pattern),
                        cb.like(cb.lower(cb.coalesce(root.get("email"), "")), pattern)
                ));
            }
            return cb.and(predicates.toArray(new Predicate[0]));
        };

        Page<DriverResponse> result = driverRepository.findAll(spec, pageable).map(this::toResponse);
        return PageResponse.from(result);
    }

    @Transactional(readOnly = true)
    public List<DriverSummary> getAllDriversList() {
        return driverRepository.findAllByOrderByNameAsc().stream()
                .map(this::toSummary)
                .toList();
    }

    @Transactional(readOnly = true)
    public DriverResponse getById(Long id) {
        Driver driver = driverRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Driver not found with id: " + id));
        return toResponse(driver);
    }

    @Transactional
    public DriverResponse create(DriverRequest request) {
        String license = request.getLicenseNumber().trim();
        if (driverRepository.existsByLicenseNumberIgnoreCase(license)) {
            throw new IllegalArgumentException("License number already exists");
        }
        Driver driver = new Driver();
        applyRequest(driver, request);
        return toResponse(driverRepository.save(driver));
    }

    @Transactional
    public DriverResponse update(Long id, DriverRequest request) {
        Driver driver = driverRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Driver not found with id: " + id));
        String newLicense = request.getLicenseNumber().trim();
        if (!driver.getLicenseNumber().equalsIgnoreCase(newLicense)
                && driverRepository.existsByLicenseNumberIgnoreCase(newLicense)) {
            throw new IllegalArgumentException("License number already exists");
        }
        applyRequest(driver, request);
        return toResponse(driverRepository.save(driver));
    }

    @Transactional
    public void delete(Long id) {
        Driver driver = driverRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Driver not found with id: " + id));
        List<Vehicle> assignedVehicles = vehicleRepository.findByDriverId(id);
        for (Vehicle v : assignedVehicles) {
            v.setDriver(null);
        }
        vehicleRepository.saveAll(assignedVehicles);
        driverRepository.delete(driver);
    }

    private void applyRequest(Driver driver, DriverRequest request) {
        driver.setName(request.getName().trim());
        driver.setLicenseNumber(request.getLicenseNumber().trim().toUpperCase(Locale.ROOT));
        driver.setLicenseExpiryDate(request.getLicenseExpiryDate());
        driver.setPhone(request.getPhone().trim());
        driver.setEmail(trimToNull(request.getEmail()));
        driver.setAddress(trimToNull(request.getAddress()));
        driver.setStatus(request.getStatus() != null ? request.getStatus() : DriverStatus.ACTIVE);
        driver.setNotes(trimToNull(request.getNotes()));
    }

    private String trimToNull(String val) {
        if (val == null) return null;
        String trimmed = val.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
