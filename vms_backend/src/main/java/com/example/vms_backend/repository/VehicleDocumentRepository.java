package com.example.vms_backend.repository;

import com.example.vms_backend.model.DocumentType;
import com.example.vms_backend.model.VehicleDocument;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

public interface VehicleDocumentRepository extends JpaRepository<VehicleDocument, Long> {

    interface DocumentMetadataProjection {
        Long getId();
        Long getVehicleId();
        String getVehicleNumber();
        String getVehicleMake();
        String getVehicleModel();
        DocumentType getDocumentType();
        String getDocumentNumber();
        String getTitle();
        LocalDate getIssueDate();
        LocalDate getExpiryDate();
        String getFileName();
        String getContentType();
        Long getFileSize();
        String getNotes();
        LocalDateTime getUploadedAt();
    }

    @Query("""
        SELECT d.id AS id,
               v.id AS vehicleId,
               v.vehicleNumber AS vehicleNumber,
               v.make AS vehicleMake,
               v.model AS vehicleModel,
               d.documentType AS documentType,
               d.documentNumber AS documentNumber,
               d.title AS title,
               d.issueDate AS issueDate,
               d.expiryDate AS expiryDate,
               d.fileName AS fileName,
               d.contentType AS contentType,
               d.fileSize AS fileSize,
               d.notes AS notes,
               d.uploadedAt AS uploadedAt
        FROM VehicleDocument d
        JOIN d.vehicle v
        WHERE v.id = :vehicleId
        ORDER BY CASE WHEN d.expiryDate IS NULL THEN 1 ELSE 0 END, d.expiryDate ASC, d.id DESC
        """)
    List<DocumentMetadataProjection> findMetadataByVehicleId(@Param("vehicleId") Long vehicleId);

    @Query("""
        SELECT d.id AS id,
               v.id AS vehicleId,
               v.vehicleNumber AS vehicleNumber,
               v.make AS vehicleMake,
               v.model AS vehicleModel,
               d.documentType AS documentType,
               d.documentNumber AS documentNumber,
               d.title AS title,
               d.issueDate AS issueDate,
               d.expiryDate AS expiryDate,
               d.fileName AS fileName,
               d.contentType AS contentType,
               d.fileSize AS fileSize,
               d.notes AS notes,
               d.uploadedAt AS uploadedAt
        FROM VehicleDocument d
        JOIN d.vehicle v
        ORDER BY CASE WHEN d.expiryDate IS NULL THEN 1 ELSE 0 END, d.expiryDate ASC, d.id DESC
        """)
    List<DocumentMetadataProjection> findAllMetadata();
}
