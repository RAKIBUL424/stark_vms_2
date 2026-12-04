import 'package:flutter/material.dart';
import '../models/vehicle.dart';

class VehicleCard extends StatelessWidget {
  final Vehicle vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const VehicleCard({
    super.key,
    required this.vehicle,
    required this.onEdit,
    required this.onDelete,
    required this.onTap,
  });

  Color _getMakeColor(String make) {
    final lower = make.toLowerCase();
    if (lower.contains('tesla')) return const Color(0xFFE82127);
    if (lower.contains('bmw')) return const Color(0xFF1C69D2);
    if (lower.contains('toyota')) return const Color(0xFFEB0A1E);
    if (lower.contains('ford')) return const Color(0xFF003478);
    if (lower.contains('honda')) return const Color(0xFF0072CE);
    if (lower.contains('mercedes') || lower.contains('benz')) return const Color(0xFF00ADEF);
    if (lower.contains('audi')) return const Color(0xFFBB0A30);
    if (lower.contains('hyundai')) return const Color(0xFF002C6C);
    return const Color(0xFF2563EB);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final brandColor = _getMakeColor(vehicle.make);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Text(
                    vehicle.vehicleNumber,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: vehicle.status.color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(vehicle.status.icon, size: 12, color: vehicle.status.color),
                      const SizedBox(width: 4),
                      Text(
                        vehicle.status.label,
                        style: TextStyle(
                          color: vehicle.status.color,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: brandColor.withOpacity(0.15),
                  child: Text(
                    vehicle.make.isNotEmpty ? vehicle.make[0].toUpperCase() : 'V',
                    style: TextStyle(color: brandColor, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vehicle.make} • ${vehicle.vehicleYear}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        ),
                      ),
                      Text(
                        vehicle.model,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Driver & Alerts Summary
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.badge_outlined, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        vehicle.driver != null ? vehicle.driver!.name : 'No driver assigned',
                        style: TextStyle(
                          fontSize: 12,
                          color: vehicle.driver != null ? null : Colors.grey,
                          fontWeight: vehicle.driver != null ? FontWeight.w500 : FontWeight.normal,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    _pill('${vehicle.documentCount} Docs', Colors.blueGrey),
                    if (vehicle.expiredDocumentCount > 0)
                      _pill('${vehicle.expiredDocumentCount} Expired', const Color(0xFFE11D48)),
                    if (vehicle.expiringSoonDocumentCount > 0)
                      _pill('${vehicle.expiringSoonDocumentCount} Soon', const Color(0xFFD97706)),
                    _pill('${vehicle.maintenanceCount} Maint.', const Color(0xFF2563EB)),
                  ],
                ),
              ],
            ),

            const Divider(height: 1),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: onTap,
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: const Text('Details'),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      tooltip: 'Edit',
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      color: Colors.redAccent,
                      tooltip: 'Delete',
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }
}
