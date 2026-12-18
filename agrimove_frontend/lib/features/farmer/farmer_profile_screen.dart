import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../services/user_profile_service.dart';

typedef ProfileUpdate = Future<Map<String, dynamic>> Function(
    Map<String, dynamic>);

class FarmerProfileScreen extends StatefulWidget {
  final ValueChanged<String>? onNameChanged;
  final Future<Map<String, dynamic>> Function()? loadProfile;
  final ProfileUpdate? updateProfile;
  final ProfileUpdate? updateAddress;

  const FarmerProfileScreen({
    super.key,
    this.onNameChanged,
    this.loadProfile,
    this.updateProfile,
    this.updateAddress,
  });

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen> {
  Map<String, dynamic>? _profile;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Map<String, dynamic>? _user(Map<String, dynamic> result) {
    final data = result['data'];
    final user = data is Map ? data['user'] : null;
    return result['ok'] == true && user is Map
        ? Map<String, dynamic>.from(user)
        : null;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result =
        await (widget.loadProfile ?? UserProfileService.getProfile)();
    if (!mounted) return;
    setState(() {
      _profile = _user(result);
      _loading = false;
      if (_profile == null) {
        _error =
            result['message']?.toString() ?? 'Could not load your profile.';
      }
    });
  }

  Future<void> _edit(bool address) async {
    final profile = _profile!;
    final location = profile['address'] is Map
        ? Map<String, dynamic>.from(profile['address'] as Map)
        : <String, dynamic>{};
    final fields = address
        ? [
            for (final entry in const {
              'street': 'Street or village',
              'city': 'City or district',
              'state': 'State',
              'pinCode': 'PIN code',
            }.entries)
              _ProfileField(entry.key, entry.value,
                  location[entry.key]?.toString() ?? ''),
          ]
        : [
            _ProfileField(
                'fullName', 'Full name', profile['fullName']?.toString() ?? ''),
            _ProfileField(
                'phone', 'Mobile number', profile['phone']?.toString() ?? ''),
          ];
    final updated = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _ProfileEditor(
        title: address ? 'Edit address' : 'Edit personal details',
        fields: fields,
        save: address
            ? widget.updateAddress ?? UserProfileService.updateAddress
            : widget.updateProfile ?? UserProfileService.updateProfile,
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _profile = updated);
    final name = updated['fullName']?.toString();
    if (name != null && name.isNotEmpty) widget.onNameChanged?.call(name);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null || _profile == null) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error ?? 'Profile unavailable.', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _load, child: const Text('Retry')),
        ]),
      ));
    }
    final p = _profile!;
    final address = p['address'] is Map ? p['address'] as Map : const {};
    final name = p['fullName']?.toString() ?? 'Farmer';
    String display(dynamic value) =>
        value == null || value.toString().trim().isEmpty
            ? 'Not provided'
            : value.toString();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Center(
              child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                        color: AppTheme.mint,
                        borderRadius: BorderRadius.circular(26)),
                    child: Row(children: [
                      Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: AppTheme.ink,
                              borderRadius: BorderRadius.circular(18)),
                          child: Text(
                              name.trim().isEmpty
                                  ? 'F'
                                  : name.trim()[0].toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800))),
                      const SizedBox(width: 16),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(name,
                                style: const TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.ink)),
                            const Text('Farmer profile',
                                style: TextStyle(color: AppTheme.primaryDark)),
                          ])),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  _detailsCard(
                      'Personal details',
                      Icons.person_outline,
                      [
                        ('Full name', display(p['fullName'])),
                        ('Email', display(p['email'])),
                        ('Mobile', display(p['phone'])),
                      ],
                      () => _edit(false)),
                  const SizedBox(height: 14),
                  _detailsCard(
                      'Address',
                      Icons.location_on_outlined,
                      [
                        ('Street or village', display(address['street'])),
                        ('City or district', display(address['city'])),
                        ('State', display(address['state'])),
                        ('PIN code', display(address['pinCode'])),
                      ],
                      () => _edit(true)),
                ]),
          )),
        ],
      ),
    );
  }

  Widget _detailsCard(String title, IconData icon, List<(String, String)> rows,
          VoidCallback edit) =>
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: AppTheme.primary),
            const SizedBox(width: 10),
            Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink))),
            TextButton.icon(
                onPressed: edit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit')),
          ]),
          const Divider(color: AppTheme.border),
          for (final row in rows)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.$1,
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.textSecondary)),
                      const SizedBox(height: 3),
                      SelectableText(row.$2,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.ink)),
                    ])),
        ]),
      );
}

class _ProfileField {
  final String keyName;
  final String label;
  final String initial;
  const _ProfileField(this.keyName, this.label, this.initial);
}

class _ProfileEditor extends StatefulWidget {
  final String title;
  final List<_ProfileField> fields;
  final ProfileUpdate save;
  const _ProfileEditor(
      {required this.title, required this.fields, required this.save});

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers = {
    for (final field in widget.fields)
      field.keyName: TextEditingController(text: field.initial),
  };
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final values = <String, dynamic>{
      for (final entry in _controllers.entries)
        if (entry.value.text.trim().isNotEmpty ||
            const {'street', 'city', 'state'}.contains(entry.key))
          entry.key: entry.value.text.trim(),
    };
    final result = await widget.save(values);
    if (!mounted) return;
    final data = result['data'];
    if (result['ok'] == true && data is Map && data['user'] is Map) {
      Navigator.pop(context, Map<String, dynamic>.from(data['user'] as Map));
    } else {
      setState(() {
        _saving = false;
        _error = result['message']?.toString() ?? 'Could not save changes.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Form(
                  key: _form,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    for (final field in widget.fields) ...[
                      TextFormField(
                          controller: _controllers[field.keyName],
                          keyboardType: field.keyName == 'phone'
                              ? TextInputType.phone
                              : TextInputType.text,
                          decoration: InputDecoration(labelText: field.label),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (field.keyName == 'fullName' &&
                                (text.length < 2 || text.length > 100)) {
                              return 'Enter 2–100 characters';
                            }
                            if (field.keyName == 'phone' &&
                                text.isNotEmpty &&
                                !RegExp(r'^[6-9]\d{9}$').hasMatch(text)) {
                              return 'Enter a valid 10-digit mobile number';
                            }
                            if (field.keyName == 'pinCode' &&
                                text.isNotEmpty &&
                                !RegExp(r'^\d{6}$').hasMatch(text)) {
                              return 'Enter a 6-digit PIN code';
                            }
                            return null;
                          }),
                      const SizedBox(height: 12),
                    ],
                    if (_error != null)
                      Text(_error!,
                          style: const TextStyle(color: AppTheme.error)),
                  ])),
            )),
        actions: [
          TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Saving…' : 'Save')),
        ],
      );
}
