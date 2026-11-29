import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/services/session_guard.dart';
import '../../../shared/widgets/cyber_card.dart';
import '../../../shared/widgets/mascot/bat_flight_transition.dart';
import '../../../shared/widgets/mascot/bat_mascot.dart';
import '../../../shared/widgets/mascot/bat_mascot_state.dart';
import '../providers/login_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // Pre-initialize bat_transition.mp4 in the background so it plays with
    // zero lag on the very first login as well as re-login.
    BatTransitionVideoPreloader.preload();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    ref.read(sessionNoticeProvider.notifier).state = null;
    // Arm the transition overlay BEFORE authStateChanges triggers GoRouter's
    // /login -> /home redirect so frame 0 of POKA7Scaffold plays the transition.
    ref.read(batFlightTransitionActiveProvider.notifier).state = true;
    final ok = await ref.read(loginProvider.notifier).login(
          username: _usernameController.text,
          password: _passwordController.text,
        );
    if (!ok) {
      ref.read(batFlightTransitionActiveProvider.notifier).state = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(loginProvider);
    final sessionNotice = ref.watch(sessionNoticeProvider);

    return Scaffold(
      backgroundColor: AppColors.pureBlack,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Hero(
                    tag: 'poka7_bat_mascot',
                    child: BatMascot(
                      size: 124,
                      overrideState: BatState.idle,
                      ambientIdleOpacity: false,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('POKA - 7', style: AppTextStyles.logo),
                  const SizedBox(height: 6),
                  Text(
                    'PORTABLE OFFENSIVE KERNEL ATTACK',
                    style: AppTextStyles.subtitle,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  if (sessionNotice != null) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.amber.withValues(alpha: 0.14),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.85),
                        ),
                        borderRadius: BorderRadius.circular(AppColors.radiusMd),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_clock_rounded,
                            color: AppColors.amber,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              sessionNotice,
                              style: AppTextStyles.badge.copyWith(
                                color: AppColors.amber,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  CyberCard(
                    padding: const EdgeInsets.all(24),
                    radius: AppColors.radiusLg,
                    glowing: true,
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '// RESEARCHER AUTHENTICATION',
                            style: AppTextStyles.monoDim.copyWith(
                              color: AppColors.greenDim,
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: _usernameController,
                            enabled: !loginState.isLoading,
                            style: AppTextStyles.monoData,
                            cursorColor: AppColors.matrixGreen,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            enableSuggestions: false,
                            onChanged: (_) =>
                                ref.read(loginProvider.notifier).clearError(),
                            decoration: const InputDecoration(
                              labelText: 'USERNAME',
                              prefixIcon: Icon(
                                Icons.terminal_rounded,
                                size: 18,
                                color: AppColors.matrixGreen,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _passwordController,
                            enabled: !loginState.isLoading,
                            obscureText: _obscurePassword,
                            style: AppTextStyles.monoData,
                            cursorColor: AppColors.matrixGreen,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) {
                              if (!loginState.isLoading) _submit();
                            },
                            onChanged: (_) =>
                                ref.read(loginProvider.notifier).clearError(),
                            decoration: InputDecoration(
                              labelText: 'PASSWORD',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                                size: 18,
                                color: AppColors.matrixGreen,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: loginState.isLoading ? null : _submit,
                              child: loginState.isLoading
                                  ? Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.matrixGreen,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'AUTHENTICATING...',
                                          style: AppTextStyles.badge.copyWith(
                                            color: AppColors.matrixGreen,
                                          ),
                                        ),
                                      ],
                                    )
                                  : const Text('CONNECT'),
                            ),
                          ),
                          if (loginState.errorMessage != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.redDim.withValues(alpha: 0.45),
                                border: Border.all(
                                  color: AppColors.redAlert,
                                  width: 1,
                                ),
                                borderRadius:
                                    BorderRadius.circular(AppColors.radiusSm),
                              ),
                              child: Text(
                                loginState.errorMessage!,
                                style: AppTextStyles.monoData.copyWith(
                                  fontSize: 12,
                                  color: AppColors.textPrimary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
