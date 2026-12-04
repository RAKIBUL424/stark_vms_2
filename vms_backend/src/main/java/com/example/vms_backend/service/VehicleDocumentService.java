package com.example.vms_backend.service;

import com.example.vms_backend.dto.VehicleDocumentResponse;
import com.example.vms_backend.exception.ResourceNotFoundException;
import com.example.vms_backend.model.DocumentType;
import com.example.vms_backend.model.ExpiryStatus;
import com.example.vms_backend.model.Vehicle;
import com.example.vms_backend.model.VehicleDocument;
import com.example.vms_backend.repository.VehicleDocumentRepository;
import com.example.vms_backend.repository.VehicleDocumentRepository.DocumentMetadataProjection;
import com.example.vms_backend.repository.VehicleRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Locale;

@Service
public class VehicleDocumentService {
    public static final int EXPIRING_SOON_DAYS = 30;
    private static final long MAX_FILE_BYTES = 10L * 1024L * 1024L;

    private final VehicleDocumentRepository documentRepository;
    private final VehicleRepository vehicleRepository;

    public VehicleDocumentService(VehicleDocumentRepository documentRepository, VehicleRepository vehicleRepository) {
        this.documentRepository = documentRepository;
        this.vehicleRepository = vehicleRepository;
    }

    public static ExpiryStatus computeExpiryStatus(LocalDate expiryDate) {
        if (expiryDate == null) {
            return ExpiryStatus.NO_EXPIRY;
        }
        LocalDate today = LocalDate.now();
        if (expiryDate.isBefore(today)) {
            return ExpiryStatus.EXPIRED;
        }
        if (!expiryDate.isAfter(today.plusDays(EXPIRING_SOON_DAYS))) {
            return ExpiryStatus.EXPIRING_SOON;
        }
        return ExpiryStatus.VALID;
    }

    public static Long computeDaysUntilExpiry(LocalDate expiryDate) {
        if (expiryDate == null) {
            return null;
        }
        return ChronoUnit.DAYS.between(LocalDate.now(), expiryDate);
    }

    public VehicleDocumentResponse toResponse(DocumentMetadataProjection p) {
        VehicleDocumentResponse res = new VehicleDocumentResponse();
        res.setId(p.getId());
        res.setVehicleId(p.getVehicleId());
        res.setVehicleNumber(p.getVehicleNumber());
        res.setVehicleMake(p.getVehicleMake());
        res.setVehicleModel(p.getVehicleModel());
        res.setDocumentType(p.getDocumentType());
        res.setDocumentNumber(p.getDocumentNumber());
        res.setTitle(p.getTitle());
        res.setIssueDate(p.getIssueDate());
        res.setExpiryDate(p.getExpiryDate());
        res.setFileName(p.getFileName());
        res.setContentType(p.getContentType());
        res.setFileSize(p.getFileSize());
        res.setHasFile(p.getFileSize() != null && p.getFileSize() > 0);
        res.setNotes(p.getNotes());
        res.setUploadedAt(p.getUploadedAt());
        res.setExpiryStatus(computeExpiryStatus(p.getExpiryDate()));
        res.setDaysUntilExpiry(computeDaysUntilExpiry(p.getExpiryDate()));
        return res;
    }

    public VehicleDocumentResponse toResponse(VehicleDocument d) {
        VehicleDocumentResponse res = new VehicleDocumentResponse();
        res.setId(d.getId());
        res.setVehicleId(d.getVehicle().getId());
        res.setVehicleNumber(d.getVehicle().getVehicleNumber());
        res.setVehicleMake(d.getVehicle().getMake());
        res.setVehicleModel(d.getVehicle().getModel());
        res.setDocumentType(d.getDocumentType());
        res.setDocumentNumber(d.getDocumentNumber());
        res.setTitle(d.getTitle());
        res.setIssueDate(d.getIssueDate());
        res.setExpiryDate(d.getExpiryDate());
        res.setFileName(d.getFileName());
        res.setContentType(d.getContentType());
        res.setFileSize(d.getFileSize());
        res.setHasFile(d.getFileSize() != null && d.getFileSize() > 0);
        res.setNotes(d.getNotes());
        res.setUploadedAt(d.getUploadedAt());
        res.setExpiryStatus(computeExpiryStatus(d.getExpiryDate()));
        res.setDaysUntilExpiry(computeDaysUntilExpiry(d.getExpiryDate()));
        return res;
    }

    @Transactional(readOnly = true)
    public List<VehicleDocumentResponse> getDocumentsForVehicle(Long vehicleId) {
        if (!vehicleRepository.existsById(vehicleId)) {
            throw new ResourceNotFoundException("Vehicle not found with id: " + vehicleId);
        }
        return documentRepository.findMetadataByVehicleId(vehicleId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<VehicleDocumentResponse> getAllDocuments(ExpiryStatus expiryStatus, DocumentType documentType, String search) {
        String q = StringUtils.hasText(search) ? search.trim().toLowerCase(Locale.ROOT) : null;
        return documentRepository.findAllMetadata().stream()
                .map(this::toResponse)
                .filter(d -> expiryStatus == null || d.getExpiryStatus() == expiryStatus)
                .filter(d -> documentType == null || d.getDocumentType() == documentType)
                .filter(d -> {
                    if (q == null) return true;
                    return (d.getVehicleNumber() != null && d.getVehicleNumber().toLowerCase(Locale.ROOT).contains(q))
                            || (d.getDocumentNumber() != null && d.getDocumentNumber().toLowerCase(Locale.ROOT).contains(q))
                            || (d.getTitle() != null && d.getTitle().toLowerCase(Locale.ROOT).contains(q))
                            || (d.getFileName() != null && d.getFileName().toLowerCase(Locale.ROOT).contains(q));
                })
                .toList();
    }

    @Transactional
    public VehicleDocumentResponse uploadDocument(
            Long vehicleId,
            DocumentType documentType,
            String documentNumber,
            String title,
            LocalDate issueDate,
            LocalDate expiryDate,
            String notes,
            MultipartFile file) {
        Vehicle vehicle = vehicleRepository.findById(vehicleId)
                .orElseThrow(() -> new ResourceNotFoundException("Vehicle not found with id: " + vehicleId));

        validateDates(issueDate, expiryDate);

        VehicleDocument doc = new VehicleDocument();
        doc.setVehicle(vehicle);
        doc.setDocumentType(documentType != null ? documentType : DocumentType.OTHER);
        doc.setDocumentNumber(trimToNull(documentNumber));
        doc.setTitle(trimToNull(title));
        doc.setIssueDate(issueDate);
        doc.setExpiryDate(expiryDate);
        doc.setNotes(trimToNull(notes));

        applyFileIfPresent(doc, file);

        VehicleDocument saved = documentRepository.save(doc);
        return toResponse(saved);
    }

    @Transactional
    public VehicleDocumentResponse updateDocument(
            Long id,
            DocumentType documentType,
            String documentNumber,
            String title,
            LocalDate issueDate,
            LocalDate expiryDate,
            String notes,
            MultipartFile file) {
        VehicleDocument doc = documentRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Document not found with id: " + id));

        validateDates(issueDate, expiryDate);

        if (documentType != null) {
            doc.setDocumentType(documentType);
        }
        doc.setDocumentNumber(trimToNull(documentNumber));
        doc.setTitle(trimToNull(title));
        doc.setIssueDate(issueDate);
        doc.setExpiryDate(expiryDate);
        doc.setNotes(trimToNull(notes));

        applyFileIfPresent(doc, file);

        VehicleDocument saved = documentRepository.save(doc);
        return toResponse(saved);
    }

    @Transactional(readOnly = true)
    public VehicleDocument getDocumentEntity(Long id) {
        return documentRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Document not found with id: " + id));
    }

    @Transactional
    public void deleteDocument(Long id) {
        if (!documentRepository.existsById(id)) {
            throw new ResourceNotFoundException("Document not found with id: " + id);
        }
        documentRepository.deleteById(id);
    }

    private void validateDates(LocalDate issueDate, LocalDate expiryDate) {
        if (issueDate != null && expiryDate != null && expiryDate.isBefore(issueDate)) {
            throw new IllegalArgumentException("Expiry date cannot be earlier than issue date");
        }
    }

    private void applyFileIfPresent(VehicleDocument doc, MultipartFile file) {
        if (file == null || file.isEmpty()) {
            return;
        }
        if (file.getSize() > MAX_FILE_BYTES) {
            throw new IllegalArgumentException("File size exceeds maximum limit of 10 MB");
        }
        try {
            doc.setFileName(StringUtils.hasText(file.getOriginalFilename()) ? file.getOriginalFilename() : "document");
            doc.setContentType(StringUtils.hasText(file.getContentType()) ? file.getContentType() : "application/octet-stream");
            doc.setFileSize(file.getSize());
            doc.setFileData(file.getBytes());
        } catch (IOException e) {
            throw new IllegalArgumentException("Failed to read uploaded file: " + e.getMessage());
        }
    }

    private String trimToNull(String val) {
        if (val == null) return null;
        String trimmed = val.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
