package com.example.vms_backend.config;

import com.example.vms_backend.dto.DriverRequest;
import com.example.vms_backend.dto.DriverResponse;
import com.example.vms_backend.dto.MaintenanceRecordRequest;
import com.example.vms_backend.dto.VehicleRequest;
import com.example.vms_backend.dto.VehicleResponse;
import com.example.vms_backend.model.DocumentType;
import com.example.vms_backend.model.DriverStatus;
import com.example.vms_backend.model.MaintenanceType;
import com.example.vms_backend.model.Vehicle;
import com.example.vms_backend.model.VehicleDocument;
import com.example.vms_backend.model.VehicleStatus;
import com.example.vms_backend.repository.DriverRepository;
import com.example.vms_backend.repository.MaintenanceRecordRepository;
import com.example.vms_backend.repository.UserRepository;
import com.example.vms_backend.repository.VehicleDocumentRepository;
import com.example.vms_backend.repository.VehicleRepository;
import com.example.vms_backend.service.DriverService;
import com.example.vms_backend.service.MaintenanceRecordService;
import com.example.vms_backend.service.UserService;
import com.example.vms_backend.service.VehicleService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;

@Configuration
public class DataInitializer {
    private static final Logger log = LoggerFactory.getLogger(DataInitializer.class);

    @Bean
    public CommandLineRunner initData(
            UserRepository userRepository,
            UserService userService,
            DriverRepository driverRepository,
            DriverService driverService,
            VehicleRepository vehicleRepository,
            VehicleService vehicleService,
            VehicleDocumentRepository documentRepository,
            MaintenanceRecordRepository maintenanceRepository,
            MaintenanceRecordService maintenanceService) {
        return args -> {
            if (userRepository.count() == 0) {
                log.info("No users found. Seeding default admin user: admin / admin123");
                userService.register("admin", "admin123");
            }

            if (driverRepository.count() == 0 && vehicleRepository.count() == 0) {
                log.info("Seeding initial drivers, vehicles, documents, and maintenance history...");
                LocalDate today = LocalDate.now();

                DriverResponse d1 = createDriver(driverService, "Marcus Vance", "DL-NY-884210", today.plusMonths(14), "+1-555-0142", "marcus.vance@starkfleet.io", "420 Madison Ave, New York", DriverStatus.ACTIVE, "EV specialist & senior executive driver");
                DriverResponse d2 = createDriver(driverService, "Elena Rostova", "DL-CA-773194", today.plusDays(18), "+1-555-0189", "elena.rostova@starkfleet.io", "880 Sunset Blvd, Los Angeles", DriverStatus.ACTIVE, "Commercial heavy-duty certified");
                DriverResponse d3 = createDriver(driverService, "Tariq Rahman", "DL-TX-552018", today.plusMonths(9), "+1-555-0174", "tariq.rahman@starkfleet.io", "120 Congress Ave, Austin", DriverStatus.ACTIVE, "Regional logistics operator");
                DriverResponse d4 = createDriver(driverService, "Sophia Chen", "DL-WA-339104", today.minusDays(5), "+1-555-0166", "sophia.chen@starkfleet.io", "500 Pike St, Seattle", DriverStatus.ON_LEAVE, "License renewal in progress");

                VehicleResponse v1 = createVehicle(vehicleService, "STK-2024-01", "Tesla", "Model 3", 2024, VehicleStatus.ACTIVE, d1.getId());
                VehicleResponse v2 = createVehicle(vehicleService, "STK-2023-08", "Toyota", "Camry Hybrid", 2023, VehicleStatus.ACTIVE, d3.getId());
                VehicleResponse v3 = createVehicle(vehicleService, "STK-2022-15", "Ford", "F-150 Lightning", 2022, VehicleStatus.MAINTENANCE, d2.getId());
                VehicleResponse v4 = createVehicle(vehicleService, "STK-2024-99", "BMW", "i4 Gran Coupe", 2024, VehicleStatus.ACTIVE, d1.getId());
                VehicleResponse v5 = createVehicle(vehicleService, "STK-2021-42", "Honda", "Civic Touring", 2021, VehicleStatus.INACTIVE, null);
                VehicleResponse v6 = createVehicle(vehicleService, "STK-2023-55", "Hyundai", "Ioniq 5", 2023, VehicleStatus.ACTIVE, d3.getId());
                VehicleResponse v7 = createVehicle(vehicleService, "STK-2025-12", "Mercedes", "EQS 450", 2025, VehicleStatus.ACTIVE, null);
                VehicleResponse v8 = createVehicle(vehicleService, "STK-2020-31", "Toyota", "Hilux Fleet", 2020, VehicleStatus.MAINTENANCE, d2.getId());
                VehicleResponse v9 = createVehicle(vehicleService, "STK-2024-64", "Audi", "Q8 e-tron", 2024, VehicleStatus.ACTIVE, null);
                VehicleResponse v10 = createVehicle(vehicleService, "STK-2023-77", "Ford", "Transit Cargo", 2023, VehicleStatus.ACTIVE, d3.getId());

                // Seed documents (including valid, expiring soon, and expired)
                seedDocument(vehicleRepository, documentRepository, v1.getId(), DocumentType.REGISTRATION, "REG-99101", "Vehicle Registration Certificate", today.minusMonths(8), today.plusMonths(16), "stk-2024-01-reg.txt", "Active registration");
                seedDocument(vehicleRepository, documentRepository, v1.getId(), DocumentType.INSURANCE, "INS-44210", "Comprehensive Fleet Insurance", today.minusMonths(11), today.plusDays(12), "stk-2024-01-insurance.txt", "Renewal quote requested");
                seedDocument(vehicleRepository, documentRepository, v2.getId(), DocumentType.TAX_TOKEN, "TAX-33021", "Annual Road Tax Token", today.minusMonths(12), today.minusDays(4), "stk-2023-08-tax.txt", "Needs immediate renewal");
                seedDocument(vehicleRepository, documentRepository, v3.getId(), DocumentType.FITNESS_CERTIFICATE, "FIT-77820", "Commercial Fitness Certificate", today.minusMonths(6), today.plusDays(24), "stk-2022-15-fitness.txt", "Inspection scheduled");
                seedDocument(vehicleRepository, documentRepository, v4.getId(), DocumentType.INSURANCE, "INS-88412", "Executive EV Liability Policy", today.minusMonths(2), today.plusMonths(10), "stk-2024-99-insurance.txt", "All drivers covered");
                seedDocument(vehicleRepository, documentRepository, v5.getId(), DocumentType.REGISTRATION, "REG-51902", "Standard Registration", today.minusYears(2), today.minusDays(22), "stk-2021-42-reg.txt", "Vehicle currently parked inactive");
                seedDocument(vehicleRepository, documentRepository, v6.getId(), DocumentType.ROUTE_PERMIT, "PRM-11820", "Interstate Route Permit", today.minusMonths(4), today.plusMonths(8), "stk-2023-55-permit.txt", "Valid nationwide");
                seedDocument(vehicleRepository, documentRepository, v8.getId(), DocumentType.FITNESS_CERTIFICATE, "FIT-20411", "Heavy Utility Fitness Cert", today.minusMonths(11), today.plusDays(9), "stk-2020-31-fitness.txt", "Pending brake check");

                // Seed maintenance records
                createMaintenance(maintenanceService, v1.getId(), today.minusDays(40), MaintenanceType.TIRE_SERVICE, new BigDecimal("420.00"), "Tesla Service Center", 14200, "Tire rotation and alignment check");
                createMaintenance(maintenanceService, v2.getId(), today.minusDays(25), MaintenanceType.OIL_CHANGE, new BigDecimal("115.50"), "Toyota Express Care", 32800, "Synthetic 0W-16 oil and filter replacement");
                createMaintenance(maintenanceService, v3.getId(), today.minusDays(3), MaintenanceType.BATTERY_ELECTRICAL, new BigDecimal("1280.00"), "Metro Ford EV Hub", 48900, "High-voltage coolant valve replacement & diagnostics");
                createMaintenance(maintenanceService, v3.getId(), today.minusMonths(4), MaintenanceType.BRAKE_SERVICE, new BigDecimal("540.00"), "Metro Ford EV Hub", 43100, "Front brake pads & fluid flush");
                createMaintenance(maintenanceService, v4.getId(), today.minusDays(15), MaintenanceType.ROUTINE_SERVICE, new BigDecimal("295.00"), "BMW Manhattan Service", 8400, "Annual safety & software inspection");
                createMaintenance(maintenanceService, v6.getId(), today.minusDays(60), MaintenanceType.AC_COOLING, new BigDecimal("210.00"), "Precision Climate Auto", 21500, "Cabin air filter & refrigerant top-up");
                createMaintenance(maintenanceService, v8.getId(), today.minusDays(2), MaintenanceType.ENGINE_REPAIR, new BigDecimal("1650.00"), "Apex Diesel & Fleet", 94300, "Turbocharger gasket & injector calibration");
                createMaintenance(maintenanceService, v10.getId(), today.minusDays(10), MaintenanceType.INSPECTION, new BigDecimal("145.00"), "City Commercial Testing", 27900, "Quarterly DOT safety compliance inspection");

                log.info("Seeded 4 drivers, 10 vehicles, 8 documents, and 8 maintenance records.");
            }
        };
    }

    private DriverResponse createDriver(
            DriverService service,
            String name,
            String licenseNumber,
            LocalDate licenseExpiry,
            String phone,
            String email,
            String address,
            DriverStatus status,
            String notes) {
        DriverRequest req = new DriverRequest();
        req.setName(name);
        req.setLicenseNumber(licenseNumber);
        req.setLicenseExpiryDate(licenseExpiry);
        req.setPhone(phone);
        req.setEmail(email);
        req.setAddress(address);
        req.setStatus(status);
        req.setNotes(notes);
        return service.create(req);
    }

    private VehicleResponse createVehicle(
            VehicleService service,
            String vehicleNum,
            String make,
            String model,
            int year,
            VehicleStatus status,
            Long driverId) {
        VehicleRequest req = new VehicleRequest();
        req.setVehicleNumber(vehicleNum);
        req.setMake(make);
        req.setModel(model);
        req.setVehicleYear(year);
        req.setStatus(status);
        req.setDriverId(driverId);
        return service.create(req);
    }

    private void seedDocument(
            VehicleRepository vehicleRepository,
            VehicleDocumentRepository documentRepository,
            Long vehicleId,
            DocumentType type,
            String docNum,
            String title,
            LocalDate issueDate,
            LocalDate expiryDate,
            String fileName,
            String notes) {
        Vehicle vehicle = vehicleRepository.findById(vehicleId).orElseThrow();
        VehicleDocument doc = new VehicleDocument();
        doc.setVehicle(vehicle);
        doc.setDocumentType(type);
        doc.setDocumentNumber(docNum);
        doc.setTitle(title);
        doc.setIssueDate(issueDate);
        doc.setExpiryDate(expiryDate);
        doc.setFileName(fileName);
        doc.setContentType("text/plain");
        byte[] content = ("Stark VMS Sample Document\nVehicle: " + vehicle.getVehicleNumber()
                + "\nType: " + type + "\nNumber: " + docNum
                + "\nTitle: " + title + "\nIssue Date: " + issueDate
                + "\nExpiry Date: " + expiryDate + "\nNotes: " + notes + "\n").getBytes(StandardCharsets.UTF_8);
        doc.setFileSize((long) content.length);
        doc.setFileData(content);
        doc.setNotes(notes);
        documentRepository.save(doc);
    }

    private void createMaintenance(
            MaintenanceRecordService service,
            Long vehicleId,
            LocalDate date,
            MaintenanceType type,
            BigDecimal cost,
            String vendor,
            Integer odometer,
            String notes) {
        MaintenanceRecordRequest req = new MaintenanceRecordRequest();
        req.setMaintenanceDate(date);
        req.setMaintenanceType(type);
        req.setCost(cost);
        req.setWorkshopVendor(vendor);
        req.setOdometerReading(odometer);
        req.setNotes(notes);
        service.create(vehicleId, req);
    }
}
