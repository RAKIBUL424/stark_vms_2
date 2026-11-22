import 'package:flutter/material.dart';
import '../models/vehicle.dart';

class VehicleFormDialog extends StatefulWidget {
  final Vehicle? initialVehicle;
  final Future<void> Function(Vehicle vehicle) onSave;

  const VehicleFormDialog({
    super.key,
    this.initialVehicle,
    required this.onSave,
  });

  @override
  State<VehicleFormDialog> createState() => _VehicleFormDialogState();
}

class _VehicleFormDialogState extends State<VehicleFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _numberCtrl;
  late TextEditingController _makeCtrl;
  late TextEditingController _modelCtrl;
  late TextEditingController _yearCtrl;
  bool _isSaving = false;
  String? _errorMessage;

  final List<String> _popularMakes = [
    'Tesla',
    'Toyota',
    'Ford',
    'BMW',
    'Honda',
    'Hyundai',
    'Mercedes',
    'Audi',
    'Chevrolet',
    'Nissan',
    'Kia',
    'Volkswagen',
  ];

  @override
  void initState() {
    super.initState();
    final v = widget.initialVehicle;
    _numberCtrl = TextEditingController(text: v?.vehicleNumber ?? '');
    _makeCtrl = TextEditingController(text: v?.make ?? '');
    _modelCtrl = TextEditingController(text: v?.model ?? '');
    _yearCtrl = TextEditingController(text: v != null ? '${v.vehicleYear}' : '${DateTime.now().year}');
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final vehicle = Vehicle(
      id: widget.initialVehicle?.id,
      vehicleNumber: _numberCtrl.text.trim().toUpperCase(),
      make: _makeCtrl.text.trim(),
      model: _modelCtrl.text.trim(),
      vehicleYear: int.parse(_yearCtrl.text.trim()),
    );

    try {
      await widget.onSave(vehicle);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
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
    final isEditing = widget.initialVehicle != null;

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
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isEditing ? Icons.edit_note_rounded : Icons.directions_car_filled_rounded,
                        color: theme.colorScheme.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEditing ? 'Update Vehicle' : 'Register New Vehicle',
                            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            isEditing
                                ? 'Modify vehicle registration and technical details'
                                : 'Add a new vehicle to the Stark fleet inventory',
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

                const SizedBox(height: 20),

                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.colorScheme.error.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, color: theme.colorScheme.error, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Vehicle Number
                TextFormField(
                  controller: _numberCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Plate / Reg Number *',
                    hintText: 'e.g. STK-2024-01 or ABC-1234',
                    prefixIcon: Icon(Icons.tag_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vehicle number is required';
                    }
                    if (value.trim().length > 50) {
                      return 'Must be 50 characters or fewer';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Make
                TextFormField(
                  controller: _makeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Make / Manufacturer *',
                    hintText: 'e.g. Tesla, Toyota, Ford',
                    prefixIcon: Icon(Icons.business_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Vehicle make is required';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 8),

                // Quick Make Suggestions Chips
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _popularMakes.take(7).map((make) {
                    return ActionChip(
                      label: Text(make, style: const TextStyle(fontSize: 12)),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() {
                          _makeCtrl.text = make;
                        });
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 16),

                // Model & Year Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _modelCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Model *',
                          hintText: 'e.g. Model 3, Camry',
                          prefixIcon: Icon(Icons.directions_car_rounded),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Model is required';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _yearCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Year *',
                          hintText: 'e.g. 2024',
                          prefixIcon: Icon(Icons.calendar_today_rounded),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }
                          final y = int.tryParse(value.trim());
                          if (y == null) return 'Invalid';
                          if (y < 1900 || y > DateTime.now().year + 2) {
                            return '1900-${DateTime.now().year + 2}';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _submit,
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(isEditing ? 'Save Changes' : 'Add Vehicle'),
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
