import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/common/minimal_widgets.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;

  const LoginScreen({super.key, this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isRegisterMode = false;
  bool _obscurePassword = true;

  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _handleController = TextEditingController();
  final _regPasswordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _handleController.dispose();
    _regPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final appState = context.read<AppState>();
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.isEmpty) {
      showGtSnackBar(
        context,
        message: 'Enter email and password.',
        tone: GtSnackTone.danger,
      );
      return;
    }

    final success = await appState.login(identifier, password);
    if (!mounted) return;

    if (success) {
      showGtSnackBar(
        context,
        message: 'Welcome, ${appState.currentUser.name}',
        tone: GtSnackTone.verified,
        icon: Icons.check_circle_rounded,
      );
      widget.onLoginSuccess?.call();
      Navigator.pop(context);
    } else {
      showGtSnackBar(
        context,
        message: appState.authError ?? 'Invalid email or password.',
        tone: GtSnackTone.danger,
      );
    }
  }

  Future<void> _handleRegister() async {
    final appState = context.read<AppState>();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final handle = _handleController.text.trim();
    final password = _regPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      showGtSnackBar(
        context,
        message: 'Fill in name, email, and password.',
        tone: GtSnackTone.danger,
      );
      return;
    }

    if (password.length < 6) {
      showGtSnackBar(
        context,
        message: 'Password must be at least 6 characters.',
        tone: GtSnackTone.danger,
      );
      return;
    }

    final autoHandle = handle.isNotEmpty
        ? (handle.startsWith('@') ? handle : '@$handle')
        : '@${name.toLowerCase().replaceAll(' ', '_')}';

    final success = await appState.register(
      name: name,
      email: email,
      password: password,
      handle: autoHandle,
    );

    if (!mounted) return;

    if (success) {
      showGtSnackBar(
        context,
        message: 'Welcome, ${appState.currentUser.name}',
        tone: GtSnackTone.verified,
        icon: Icons.check_circle_rounded,
      );
      widget.onLoginSuccess?.call();
      Navigator.pop(context);
    } else {
      showGtSnackBar(
        context,
        message: appState.authError ?? 'Registration failed.',
        tone: GtSnackTone.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.gt;
    final appState = context.watch<AppState>();
    final isAuthenticating = appState.isAuthenticating;

    return Scaffold(
      backgroundColor: palette.surface,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: Icon(Icons.close_rounded, color: palette.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_isRegisterMode ? 'Sign Up' : 'Log In'),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ExcludeSemantics(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      header: true,
                      child: Text(
                        _isRegisterMode ? 'Create Account' : 'GroundTruth',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Verified local reporting',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: palette.textSecondary, fontSize: 13.5),
                    ),
                    const SizedBox(height: 24),
                    GtSegmentedBar(
                      labels: const ['Log In', 'Sign Up'],
                      selectedIndex: _isRegisterMode ? 1 : 0,
                      onChanged: (idx) => setState(() => _isRegisterMode = idx == 1),
                    ),
                    const SizedBox(height: 22),
                    if (!_isRegisterMode) ...[
                      ExcludeSemantics(
                        child: Text(
                          'Email or Username',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        label: 'Email or Username',
                        child: TextFormField(
                          controller: _identifierController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.username, AutofillHints.email],
                          decoration: InputDecoration(
                            hintText: 'name@example.com',
                            prefixIcon:
                                Icon(Icons.email_outlined, size: 18, color: palette.textMuted),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ExcludeSemantics(
                        child: Text(
                          'Password',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        label: 'Password',
                        child: TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => isAuthenticating ? null : _handleLogin(),
                          decoration: InputDecoration(
                            hintText: '••••••••',
                            prefixIcon: Icon(Icons.lock_outline_rounded,
                                size: 18, color: palette.textMuted),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 18,
                                color: palette.textMuted,
                              ),
                              onPressed: () =>
                                  setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      ConstrainedBox(
                        constraints:
                            const BoxConstraints(minWidth: double.infinity, minHeight: 50),
                        child: ElevatedButton(
                          onPressed: isAuthenticating ? null : _handleLogin,
                          child: isAuthenticating
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: palette.onInk,
                                  ),
                                )
                              : const Text('Log In'),
                        ),
                      ),
                    ] else ...[
                      ExcludeSemantics(
                        child: Text(
                          'Full Name',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        label: 'Full Name',
                        child: TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.name],
                          decoration: InputDecoration(
                            hintText: 'Your name',
                            prefixIcon: Icon(Icons.person_outline_rounded,
                                size: 18, color: palette.textMuted),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ExcludeSemantics(
                        child: Text(
                          'Email',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        label: 'Email',
                        child: TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            hintText: 'name@example.com',
                            prefixIcon:
                                Icon(Icons.email_outlined, size: 18, color: palette.textMuted),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ExcludeSemantics(
                        child: Text(
                          'Username (optional)',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        label: 'Username (optional)',
                        child: TextFormField(
                          controller: _handleController,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newUsername],
                          decoration: InputDecoration(
                            hintText: '@username',
                            prefixIcon: Icon(Icons.alternate_email_rounded,
                                size: 18, color: palette.textMuted),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ExcludeSemantics(
                        child: Text(
                          'Password',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Semantics(
                        label: 'Password',
                        child: TextFormField(
                          controller: _regPasswordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.newPassword],
                          onFieldSubmitted: (_) => isAuthenticating ? null : _handleRegister(),
                          decoration: InputDecoration(
                            hintText: '6+ characters',
                            prefixIcon: Icon(Icons.lock_outline_rounded,
                                size: 18, color: palette.textMuted),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 18,
                                color: palette.textMuted,
                              ),
                              onPressed: () =>
                                  setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      ConstrainedBox(
                        constraints:
                            const BoxConstraints(minWidth: double.infinity, minHeight: 50),
                        child: ElevatedButton(
                          onPressed: isAuthenticating ? null : _handleRegister,
                          child: isAuthenticating
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: palette.onInk,
                                  ),
                                )
                              : const Text('Create Account'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
