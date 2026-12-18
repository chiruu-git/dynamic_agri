import 'package:flutter/material.dart';
import '../../core/auth_service.dart';
import '../../core/constants.dart';
import '../../core/theme.dart';
import 'verify_email_screen.dart';
import 'auth_frame.dart';

/// Registration screen — POST /api/v1/auth/register
///
/// On success the backend returns 201 with no access token.
/// The user must verify their email OTP before they can log in.
/// So after success we show a confirmation message and navigate back to login.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  // Registerable roles exactly as per REGISTERABLE_ROLES in roles.constants.js
  static const List<({String value, String label, IconData icon})> _roles = [
    (value: UserRole.farmer, label: 'Farmer', icon: Icons.grass),
    (value: UserRole.buyer, label: 'Buyer', icon: Icons.shopping_bag_outlined),
    (
      value: UserRole.agent,
      label: 'Agent / Aggregator',
      icon: Icons.hub_outlined
    ),
    (
      value: UserRole.logisticsProvider,
      label: 'Logistics Provider',
      icon: Icons.local_shipping_outlined
    ),
    (value: UserRole.driver, label: 'Driver', icon: Icons.drive_eta_outlined),
  ];

  String _selectedRole = UserRole.farmer;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  String? _errorMsg;
  String? _createdEmail;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── Validators ─────────────────────────────────────────────────────────────

  String? _validateName(String? v) {
    if (v == null || v.trim().isEmpty) return 'Full name is required';
    if (v.trim().length < 2) return 'Name must be at least 2 characters';
    if (v.trim().length > 100) return 'Name must not exceed 100 characters';
    final valid = RegExp(r"^[a-zA-Z\s.']+$");
    if (!valid.hasMatch(v.trim())) return 'Name contains invalid characters';
    return null;
  }

  String? _validateEmail(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    final emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRe.hasMatch(v.trim())) return 'Enter a valid email address';
    return null;
  }

  String? _validatePhone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Phone number is required';
    final phoneRe = RegExp(r'^[6-9]\d{9}$');
    if (!phoneRe.hasMatch(v.trim())) {
      return 'Enter a valid 10-digit Indian mobile number';
    }
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Password must be at least 8 characters';
    if (v.length > 72) return 'Password must not exceed 72 characters';
    if (!RegExp(r'(?=.*[a-z])').hasMatch(v)) {
      return 'Password must contain at least one lowercase letter';
    }
    if (!RegExp(r'(?=.*[A-Z])').hasMatch(v)) {
      return 'Password must contain at least one uppercase letter';
    }
    if (!RegExp(r'(?=.*\d)').hasMatch(v)) {
      return 'Password must contain at least one number';
    }
    return null;
  }

  String? _validateConfirm(String? v) {
    if (v == null || v.isEmpty) return 'Please confirm your password';
    if (v != _passCtrl.text) return 'Passwords do not match';
    return null;
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  Future<void> _onRegister() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _errorMsg = null;
    });

    final submittedEmail = _emailCtrl.text.trim();
    final result = await AuthService.register(
      fullName: _nameCtrl.text,
      email: _emailCtrl.text,
      phone: _phoneCtrl.text,
      password: _passCtrl.text,
      role: _selectedRole,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result.success) {
      // Navigate directly to OTP verification — pass the registered email.
      // Use pushReplacement so back-button cannot return to the form after submission.
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => VerifyEmailScreen(email: _emailCtrl.text.trim()),
        ),
      );
    } else {
      setState(() {
        _errorMsg =
            result.errorMessage ?? 'Registration could not be completed.';
        if (_accountCreated) _createdEmail = submittedEmail;
      });
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  bool get _accountCreated =>
      _errorMsg?.toLowerCase().contains('account created but') == true;

  void _continueVerification() {
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => VerifyEmailScreen(
                email: _createdEmail ?? _emailCtrl.text.trim(),
                deliveryPending: true)));
  }

  @override
  Widget build(BuildContext context) {
    return AuthFrame(
      title: 'Create account',
      subtitle: 'Join the AgriMove transport network.',
      footer: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Already have an account?',
                style: TextStyle(color: AppTheme.textSecondary)),
            TextButton(
                onPressed: () =>
                    Navigator.pushReplacementNamed(context, AppRoutes.login),
                child: const Text('Sign in')),
          ]),
      child: Form(
          key: _formKey,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Full Name
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline),
                hintText: 'e.g. Rahul Sharma',
              ),
              validator: _validateName,
            ),
            const SizedBox(height: 16),

            // Email
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email_outlined),
                hintText: 'you@example.com',
              ),
              validator: _validateEmail,
            ),
            const SizedBox(height: 16),

            // Phone
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                prefixIcon: Icon(Icons.phone_outlined),
                prefixText: '+91  ',
                hintText: '9XXXXXXXXX',
                counterText: '',
              ),
              validator: _validatePhone,
            ),
            const SizedBox(height: 16),

            // Password
            TextFormField(
              controller: _passCtrl,
              obscureText: _obscurePass,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePass
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () => setState(() => _obscurePass = !_obscurePass),
                ),
                helperText: 'Min 8 chars, uppercase, lowercase & number',
                helperMaxLines: 2,
              ),
              validator: _validatePassword,
            ),
            const SizedBox(height: 16),

            // Confirm Password
            TextFormField(
              controller: _confirmCtrl,
              obscureText: _obscureConfirm,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _onRegister(),
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: const Icon(Icons.lock_outlined),
                suffixIcon: IconButton(
                  icon: Icon(_obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              validator: _validateConfirm,
            ),
            const SizedBox(height: 24),

            // Role selection
            const Text(
              'Choose your role',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Select the role that best describes you.',
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            _buildRoleSelector(),

            if (_errorMsg != null) ...[
              const SizedBox(height: 16),
              AuthNotice(
                message: _accountCreated
                    ? 'Your account was created, but the verification email could not be delivered yet. Continue to the verification screen to request a new code.'
                    : _errorMsg!,
                onContinue: _accountCreated ? _continueVerification : null,
              ),
            ],
            const SizedBox(height: 20),
            if (!_accountCreated)
              ElevatedButton(
                  onPressed: _loading ? null : _onRegister,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Create account')),
          ])),
    );
  }

  Widget _buildRoleSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: _roles.map((r) {
        final selected = _selectedRole == r.value;
        return ChoiceChip(
          selected: selected,
          onSelected: (_) => setState(() => _selectedRole = r.value),
          showCheckmark: false,
          avatar: Icon(
            r.icon,
            size: 16,
            color: selected ? AppTheme.primaryDark : AppTheme.textSecondary,
          ),
          label: Text(r.label),
          labelStyle: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? AppTheme.primaryDark : AppTheme.textPrimary,
          ),
          backgroundColor: AppTheme.surface,
          selectedColor: AppTheme.primaryLight,
          side: BorderSide(
            color: selected ? AppTheme.primary : AppTheme.border,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          labelPadding: const EdgeInsets.only(left: 2, right: 4),
          visualDensity: VisualDensity.compact,
        );
      }).toList(),
    );
  }
}
