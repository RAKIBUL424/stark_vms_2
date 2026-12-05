import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/enums.dart';
import '../models/maintenance_record.dart';
import '../models/page_response.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../utils/file_download.dart';
import '../widgets/document_upload_dialog.dart';
import '../widgets/driver_form_dialog.dart';
import '../widgets/maintenance_form_dialog.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/server_config_dialog.dart';
import '../widgets/stat_card.dart';
import '../widgets/vehicle_card.dart';
import '../widgets/vehicle_data_table.dart';
import '../widgets/vehicle_detail_dialog.dart';
import '../widgets/vehicle_filter_bar.dart';
import '../widgets/vehicle_form_dialog.dart';
import '../widgets/web_sidebar.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isDarkMode;

  const DashboardScreen({
    super.key,
    required this.onToggleTheme,
    required this.isDarkMode,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentTabIndex = 0;
  String? _username;
  bool _isBackendOnline = false;

  // Overview / Summary
  DashboardSummary _summary = DashboardSummary();
  bool _loadingSummary = true;

  // Fleet Inventory (Server-side Pagination, Search, Filter, Sort)
  PageResponse<Vehicle> _vehiclePage = PageResponse(
    content: [],
    page: 0,
    size: 10,
    totalElements: 0,
    totalPages: 0,
    first: true,
    last: true,
  );
  List<String> _distinctMakes = [];
  bool _loadingVehicles = true;
  String? _vehicleError;
  String _vehicleSearch = '';
  VehicleStatus? _selectedStatus;
  String? _selectedMake;
  String _sortOption = 'id:desc';
  int _vehiclePageIdx = 0;
  int _vehiclePageSize = 10;
  bool _isGridView = false;
  Timer? _searchDebounce;

  // Drivers Tab
  PageResponse<Driver> _driverPage = PageResponse(
    content: [],
    page: 0,
    size: 10,
    totalElements: 0,
    totalPages: 0,
    first: true,
    last: true,
  );
  bool _loadingDrivers = false;
  String _driverSearch = '';
  DriverStatus? _driverStatusFilter;
  int _driverPageIdx = 0;
  Timer? _driverDebounce;

  // Documents Tab
  List<VehicleDocument> _allDocuments = [];
  bool _loadingDocuments = false;
  ExpiryStatus? _docExpiryFilter;
  DocumentType? _docTypeFilter;
  String _docSearch = '';
  Timer? _docDebounce;

  // Maintenance Tab
  PageResponse<MaintenanceRecord> _maintenancePage = PageResponse(
    content: [],
    page: 0,
    size: 10,
    totalElements: 0,
    totalPages: 0,
    first: true,
    last: true,
  );
  bool _loadingMaintenance = false;
  MaintenanceType? _maintTypeFilter;
  String _maintSearch = '';
  int _maintPageIdx = 0;
  Timer? _maintDebounce;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _driverDebounce?.cancel();
    _docDebounce?.cancel();
    _maintDebounce?.cancel();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final user = await StorageService.getUsername();
    if (mounted) setState(() => _username = user ?? 'Operator');
    await _checkServerHealth();
    await Future.wait([
      _fetchSummary(),
      _fetchVehicles(),
      _fetchDrivers(),
      _fetchDocuments(),
      _fetchMaintenance(),
    ]);
  }

  Future<void> _refreshAll() async {
    await _checkServerHealth();
    await Future.wait([
      _fetchSummary(),
      _fetchVehicles(),
      _fetchDrivers(),
      _fetchDocuments(),
      _fetchMaintenance(),
    ]);
  }

  Future<void> _checkServerHealth() async {
    final ok = await ApiService.instance.checkHealth();
    if (mounted) setState(() => _isBackendOnline = ok);
  }

  Future<void> _fetchSummary() async {
    setState(() => _loadingSummary = true);
    try {
      final summary = await ApiService.instance.getDashboardSummary();
      if (mounted) {
        setState(() {
          _summary = summary;
          _distinctMakes = summary.distinctMakes;
          _loadingSummary = false;
          _isBackendOnline = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingSummary = false);
    }
  }

  Future<void> _fetchVehicles() async {
    setState(() {
      _loadingVehicles = true;
      _vehicleError = null;
    });
    final sortParts = _sortOption.split(':');
    final sortBy = sortParts[0];
    final sortDir = sortParts.length > 1 ? sortParts[1] : 'desc';

    try {
      final pageRes = await ApiService.instance.getVehicles(
        search: _vehicleSearch,
        status: _selectedStatus,
        make: _selectedMake,
        page: _vehiclePageIdx,
        size: _vehiclePageSize,
        sortBy: sortBy,
        sortDir: sortDir,
      );
      if (mounted) {
        setState(() {
          _vehiclePage = pageRes;
          _loadingVehicles = false;
          _isBackendOnline = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _vehicleError = e.toString().replaceAll('Exception:', '').trim();
          _loadingVehicles = false;
          _isBackendOnline = false;
        });
      }
    }
  }

  Future<void> _fetchDrivers() async {
    setState(() => _loadingDrivers = true);
    try {
      final res = await ApiService.instance.getDrivers(
        search: _driverSearch,
        status: _driverStatusFilter,
        page: _driverPageIdx,
        size: 10,
      );
      if (mounted) {
        setState(() {
          _driverPage = res;
          _loadingDrivers = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingDrivers = false);
    }
  }

  Future<void> _fetchDocuments() async {
    setState(() => _loadingDocuments = true);
    try {
      final list = await ApiService.instance.getAllDocuments(
        expiryStatus: _docExpiryFilter,
        documentType: _docTypeFilter,
        search: _docSearch,
      );
      if (mounted) {
        setState(() {
          _allDocuments = list;
          _loadingDocuments = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingDocuments = false);
    }
  }

  Future<void> _fetchMaintenance() async {
    setState(() => _loadingMaintenance = true);
    try {
      final res = await ApiService.instance.getAllMaintenance(
        type: _maintTypeFilter,
        search: _maintSearch,
        page: _maintPageIdx,
        size: 10,
      );
      if (mounted) {
        setState(() {
          _maintenancePage = res;
          _loadingMaintenance = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMaintenance = false);
    }
  }

  // ==================== ACTIONS ====================

  Future<void> _handleSaveVehicle(Vehicle vehicle) async {
    if (vehicle.id != null) {
      await ApiService.instance.updateVehicle(vehicle.id!, vehicle);
      _showSnack('Vehicle "${vehicle.vehicleNumber}" updated successfully.');
    } else {
      await ApiService.instance.createVehicle(vehicle);
      _showSnack('Vehicle "${vehicle.vehicleNumber}" added to fleet.');
    }
    await _refreshAll();
  }

  Future<void> _confirmDeleteVehicle(Vehicle vehicle) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 8),
            Text('Confirm Deletion'),
          ],
        ),
        content: Text(
          'Remove vehicle "${vehicle.vehicleNumber}" (${vehicle.make} ${vehicle.model}) and all its documents & maintenance records?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Vehicle'),
          ),
        ],
      ),
    );

    if (confirmed == true && vehicle.id != null) {
      try {
        await ApiService.instance.deleteVehicle(vehicle.id!);
        _showSnack('Vehicle "${vehicle.vehicleNumber}" was deleted.');
        await _refreshAll();
      } catch (e) {
        _showSnack(e.toString(), isError: true);
      }
    }
  }

  void _openVehicleForm({Vehicle? vehicle}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => VehicleFormDialog(
        initialVehicle: vehicle,
        onSave: _handleSaveVehicle,
      ),
    );
  }

  void _openVehicleDetail(Vehicle vehicle, {int initialTab = 0}) {
    showDialog(
      context: context,
      builder: (ctx) => VehicleDetailDialog(
        vehicle: vehicle,
        initialTab: initialTab,
        onEdit: () => _openVehicleForm(vehicle: vehicle),
        onDelete: () => _confirmDeleteVehicle(vehicle),
        onDataChanged: _refreshAll,
      ),
    );
  }

  void _openDriverForm({Driver? driver}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => DriverFormDialog(
        initialDriver: driver,
        onSave: (d) async {
          if (d.id != null) {
            await ApiService.instance.updateDriver(d.id!, d);
            _showSnack('Driver "${d.name}" updated.');
          } else {
            await ApiService.instance.createDriver(d);
            _showSnack('Driver "${d.name}" created.');
          }
          await _refreshAll();
        },
      ),
    );
  }

  Future<void> _confirmDeleteDriver(Driver driver) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Driver'),
        content: Text(
          'Delete driver "${driver.name}" (${driver.licenseNumber})? Any assigned vehicles will be unassigned.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Driver'),
          ),
        ],
      ),
    );
    if (confirmed == true && driver.id != null) {
      try {
        await ApiService.instance.deleteDriver(driver.id!);
        _showSnack('Driver "${driver.name}" deleted.');
        await _refreshAll();
      } catch (e) {
        _showSnack(e.toString(), isError: true);
      }
    }
  }

  Future<Vehicle?> _pickVehicleDialog(String title) async {
    List<Vehicle> options = _vehiclePage.content;
    if (options.isEmpty) {
      final page = await ApiService.instance.getVehicles(size: 50);
      options = page.content;
    }
    if (!mounted || options.isEmpty) {
      _showSnack('Please add a vehicle first.', isError: true);
      return null;
    }
    return showDialog<Vehicle>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: options
            .map((v) => SimpleDialogOption(
                  onPressed: () => Navigator.of(ctx).pop(v),
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.directions_car_rounded),
                    title: Text(v.vehicleNumber, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${v.make} ${v.model} (${v.vehicleYear})'),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Future<void> _downloadDoc(VehicleDocument doc) async {
    try {
      final res = await ApiService.instance.downloadDocumentBytes(doc.id);
      final downloaded = await saveOrDownloadFile(
        bytes: res.bytes,
        fileName: doc.fileName ?? 'document-${doc.id}',
        contentType: res.contentType,
      );
      if (!downloaded && mounted) {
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

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to end your Stark VMS web session?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ApiService.instance.logout();
              if (mounted) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => LoginScreen(
                      onToggleTheme: widget.onToggleTheme,
                      isDarkMode: widget.isDarkMode,
                    ),
                  ),
                );
              }
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg.replaceAll('Exception:', '').trim()),
        backgroundColor: isError ? Colors.redAccent : Colors.green[800],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final docAlerts = _summary.expiredDocuments + _summary.expiringSoonDocuments;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;

        final sidebar = WebSidebar(
          selectedIndex: _currentTabIndex,
          onSelectIndex: (idx) {
            setState(() => _currentTabIndex = idx);
            if (!isDesktop) Navigator.of(context).pop();
          },
          username: _username ?? 'Admin',
          onLogout: _confirmLogout,
          onToggleTheme: widget.onToggleTheme,
          isDarkMode: widget.isDarkMode,
          isBackendOnline: _isBackendOnline,
          docAlertCount: docAlerts,
          showHeaderDivider: !isDesktop,
        );

        return Scaffold(
          drawer: isDesktop ? null : Drawer(child: sidebar),
          body: Stack(
            children: [
              Row(
                children: [
                  if (isDesktop) sidebar,
                  Expanded(
                    child: Column(
                      children: [
                        _buildTopWebHeader(context, isDesktop, isDark),
                        if (isDesktop)
                          const SizedBox(height: webDashboardHeaderDividerHeight)
                        else
                          Divider(
                            height: webDashboardHeaderDividerHeight,
                            thickness: 1,
                            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                          ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _refreshAll,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(24),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 1320),
                                child: _buildCurrentTabContent(context, isDark),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isDesktop)
                Positioned(
                  top: webDashboardHeaderHeight,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Divider(
                      height: webDashboardHeaderDividerHeight,
                      thickness: 1,
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopWebHeader(BuildContext context, bool isDesktop, bool isDark) {
    final tabTitles = [
      'Fleet Overview & Summary',
      'Fleet Inventory Management',
      'Driver Management',
      'Documents & Expiry Tracking',
      'Maintenance Management',
      'Fleet Analytics',
      'System & API Diagnostics',
    ];

    return Container(
      height: webDashboardHeaderHeight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: Alignment.center,
      color: Theme.of(context).cardTheme.color,
      child: Row(
        children: [
          if (!isDesktop) ...[
            Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu_rounded),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'Stark Fleet',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Text('  /  ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    Flexible(
                      child: Text(
                        tabTitles[_currentTabIndex],
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  tabTitles[_currentTabIndex],
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Sync All Data',
            onPressed: _refreshAll,
          ),
          const SizedBox(width: 8),
          if (_currentTabIndex == 2)
            ElevatedButton.icon(
              onPressed: () => _openDriverForm(),
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: const Text('Add Driver'),
            )
          else if (_currentTabIndex == 3)
            ElevatedButton.icon(
              onPressed: () async {
                final v = await _pickVehicleDialog('Select Vehicle for Document');
                if (v == null || v.id == null || !context.mounted) return;
                final ok = await showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => DocumentUploadDialog(vehicleId: v.id!, vehicleNumber: v.vehicleNumber),
                );
                if (ok == true) _refreshAll();
              },
              icon: const Icon(Icons.upload_file_rounded, size: 18),
              label: const Text('Upload Document'),
            )
          else if (_currentTabIndex == 4)
            ElevatedButton.icon(
              onPressed: () async {
                final v = await _pickVehicleDialog('Select Vehicle for Maintenance');
                if (v == null || v.id == null || !context.mounted) return;
                final ok = await showDialog<bool>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => MaintenanceFormDialog(vehicleId: v.id!, vehicleNumber: v.vehicleNumber),
                );
                if (ok == true) _refreshAll();
              },
              icon: const Icon(Icons.build_rounded, size: 18),
              label: const Text('Log Maintenance'),
            )
          else
            ElevatedButton.icon(
              onPressed: () => _openVehicleForm(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Vehicle'),
            ),
        ],
      ),
    );
  }

  Widget _buildCurrentTabContent(BuildContext context, bool isDark) {
    switch (_currentTabIndex) {
      case 0:
        return _buildOverviewTab(context, isDark);
      case 1:
        return _buildInventoryTab(context, isDark);
      case 2:
        return _buildDriversTab(context, isDark);
      case 3:
        return _buildDocumentsTab(context, isDark);
      case 4:
        return _buildMaintenanceTab(context, isDark);
      case 5:
        return _buildAnalyticsTab(context, isDark);
      case 6:
        return _buildServerTab(context, isDark);
      default:
        return _buildOverviewTab(context, isDark);
    }
  }

  // ==================== TAB 0: OVERVIEW ====================

  Widget _buildOverviewTab(BuildContext context, bool isDark) {
    final recentVehicles = _vehiclePage.content.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryKpiGrid(),
        const SizedBox(height: 24),

        // Alerts & Recent Maintenance split panel
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 860;
            final expiryPanel = _buildCardPanel(
              isDark: isDark,
              title: 'Document Expiry Alerts',
              actionLabel: 'All Docs →',
              onAction: () => setState(() => _currentTabIndex = 3),
              child: _loadingSummary
                  ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
                  : _summary.upcomingExpiringDocuments.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('All fleet documents are up to date.', style: TextStyle(color: Colors.grey)),
                        )
                      : Column(
                          children: _summary.upcomingExpiringDocuments.take(5).map((doc) {
                            final expStr = doc.expiryDate != null
                                ? DateFormat('yyyy-MM-dd').format(doc.expiryDate!)
                                : 'N/A';
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: doc.expiryStatus.color.withOpacity(0.12),
                                child: Icon(Icons.warning_amber_rounded, size: 17, color: doc.expiryStatus.color),
                              ),
                              title: Text(
                                '${doc.vehicleNumber} • ${doc.displayTitle}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              subtitle: Text('Expires: $expStr', style: const TextStyle(fontSize: 11)),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: doc.expiryStatus.color.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  doc.expiryStatus.label,
                                  style: TextStyle(
                                    color: doc.expiryStatus.color,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
            );

            final maintPanel = _buildCardPanel(
              isDark: isDark,
              title: 'Recent Maintenance Activity',
              actionLabel: 'All Logs →',
              onAction: () => setState(() => _currentTabIndex = 4),
              child: _loadingSummary
                  ? const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
                  : _summary.recentMaintenance.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('No maintenance records logged yet.', style: TextStyle(color: Colors.grey)),
                        )
                      : Column(
                          children: _summary.recentMaintenance.map((m) {
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: const Color(0xFFD97706).withOpacity(0.12),
                                child: const Icon(Icons.build_rounded, size: 16, color: Color(0xFFD97706)),
                              ),
                              title: Text(
                                '${m.vehicleNumber} • ${m.maintenanceType.label}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              subtitle: Text(
                                '${DateFormat('yyyy-MM-dd').format(m.maintenanceDate)} • ${m.workshopVendor}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: Text(
                                '\$${m.cost.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF059669)),
                              ),
                            );
                          }).toList(),
                        ),
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: expiryPanel),
                  const SizedBox(width: 16),
                  Expanded(child: maintPanel),
                ],
              );
            }
            return Column(
              children: [
                expiryPanel,
                const SizedBox(height: 16),
                maintPanel,
              ],
            );
          },
        ),

        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Fleet Vehicles Snapshot', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            TextButton(
              onPressed: () => setState(() => _currentTabIndex = 1),
              child: const Text('Open Full Inventory →'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_loadingVehicles)
          const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
        else if (recentVehicles.isEmpty)
          _buildEmptyBox(context, isDark, 'No vehicles registered yet', 'Add a vehicle to get started')
        else
          VehicleDataTable(
            vehicles: recentVehicles,
            onEdit: (v) => _openVehicleForm(vehicle: v),
            onDelete: _confirmDeleteVehicle,
            onView: (v) => _openVehicleDetail(v),
          ),
      ],
    );
  }

  Widget _buildSummaryKpiGrid() {
    final cards = [
      StatCard(
        title: 'Total Vehicles',
        value: '${_summary.totalVehicles}',
        icon: Icons.directions_car_rounded,
        color: const Color(0xFF2563EB),
        subtitle: '${_summary.assignedVehicles} assigned • ${_summary.unassignedVehicles} unassigned',
      ),
      StatCard(
        title: 'Active Fleet',
        value: '${_summary.activeVehicles}',
        icon: Icons.check_circle_rounded,
        color: const Color(0xFF059669),
        subtitle: '${_summary.inactiveVehicles} inactive vehicles',
      ),
      StatCard(
        title: 'Under Maintenance',
        value: '${_summary.maintenanceVehicles}',
        icon: Icons.build_circle_rounded,
        color: const Color(0xFFD97706),
        subtitle: '${_summary.totalMaintenanceRecords} total service logs',
      ),
      StatCard(
        title: 'Document Expiry',
        value: '${_summary.expiredDocuments + _summary.expiringSoonDocuments}',
        icon: Icons.folder_off_rounded,
        color: const Color(0xFFE11D48),
        subtitle: '${_summary.expiredDocuments} expired • ${_summary.expiringSoonDocuments} soon',
      ),
      StatCard(
        title: 'Maintenance Spend',
        value: '\$${_summary.totalMaintenanceCost.toStringAsFixed(0)}',
        icon: Icons.attach_money_rounded,
        color: const Color(0xFF0D9488),
        subtitle: 'This month: \$${_summary.monthlyMaintenanceCost.toStringAsFixed(0)}',
      ),
      StatCard(
        title: 'Fleet Drivers',
        value: '${_summary.activeDrivers}/${_summary.totalDrivers}',
        icon: Icons.badge_rounded,
        color: const Color(0xFF7C3AED),
        subtitle: 'Active / Total drivers',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        int cols = 1;
        if (constraints.maxWidth > 1050) {
          cols = 3;
        } else if (constraints.maxWidth > 620) {
          cols = 2;
        }
        final cardWidth = (constraints.maxWidth - (12 * (cols - 1))) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: cards.map((c) => SizedBox(width: cardWidth, child: c)).toList(),
        );
      },
    );
  }

  // ==================== TAB 1: FLEET INVENTORY ====================

  Widget _buildInventoryTab(BuildContext context, bool isDark) {
    final list = _vehiclePage.content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VehicleFilterBar(
          searchQuery: _vehicleSearch,
          onSearchChanged: (q) {
            setState(() {
              _vehicleSearch = q;
              _vehiclePageIdx = 0;
            });
            _searchDebounce?.cancel();
            _searchDebounce = Timer(const Duration(milliseconds: 300), _fetchVehicles);
          },
          selectedStatus: _selectedStatus,
          onStatusChanged: (s) {
            setState(() {
              _selectedStatus = s;
              _vehiclePageIdx = 0;
            });
            _fetchVehicles();
          },
          selectedMake: _selectedMake,
          makes: _distinctMakes,
          onMakeChanged: (m) {
            setState(() {
              _selectedMake = m;
              _vehiclePageIdx = 0;
            });
            _fetchVehicles();
          },
          sortOption: _sortOption,
          onSortChanged: (s) {
            setState(() {
              _sortOption = s;
              _vehiclePageIdx = 0;
            });
            _fetchVehicles();
          },
          isGridView: _isGridView,
          onToggleView: (grid) => setState(() => _isGridView = grid),
        ),

        const SizedBox(height: 14),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Showing ${list.length} of ${_vehiclePage.totalElements} vehicles (Server-side filtered & paginated)',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            if (_vehicleSearch.isNotEmpty || _selectedMake != null || _selectedStatus != null)
              TextButton(
                onPressed: () {
                  setState(() {
                    _vehicleSearch = '';
                    _selectedMake = null;
                    _selectedStatus = null;
                    _vehiclePageIdx = 0;
                  });
                  _fetchVehicles();
                },
                child: const Text('Clear Filters'),
              ),
          ],
        ),

        const SizedBox(height: 12),

        if (_loadingVehicles)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (_vehicleError != null)
          _buildErrorBox(context, isDark)
        else if (list.isEmpty)
          _buildEmptyBox(context, isDark, 'No matching vehicles found', 'Try adjusting your search or filter criteria')
        else if (!_isGridView)
          VehicleDataTable(
            vehicles: list,
            onEdit: (v) => _openVehicleForm(vehicle: v),
            onDelete: _confirmDeleteVehicle,
            onView: (v) => _openVehicleDetail(v),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              int cols = 1;
              if (constraints.maxWidth > 1050) {
                cols = 3;
              } else if (constraints.maxWidth > 650) {
                cols = 2;
              }
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  mainAxisExtent: 235,
                ),
                itemCount: list.length,
                itemBuilder: (ctx, i) {
                  final v = list[i];
                  return VehicleCard(
                    vehicle: v,
                    onTap: () => _openVehicleDetail(v),
                    onEdit: () => _openVehicleForm(vehicle: v),
                    onDelete: () => _confirmDeleteVehicle(v),
                  );
                },
              );
            },
          ),

        const SizedBox(height: 16),

        PaginationBar(
          page: _vehiclePage.page,
          size: _vehiclePage.size,
          totalElements: _vehiclePage.totalElements,
          totalPages: _vehiclePage.totalPages,
          first: _vehiclePage.first,
          last: _vehiclePage.last,
          onPageChanged: (newPage) {
            setState(() => _vehiclePageIdx = newPage);
            _fetchVehicles();
          },
          onSizeChanged: (newSize) {
            setState(() {
              _vehiclePageSize = newSize;
              _vehiclePageIdx = 0;
            });
            _fetchVehicles();
          },
        ),
      ],
    );
  }

  // ==================== TAB 2: DRIVERS ====================

  Widget _buildDriversTab(BuildContext context, bool isDark) {
    final drivers = _driverPage.content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 230, maxWidth: 360),
                child: TextField(
                  onChanged: (q) {
                    setState(() {
                      _driverSearch = q;
                      _driverPageIdx = 0;
                    });
                    _driverDebounce?.cancel();
                    _driverDebounce = Timer(const Duration(milliseconds: 300), _fetchDrivers);
                  },
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Search driver name, license, phone...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<DriverStatus?>(
                  value: _driverStatusFilter,
                  hint: const Text('All Statuses', style: TextStyle(fontSize: 13)),
                  items: [
                    const DropdownMenuItem<DriverStatus?>(
                      value: null,
                      child: Text('All Statuses', style: TextStyle(fontSize: 13)),
                    ),
                    ...DriverStatus.values.map((s) => DropdownMenuItem<DriverStatus?>(
                          value: s,
                          child: Text(s.label, style: const TextStyle(fontSize: 13)),
                        )),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _driverStatusFilter = val;
                      _driverPageIdx = 0;
                    });
                    _fetchDrivers();
                  },
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (_loadingDrivers)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (drivers.isEmpty)
          _buildEmptyBox(context, isDark, 'No drivers found', 'Add drivers to assign them to vehicles')
        else
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 960),
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    ),
                    dataRowMaxHeight: 72,
                    columns: const [
                      DataColumn(label: Text('DRIVER', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('LICENSE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('CONTACT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('STATUS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('ASSIGNED VEHICLES', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('ACTIONS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    ],
                    rows: drivers.map((d) {
                      final expStr = d.licenseExpiryDate != null
                          ? DateFormat('yyyy-MM-dd').format(d.licenseExpiryDate!)
                          : 'N/A';
                      return DataRow(
                        cells: [
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(d.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                if (d.address != null)
                                  Text(d.address!, style: const TextStyle(fontSize: 11, color: Colors.grey), overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(d.licenseNumber, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12)),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Exp: $expStr', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                    if (d.licenseExpired)
                                      const Padding(
                                        padding: EdgeInsets.only(left: 4),
                                        child: Text('(EXPIRED)', style: TextStyle(fontSize: 10, color: Color(0xFFE11D48), fontWeight: FontWeight.bold)),
                                      )
                                    else if (d.licenseExpiringSoon)
                                      const Padding(
                                        padding: EdgeInsets.only(left: 4),
                                        child: Text('(SOON)', style: TextStyle(fontSize: 10, color: Color(0xFFD97706), fontWeight: FontWeight.bold)),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(d.phone, style: const TextStyle(fontSize: 12)),
                                if (d.email != null) Text(d.email!, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              ],
                            ),
                          ),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: d.status.color.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                d.status.label,
                                style: TextStyle(color: d.status.color, fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                            ),
                          ),
                          DataCell(
                            d.assignedVehicles.isEmpty
                                ? const Text('None', style: TextStyle(fontSize: 12, color: Colors.grey))
                                : Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: d.assignedVehicles
                                        .map((v) => Chip(
                                              label: Text(v.vehicleNumber, style: const TextStyle(fontSize: 11)),
                                              visualDensity: VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                            ))
                                        .toList(),
                                  ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  onPressed: () => _openDriverForm(driver: d),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                                  onPressed: () => _confirmDeleteDriver(d),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),

        const SizedBox(height: 16),

        PaginationBar(
          page: _driverPage.page,
          size: _driverPage.size,
          totalElements: _driverPage.totalElements,
          totalPages: _driverPage.totalPages,
          first: _driverPage.first,
          last: _driverPage.last,
          onPageChanged: (p) {
            setState(() => _driverPageIdx = p);
            _fetchDrivers();
          },
        ),
      ],
    );
  }

  // ==================== TAB 3: DOCUMENTS & EXPIRY ====================

  Widget _buildDocumentsTab(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 320),
                child: TextField(
                  onChanged: (q) {
                    setState(() => _docSearch = q);
                    _docDebounce?.cancel();
                    _docDebounce = Timer(const Duration(milliseconds: 300), _fetchDocuments);
                  },
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Search vehicle no, doc no, title...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                ),
              ),
              Wrap(
                spacing: 10,
                children: [
                  DropdownButtonHideUnderline(
                    child: DropdownButton<ExpiryStatus?>(
                      value: _docExpiryFilter,
                      hint: const Text('All Expiry States', style: TextStyle(fontSize: 13)),
                      items: [
                        const DropdownMenuItem<ExpiryStatus?>(
                          value: null,
                          child: Text('All Expiry States', style: TextStyle(fontSize: 13)),
                        ),
                        ...ExpiryStatus.values.map((s) => DropdownMenuItem<ExpiryStatus?>(
                              value: s,
                              child: Text(s.label, style: TextStyle(fontSize: 13, color: s.color, fontWeight: FontWeight.w600)),
                            )),
                      ],
                      onChanged: (v) {
                        setState(() => _docExpiryFilter = v);
                        _fetchDocuments();
                      },
                    ),
                  ),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<DocumentType?>(
                      value: _docTypeFilter,
                      hint: const Text('All Doc Types', style: TextStyle(fontSize: 13)),
                      items: [
                        const DropdownMenuItem<DocumentType?>(
                          value: null,
                          child: Text('All Doc Types', style: TextStyle(fontSize: 13)),
                        ),
                        ...DocumentType.values.map((t) => DropdownMenuItem<DocumentType?>(
                              value: t,
                              child: Text(t.label, style: const TextStyle(fontSize: 13)),
                            )),
                      ],
                      onChanged: (v) {
                        setState(() => _docTypeFilter = v);
                        _fetchDocuments();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (_loadingDocuments)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (_allDocuments.isEmpty)
          _buildEmptyBox(context, isDark, 'No documents match your filter', 'Upload registration, insurance, tax token, or fitness docs')
        else
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 960),
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    ),
                    dataRowMaxHeight: 68,
                    columns: const [
                      DataColumn(label: Text('VEHICLE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('DOCUMENT', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('TYPE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('EXPIRY DATE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('EXPIRY STATUS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('ACTIONS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    ],
                    rows: _allDocuments.map((doc) {
                      final expStr = doc.expiryDate != null
                          ? DateFormat('yyyy-MM-dd').format(doc.expiryDate!)
                          : 'No expiry';
                      String daysText = doc.expiryStatus.label;
                      if (doc.daysUntilExpiry != null) {
                        if (doc.daysUntilExpiry! < 0) {
                          daysText = 'Expired ${-doc.daysUntilExpiry!}d ago';
                        } else {
                          daysText = '${doc.expiryStatus.label} (${doc.daysUntilExpiry}d)';
                        }
                      }

                      return DataRow(
                        cells: [
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(doc.vehicleNumber, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12)),
                                Text('${doc.vehicleMake} ${doc.vehicleModel}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              ],
                            ),
                          ),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(doc.displayTitle, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                Text(
                                  '${doc.documentNumber != null ? "#${doc.documentNumber} • " : ""}${doc.fileName ?? "No attachment"}',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                          DataCell(Text(doc.documentType.label, style: const TextStyle(fontSize: 12))),
                          DataCell(Text(expStr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500))),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: doc.expiryStatus.color.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                daysText,
                                style: TextStyle(color: doc.expiryStatus.color, fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (doc.hasFile)
                                  IconButton(
                                    icon: const Icon(Icons.download_rounded, size: 18),
                                    tooltip: 'Download',
                                    onPressed: () => _downloadDoc(doc),
                                  ),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  tooltip: 'Edit',
                                  onPressed: () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (_) => DocumentUploadDialog(
                                        vehicleId: doc.vehicleId,
                                        vehicleNumber: doc.vehicleNumber,
                                        initialDocument: doc,
                                      ),
                                    );
                                    if (ok == true) _refreshAll();
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                                  tooltip: 'Delete',
                                  onPressed: () async {
                                    await ApiService.instance.deleteDocument(doc.id);
                                    _showSnack('Document deleted.');
                                    _refreshAll();
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ==================== TAB 4: MAINTENANCE ====================

  Widget _buildMaintenanceTab(BuildContext context, bool isDark) {
    final records = _maintenancePage.content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
                child: TextField(
                  onChanged: (q) {
                    setState(() {
                      _maintSearch = q;
                      _maintPageIdx = 0;
                    });
                    _maintDebounce?.cancel();
                    _maintDebounce = Timer(const Duration(milliseconds: 300), _fetchMaintenance);
                  },
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Search vehicle no, workshop, notes...',
                    prefixIcon: Icon(Icons.search_rounded, size: 20),
                  ),
                ),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<MaintenanceType?>(
                  value: _maintTypeFilter,
                  hint: const Text('All Service Types', style: TextStyle(fontSize: 13)),
                  items: [
                    const DropdownMenuItem<MaintenanceType?>(
                      value: null,
                      child: Text('All Service Types', style: TextStyle(fontSize: 13)),
                    ),
                    ...MaintenanceType.values.map((t) => DropdownMenuItem<MaintenanceType?>(
                          value: t,
                          child: Text(t.label, style: const TextStyle(fontSize: 13)),
                        )),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _maintTypeFilter = v;
                      _maintPageIdx = 0;
                    });
                    _fetchMaintenance();
                  },
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        if (_loadingMaintenance)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (records.isEmpty)
          _buildEmptyBox(context, isDark, 'No maintenance logs found', 'Log maintenance services for fleet vehicles')
        else
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 960),
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                      isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    ),
                    dataRowMaxHeight: 68,
                    columns: const [
                      DataColumn(label: Text('DATE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('VEHICLE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('SERVICE TYPE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('WORKSHOP / VENDOR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('COST', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('NOTES', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                      DataColumn(label: Text('ACTIONS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                    ],
                    rows: records.map((m) {
                      return DataRow(
                        cells: [
                          DataCell(Text(DateFormat('yyyy-MM-dd').format(m.maintenanceDate), style: const TextStyle(fontSize: 12))),
                          DataCell(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(m.vehicleNumber, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 12)),
                                Text('${m.vehicleMake} ${m.vehicleModel}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              ],
                            ),
                          ),
                          DataCell(Text(m.maintenanceType.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12))),
                          DataCell(Text(m.workshopVendor, style: const TextStyle(fontSize: 12))),
                          DataCell(Text('\$${m.cost.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF059669)))),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 220),
                              child: Text(m.notes ?? '—', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ),
                          ),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  onPressed: () async {
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      barrierDismissible: false,
                                      builder: (_) => MaintenanceFormDialog(
                                        vehicleId: m.vehicleId,
                                        vehicleNumber: m.vehicleNumber,
                                        initialRecord: m,
                                      ),
                                    );
                                    if (ok == true) _refreshAll();
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                                  onPressed: () async {
                                    if (m.id != null) {
                                      await ApiService.instance.deleteMaintenance(m.id!);
                                      _showSnack('Maintenance record deleted.');
                                      _refreshAll();
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),

        const SizedBox(height: 16),

        PaginationBar(
          page: _maintenancePage.page,
          size: _maintenancePage.size,
          totalElements: _maintenancePage.totalElements,
          totalPages: _maintenancePage.totalPages,
          first: _maintenancePage.first,
          last: _maintenancePage.last,
          onPageChanged: (p) {
            setState(() => _maintPageIdx = p);
            _fetchMaintenance();
          },
        ),
      ],
    );
  }

  // ==================== TAB 5: ANALYTICS ====================

  Widget _buildAnalyticsTab(BuildContext context, bool isDark) {
    final makeStats = _summary.makeDistribution;
    final costByType = _summary.maintenanceCostByType;
    final maxMaintCost = costByType.values.isEmpty
        ? 1.0
        : costByType.values.reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildCardPanel(
          isDark: isDark,
          title: 'Manufacturer Distribution (${_summary.totalVehicles} Vehicles)',
          child: makeStats.isEmpty
              ? const Text('No vehicles yet.', style: TextStyle(color: Colors.grey))
              : Column(
                  children: makeStats.entries.map((e) {
                    final pct = _summary.totalVehicles > 0 ? e.value / _summary.totalVehicles : 0.0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text('${e.value} units (${(pct * 100).toStringAsFixed(1)}%)',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 8,
                              backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 20),
        _buildCardPanel(
          isDark: isDark,
          title: 'Maintenance Cost by Service Category (\$${_summary.totalMaintenanceCost.toStringAsFixed(2)} Total)',
          child: costByType.isEmpty
              ? const Text('No maintenance costs recorded yet.', style: TextStyle(color: Colors.grey))
              : Column(
                  children: costByType.entries.map((e) {
                    final ratio = maxMaintCost > 0 ? e.value / maxMaintCost : 0.0;
                    final label = MaintenanceType.fromString(e.key).label;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                              Text('\$${e.value.toStringAsFixed(2)}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF059669))),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 8,
                              color: const Color(0xFFD97706),
                              backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  // ==================== TAB 6: SERVER DIAGNOSTICS ====================

  Widget _buildServerTab(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: (_isBackendOnline ? Colors.green : Colors.red).withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (_isBackendOnline ? Colors.green : Colors.red).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isBackendOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                  color: _isBackendOnline ? Colors.green : Colors.red,
                  size: 32,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isBackendOnline ? 'Backend Online & Operational' : 'Backend Disconnected',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    FutureBuilder<String>(
                      future: ApiService.instance.baseUrl,
                      builder: (ctx, snap) => Text(
                        'Target Endpoint: ${snap.data ?? "http://localhost:8080"}',
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  showDialog(context: context, builder: (_) => const ServerConfigDialog())
                      .then((_) => _refreshAll());
                },
                icon: const Icon(Icons.settings_ethernet_rounded, size: 16),
                label: const Text('Configure URL'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildCardPanel(
          isDark: isDark,
          title: 'REST API Endpoints',
          child: Column(
            children: [
              _buildEndpointRow('GET', '/api/dashboard/summary', 'Bearer Token', 'Fleet KPIs, expiry & maintenance stats'),
              _buildEndpointRow('GET', '/api/vehicles', 'Bearer Token', 'Server-side search, filter, sort & pagination'),
              _buildEndpointRow('PATCH', '/api/vehicles/{id}/status', 'Bearer Token', 'Update vehicle status (ACTIVE/INACTIVE/MAINTENANCE)'),
              _buildEndpointRow('PUT', '/api/vehicles/{id}/assign-driver', 'Bearer Token', 'Assign or unassign driver'),
              _buildEndpointRow('POST', '/api/vehicles/{id}/documents', 'Bearer Token', 'Multipart document upload + expiry tracking'),
              _buildEndpointRow('GET', '/api/documents/{id}/download', 'Bearer Token', 'Download stored document attachment'),
              _buildEndpointRow('POST', '/api/vehicles/{id}/maintenance', 'Bearer Token', 'Log vehicle maintenance service record'),
              _buildEndpointRow('GET', '/api/drivers', 'Bearer Token', 'Driver CRUD with search & pagination'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEndpointRow(String method, String path, String auth, String desc) {
    Color methodColor = Colors.blue;
    if (method == 'POST') methodColor = Colors.green;
    if (method == 'DELETE') methodColor = Colors.red;
    if (method == 'PUT' || method == 'PATCH') methodColor = Colors.orange;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 58,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: methodColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(method, style: TextStyle(color: methodColor, fontWeight: FontWeight.bold, fontSize: 11)),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 240,
            child: Text(path, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600, fontSize: 12)),
          ),
          Expanded(child: Text(desc, style: const TextStyle(fontSize: 12, color: Colors.grey))),
        ],
      ),
    );
  }

  Widget _buildCardPanel({
    required bool isDark,
    required String title,
    required Widget child,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              if (actionLabel != null && onAction != null)
                TextButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildEmptyBox(BuildContext context, bool isDark, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(42),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_rounded, size: 48, color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildErrorBox(BuildContext context, bool isDark) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 12),
          Text('Backend Connection Error',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: theme.colorScheme.error)),
          const SizedBox(height: 8),
          Text(_vehicleError ?? '', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            children: [
              ElevatedButton.icon(onPressed: _refreshAll, icon: const Icon(Icons.refresh_rounded), label: const Text('Retry')),
              OutlinedButton.icon(
                onPressed: () => showDialog(context: context, builder: (_) => const ServerConfigDialog()),
                icon: const Icon(Icons.settings_ethernet_rounded),
                label: const Text('Configure URL'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
