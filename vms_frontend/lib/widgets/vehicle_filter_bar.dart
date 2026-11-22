import 'package:flutter/material.dart';

class VehicleFilterBar extends StatelessWidget {
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final String? selectedMake;
  final List<String> makes;
  final ValueChanged<String?> onMakeChanged;
  final String sortBy;
  final ValueChanged<String> onSortChanged;
  final bool isGridView;
  final ValueChanged<bool> onToggleView;

  const VehicleFilterBar({
    super.key,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.selectedMake,
    required this.makes,
    required this.onMakeChanged,
    required this.sortBy,
    required this.onSortChanged,
    required this.isGridView,
    required this.onToggleView,
  });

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
        spacing: 12,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          // Search Box
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 220, maxWidth: 360),
            child: TextField(
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search number, make, model...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () => onSearchChanged(''),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
          ),

          // Filters & Sort Controls
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Filter by Make
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: selectedMake,
                    hint: const Text('All Makes', style: TextStyle(fontSize: 13)),
                    icon: const Icon(Icons.arrow_drop_down_rounded),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All Makes', style: TextStyle(fontSize: 13)),
                      ),
                      ...makes.map(
                        (m) => DropdownMenuItem<String?>(
                          value: m,
                          child: Text(m, style: const TextStyle(fontSize: 13)),
                        ),
                      ),
                    ],
                    onChanged: onMakeChanged,
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Sort By
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: sortBy,
                    icon: const Icon(Icons.sort_rounded, size: 18),
                    items: const [
                      DropdownMenuItem(value: 'newest', child: Text('Newest Year', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'oldest', child: Text('Oldest Year', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'make_asc', child: Text('Make (A-Z)', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'number_asc', child: Text('Plate Number', style: TextStyle(fontSize: 13))),
                    ],
                    onChanged: (val) {
                      if (val != null) onSortChanged(val);
                    },
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // View Toggle (Grid / List)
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
                      color: isGridView ? theme.colorScheme.primary : Colors.grey,
                      tooltip: 'Grid View',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onToggleView(true),
                    ),
                    IconButton(
                      icon: const Icon(Icons.view_agenda_outlined, size: 18),
                      color: !isGridView ? theme.colorScheme.primary : Colors.grey,
                      tooltip: 'List View',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onToggleView(false),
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
}
