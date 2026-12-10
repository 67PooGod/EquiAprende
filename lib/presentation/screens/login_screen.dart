import 'package:flutter/material.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/domain/models/user_account.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';
import 'package:equiaprende/presentation/widgets/lirmi_brand_mark.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.controller,
  });

  final EquiAprendeController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;

  UserRole _selectedRole = UserRole.docente;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  int _lockedRemainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _selectRole(UserRole role) {
    setState(() {
      _selectedRole = role;
      _errorMessage = null;
    });
  }

  Future<void> _handleLogin() async {
    final identifier = _usernameController.text.trim();
    final password = _passwordController.text;

    if (identifier.isEmpty || password.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Ingresa tu correo registrado y tu contrasena.';
        _lockedRemainingSeconds = 0;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.controller.login(
        identifier: identifier,
        password: password,
        role: _selectedRole,
      );
      if (!mounted) return;
      if (!result.ok) {
        setState(() {
          _errorMessage = result.message;
          _lockedRemainingSeconds = result.lockedRemainingSeconds;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'No se pudo iniciar sesion: $e';
        _lockedRemainingSeconds = 0;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enableAnimations =
        widget.controller.enableAnimations &&
        !MediaQuery.disableAnimationsOf(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const LirmiBrandMark(size: 28),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'EquiAprende',
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ],
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              AppTheme.loginGradientTop,
              AppTheme.primary,
              AppTheme.loginGradientBottom,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 20, 16, 28 + bottomInset),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Container(
                  decoration: AppTheme.lirmiLoginSheetDecoration(radius: 26),
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _buildInstitutionalHeader(context),
                        const SizedBox(height: 18),
                        _buildLoginCard(context, enableAnimations),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInstitutionalHeader(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const LirmiBrandMark(size: 36),
        const SizedBox(height: 12),
        Text(
          'Portal de Inclusion Escolar',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Docentes y Familias · Ley N° 19.628',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginCard(BuildContext context, bool enableAnimations) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final animDuration = Duration(milliseconds: enableAnimations ? 220 : 0);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Perfil de ingreso',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _buildAnimatedRoleSelector(context, animDuration),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: animDuration,
            child: Container(
              key: ValueKey<UserRole>(_selectedRole),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _selectedRole.isApoderado
                    ? 'Revisa en tiempo real los informes docentes y el avance de tu pupilo.'
                    : 'Gestiona expedientes de tu colegio, rutas DUA e informes para apoderados.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('login_username_field'),
            controller: _usernameController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: _selectedRole.isApoderado
                  ? 'Correo del apoderado'
                  : 'Correo institucional docente',
              hintText: _selectedRole.isApoderado
                  ? 'nombre.apellido@correo.cl'
                  : 'nombre.apellido@colegio.cl',
              prefixIcon: Icon(
                _selectedRole.isApoderado
                    ? Icons.family_restroom_outlined
                    : Icons.person_outline,
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('login_password_field'),
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _handleLogin(),
            decoration: InputDecoration(
              labelText: 'Contrasena',
              hintText: 'Ingresa tu contrasena',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? 'Mostrar contrasena'
                    : 'Ocultar contrasena',
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    _lockedRemainingSeconds > 0
                        ? Icons.timer_outlined
                        : Icons.error_outline,
                    color: scheme.error,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const Key('login_submit_button'),
              onPressed: _isSubmitting ? null : _handleLogin,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: Text(
                _isSubmitting
                    ? 'Verificando acceso...'
                    : (_selectedRole.isApoderado
                        ? 'Ingresar como Apoderado'
                        : 'Ingresar como Docente'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedRoleSelector(
    BuildContext context,
    Duration animDuration,
  ) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final stackVertically = box.maxWidth < 400 ||
            MediaQuery.textScalerOf(context).scale(16) > 22;

        final docenteOption = _buildRoleTabOption(
          context: context,
          role: UserRole.docente,
          label: 'Acceso Docente / PIE',
          icon: Icons.school_outlined,
          animDuration: animDuration,
        );

        final apoderadoOption = _buildRoleTabOption(
          context: context,
          role: UserRole.apoderado,
          label: 'Acceso Apoderado',
          icon: Icons.family_restroom_outlined,
          animDuration: animDuration,
        );

        if (stackVertically) {
          return Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                docenteOption,
                const SizedBox(height: 4),
                apoderadoOption,
              ],
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: <Widget>[
              Expanded(child: docenteOption),
              const SizedBox(width: 4),
              Expanded(child: apoderadoOption),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRoleTabOption({
    required BuildContext context,
    required UserRole role,
    required String label,
    required IconData icon,
    required Duration animDuration,
  }) {
    final theme = Theme.of(context);
    final isSelected = _selectedRole == role;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(9999),
          onTap: () => _selectRole(role),
          child: AnimatedContainer(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primary : AppTheme.softViolet,
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  icon,
                  size: 17,
                  color: isSelected ? Colors.white : AppTheme.textSecondary,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

}
