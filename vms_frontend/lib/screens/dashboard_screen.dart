import 'package:flutter/material.dart';
import '../models/vehicle.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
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
  List<Vehicle> _vehicles = [];
  bool _isLoading = true;
  String? _error;
  String? _username;
  bool _isBackendOnline = false;

  // Search & Filter state
  String _searchQuery = '';
  String? _selectedMake;
  String _sortBy = 'newest';
  bool _isGridView = false; // Default to Web Data Table view for web experience!

  @override
  void initState() {
    super.initState();
    _loadUserAndData();
  }

  Future<void> _loadUserAndData() async {
    final user = await StorageService.getUsername();
    setState(() {
      _username = user ?? 'Operator';
    });
    await _checkServerHealth();
    await _fetchVehicles();
  }

  Future<void> _checkServerHealth() async {
    final ok = await ApiService.instance.checkHealth();
    if (mounted) {
      setState(() => _isBackendOnline = ok);
    }
  }

  Future<void> _fetchVehicles() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await ApiService.instance.getVehicles();
      setState(() {
        _vehicles = list;
        _isLoading = false;
        _isBackendOnline = true;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception:', '').trim();
        _isLoading = false;
        _isBackendOnline = false;
      });
    }
  }

  Future<void> _handleSaveVehicle(Vehicle vehicle) async {
    if (vehicle.id != null) {
      await ApiService.instance.updateVehicle(vehicle.id!, vehicle);
      _showSnack('Vehicle "${vehicle.vehicleNumber}" updated successfully.');
    } else {
      await ApiService.instance.createVehicle(vehicle);
      _showSnack('Vehicle "${vehicle.vehicleNumber}" added to fleet.');
    }
    await _fetchVehicles();
  }

  Future<void> _confirmDelete(Vehicle vehicle) async {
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
          'Are you sure you want to remove vehicle "${vehicle.vehicleNumber}" (${vehicle.make} ${vehicle.model}) from the fleet? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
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
        await _fetchVehicles();
      } catch (e) {
        _showSnack(e.toString().replaceAll('Exception:', '').trim(), isError: true);
      }
    }
  }

  void _openFormDialog({Vehicle? vehicle}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => VehicleFormDialog(
        initialVehicle: vehicle,
        onSave: _handleSaveVehicle,
      ),
    );
  }

  void _openDetailDialog(Vehicle vehicle) {
    showDialog(
      context: context,
      builder: (ctx) => VehicleDetailDialog(
        vehicle: vehicle,
        onEdit: () => _openFormDialog(vehicle: vehicle),
        onDelete: () => _confirmDelete(vehicle),
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to end your Stark VMS web session?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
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
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.green[800],
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  List<Vehicle> get _filteredVehicles {
    List<Vehicle> list = List.from(_vehicles);

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase().trim();
      list = list.where((v) {
        return v.vehicleNumber.toLowerCase().contains(q) ||
            v.make.toLowerCase().contains(q) ||
            v.model.toLowerCase().contains(q);
      }).toList();
    }

    if (_selectedMake != null && _selectedMake!.isNotEmpty) {
      list = list.where((v) => v.make.toLowerCase() == _selectedMake!.toLowerCase()).toList();
    }

    switch (_sortBy) {
      case 'newest':
        list.sort((a, b) => b.vehicleYear.compareTo(a.vehicleYear));
        break;
      case 'oldest':
        list.sort((a, b) => a.vehicleYear.compareTo(b.vehicleYear));
        break;
      case 'make_asc':
        list.sort((a, b) => a.make.toLowerCase().compareTo(b.make.toLowerCase()));
        break;
      case 'number_asc':
        list.sort((a, b) => a.vehicleNumber.toLowerCase().compareTo(b.vehicleNumber.toLowerCase()));
        break;
    }

    return list;
  }

  List<String> get _distinctMakes {
    final set = <String>{};
    for (var v in _vehicles) {
      if (v.make.trim().isNotEmpty) set.add(v.make.trim());
    }
    final list = set.toList();
    list.sort();
    return list;
  }

  int get _newestYear {
    if (_vehicles.isEmpty) return 0;
    return _vehicles.map((v) => v.vehicleYear).reduce((a, b) => a > b ? a : b);
  }

  int get _recentModelsCount {
    final currentYear = DateTime.now().year;
    return _vehicles.where((v) => v.vehicleYear >= currentYear - 1).length;
  }

  Map<String, int> get _makeCounts {
    final map = <String, int>{};
    for (var v in _vehicles) {
      final m = v.make.trim();
      if (m.isNotEmpty) {
        map[m] = (map[m] ?? 0) + 1;
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
        );

        return Scaffold(
          drawer: isDesktop ? null : Drawer(child: sidebar),
          body: Row(
            children: [
              if (isDesktop) sidebar,
              Expanded(
                child: Column(
                  children: [
                    // Top Web Header Bar
                    _buildTopWebHeader(context, isDesktop, isDark),
                    const Divider(height: 1),

                    // Main Tab Content
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () async {
                          await _checkServerHealth();
                          await _fetchVehicles();
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(28),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1300),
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
        );
      },
    );
  }

  Widget _buildTopWebHeader(BuildContext context, bool isDesktop, bool isDark) {
    final tabTitles = ['Fleet Overview & Metrics', 'Fleet Inventory Management', 'Fleet Analytics & Distribution', 'System & API Diagnostics'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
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

          // Title & Breadcrumb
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
                    Text(
                      tabTitles[_currentTabIndex],
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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

          // Primary Actions
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Sync Fleet Data',
            onPressed: () async {
              await _checkServerHealth();
              await _fetchVehicles();
            },
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: () => _openFormDialog(),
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
        return _buildAnalyticsTab(context, isDark);
      case 3:
        return _buildServerTab(context, isDark);
      default:
        return _buildOverviewTab(context, isDark);
    }
  }

  // TAB 0: OVERVIEW
  Widget _buildOverviewTab(BuildContext context, bool isDark) {
    final recentVehicles = _vehicles.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // KPI Cards Row
        _buildKpiRow(),
        const SizedBox(height: 28),

        // Quick Stats + Quick Actions Banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                  : [const Color(0xFFEFF6FF), const Color(0xFFDBEAFE)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFBFDBFE),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Fleet Status: Normal & Operational',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'All ${_vehicles.length} fleet vehicles have valid registrations and active monitoring.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => setState(() => _currentTabIndex = 1),
                icon: const Icon(Icons.table_rows_rounded, size: 16),
                label: const Text('Open Fleet Table'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        // Recent Additions Table
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Recent Fleet Additions',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            TextButton(
              onPressed: () => setState(() => _currentTabIndex = 1),
              child: const Text('View All Inventory →'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (_isLoading)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (recentVehicles.isEmpty)
          _buildEmptyInventory(context, isDark)
        else
          VehicleDataTable(
            vehicles: recentVehicles,
            onEdit: (v) => _openFormDialog(vehicle: v),
            onDelete: (v) => _confirmDelete(v),
            onView: (v) => _openDetailDialog(v),
          ),
      ],
    );
  }

  // TAB 1: FLEET INVENTORY
  Widget _buildInventoryTab(BuildContext context, bool isDark) {
    final list = _filteredVehicles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Filter toolbar
        VehicleFilterBar(
          searchQuery: _searchQuery,
          onSearchChanged: (q) => setState(() => _searchQuery = q),
          selectedMake: _selectedMake,
          makes: _distinctMakes,
          onMakeChanged: (m) => setState(() => _selectedMake = m),
          sortBy: _sortBy,
          onSortChanged: (s) => setState(() => _sortBy = s),
          isGridView: _isGridView,
          onToggleView: (grid) => setState(() => _isGridView = grid),
        ),

        const SizedBox(height: 20),

        // Results Summary
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Showing ${list.length} of ${_vehicles.length} registered vehicles',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            if (_searchQuery.isNotEmpty || _selectedMake != null)
              TextButton(
                onPressed: () {
                  setState(() {
                    _searchQuery = '';
                    _selectedMake = null;
                  });
                },
                child: const Text('Clear Filters'),
              ),
          ],
        ),

        const SizedBox(height: 14),

        if (_isLoading)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (_error != null)
          _buildErrorBox(context, isDark)
        else if (list.isEmpty)
          _buildEmptyInventory(context, isDark)
        else if (!_isGridView)
          VehicleDataTable(
            vehicles: list,
            onEdit: (v) => _openFormDialog(vehicle: v),
            onDelete: (v) => _confirmDelete(v),
            onView: (v) => _openDetailDialog(v),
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
                  mainAxisExtent: 215,
                ),
                itemCount: list.length,
                itemBuilder: (ctx, i) {
                  final v = list[i];
                  return VehicleCard(
                    vehicle: v,
                    onTap: () => _openDetailDialog(v),
                    onEdit: () => _openFormDialog(vehicle: v),
                    onDelete: () => _confirmDelete(v),
                  );
                },
              );
            },
          ),
      ],
    );
  }

  // TAB 2: ANALYTICS
  Widget _buildAnalyticsTab(BuildContext context, bool isDark) {
    final makeStats = _makeCounts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Fleet Analytics & Manufacturer Share',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 6),
        Text(
          'Distribution of fleet assets across automotive manufacturers and production years.',
          style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B), fontSize: 13),
        ),

        const SizedBox(height: 24),

        // Brand share breakdown
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Manufacturer Distribution', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              ...makeStats.entries.map((e) {
                final pct = _vehicles.isNotEmpty ? (e.value / _vehicles.length) : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                          Text('${e.value} units (${(pct * 100).toStringAsFixed(1)}%)',
                              style: const TextStyle(fontSize: 13, color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 6),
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
              }),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Summary cards
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Average Fleet Age', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(
                      _vehicles.isNotEmpty
                          ? '${(DateTime.now().year - (_vehicles.map((v) => v.vehicleYear).reduce((a, b) => a + b) / _vehicles.length)).toStringAsFixed(1)} Years'
                          : '—',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Fleet Modernity (2022+)', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(
                      _vehicles.isNotEmpty
                          ? '${((_vehicles.where((v) => v.vehicleYear >= 2022).length / _vehicles.length) * 100).toStringAsFixed(0)}%'
                          : '—',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.green),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // TAB 3: SERVER STATUS & DIAGNOSTICS
  Widget _buildServerTab(BuildContext context, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Spring Boot API & Cloud Diagnostics',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 6),
        Text(
          'Inspect connection health, JWT security session, and backend service endpoints.',
          style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B), fontSize: 13),
        ),

        const SizedBox(height: 24),

        // Live connection indicator
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (_isBackendOnline ? Colors.green : Colors.red).withOpacity(0.3),
            ),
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
                      .then((_) => _checkServerHealth());
                },
                icon: const Icon(Icons.settings_ethernet_rounded, size: 16),
                label: const Text('Configure URL'),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // API Endpoint table reference
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('REST API Endpoints', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              _buildEndpointRow('POST', '/api/auth/login', 'Public', 'User authentication & JWT generation'),
              _buildEndpointRow('POST', '/api/auth/register', 'Public', 'User registration'),
              _buildEndpointRow('GET', '/api/vehicles', 'Bearer Token', 'Retrieve all vehicles in inventory'),
              _buildEndpointRow('POST', '/api/vehicles', 'Bearer Token', 'Register new vehicle'),
              _buildEndpointRow('PUT', '/api/vehicles/{id}', 'Bearer Token', 'Update existing vehicle record'),
              _buildEndpointRow('DELETE', '/api/vehicles/{id}', 'Bearer Token', 'Delete vehicle record'),
              _buildEndpointRow('GET', '/api/hello', 'Public', 'Health check ping'),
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
    if (method == 'PUT') methodColor = Colors.orange;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: methodColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              method,
              style: TextStyle(color: methodColor, fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 180,
            child: Text(path, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600, fontSize: 12)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: Colors.grey.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
            child: Text(auth, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(desc, style: const TextStyle(fontSize: 12, color: Colors.grey))),
        ],
      ),
    );
  }

  Widget _buildKpiRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;
        final cards = [
          StatCard(
            title: 'Total Fleet',
            value: '${_vehicles.length}',
            icon: Icons.directions_car_rounded,
            color: const Color(0xFF2563EB),
            subtitle: 'Active vehicles registered',
          ),
          StatCard(
            title: 'Manufacturers',
            value: '${_distinctMakes.length}',
            icon: Icons.business_rounded,
            color: const Color(0xFF0D9488),
            subtitle: 'Unique vehicle makes',
          ),
          StatCard(
            title: 'Newest Model',
            value: _newestYear > 0 ? '$_newestYear' : '—',
            icon: Icons.bolt_rounded,
            color: const Color(0xFFD97706),
            subtitle: 'Latest manufactured year',
          ),
          StatCard(
            title: 'Modern Fleet',
            value: '$_recentModelsCount',
            icon: Icons.verified_outlined,
            color: const Color(0xFF059669),
            subtitle: 'Recent models (2023+)',
          ),
        ];

        if (isWide) {
          return Row(
            children: cards
                .map((c) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: c,
                      ),
                    ))
                .toList(),
          );
        } else {
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: cards.map((c) {
              return SizedBox(
                width: (constraints.maxWidth - 12) / 2 > 150 ? (constraints.maxWidth - 12) / 2 : constraints.maxWidth,
                child: c,
              );
            }).toList(),
          );
        }
      },
    );
  }

  Widget _buildEmptyInventory(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(48),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 54, color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8)),
          const SizedBox(height: 14),
          const Text('No vehicles found in fleet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          const Text('Register your first fleet vehicle to populate the inventory table', style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _openFormDialog(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Vehicle Now'),
          ),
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
          Text('Backend Connection Error', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: theme.colorScheme.error)),
          const SizedBox(height: 8),
          Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            children: [
              ElevatedButton.icon(onPressed: _fetchVehicles, icon: const Icon(Icons.refresh_rounded), label: const Text('Retry Connection')),
              OutlinedButton.icon(
                onPressed: () => showDialog(context: context, builder: (_) => const ServerConfigDialog()),
                icon: const Icon(Icons.settings_ethernet_rounded),
                label: const Text('Configure Backend URL'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
