package com.example.vms_backend.service;

import com.example.vms_backend.dto.VehicleRequest;
import com.example.vms_backend.model.Vehicle;
import com.example.vms_backend.repository.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;
import java.util.Optional;

@Service
public class VehicleService {
    private final VehicleRepository vehicleRepository;

    public VehicleService(VehicleRepository vehicleRepository) {
        this.vehicleRepository = vehicleRepository;
    }

    public List<Vehicle> getAll() {
        return vehicleRepository.findAll();
    }

    public Optional<Vehicle> getById(Long id) {
        return vehicleRepository.findById(id);
    }

    @Transactional
    public Vehicle create(VehicleRequest request) {
        if (vehicleRepository.existsByVehicleNumber(request.getVehicleNumber())) {
            throw new IllegalArgumentException("Vehicle number already exists");
        }
        Vehicle v = new Vehicle();
        v.setVehicleNumber(request.getVehicleNumber());
        v.setMake(request.getMake());
        v.setModel(request.getModel());
        v.setVehicleYear(request.getVehicleYear());

        return vehicleRepository.save(v);
    }

    @Transactional
    public Vehicle update(Long id, VehicleRequest request) {
        Vehicle vehicle = vehicleRepository.findById(id)
                .orElseThrow(() -> new IllegalArgumentException("Vehicle not found"));
        if (!vehicle.getVehicleNumber().equals(request.getVehicleNumber()) &&
                vehicleRepository.existsByVehicleNumber(request.getVehicleNumber())) {
            throw new IllegalArgumentException("Vehicle number already exists");
        }
        vehicle.setVehicleNumber(request.getVehicleNumber());
        vehicle.setMake(request.getMake());
        vehicle.setModel(request.getModel());
        vehicle.setVehicleYear(request.getVehicleYear());

        return vehicleRepository.save(vehicle);
    }

    public void delete(Long id) {
        vehicleRepository.deleteById(id);
    }
}
