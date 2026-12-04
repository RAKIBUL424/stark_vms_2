import 'package:flutter/material.dart';
import '../models/enums.dart';

class VehicleFilterBar extends StatefulWidget {
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VehicleStatus? selectedStatus;
  final ValueChanged<VehicleStatus?> onStatusChanged;
  final String? selectedMake;
  final List<String> makes;
  final ValueChanged<String?> onMakeChanged;
  final String sortOption;
  final ValueChanged<String> onSortChanged;
  final bool isGridView;
  final ValueChanged<bool> onToggleView;

  const VehicleFilterBar({
    super.key,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.selectedStatus,
    required this.onStatusChanged,
    required this.selectedMake,
    required this.makes,
    required this.onMakeChanged,
    required this.sortOption,
    required this.onSortChanged,
    required this.isGridView,
    required this.onToggleView,
  });

  @override
  State<VehicleFilterBar> createState() => _VehicleFilterBarState();
}

class _VehicleFilterBarState extends State<VehicleFilterBar> {
  late TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.searchQuery);
  }

  @override
  void didUpdateWidget(covariant VehicleFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _searchCtrl.text && widget.searchQuery.isEmpty) {
      _searchCtrl.clear();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 230, maxWidth: 340),
            child: TextField(
              controller: _searchCtrl,
              onChanged: widget.onSearchChanged,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search vehicle no, make, model, driver...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: widget.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          widget.onSearchChanged('');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
          ),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Filter by Status
              _buildDropdownBox(
                isDark: isDark,
                child: DropdownButton<VehicleStatus?>(
                  value: widget.selectedStatus,
                  hint: const Text('All Statuses', style: TextStyle(fontSize: 13)),
                  icon: const Icon(Icons.arrow_drop_down_rounded),
                  items: [
                    const DropdownMenuItem<VehicleStatus?>(
                      value: null,
                      child: Text('All Statuses', style: TextStyle(fontSize: 13)),
                    ),
                    ...VehicleStatus.values.map(
                      (s) => DropdownMenuItem<VehicleStatus?>(
                        value: s,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(s.icon, size: 14, color: s.color),
                            const SizedBox(width: 6),
                            Text(s.label, style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ],
                  onChanged: widget.onStatusChanged,
                ),
              ),

              // Filter by Make
              _buildDropdownBox(
                isDark: isDark,
                child: DropdownButton<String?>(
                  value: widget.makes.contains(widget.selectedMake) ? widget.selectedMake : null,
                  hint: const Text('All Makes', style: TextStyle(fontSize: 13)),
                  icon: const Icon(Icons.arrow_drop_down_rounded),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Makes', style: TextStyle(fontSize: 13)),
                    ),
                    ...widget.makes.map(
                      (m) => DropdownMenuItem<String?>(
                        value: m,
                        child: Text(m, style: const TextStyle(fontSize: 13)),
                      ),
                    ),
                  ],
                  onChanged: widget.onMakeChanged,
                ),
              ),

              // Sort By (server-side)
              _buildDropdownBox(
                isDark: isDark,
                child: DropdownButton<String>(
                  value: widget.sortOption,
                  icon: const Icon(Icons.sort_rounded, size: 18),
                  items: const [
                    DropdownMenuItem(value: 'id:desc', child: Text('Recently Added', style: TextStyle(fontSize: 13))),
                    DropdownMenuItem(value: 'vehicleYear:desc', child: Text('Year (Newest)', style: TextStyle(fontSize: 13))),
                    DropdownMenuItem(value: 'vehicleYear:asc', child: Text('Year (Oldest)', style: TextStyle(fontSize: 13))),
                    DropdownMenuItem(value: 'vehicleNumber:asc', child: Text('Vehicle No (A-Z)', style: TextStyle(fontSize: 13))),
                    DropdownMenuItem(value: 'make:asc', child: Text('Make (A-Z)', style: TextStyle(fontSize: 13))),
                    DropdownMenuItem(value: 'status:asc', child: Text('Status', style: TextStyle(fontSize: 13))),
                  ],
                  onChanged: (val) {
                    if (val != null) widget.onSortChanged(val);
                  },
                ),
              ),

              // View Toggle
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.grid_view_rounded, size: 18),
                      color: widget.isGridView ? theme.colorScheme.primary : Colors.grey,
                      tooltip: 'Grid View',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => widget.onToggleView(true),
                    ),
                    IconButton(
                      icon: const Icon(Icons.view_agenda_outlined, size: 18),
                      color: !widget.isGridView ? theme.colorScheme.primary : Colors.grey,
                      tooltip: 'Table View',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => widget.onToggleView(false),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownBox({required bool isDark, required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
        ),
      ),
      child: DropdownButtonHideUnderline(child: child),
    );
  }
}
