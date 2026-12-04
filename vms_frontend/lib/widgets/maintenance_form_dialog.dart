import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/enums.dart';
import '../models/maintenance_record.dart';
import '../services/api_service.dart';

class MaintenanceFormDialog extends StatefulWidget {
  final int vehicleId;
  final String vehicleNumber;
  final MaintenanceRecord? initialRecord;

  const MaintenanceFormDialog({
    super.key,
    required this.vehicleId,
    required this.vehicleNumber,
    this.initialRecord,
  });

  @override
  State<MaintenanceFormDialog> createState() => _MaintenanceFormDialogState();
}

class _MaintenanceFormDialogState extends State<MaintenanceFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  late MaintenanceType _type;
  late TextEditingController _costCtrl;
  late TextEditingController _vendorCtrl;
  late TextEditingController _odometerCtrl;
  late TextEditingController _notesCtrl;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final r = widget.initialRecord;
    _date = r?.maintenanceDate ?? DateTime.now();
    _type = r?.maintenanceType ?? MaintenanceType.ROUTINE_SERVICE;
    _costCtrl = TextEditingController(text: r != null ? r.cost.toStringAsFixed(2) : '');
    _vendorCtrl = TextEditingController(text: r?.workshopVendor ?? '');
    _odometerCtrl = TextEditingController(text: r?.odometerReading != null ? '${r!.odometerReading}' : '');
    _notesCtrl = TextEditingController(text: r?.notes ?? '');
  }

  @override
  void dispose() {
    _costCtrl.dispose();
    _vendorCtrl.dispose();
    _odometerCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final record = MaintenanceRecord(
      id: widget.initialRecord?.id,
      vehicleId: widget.vehicleId,
      maintenanceDate: _date,
      maintenanceType: _type,
      cost: double.parse(_costCtrl.text.trim()),
      workshopVendor: _vendorCtrl.text.trim(),
      odometerReading: _odometerCtrl.text.trim().isNotEmpty
          ? int.tryParse(_odometerCtrl.text.trim())
          : null,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    try {
      if (widget.initialRecord?.id != null) {
        await ApiService.instance.updateMaintenance(widget.initialRecord!.id!, record);
      } else {
        await ApiService.instance.createMaintenance(widget.vehicleId, record);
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
    final isEditing = widget.initialRecord != null;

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
                        color: const Color(0xFFD97706).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.build_rounded, color: Color(0xFFD97706), size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEditing ? 'Update Maintenance Record' : 'Log Maintenance Service',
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

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Service Date *',
                            prefixIcon: Icon(Icons.calendar_today_rounded),
                          ),
                          child: Text(DateFormat('yyyy-MM-dd').format(_date), style: const TextStyle(fontSize: 13)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<MaintenanceType>(
                        value: _type,
                        decoration: const InputDecoration(labelText: 'Service Type *'),
                        items: MaintenanceType.values
                            .map((t) => DropdownMenuItem(value: t, child: Text(t.label, style: const TextStyle(fontSize: 13))))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _type = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Cost (USD) *',
                          hintText: 'e.g. 245.00',
                          prefixIcon: Icon(Icons.attach_money_rounded),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Cost is required';
                          final parsed = double.tryParse(v.trim());
                          if (parsed == null || parsed < 0) return 'Enter a valid cost';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _odometerCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Odometer (km/mi)',
                          hintText: 'e.g. 32800',
                          prefixIcon: Icon(Icons.speed_rounded),
                        ),
                        validator: (v) {
                          if (v != null && v.trim().isNotEmpty) {
                            final parsed = int.tryParse(v.trim());
                            if (parsed == null || parsed < 0) return 'Invalid reading';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _vendorCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Workshop / Vendor *',
                    hintText: 'e.g. Metro Fleet Auto Center',
                    prefixIcon: Icon(Icons.store_rounded),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Workshop / vendor is required' : null,
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Service Notes',
                    hintText: 'Parts replaced, warranty info, technician remarks...',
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
                          : const Icon(Icons.save_rounded, size: 18),
                      label: Text(isEditing ? 'Update Record' : 'Save Maintenance'),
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
