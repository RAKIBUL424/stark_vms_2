package com.example.vms_backend.config;

import com.example.vms_backend.dto.VehicleRequest;
import com.example.vms_backend.model.User;
import com.example.vms_backend.repository.UserRepository;
import com.example.vms_backend.repository.VehicleRepository;
import com.example.vms_backend.service.UserService;
import com.example.vms_backend.service.VehicleService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class DataInitializer {
    private static final Logger log = LoggerFactory.getLogger(DataInitializer.class);

    @Bean
    public CommandLineRunner initData(UserRepository userRepository,
                                     UserService userService,
                                     VehicleRepository vehicleRepository,
                                     VehicleService vehicleService) {
        return args -> {
            if (userRepository.count() == 0) {
                log.info("No users found. Seeding default admin user: admin / admin123");
                userService.register("admin", "admin123");
            }

            if (vehicleRepository.count() == 0) {
                log.info("No vehicles found. Seeding initial vehicle inventory...");
                createVehicle(vehicleService, "STK-2024-01", "Tesla", "Model 3", 2024);
                createVehicle(vehicleService, "STK-2023-08", "Toyota", "Camry Hybrid", 2023);
                createVehicle(vehicleService, "STK-2022-15", "Ford", "F-150 Lightning", 2022);
                createVehicle(vehicleService, "STK-2024-99", "BMW", "i4 Gran Coupe", 2024);
                createVehicle(vehicleService, "STK-2021-42", "Honda", "Civic Touring", 2021);
                createVehicle(vehicleService, "STK-2023-55", "Hyundai", "Ioniq 5", 2023);
                log.info("Seeded 6 sample vehicles.");
            }
        };
    }

    private void createVehicle(VehicleService service, String vehicleNum, String make, String model, int year) {
        VehicleRequest req = new VehicleRequest();
        req.setVehicleNumber(vehicleNum);
        req.setMake(make);
        req.setModel(model);
        req.setVehicleYear(year);
        service.create(req);
    }
}
