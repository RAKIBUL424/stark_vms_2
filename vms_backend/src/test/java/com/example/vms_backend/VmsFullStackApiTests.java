package com.example.vms_backend;

import org.springframework.boot.json.JsonParser;
import org.springframework.boot.json.JsonParserFactory;
import jakarta.servlet.Filter;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

import java.nio.charset.StandardCharsets;
import java.time.LocalDate;

import static org.hamcrest.Matchers.*;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
class VmsFullStackApiTests {

    @Autowired
    private WebApplicationContext wac;

    @Autowired
    @Qualifier("springSecurityFilterChain")
    private Filter springSecurityFilterChain;

    private final JsonParser jsonParser = JsonParserFactory.getJsonParser();
    private MockMvc mockMvc;
    private String jwtToken;

    @BeforeEach
    void setUp() throws Exception {
        mockMvc = MockMvcBuilders.webAppContextSetup(wac)
                .addFilters(springSecurityFilterChain)
                .build();

        if (jwtToken == null) {
            MvcResult loginResult = mockMvc.perform(post("/api/auth/login")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"username\":\"admin\",\"password\":\"admin123\"}"))
                    .andExpect(status().isOk())
                    .andReturn();
            var map = jsonParser.parseMap(loginResult.getResponse().getContentAsString());
            jwtToken = map.get("token").toString();
        }
    }

    @Test
    void testProtectedEndpointRequiresAuth() throws Exception {
        mockMvc.perform(get("/api/vehicles"))
                .andExpect(status().isForbidden());
    }

    @Test
    void testVehicleSearchFilterSortAndPagination() throws Exception {
        mockMvc.perform(get("/api/vehicles")
                        .header("Authorization", "Bearer " + jwtToken)
                        .param("page", "0")
                        .param("size", "3")
                        .param("sortBy", "vehicleNumber")
                        .param("sortDir", "asc"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content", hasSize(3)))
                .andExpect(jsonPath("$.totalElements", greaterThanOrEqualTo(10)))
                .andExpect(jsonPath("$.totalPages", greaterThanOrEqualTo(4)))
                .andExpect(jsonPath("$.first").value(true));

        // Search primarily by vehicle number
        mockMvc.perform(get("/api/vehicles")
                        .header("Authorization", "Bearer " + jwtToken)
                        .param("search", "STK-2024-01"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content", hasSize(1)))
                .andExpect(jsonPath("$.content[0].vehicleNumber").value("STK-2024-01"))
                .andExpect(jsonPath("$.content[0].make").value("Tesla"));

        // Filter by MAINTENANCE status
        mockMvc.perform(get("/api/vehicles")
                        .header("Authorization", "Bearer " + jwtToken)
                        .param("status", "MAINTENANCE"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.content[*].status", everyItem(is("MAINTENANCE"))));
    }

    @Test
    void testVehicleLifecycleStatusDriverAssignmentDocumentsAndMaintenance() throws Exception {
        // 1. Create a Driver
        String uniqueLicense = "DL-TEST-" + System.currentTimeMillis();
        MvcResult driverRes = mockMvc.perform(post("/api/drivers")
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "name": "Alex Mercer",
                                  "licenseNumber": "%s",
                                  "licenseExpiryDate": "%s",
                                  "phone": "+1-555-0199",
                                  "email": "alex@stark.io",
                                  "status": "ACTIVE"
                                }
                                """.formatted(uniqueLicense, LocalDate.now().plusYears(1))))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.name").value("Alex Mercer"))
                .andReturn();
        long driverId = ((Number) jsonParser.parseMap(driverRes.getResponse().getContentAsString()).get("id")).longValue();

        // 2. Create a Vehicle
        String plate = "TST-" + (System.currentTimeMillis() % 100000);
        MvcResult vehRes = mockMvc.perform(post("/api/vehicles")
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "vehicleNumber": "%s",
                                  "make": "Rivian",
                                  "model": "R1S",
                                  "vehicleYear": 2025,
                                  "status": "ACTIVE"
                                }
                                """.formatted(plate)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("ACTIVE"))
                .andReturn();
        long vehicleId = ((Number) jsonParser.parseMap(vehRes.getResponse().getContentAsString()).get("id")).longValue();

        // 3. Assign Driver to Vehicle
        mockMvc.perform(put("/api/vehicles/" + vehicleId + "/assign-driver")
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"driverId\":" + driverId + "}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.driver.id").value(driverId))
                .andExpect(jsonPath("$.driver.name").value("Alex Mercer"));

        // 4. Change Vehicle Status to MAINTENANCE
        mockMvc.perform(patch("/api/vehicles/" + vehicleId + "/status")
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"status\":\"MAINTENANCE\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("MAINTENANCE"));

        // 5. Upload Vehicle Document (expiring soon) & verify download
        MockMultipartFile file = new MockMultipartFile(
                "file",
                "insurance-policy.pdf",
                "application/pdf",
                "PDF-MOCK-BYTES".getBytes(StandardCharsets.UTF_8)
        );
        MvcResult docRes = mockMvc.perform(multipart("/api/vehicles/" + vehicleId + "/documents")
                        .file(file)
                        .param("documentType", "INSURANCE")
                        .param("documentNumber", "POL-12345")
                        .param("title", "Annual Policy")
                        .param("issueDate", LocalDate.now().minusMonths(11).toString())
                        .param("expiryDate", LocalDate.now().plusDays(10).toString())
                        .param("notes", "Renew before expiry")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.expiryStatus").value("EXPIRING_SOON"))
                .andExpect(jsonPath("$.hasFile").value(true))
                .andExpect(jsonPath("$.fileName").value("insurance-policy.pdf"))
                .andReturn();
        long docId = ((Number) jsonParser.parseMap(docRes.getResponse().getContentAsString()).get("id")).longValue();

        // Download document
        mockMvc.perform(get("/api/documents/" + docId + "/download")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(content().bytes("PDF-MOCK-BYTES".getBytes(StandardCharsets.UTF_8)));

        // Upload an expired document too
        mockMvc.perform(multipart("/api/vehicles/" + vehicleId + "/documents")
                        .param("documentType", "TAX_TOKEN")
                        .param("documentNumber", "TAX-999")
                        .param("expiryDate", LocalDate.now().minusDays(2).toString())
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.expiryStatus").value("EXPIRED"));

        // 6. Create Maintenance Record & view vehicle maintenance history
        MvcResult maintRes = mockMvc.perform(post("/api/vehicles/" + vehicleId + "/maintenance")
                        .header("Authorization", "Bearer " + jwtToken)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {
                                  "maintenanceDate": "%s",
                                  "maintenanceType": "BRAKE_SERVICE",
                                  "cost": 350.75,
                                  "workshopVendor": "Rivian Hub NYC",
                                  "odometerReading": 12450,
                                  "notes": "Replaced rear brake pads"
                                }
                                """.formatted(LocalDate.now())))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.workshopVendor").value("Rivian Hub NYC"))
                .andReturn();
        long maintId = ((Number) jsonParser.parseMap(maintRes.getResponse().getContentAsString()).get("id")).longValue();

        mockMvc.perform(get("/api/vehicles/" + vehicleId + "/maintenance")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(1)))
                .andExpect(jsonPath("$[0].id").value(maintId));

        // 7. Verify Vehicle summary reflects document & maintenance counts
        mockMvc.perform(get("/api/vehicles/" + vehicleId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.documentCount").value(2))
                .andExpect(jsonPath("$.expiredDocumentCount").value(1))
                .andExpect(jsonPath("$.expiringSoonDocumentCount").value(1))
                .andExpect(jsonPath("$.maintenanceCount").value(1));

        // 8. Verify Dashboard Summary
        mockMvc.perform(get("/api/dashboard/summary")
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalVehicles", greaterThanOrEqualTo(11)))
                .andExpect(jsonPath("$.activeVehicles", greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.maintenanceVehicles", greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.expiredDocuments", greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.expiringSoonDocuments", greaterThanOrEqualTo(1)))
                .andExpect(jsonPath("$.totalMaintenanceRecords", greaterThanOrEqualTo(1)));

        // 9. Deleting Driver safely unassigns the Vehicle
        mockMvc.perform(delete("/api/drivers/" + driverId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isNoContent());

        mockMvc.perform(get("/api/vehicles/" + vehicleId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.driver").value(nullValue()));

        // Cleanup created vehicle
        mockMvc.perform(delete("/api/vehicles/" + vehicleId)
                        .header("Authorization", "Bearer " + jwtToken))
                .andExpect(status().isNoContent());
    }
}
