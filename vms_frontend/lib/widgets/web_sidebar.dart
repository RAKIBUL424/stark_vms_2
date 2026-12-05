import 'package:flutter/material.dart';

const double webDashboardHeaderHeight = 76;
const double webDashboardHeaderDividerHeight = 1;

class WebSidebar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelectIndex;
  final String username;
  final VoidCallback onLogout;
  final VoidCallback onToggleTheme;
  final bool isDarkMode;
  final bool isBackendOnline;
  final int docAlertCount;
  final bool showHeaderDivider;

  const WebSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelectIndex,
    required this.username,
    required this.onLogout,
    required this.onToggleTheme,
    required this.isDarkMode,
    required this.isBackendOnline,
    this.docAlertCount = 0,
    this.showHeaderDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final navItems = [
      {'icon': Icons.dashboard_rounded, 'label': 'Dashboard', 'badge': 0},
      {'icon': Icons.directions_car_filled_rounded, 'label': 'Fleet Inventory', 'badge': 0},
      {'icon': Icons.badge_rounded, 'label': 'Drivers', 'badge': 0},
      {'icon': Icons.folder_copy_rounded, 'label': 'Documents', 'badge': docAlertCount},
      {'icon': Icons.build_rounded, 'label': 'Maintenance', 'badge': 0},
      {'icon': Icons.pie_chart_rounded, 'label': 'Analytics', 'badge': 0},
      {'icon': Icons.dns_rounded, 'label': 'Server Status', 'badge': 0},
    ];

    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        border: Border(
          right: BorderSide(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: webDashboardHeaderHeight,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF0D9488)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.shield_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'STARK VMS',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        'Fleet Enterprise Console',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          if (showHeaderDivider)
            Divider(
              height: webDashboardHeaderDividerHeight,
              thickness: 1,
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
            )
          else
            const SizedBox(height: webDashboardHeaderDividerHeight),
          const SizedBox(height: 12),

          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: navItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, i) {
                final item = navItems[i];
                final isSelected = selectedIndex == i;
                final badgeCount = item['badge'] as int;

                return InkWell(
                  onTap: () => onSelectIndex(i),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary.withOpacity(0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: isSelected
                          ? Border.all(color: theme.colorScheme.primary.withOpacity(0.3))
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item['icon'] as IconData,
                          size: 20,
                          color: isSelected
                              ? theme.colorScheme.primary
                              : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item['label'] as String,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : (isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155)),
                            ),
                          ),
                        ),
                        if (badgeCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE11D48),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$badgeCount',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: (isBackendOnline ? Colors.green : Colors.red).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: (isBackendOnline ? Colors.green : Colors.red).withOpacity(0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isBackendOnline ? Colors.green : Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isBackendOnline ? 'Spring API Connected' : 'API Offline / Retrying',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isBackendOnline ? Colors.green[700] : Colors.red[700],
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 1),

          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
                  child: Text(
                    username.isNotEmpty ? username[0].toUpperCase() : 'A',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        username,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const Text(
                        'Fleet Admin',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    size: 18,
                  ),
                  tooltip: 'Toggle Theme',
                  visualDensity: VisualDensity.compact,
                  onPressed: onToggleTheme,
                ),
                IconButton(
                  icon: const Icon(Icons.logout_rounded, size: 18, color: Colors.redAccent),
                  tooltip: 'Sign Out',
                  visualDensity: VisualDensity.compact,
                  onPressed: onLogout,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
