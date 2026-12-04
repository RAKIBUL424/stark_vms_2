import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/driver.dart';
import '../models/enums.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../services/api_service.dart';
import '../utils/file_download.dart';
import 'document_upload_dialog.dart';
import 'maintenance_form_dialog.dart';

class VehicleDetailDialog extends StatefulWidget {
  final Vehicle vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onDataChanged;
  final int initialTab;

  const VehicleDetailDialog({
    super.key,
    required this.vehicle,
    required this.onEdit,
    required this.onDelete,
    this.onDataChanged,
    this.initialTab = 0,
  });

  @override
  State<VehicleDetailDialog> createState() => _VehicleDetailDialogState();
}

class _VehicleDetailDialogState extends State<VehicleDetailDialog> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Vehicle _vehicle;
  List<VehicleDocument> _documents = [];
  List<MaintenanceRecord> _maintenance = [];
  List<DriverSummary> _drivers = [];
  bool _loadingDocs = true;
  bool _loadingMaint = true;
  bool _updatingVehicle = false;

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
    _loadAllDetails();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllDetails() async {
    if (_vehicle.id == null) return;
    await Future.wait([
      _refreshVehicle(),
      _loadDocuments(),
      _loadMaintenance(),
      _loadDrivers(),
    ]);
  }

  Future<void> _refreshVehicle() async {
    if (_vehicle.id == null) return;
    try {
      final fresh = await ApiService.instance.getVehicleById(_vehicle.id!);
      if (mounted) setState(() => _vehicle = fresh);
    } catch (_) {}
  }

  Future<void> _loadDocuments() async {
    if (_vehicle.id == null) return;
    setState(() => _loadingDocs = true);
    try {
      final list = await ApiService.instance.getVehicleDocuments(_vehicle.id!);
      if (mounted) {
        setState(() {
          _documents = list;
          _loadingDocs = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingDocs = false);
    }
  }

  Future<void> _loadMaintenance() async {
    if (_vehicle.id == null) return;
    setState(() => _loadingMaint = true);
    try {
      final list = await ApiService.instance.getVehicleMaintenance(_vehicle.id!);
      if (mounted) {
        setState(() {
          _maintenance = list;
          _loadingMaint = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMaint = false);
    }
  }

  Future<void> _loadDrivers() async {
    try {
      final list = await ApiService.instance.getAllDriversList();
      if (mounted) setState(() => _drivers = list);
    } catch (_) {}
  }

  Future<void> _changeStatus(VehicleStatus newStatus) async {
    if (_vehicle.id == null || newStatus == _vehicle.status) return;
    setState(() => _updatingVehicle = true);
    try {
      final updated = await ApiService.instance.updateVehicleStatus(_vehicle.id!, newStatus);
      if (mounted) {
        setState(() {
          _vehicle = updated;
          _updatingVehicle = false;
        });
        _showSnack('Vehicle status updated to ${newStatus.label}');
        widget.onDataChanged?.call();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _updatingVehicle = false);
        _showSnack(e.toString(), isError: true);
      }
    }
  }

  Future<void> _assignDriver(int? driverId) async {
    if (_vehicle.id == null) return;
    setState(() => _updatingVehicle = true);
    try {
      final updated = await ApiService.instance.assignDriver(_vehicle.id!, driverId);
      if (mounted) {
        setState(() {
          _vehicle = updated;
          _updatingVehicle = false;
        });
        _showSnack(driverId == null ? 'Driver unassigned from vehicle' : 'Driver assigned successfully');
        widget.onDataChanged?.call();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _updatingVehicle = false);
        _showSnack(e.toString(), isError: true);
      }
    }
  }

  Future<void> _openDocumentDialog({VehicleDocument? doc}) async {
    if (_vehicle.id == null) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DocumentUploadDialog(
        vehicleId: _vehicle.id!,
        vehicleNumber: _vehicle.vehicleNumber,
        initialDocument: doc,
      ),
    );
    if (saved == true) {
      await _loadDocuments();
      await _refreshVehicle();
      widget.onDataChanged?.call();
      _showSnack(doc != null ? 'Document updated' : 'Document uploaded');
    }
  }

  Future<void> _downloadOrPreviewDoc(VehicleDocument doc) async {
    try {
      final res = await ApiService.instance.downloadDocumentBytes(doc.id);
      final downloaded = await saveOrDownloadFile(
        bytes: res.bytes,
        fileName: doc.fileName ?? 'document-${doc.id}',
        contentType: res.contentType,
      );
      if (!downloaded && mounted) {
        // Fallback inline preview dialog (useful on mobile/desktop)
        final isImage = res.contentType.startsWith('image/');
        final isText = res.contentType.startsWith('text/');
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(doc.fileName ?? doc.displayTitle),
            content: SizedBox(
              width: 420,
              child: isImage
                  ? Image.memory(res.bytes, fit: BoxFit.contain)
                  : isText
                      ? SingleChildScrollView(child: SelectableText(utf8.decode(res.bytes, allowMalformed: true)))
                      : Text('Downloaded ${res.bytes.length} bytes (${res.contentType}).'),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
            ],
          ),
        );
      }
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    }
  }

  Future<void> _deleteDocument(VehicleDocument doc) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Document'),
        content: Text('Delete "${doc.displayTitle}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await ApiService.instance.deleteDocument(doc.id);
        await _loadDocuments();
        await _refreshVehicle();
        widget.onDataChanged?.call();
        _showSnack('Document removed');
      } catch (e) {
        _showSnack(e.toString(), isError: true);
      }
    }
  }

  Future<void> _openMaintenanceDialog({MaintenanceRecord? record}) async {
    if (_vehicle.id == null) return;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MaintenanceFormDialog(
        vehicleId: _vehicle.id!,
        vehicleNumber: _vehicle.vehicleNumber,
        initialRecord: record,
      ),
    );
    if (saved == true) {
      await _loadMaintenance();
      await _refreshVehicle();
      widget.onDataChanged?.call();
      _showSnack(record != null ? 'Maintenance record updated' : 'Maintenance record logged');
    }
  }

  Future<void> _deleteMaintenance(MaintenanceRecord record) async {
    if (record.id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Maintenance Record'),
        content: Text('Delete ${record.maintenanceType.label} record from ${DateFormat('yyyy-MM-dd').format(record.maintenanceDate)}?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        await ApiService.instance.deleteMaintenance(record.id!);
        await _loadMaintenance();
        await _refreshVehicle();
        widget.onDataChanged?.call();
        _showSnack('Maintenance record deleted');
      } catch (e) {
        _showSnack(e.toString(), isError: true);
      }
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.green[800],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: _vehicle.vehicleNumber));
                                _showSnack('Plate number copied');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  _vehicle.vehicleNumber,
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: _vehicle.status.color.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(_vehicle.status.icon, size: 13, color: _vehicle.status.color),
                                  const SizedBox(width: 4),
                                  Text(
                                    _vehicle.status.label,
                                    style: TextStyle(
                                      color: _vehicle.status.color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_vehicle.make} ${_vehicle.model} (${_vehicle.vehicleYear})',
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  if (_updatingVehicle)
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            TabBar(
              controller: _tabController,
              tabs: [
                const Tab(icon: Icon(Icons.info_outline_rounded, size: 18), text: 'Overview & Driver'),
                Tab(
                  icon: const Icon(Icons.folder_copy_outlined, size: 18),
                  text: 'Documents (${_documents.length})',
                ),
                Tab(
                  icon: const Icon(Icons.build_outlined, size: 18),
                  text: 'Maintenance (${_maintenance.length})',
                ),
              ],
            ),
            const Divider(height: 1),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(context, isDark),
                  _buildDocumentsTab(context, isDark),
                  _buildMaintenanceTab(context, isDark),
                ],
              ),
            ),

            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onDelete();
                    },
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 18),
                    label: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onEdit();
                    },
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Edit Vehicle'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context, bool isDark) {
    final assignedDriverId = (_vehicle.driver != null && _drivers.any((d) => d.id == _vehicle.driver!.id))
        ? _vehicle.driver!.id
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status Switcher Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Vehicle Operational Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: VehicleStatus.values.map((s) {
                    final selected = _vehicle.status == s;
                    return ChoiceChip(
                      selected: selected,
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(s.icon, size: 15, color: selected ? Colors.white : s.color),
                          const SizedBox(width: 6),
                          Text(s.label),
                        ],
                      ),
                      selectedColor: s.color,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: _updatingVehicle ? null : (_) => _changeStatus(s),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Driver Assignment Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Driver Assignment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  value: assignedDriverId,
                  decoration: const InputDecoration(
                    labelText: 'Assigned Driver',
                    prefixIcon: Icon(Icons.badge_rounded),
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Unassigned', style: TextStyle(color: Colors.grey)),
                    ),
                    ..._drivers.map((d) => DropdownMenuItem<int?>(
                          value: d.id,
                          child: Text('${d.name} • ${d.licenseNumber} (${d.status.label})'),
                        )),
                  ],
                  onChanged: _updatingVehicle ? null : (val) => _assignDriver(val),
                ),
                if (_vehicle.driver != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.phone_rounded, size: 15, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(_vehicle.driver!.phone, style: const TextStyle(fontSize: 13)),
                      const SizedBox(width: 16),
                      const Icon(Icons.credit_card_rounded, size: 15, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(_vehicle.driver!.licenseNumber, style: const TextStyle(fontSize: 13, fontFamily: 'monospace')),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Specs Grid
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                _specRow('Manufacturer', _vehicle.make),
                const Divider(height: 18),
                _specRow('Model', _vehicle.model),
                const Divider(height: 18),
                _specRow('Manufacturing Year', '${_vehicle.vehicleYear}'),
                const Divider(height: 18),
                _specRow('Total Documents', '${_vehicle.documentCount} (${_vehicle.expiredDocumentCount} expired, ${_vehicle.expiringSoonDocumentCount} expiring soon)'),
                const Divider(height: 18),
                _specRow('Maintenance Spend', '\$${_vehicle.totalMaintenanceCost.toStringAsFixed(2)} across ${_vehicle.maintenanceCount} records'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _specRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildDocumentsTab(BuildContext context, bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Compliance & Registration Documents', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              ElevatedButton.icon(
                onPressed: () => _openDocumentDialog(),
                icon: const Icon(Icons.upload_file_rounded, size: 16),
                label: const Text('Upload Document'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingDocs
              ? const Center(child: CircularProgressIndicator())
              : _documents.isEmpty
                  ? const Center(
                      child: Text(
                        'No documents uploaded for this vehicle yet.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: _documents.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) {
                        final doc = _documents[i];
                        final expiryText = doc.expiryDate != null
                            ? DateFormat('yyyy-MM-dd').format(doc.expiryDate!)
                            : 'No expiry';
                        String statusDetail = doc.expiryStatus.label;
                        if (doc.daysUntilExpiry != null) {
                          if (doc.daysUntilExpiry! < 0) {
                            statusDetail = 'Expired ${-doc.daysUntilExpiry!}d ago';
                          } else if (doc.daysUntilExpiry! == 0) {
                            statusDetail = 'Expires today';
                          } else {
                            statusDetail = '${doc.expiryStatus.label} (${doc.daysUntilExpiry}d)';
                          }
                        }

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: doc.expiryStatus.color.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.description_rounded, color: doc.expiryStatus.color, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            doc.displayTitle,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: doc.expiryStatus.color.withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            statusDetail,
                                            style: TextStyle(
                                              color: doc.expiryStatus.color,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${doc.documentType.label}'
                                      '${doc.documentNumber != null ? " • #${doc.documentNumber}" : ""}'
                                      ' • Exp: $expiryText',
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                    if (doc.fileName != null)
                                      Text(
                                        'File: ${doc.fileName}',
                                        style: const TextStyle(fontSize: 11, color: Colors.blueGrey),
                                      ),
                                  ],
                                ),
                              ),
                              if (doc.hasFile)
                                IconButton(
                                  icon: const Icon(Icons.download_rounded, size: 18),
                                  tooltip: 'Download File',
                                  onPressed: () => _downloadOrPreviewDoc(doc),
                                ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                tooltip: 'Edit Document',
                                onPressed: () => _openDocumentDialog(doc: doc),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                                tooltip: 'Delete Document',
                                onPressed: () => _deleteDocument(doc),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildMaintenanceTab(BuildContext context, bool isDark) {
    final totalCost = _maintenance.fold<double>(0.0, (sum, r) => sum + r.cost);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Service History • Total: \$${totalCost.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              ElevatedButton.icon(
                onPressed: () => _openMaintenanceDialog(),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Log Maintenance'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingMaint
              ? const Center(child: CircularProgressIndicator())
              : _maintenance.isEmpty
                  ? const Center(
                      child: Text(
                        'No maintenance records logged for this vehicle yet.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: _maintenance.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) {
                        final m = _maintenance[i];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFD97706).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.build_circle_outlined, color: Color(0xFFD97706), size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          m.maintenanceType.label,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                        Text(
                                          '\$${m.cost.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Color(0xFF059669),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${DateFormat('yyyy-MM-dd').format(m.maintenanceDate)} • ${m.workshopVendor}'
                                      '${m.odometerReading != null ? " • ${m.odometerReading} km" : ""}',
                                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                    if (m.notes != null && m.notes!.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(m.notes!, style: const TextStyle(fontSize: 12)),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                tooltip: 'Edit Record',
                                onPressed: () => _openMaintenanceDialog(record: m),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                                tooltip: 'Delete Record',
                                onPressed: () => _deleteMaintenance(m),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
