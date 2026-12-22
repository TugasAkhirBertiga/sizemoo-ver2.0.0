import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login_page.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({Key? key}) : super(key: key);

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  DateTime? _selectedBirthDate;
  bool _isVerified = false;
  bool _isPasswordVisible = false;
  bool _isConfirmVisible = false;
  bool _isLoading = false;

  final supabase = Supabase.instance.client;

  String _formatDisplayDate(DateTime date) {
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    return "${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}";
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return "$y-$m-$d";
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime(now.year - 20, 1, 1),
      firstDate: DateTime(1940, 1, 1),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2B1E16),
              onPrimary: Color(0xFFF6F1E9),
              surface: Color(0xFFFCF9F5),
              onSurface: Color(0xFF2B1E16),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedBirthDate = picked;
      });
    }
  }

  Future<void> _verifyIdentity() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || _selectedBirthDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter your email and birth date")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await supabase.rpc(
        'verify_email_birthdate',
        params: {
          'p_email': email,
          'p_birth_date': _formatIsoDate(_selectedBirthDate!),
        },
      );

      if (result == true) {
        if (mounted) {
          setState(() {
            _isVerified = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Verified! Please enter your new password."),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Email or date of birth does not match"),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Verification failed: $e")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveNewPassword() async {
    final email = _emailController.text.trim();
    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (newPassword.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Password must be at least 8 characters")),
      );
      return;
    }

    if (newPassword != confirmPassword) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Passwords do not match")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await supabase.rpc(
        'reset_password_with_birthdate',
        params: {
          'p_email': email,
          'p_birth_date': _formatIsoDate(_selectedBirthDate!),
          'p_new_password': newPassword,
        },
      );

      if (result == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Password updated! Please log in.")),
          );
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
            (route) => false,
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Failed to update password")),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error updating password: $e")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool canVerify =
        _emailController.text.trim().isNotEmpty && _selectedBirthDate != null;
    final bool canSave =
        _newPasswordController.text.isNotEmpty &&
        _confirmPasswordController.text.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- BACK BUTTON ---
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFCF9F5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE5DDD0)),
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  color: const Color(0xFF2B1E16),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(height: 32),

              // --- LOCK ICON ---
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE6DA),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Icon(
                    _isVerified
                        ? Icons.verified_user_outlined
                        : Icons.lock_open_rounded,
                    color: const Color(0xFF2B1E16),
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // --- TITLE ---
              Text(
                _isVerified ? "Create new password" : "Forgot password?",
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2B1E16),
                ),
              ),
              const SizedBox(height: 8),

              // --- SUBTITLE ---
              Text(
                _isVerified
                    ? "Your identity is verified. Enter your new password below."
                    : "Enter your registered email and date of birth to verify your account.",
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF756759),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),

              // --- STEP 1: EMAIL & BIRTH DATE ---
              const Text(
                "Email",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B1E16),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                enabled: !_isVerified,
                keyboardType: TextInputType.emailAddress,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: Color(0xFF2B1E16)),
                decoration: InputDecoration(
                  hintText: "name@email.com",
                  hintStyle: const TextStyle(color: Color(0xFFA39585)),
                  prefixIcon: const Icon(
                    Icons.email_outlined,
                    color: Color(0xFF756759),
                  ),
                  filled: true,
                  fillColor: _isVerified
                      ? const Color(0xFFEDE6DA)
                      : const Color(0xFFFCF9F5),
                  contentPadding: const EdgeInsets.symmetric(vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5DDD0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5DDD0)),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5DDD0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Color(0xFF8C5828),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                "Date of Birth",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B1E16),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: _isVerified ? null : _pickBirthDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: _isVerified
                        ? const Color(0xFFEDE6DA)
                        : const Color(0xFFFCF9F5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5DDD0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cake_outlined, color: Color(0xFF756759)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedBirthDate == null
                              ? "Select your birth date"
                              : _formatDisplayDate(_selectedBirthDate!),
                          style: TextStyle(
                            color: _selectedBirthDate == null
                                ? const Color(0xFFA39585)
                                : const Color(0xFF2B1E16),
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (!_isVerified)
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 18,
                          color: Color(0xFF756759),
                        ),
                    ],
                  ),
                ),
              ),

              // --- STEP 2: NEW PASSWORD (MUNCUL SETELAH VERIFIKASI BERHASIL) ---
              if (_isVerified) ...[
                const SizedBox(height: 24),
                const Text(
                  "New Password",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2B1E16),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _newPasswordController,
                  obscureText: !_isPasswordVisible,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Color(0xFF2B1E16)),
                  decoration: InputDecoration(
                    hintText: "At least 8 characters",
                    hintStyle: const TextStyle(color: Color(0xFFA39585)),
                    prefixIcon: const Icon(
                      Icons.lock_outline,
                      color: Color(0xFF756759),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isPasswordVisible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: const Color(0xFF756759),
                      ),
                      onPressed: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible,
                      ),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFFCF9F5),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5DDD0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5DDD0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF8C5828),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Confirm New Password",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2B1E16),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: !_isConfirmVisible,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Color(0xFF2B1E16)),
                  decoration: InputDecoration(
                    hintText: "Repeat new password",
                    hintStyle: const TextStyle(color: Color(0xFFA39585)),
                    prefixIcon: const Icon(
                      Icons.lock_outline,
                      color: Color(0xFF756759),
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isConfirmVisible
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: const Color(0xFF756759),
                      ),
                      onPressed: () => setState(
                        () => _isConfirmVisible = !_isConfirmVisible,
                      ),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFFCF9F5),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5DDD0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE5DDD0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF8C5828),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 32),

              // --- ACTION BUTTON ---
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading
                      ? null
                      : (_isVerified
                            ? (canSave ? _saveNewPassword : null)
                            : (canVerify ? _verifyIdentity : null)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B1E16),
                    disabledBackgroundColor: const Color(0xFFDDD1BE),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(
                          color: Color(0xFFF6F1E9),
                        )
                      : Text(
                          _isVerified ? "Save New Password" : "Verify Account",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: (_isVerified ? canSave : canVerify)
                                ? const Color(0xFFF6F1E9)
                                : const Color(0xFF756759),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // --- BOTTOM NAVIGATION TEXT ---
              Center(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginPage(),
                      ),
                    );
                  },
                  child: RichText(
                    text: const TextSpan(
                      text: "Remember your password? ",
                      style: TextStyle(
                        color: Color(0xFF756759),
                        fontSize: 14,
                        fontFamily: 'Inter',
                      ),
                      children: [
                        TextSpan(
                          text: "Log in",
                          style: TextStyle(
                            color: Color(0xFF8C5828),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
