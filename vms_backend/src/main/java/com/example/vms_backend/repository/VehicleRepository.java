package com.example.vms_backend.repository;

import com.example.vms_backend.model.Vehicle;
import com.example.vms_backend.model.VehicleStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Query;

import java.util.List;
import java.util.Optional;

public interface VehicleRepository extends JpaRepository<Vehicle, Long>, JpaSpecificationExecutor<Vehicle> {
    Optional<Vehicle> findByVehicleNumber(String vehicleNumber);
    boolean existsByVehicleNumber(String vehicleNumber);
    boolean existsByVehicleNumberIgnoreCase(String vehicleNumber);
    long countByStatus(VehicleStatus status);
    long countByDriverIsNotNull();
    List<Vehicle> findByDriverId(Long driverId);

    @Query("SELECT DISTINCT v.make FROM Vehicle v WHERE v.make IS NOT NULL AND TRIM(v.make) <> '' ORDER BY v.make ASC")
    List<String> findDistinctMakes();
}
