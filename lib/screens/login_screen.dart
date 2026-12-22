import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/app_config.dart';
import '../core/app_theme.dart';
import '../core/member_card_logo.dart';
import '../services/live_api_service.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _pin = TextEditingController();

  bool _hidePin = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _username.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);

    try {
      final member = await LiveApiService.login(
        _username.text,
        _pin.text,
      );

      if (!mounted) return;

      if (member == null) {
        _pin.clear();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Nomor anggota atau PIN salah.',
            ),
          ),
        );

        return;
      }

      _pin.clear();

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) =>
              DashboardScreen(member: member),
        ),
      );
      unawaited(LiveApiService.logout());
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError ? error.message.toString() : 'Terjadi gangguan. Silakan coba kembali.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 40,
                ),
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(32),
                  ),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 96,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Image.memory(
                        kopinaMemberCardLogo,
                        fit: BoxFit.contain,
                        semanticLabel: 'Logo resmi KOPINA',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'KOPINA',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
  'Koperasi Pegawai Al Andalus',
  textAlign: TextAlign.center,
  style: TextStyle(
    fontSize: 16,
    color: Color(0xFFD1FAE5),
  ),
),
                    const SizedBox(height: 8),
                    const Text(
                      'Portal Digital Anggota',
                      style: TextStyle(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Assalamu’alaikum',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'Masuk untuk mengakses layanan KOPINA.',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 28),

                      ValueListenableBuilder<String>(
                        valueListenable: LiveApiService.logoutStatus,
                        builder: (context, status, child) {
                          if (status.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(status),
                                if (status.contains('belum terkonfirmasi'))
                                  TextButton(
                                    onPressed: LiveApiService.retryPendingLogout,
                                    child: const Text('Coba pencabutan sesi lagi'),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      const Text('Nomor Anggota'),
                      const SizedBox(height: 8),

                      TextFormField(
                        controller: _username,
                        enabled: !_isLoading,
                        textCapitalization:
                        TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'KPA-XXXX',
                          prefixIcon: Icon(
                            Icons.person_outline,
                          ),
                        ),
                        validator: (value) {
                          if (value == null ||
                              value.trim().isEmpty) {
                            return 'Nomor anggota wajib diisi';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      const Text('PIN'),
                      const SizedBox(height: 8),

                      TextFormField(
                        controller: _pin,
                        enabled: !_isLoading,
                        obscureText: _hidePin,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        maxLength: 6,
                        autocorrect: false,
                        enableSuggestions: false,
                        onFieldSubmitted: (_) => _login(),
                        decoration: InputDecoration(
                          hintText: 'Masukkan 6 digit PIN',
                          counterText: '',
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _hidePin
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _hidePin = !_hidePin;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (!RegExp(r'^\d{6}$')
                              .hasMatch(value ?? '')) {
                            return 'PIN harus 6 digit angka';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 28),

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed:
                          _isLoading ? null : _login,
                          child: _isLoading
                              ? const SizedBox(
                            width: 24,
                            height: 24,
                            child:
                            CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : const Text(
                            'MASUK',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      const Center(
                        child: Text(
                          'Butuh bantuan? Hubungi Admin KOPINA',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.primary,
                            fontSize: 13,
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      if (AppConfig.mockMode)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius:
                              BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'MODE PENGEMBANGAN',
                              style: TextStyle(
                                color: Color(0xFF92400E),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                      const SizedBox(height: 12),

                      const Center(
                        child: Text(
                          'Versi ${AppConfig.appVersion}',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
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
