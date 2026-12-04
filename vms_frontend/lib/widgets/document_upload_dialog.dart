import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/enums.dart';
import '../models/vehicle_document.dart';
import '../services/api_service.dart';

class DocumentUploadDialog extends StatefulWidget {
  final int vehicleId;
  final String vehicleNumber;
  final VehicleDocument? initialDocument;

  const DocumentUploadDialog({
    super.key,
    required this.vehicleId,
    required this.vehicleNumber,
    this.initialDocument,
  });

  @override
  State<DocumentUploadDialog> createState() => _DocumentUploadDialogState();
}

class _DocumentUploadDialogState extends State<DocumentUploadDialog> {
  final _formKey = GlobalKey<FormState>();
  late DocumentType _docType;
  late TextEditingController _docNumberCtrl;
  late TextEditingController _titleCtrl;
  late TextEditingController _notesCtrl;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  Uint8List? _fileBytes;
  String? _fileName;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final d = widget.initialDocument;
    _docType = d?.documentType ?? DocumentType.REGISTRATION;
    _docNumberCtrl = TextEditingController(text: d?.documentNumber ?? '');
    _titleCtrl = TextEditingController(text: d?.title ?? '');
    _notesCtrl = TextEditingController(text: d?.notes ?? '');
    _issueDate = d?.issueDate;
    _expiryDate = d?.expiryDate;
    _fileName = d?.fileName;
  }

  @override
  void dispose() {
    _docNumberCtrl.dispose();
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'txt', 'doc', 'docx'],
    );
    if (file != null) {
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          _fileBytes = bytes;
          _fileName = file.name;
          _errorMessage = null;
        });
      }
    }
  }

  Future<void> _pickDate({required bool isIssue}) async {
    final initial = isIssue
        ? (_issueDate ?? DateTime.now())
        : (_expiryDate ?? DateTime.now().add(const Duration(days: 365)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isIssue) {
          _issueDate = picked;
        } else {
          _expiryDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_issueDate != null && _expiryDate != null && _expiryDate!.isBefore(_issueDate!)) {
      setState(() => _errorMessage = 'Expiry date cannot be earlier than issue date.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      if (widget.initialDocument != null) {
        await ApiService.instance.updateVehicleDocument(
          documentId: widget.initialDocument!.id,
          documentType: _docType,
          documentNumber: _docNumberCtrl.text,
          title: _titleCtrl.text,
          issueDate: _issueDate,
          expiryDate: _expiryDate,
          notes: _notesCtrl.text,
          fileBytes: _fileBytes,
          fileName: _fileName,
        );
      } else {
        await ApiService.instance.uploadVehicleDocument(
          vehicleId: widget.vehicleId,
          documentType: _docType,
          documentNumber: _docNumberCtrl.text,
          title: _titleCtrl.text,
          issueDate: _issueDate,
          expiryDate: _expiryDate,
          notes: _notesCtrl.text,
          fileBytes: _fileBytes,
          fileName: _fileName,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = e.toString().replaceAll('Exception:', '').trim();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.initialDocument != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.upload_file_rounded, color: theme.colorScheme.primary, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEditing ? 'Update Document' : 'Upload Vehicle Document',
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Vehicle: ${widget.vehicleNumber}',
                            style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
                    ),
                    child: Text(_errorMessage!, style: TextStyle(color: theme.colorScheme.error, fontSize: 13)),
                  ),

                DropdownButtonFormField<DocumentType>(
                  value: _docType,
                  decoration: const InputDecoration(
                    labelText: 'Document Type *',
                    prefixIcon: Icon(Icons.category_rounded),
                  ),
                  items: DocumentType.values
                      .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _docType = v);
                  },
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _docNumberCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Document / Policy No.',
                          hintText: 'e.g. INS-44210',
                          prefixIcon: Icon(Icons.numbers_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Custom Title',
                          hintText: 'e.g. Comprehensive Policy',
                          prefixIcon: Icon(Icons.title_rounded),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _pickDate(isIssue: true),
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Issue Date',
                            prefixIcon: const Icon(Icons.date_range_rounded),
                            suffixIcon: _issueDate != null
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 16),
                                    onPressed: () => setState(() => _issueDate = null),
                                  )
                                : null,
                          ),
                          child: Text(
                            _issueDate != null ? DateFormat('yyyy-MM-dd').format(_issueDate!) : 'Optional',
                            style: TextStyle(fontSize: 13, color: _issueDate != null ? null : Colors.grey),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: InkWell(
                        onTap: () => _pickDate(isIssue: false),
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Expiry Date',
                            prefixIcon: const Icon(Icons.event_available_rounded),
                            suffixIcon: _expiryDate != null
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 16),
                                    onPressed: () => setState(() => _expiryDate = null),
                                  )
                                : null,
                          ),
                          child: Text(
                            _expiryDate != null ? DateFormat('yyyy-MM-dd').format(_expiryDate!) : 'Select expiry',
                            style: TextStyle(fontSize: 13, color: _expiryDate != null ? null : Colors.grey),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // File attachment picker
                InkWell(
                  onTap: _pickFile,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: theme.colorScheme.primary.withOpacity(0.4),
                        width: 1.2,
                      ),
                      color: theme.colorScheme.primary.withOpacity(0.04),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.attach_file_rounded, color: theme.colorScheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _fileName != null && _fileName!.isNotEmpty
                                    ? _fileName!
                                    : 'Choose Document File (PDF, PNG, JPG, TXT)',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                _fileBytes != null
                                    ? '${(_fileBytes!.length / 1024).toStringAsFixed(1)} KB selected'
                                    : (isEditing ? 'Leave unchanged or pick a replacement file' : 'Max 10 MB'),
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _pickFile,
                          child: const Text('Browse'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Renewal instructions or compliance remarks',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 22),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _submit,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.cloud_upload_rounded, size: 18),
                      label: Text(isEditing ? 'Save Changes' : 'Upload Document'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
