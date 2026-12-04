import 'package:flutter/material.dart';

class PaginationBar extends StatelessWidget {
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int>? onSizeChanged;

  const PaginationBar({
    super.key,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
    required this.onPageChanged,
    this.onSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final displayPage = totalPages == 0 ? 0 : page + 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF26334D) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Total: $totalElements records • Page $displayPage of ${totalPages == 0 ? 1 : totalPages}',
            style: TextStyle(
              fontSize: 13,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onSizeChanged != null) ...[
                const Text('Rows:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(width: 6),
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: size,
                    items: const [5, 10, 20, 50]
                        .map((s) => DropdownMenuItem(value: s, child: Text('$s', style: TextStyle(fontSize: 13))))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) onSizeChanged!(val);
                    },
                  ),
                ),
                const SizedBox(width: 12),
              ],
              IconButton(
                icon: const Icon(Icons.first_page_rounded, size: 20),
                tooltip: 'First page',
                onPressed: first || totalPages <= 1 ? null : () => onPageChanged(0),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
                tooltip: 'Previous page',
                onPressed: first ? null : () => onPageChanged(page - 1),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
                tooltip: 'Next page',
                onPressed: last || totalPages == 0 ? null : () => onPageChanged(page + 1),
              ),
              IconButton(
                icon: const Icon(Icons.last_page_rounded, size: 20),
                tooltip: 'Last page',
                onPressed: last || totalPages <= 1 ? null : () => onPageChanged(totalPages - 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
