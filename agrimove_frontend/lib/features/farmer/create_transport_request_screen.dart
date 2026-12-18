import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/transport_estimate.dart';
import '../../models/crop.dart';
import '../../services/crop_service.dart';
import '../../services/transport_request_service.dart';

class CreateTransportRequestScreen extends StatefulWidget {
  final Crop? initialCrop;

  const CreateTransportRequestScreen({super.key, this.initialCrop});

  @override
  State<CreateTransportRequestScreen> createState() =>
      _CreateTransportRequestScreenState();
}

class _CreateTransportRequestScreenState
    extends State<CreateTransportRequestScreen> {
  // ── Form ──────────────────────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController();
  final _pickupCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _reqsCtrl = TextEditingController();

  // ── State ─────────────────────────────────────────────────────────────────
  List<Crop> _crops = [];
  Crop? _selectedCrop;
  bool _loadingCrops = true;
  String? _cropError; // non-null → crop load failed
  bool _submitting = false;
  String? _submitError;

  String _unit = 'TONNE';
  String _vehicleType = 'TRUCK';
  final _pickupFocus = FocusNode();
  final _destFocus = FocusNode();
  Timer? _quoteTimer;
  int _quoteVersion = 0;
  bool _loadingQuote = false;
  String? _quoteError;
  Map<String, dynamic>? _quote;
  String? _draftId;
  DateTime? _pickupTime;
  DateTime? _deadline;

  static const _units = ['TONNE', 'KG', 'QUINTAL'];
  static const _vehicleTypes = [
    'TRUCK',
    'MINI_TRUCK',
    'PICKUP_VAN',
    'TEMPO',
    'CONTAINER_TRUCK',
    'REFRIGERATED_TRUCK',
  ];

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    if (widget.initialCrop != null) {
      _selectedCrop = widget.initialCrop;
    }
    _pickupFocus.addListener(_scheduleQuote);
    _destFocus.addListener(_scheduleQuote);
    _loadCrops();
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
    _pickupFocus.dispose();
    _destFocus.dispose();
    for (final c in [
      _qtyCtrl,
      _pickupCtrl,
      _destCtrl,
      _budgetCtrl,
      _notesCtrl,
      _reqsCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _invalidateQuote() {
    _quoteTimer?.cancel();
    _quoteVersion++;
    setState(() {
      _quote = null;
      _quoteError = null;
      _loadingQuote = false;
    });
  }

  // Only geocode completed addresses after focus leaves the address fields.
  void _scheduleQuote() {
    _quoteTimer?.cancel();
    _quoteTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted || _pickupFocus.hasFocus || _destFocus.hasFocus) return;
      if (_pickupCtrl.text.trim().isEmpty ||
          _destCtrl.text.trim().isEmpty ||
          quantityInTonnes(_qtyCtrl.text, _unit) == null) {
        return;
      }
      if (_quote != null || _loadingQuote) return;
      _loadQuote();
    });
  }

  Future<void> _loadQuote() async {
    final tonnes = quantityInTonnes(_qtyCtrl.text, _unit);
    if (tonnes == null ||
        _pickupCtrl.text.trim().isEmpty ||
        _destCtrl.text.trim().isEmpty) {
      return;
    }
    final version = ++_quoteVersion;
    setState(() {
      _loadingQuote = true;
      _quoteError = null;
      _quote = null;
    });
    final result = await TransportRequestService.getQuote({
      'pickupLocation': {'address': _pickupCtrl.text.trim()},
      'destination': {'address': _destCtrl.text.trim()},
      'quantityTonnes': tonnes,
      'preferredVehicleType': _vehicleType,
    });
    if (!mounted || version != _quoteVersion) return;
    final data = result['data'];
    setState(() {
      _loadingQuote = false;
      if (result['ok'] == true && data is Map && data['quote'] is Map) {
        _quote = Map<String, dynamic>.from(data['quote'] as Map);
      } else {
        _quoteError = result['message'] as String? ??
            'Could not estimate this route. Check both addresses and retry.';
      }
    });
  }

  // ── Crop loading ───────────────────────────────────────────────────────────

  Future<void> _loadCrops() async {
    setState(() {
      _loadingCrops = true;
      _cropError = null;
    });
    final result = await CropService.getCrops();
    if (!mounted) return;
    if (result.success) {
      setState(() {
        _crops = result.crops;
        _loadingCrops = false;
        // Keep _selectedCrop if it's still in the new list; otherwise clear it
        if (_selectedCrop != null &&
            !_crops.any((c) => c.id == _selectedCrop!.id)) {
          _selectedCrop = null;
        }
      });
    } else {
      setState(() {
        _cropError = result.errorMessage;
        _loadingCrops = false;
      });
    }
  }

  // ── Date/time picker ───────────────────────────────────────────────────────

  Future<void> _pickDateTime(bool isPickup) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(hours: 2)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !mounted) return;
    final dt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (isPickup) {
        _pickupTime = dt;
      } else {
        _deadline = dt;
      }
    });
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  Future<void> _submit() async {
    setState(() => _submitError = null);

    if (!_formKey.currentState!.validate()) return;
    if (_selectedCrop == null) {
      setState(() => _submitError = 'Please select a crop.');
      return;
    }
    if (_pickupTime == null) {
      setState(() => _submitError = 'Please select a pickup date and time.');
      return;
    }
    if (_deadline == null) {
      setState(() => _submitError = 'Please select a delivery deadline.');
      return;
    }
    if (!_deadline!.isAfter(_pickupTime!)) {
      setState(
          () => _submitError = 'Delivery deadline must be after pickup time.');
      return;
    }

    if (_draftId == null && _quote == null) {
      await _loadQuote();
      return;
    }
    setState(() => _submitting = true);

    final body = <String, dynamic>{
      'cropId': _selectedCrop!.id,
      'quantityTonnes': quantityInTonnes(_qtyCtrl.text, _unit)!,
      'unit': 'TONNE',
      'pickupLocation': {'address': _pickupCtrl.text.trim()},
      'destination': {'address': _destCtrl.text.trim()},
      'requestedPickupTime': _pickupTime!.toIso8601String(),
      'deliveryDeadline': _deadline!.toIso8601String(),
      'preferredVehicleType': _vehicleType,
      if (_budgetCtrl.text.trim().isNotEmpty)
        'budgetMax': double.tryParse(_budgetCtrl.text.trim()),
      if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
      if (_reqsCtrl.text.trim().isNotEmpty)
        'specialRequirements': _reqsCtrl.text.trim(),
    };

    if (_draftId == null) {
      final created = await TransportRequestService.createRequest(body);
      if (!mounted) return;
      final data = created['data'];
      final request = data is Map ? data['request'] : null;
      if (created['ok'] != true || request is! Map || request['_id'] == null) {
        setState(() {
          _submitting = false;
          _submitError =
              created['message'] as String? ?? 'Failed to create request.';
        });
        return;
      }
      _draftId = request['_id'].toString();
    }
    final res = await TransportRequestService.submitRequest(_draftId!);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (res['ok'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Transport request submitted!'),
            backgroundColor: AppTheme.primary,
            behavior: SnackBarBehavior.floating),
      );
      Navigator.of(context).pop(true);
    } else {
      setState(() => _submitError =
          'Draft saved. Retry submitting it. ${res['message'] ?? ''}');
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Create Transport Request'),
        backgroundColor: AppTheme.surface,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppTheme.border),
        ),
      ),
      body: AbsorbPointer(absorbing: _submitting, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    // Show spinner only on the initial load
    if (_loadingCrops && _crops.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            SizedBox(height: 14),
            Text('Loading crops…',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          ],
        ),
      );
    }
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IgnorePointer(
              ignoring: _draftId != null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Crop & Cargo ──────────────────────────────────────────────
                  _sectionHeader('Crop & Cargo'),
                  _buildCropSelector(),
                  const SizedBox(height: 14),
                  _buildQuantityRow(),

                  // ── Locations ─────────────────────────────────────────────────
                  const SizedBox(height: 22),
                  _sectionHeader('Locations'),
                  TextFormField(
                    controller: _pickupCtrl,
                    focusNode: _pickupFocus,
                    onTapOutside: (_) => _pickupFocus.unfocus(),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _invalidateQuote(),
                    decoration: const InputDecoration(
                      labelText: 'Pickup Address *',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _destCtrl,
                    focusNode: _destFocus,
                    onTapOutside: (_) => _destFocus.unfocus(),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) {
                      _destFocus.unfocus();
                      _scheduleQuote();
                    },
                    onChanged: (_) => _invalidateQuote(),
                    decoration: const InputDecoration(
                      labelText: 'Delivery Address *',
                      prefixIcon: Icon(Icons.flag_outlined),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),

                  const SizedBox(height: 22),
                  _sectionHeader('Vehicle & estimate'),
                  DropdownButtonFormField<String>(
                    initialValue: _vehicleType,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Preferred Vehicle Type'),
                    items: [
                      ..._vehicleTypes.map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.replaceAll('_', ' ')),
                          )),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setState(() => _vehicleType = v);
                      _invalidateQuote();
                      FocusScope.of(context).unfocus();
                      _scheduleQuote();
                    },
                  ),
                  const SizedBox(height: 14),
                  _buildEstimate(),
                  const SizedBox(height: 14),

                  // ── Schedule ──────────────────────────────────────────────────
                  const SizedBox(height: 22),
                  _sectionHeader('Schedule'),
                  _DateTimeTile(
                    label: 'Pickup Date & Time *',
                    value: _pickupTime,
                    onTap: () => _pickDateTime(true),
                  ),
                  const SizedBox(height: 14),
                  _DateTimeTile(
                    label: 'Delivery Deadline *',
                    value: _deadline,
                    onTap: () => _pickDateTime(false),
                  ),

                  const SizedBox(height: 22),
                  _sectionHeader('Preferences'),
                  TextFormField(
                    controller: _budgetCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Max Budget (₹)',
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return null;
                      }
                      final amount = double.tryParse(v.trim());
                      if (amount == null || !amount.isFinite || amount < 0) {
                        return 'Enter a valid amount';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _reqsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Special Requirements'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                ],
              ),
            ),

            // ── Error banner ──────────────────────────────────────────────
            if (_submitError != null) ...[
              const SizedBox(height: 14),
              _ErrorBanner(_submitError!),
            ],

            // ── Submit ────────────────────────────────────────────────────
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2),
                      )
                    : Text(_draftId == null
                        ? 'Submit Request'
                        : 'Retry Submission'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ── Crop selector ──────────────────────────────────────────────────────────

  Widget _buildCropSelector() {
    // Error state — show inline banner + retry
    if (_cropError != null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppTheme.error, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Could not load crops: $_cropError',
                style: const TextStyle(fontSize: 13, color: AppTheme.error),
              ),
            ),
            TextButton(
              onPressed: _loadCrops,
              child: const Text('Retry',
                  style: TextStyle(color: AppTheme.primary)),
            ),
          ],
        ),
      );
    }

    // Empty state (loaded successfully but no crops in DB)
    if (_crops.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Color(0xFFF59E0B), size: 18),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'No crops available. Please ask an administrator to add crops.',
                style: TextStyle(fontSize: 13, color: Color(0xFF92400E)),
              ),
            ),
            TextButton(
              onPressed: _loadCrops,
              child: const Text('Refresh',
                  style: TextStyle(color: AppTheme.primary)),
            ),
          ],
        ),
      );
    }

    // Normal dropdown — categorised and sorted
    return DropdownButtonFormField<Crop>(
      initialValue: _selectedCrop,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Select Crop *',
        prefixIcon: _selectedCrop != null
            ? Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color:
                        _perishabilityColor(_selectedCrop!.perishabilityLevel),
                    shape: BoxShape.circle,
                  ),
                ),
              )
            : const Icon(Icons.grass_outlined),
      ),
      hint: const Text('Choose a crop…'),
      items: _buildCropItems(),
      onChanged: (v) => setState(() => _selectedCrop = v),
      validator: (_) => _selectedCrop == null ? 'Please select a crop' : null,
    );
  }

  List<DropdownMenuItem<Crop>> _buildCropItems() {
    // Group by category, then sort alphabetically within each group
    final grouped = <String, List<Crop>>{};
    for (final crop in _crops) {
      (grouped[crop.category] ??= []).add(crop);
    }
    for (final list in grouped.values) {
      list.sort((a, b) => a.name.compareTo(b.name));
    }
    final sortedCategories = grouped.keys.toList()..sort();

    final items = <DropdownMenuItem<Crop>>[];
    for (final cat in sortedCategories) {
      // Category header (disabled divider)
      items.add(DropdownMenuItem<Crop>(
        enabled: false,
        value: null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            cat,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ));
      for (final crop in grouped[cat]!) {
        items.add(DropdownMenuItem<Crop>(
          value: crop,
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _perishabilityColor(crop.perishabilityLevel),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  crop.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                crop.perishabilityLevel,
                style: const TextStyle(
                    fontSize: 10, color: AppTheme.textSecondary),
              ),
              if (crop.requiresRefrigeration) ...[
                const SizedBox(width: 4),
                const Icon(Icons.ac_unit, size: 12, color: Color(0xFF2563EB)),
              ],
            ],
          ),
        ));
      }
    }
    return items;
  }

  // ── Quantity row ────────────────────────────────────────────────────────────

  Widget _buildQuantityRow() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: TextFormField(
            controller: _qtyCtrl,
            onChanged: (_) {
              _invalidateQuote();
              _scheduleQuote();
            },
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Quantity *',
              prefixIcon: Icon(Icons.scale_outlined),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Required';
              if (quantityInTonnes(v, _unit) == null) {
                return 'Enter 1 kg to 1,000 tonnes';
              }
              return null;
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: DropdownButtonFormField<String>(
            initialValue: _unit,
            decoration: const InputDecoration(labelText: 'Unit'),
            items: _units
                .map((u) => DropdownMenuItem(
                      value: u,
                      child: Text(u),
                    ))
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              setState(() => _unit = v);
              _invalidateQuote();
              _scheduleQuote();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEstimate() {
    final quote = _quote;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.route_outlined, color: AppTheme.primary),
          SizedBox(width: 8),
          Text('Route estimate', style: TextStyle(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        if (_loadingQuote)
          const LinearProgressIndicator()
        else if (quote != null) ...[
          Wrap(spacing: 20, runSpacing: 10, children: [
            _estimateValue('Distance', '${quote['distanceKm']} km'),
            _estimateValue(
                'Travel time',
                formatTravelDuration(
                    (quote['estimatedDurationSeconds'] as num?) ?? 0)),
            _estimateValue('Estimated fare', '₹${quote['totalFare']}'),
          ]),
          const SizedBox(height: 10),
          Text('From: ${quote['pickupLabel'] ?? _pickupCtrl.text}',
              style: const TextStyle(fontSize: 12)),
          Text('To: ${quote['destinationLabel'] ?? _destCtrl.text}',
              style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 6),
          Text(
              'Planning estimate · ${quote['routeSource']} · excludes traffic and tolls',
              style:
                  const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
        ] else ...[
          Text(
              _quoteError ??
                  'Enter both addresses and cargo quantity to calculate the route.',
              style:
                  const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          if (_quoteError != null)
            TextButton(
                onPressed: _loadQuote, child: const Text('Retry estimate')),
        ],
        const SizedBox(height: 6),
        const Text(
            'Address lookup uses external routing services. OpenStreetMap contributors.',
            style: TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
      ]),
    );
  }

  Widget _estimateValue(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          Text(value,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary)),
        ],
      );

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
      );

  Color _perishabilityColor(String level) => switch (level.toUpperCase()) {
        'LOW' => const Color(0xFF16A34A),
        'MEDIUM' => const Color(0xFFF59E0B),
        'HIGH' => const Color(0xFFEA580C),
        'CRITICAL' => const Color(0xFFDC2626),
        _ => AppTheme.textSecondary,
      };
}

// ── Date/time tile widget ──────────────────────────────────────────────────────

class _DateTimeTile extends StatelessWidget {
  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  const _DateTimeTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: hasValue ? AppTheme.primary : AppTheme.border,
            width: hasValue ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: hasValue ? AppTheme.primary : AppTheme.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasValue
                    ? '${value!.day.toString().padLeft(2, '0')}/'
                        '${value!.month.toString().padLeft(2, '0')}/'
                        '${value!.year}  '
                        '${value!.hour.toString().padLeft(2, '0')}:'
                        '${value!.minute.toString().padLeft(2, '0')}'
                    : label,
                style: TextStyle(
                  fontSize: 14,
                  color: hasValue ? AppTheme.textPrimary : AppTheme.textHint,
                  fontWeight: hasValue ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),
            Icon(
              hasValue ? Icons.check_circle_outline : Icons.arrow_drop_down,
              color: hasValue ? AppTheme.primary : AppTheme.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Error banner widget ────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppTheme.error, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppTheme.error, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
