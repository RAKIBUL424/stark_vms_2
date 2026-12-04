package com.example.vms_backend.controller;

import com.example.vms_backend.dto.VehicleDocumentResponse;
import com.example.vms_backend.model.DocumentType;
import com.example.vms_backend.model.ExpiryStatus;
import com.example.vms_backend.model.VehicleDocument;
import com.example.vms_backend.service.VehicleDocumentService;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;

@RestController
public class VehicleDocumentController {
    private final VehicleDocumentService documentService;

    public VehicleDocumentController(VehicleDocumentService documentService) {
        this.documentService = documentService;
    }

    @GetMapping("/api/vehicles/{vehicleId}/documents")
    public List<VehicleDocumentResponse> getVehicleDocuments(@PathVariable Long vehicleId) {
        return documentService.getDocumentsForVehicle(vehicleId);
    }

    @PostMapping(value = "/api/vehicles/{vehicleId}/documents", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<VehicleDocumentResponse> uploadDocument(
            @PathVariable Long vehicleId,
            @RequestParam DocumentType documentType,
            @RequestParam(required = false) String documentNumber,
            @RequestParam(required = false) String title,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate issueDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate expiryDate,
            @RequestParam(required = false) String notes,
            @RequestPart(value = "file", required = false) MultipartFile file) {
        return ResponseEntity.ok(documentService.uploadDocument(
                vehicleId, documentType, documentNumber, title, issueDate, expiryDate, notes, file));
    }

    @GetMapping("/api/documents")
    public List<VehicleDocumentResponse> getAllDocuments(
            @RequestParam(required = false) ExpiryStatus expiryStatus,
            @RequestParam(required = false) DocumentType documentType,
            @RequestParam(required = false) String search) {
        return documentService.getAllDocuments(expiryStatus, documentType, search);
    }

    @PutMapping(value = "/api/documents/{id}", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<VehicleDocumentResponse> updateDocument(
            @PathVariable Long id,
            @RequestParam(required = false) DocumentType documentType,
            @RequestParam(required = false) String documentNumber,
            @RequestParam(required = false) String title,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate issueDate,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate expiryDate,
            @RequestParam(required = false) String notes,
            @RequestPart(value = "file", required = false) MultipartFile file) {
        return ResponseEntity.ok(documentService.updateDocument(
                id, documentType, documentNumber, title, issueDate, expiryDate, notes, file));
    }

    @GetMapping("/api/documents/{id}/download")
    public ResponseEntity<byte[]> downloadDocument(
            @PathVariable Long id,
            @RequestParam(defaultValue = "false") boolean inline) {
        VehicleDocument doc = documentService.getDocumentEntity(id);
        if (doc.getFileData() == null || doc.getFileData().length == 0) {
            throw new IllegalArgumentException("No file attachment is stored for this document");
        }
        MediaType mediaType = MediaType.APPLICATION_OCTET_STREAM;
        if (doc.getContentType() != null && !doc.getContentType().isBlank()) {
            try {
                mediaType = MediaType.parseMediaType(doc.getContentType());
            } catch (Exception ignored) {
            }
        }
        String fileName = doc.getFileName() != null ? doc.getFileName() : "document-" + doc.getId();
        ContentDisposition disposition = (inline ? ContentDisposition.inline() : ContentDisposition.attachment())
                .filename(fileName, StandardCharsets.UTF_8)
                .build();

        return ResponseEntity.ok()
                .contentType(mediaType)
                .header(HttpHeaders.CONTENT_DISPOSITION, disposition.toString())
                .body(doc.getFileData());
    }

    @DeleteMapping("/api/documents/{id}")
    public ResponseEntity<Void> deleteDocument(@PathVariable Long id) {
        documentService.deleteDocument(id);
        return ResponseEntity.noContent().build();
    }
}
