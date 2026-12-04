import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/vehicle.dart';

class VehicleDataTable extends StatelessWidget {
  final List<Vehicle> vehicles;
  final Function(Vehicle) onEdit;
  final Function(Vehicle) onDelete;
  final Function(Vehicle) onView;

  const VehicleDataTable({
    super.key,
    required this.vehicles,
    required this.onEdit,
    required this.onDelete,
    required this.onView,
  });

  Color _getMakeColor(String make) {
    final lower = make.toLowerCase();
    if (lower.contains('tesla')) return const Color(0xFFE82127);
    if (lower.contains('bmw')) return const Color(0xFF1C69D2);
    if (lower.contains('toyota')) return const Color(0xFFEB0A1E);
    if (lower.contains('ford')) return const Color(0xFF003478);
    if (lower.contains('honda')) return const Color(0xFF0072CE);
    if (lower.contains('mercedes')) return const Color(0xFF00ADEF);
    if (lower.contains('audi')) return const Color(0xFFBB0A30);
    if (lower.contains('hyundai')) return const Color(0xFF002C6C);
    return const Color(0xFF2563EB);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 1020),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(
                isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
              ),
              dataRowMaxHeight: 68,
              horizontalMargin: 18,
              columnSpacing: 20,
              columns: const [
                DataColumn(label: Text('VEHICLE NO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                DataColumn(label: Text('MAKE & MODEL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                DataColumn(label: Text('YEAR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                DataColumn(label: Text('STATUS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                DataColumn(label: Text('ASSIGNED DRIVER', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                DataColumn(label: Text('DOCS & EXPIRY', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                DataColumn(label: Text('MAINTENANCE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
                DataColumn(label: Text('ACTIONS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11))),
              ],
              rows: vehicles.map((v) {
                final brandColor = _getMakeColor(v.make);

                return DataRow(
                  cells: [
                    DataCell(
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: v.vehicleNumber));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Vehicle number copied'), duration: Duration(seconds: 1)),
                          );
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.tag_rounded, size: 13),
                              const SizedBox(width: 4),
                              Text(
                                v.vehicleNumber,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    DataCell(
                      InkWell(
                        onTap: () => onView(v),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: brandColor.withOpacity(0.15),
                              child: Text(
                                v.make.isNotEmpty ? v.make[0].toUpperCase() : 'V',
                                style: TextStyle(color: brandColor, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(v.model, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                Text(
                                  v.make,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      Text('${v.vehicleYear}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                    DataCell(
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: v.status.color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(v.status.icon, color: v.status.color, size: 13),
                            const SizedBox(width: 4),
                            Text(
                              v.status.label,
                              style: TextStyle(color: v.status.color, fontWeight: FontWeight.w600, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      v.driver != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(v.driver!.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                                Text(v.driver!.phone, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                              ],
                            )
                          : const Text('Unassigned', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ),
                    DataCell(
                      InkWell(
                        onTap: () => onView(v),
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            _miniBadge('${v.documentCount} docs', Colors.blueGrey),
                            if (v.expiredDocumentCount > 0)
                              _miniBadge('${v.expiredDocumentCount} exp', const Color(0xFFE11D48)),
                            if (v.expiringSoonDocumentCount > 0)
                              _miniBadge('${v.expiringSoonDocumentCount} soon', const Color(0xFFD97706)),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      InkWell(
                        onTap: () => onView(v),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${v.maintenanceCount} logs',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                            Text(
                              '\$${v.totalMaintenanceCost.toStringAsFixed(0)}',
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            tooltip: 'Manage Vehicle, Docs & Maintenance',
                            onPressed: () => onView(v),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            tooltip: 'Edit Vehicle',
                            onPressed: () => onEdit(v),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.redAccent),
                            tooltip: 'Delete Vehicle',
                            onPressed: () => onDelete(v),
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
    );
  }

  Widget _miniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
