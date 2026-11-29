import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/app_alerts.dart';
import '../../../core/widgets/khdoum_ui.dart';
import '../../../core/widgets/phone_number_text_field.dart';
import '../../../core/widgets/pin_otp_field.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  Country _selectedCountry = Country.countries.first;

  @override
  void dispose() {
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.login(
      formatPhoneWithDialCode(
        _phoneController.text,
        dialCode: _selectedCountry.dialCode,
      ),
      _pinController.text.trim(),
    );
    if (!mounted) return;
    final errorMessage = authProvider.errorMessage;
    if (errorMessage != null) {
      await showErrorAlert(
        context,
        title: 'Sign-in failed',
        text: errorMessage,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < KBreakpoints.phone;

    return Scaffold(
      backgroundColor: kWarmCream,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = math.max(16.0, constraints.maxWidth * 0.03);
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(side, 24, side, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0.0, constraints.maxHeight - 48),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        SvgPicture.asset(
                          AppAssets.logoOnCream,
                          height: compact ? 38 : 48,
                          semanticsLabel: 'Khdoum',
                        ),
                        const Spacer(),
                        const _LockChip(
                          label: 'Hub panel',
                          background: kPeach,
                          foreground: kDanger,
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                    Center(
                      child: _SignInCard(
                        compact: compact,
                        isLoading: authProvider.isLoading,
                        phoneController: _phoneController,
                        pinController: _pinController,
                        selectedCountry: _selectedCountry,
                        onCountryChanged: (country) {
                          setState(() => _selectedCountry = country);
                        },
                        onSubmit: _handleSignIn,
                      ),
                    ),
                    const SizedBox(height: 40),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Text('© Khdoum 2026', style: AppTextStyles.body(fontSize: 14, color: kMuted)),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: kSuccess,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: kSuccess.withValues(alpha: 0.25),
                                    spreadRadius: 3,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('Send. Track. Done.', style: AppTextStyles.body(fontSize: 14, color: kMuted)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SignInCard extends StatelessWidget {
  const _SignInCard({
    required this.compact,
    required this.isLoading,
    required this.phoneController,
    required this.pinController,
    required this.selectedCountry,
    required this.onCountryChanged,
    required this.onSubmit,
  });

  final bool compact;
  final bool isLoading;
  final TextEditingController phoneController;
  final TextEditingController pinController;
  final Country selectedCountry;
  final ValueChanged<Country> onCountryChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 470),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: kDeepNavy,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: kDeepNavy.withValues(alpha: 0.18),
              blurRadius: 60,
              offset: const Offset(0, 30),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Large faint "K" from the brand assets.
            Positioned(
              right: -60,
              bottom: -40,
              child: IgnorePointer(
                child: SvgPicture.asset(
                  AppAssets.kWatermark,
                  height: 380,
                  colorFilter: ColorFilter.mode(
                    Colors.white.withValues(alpha: 0.08),
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 20 : 36,
                vertical: compact ? 26 : 36,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: _LockChip(
                      label: 'Hub staff',
                      background: Color(0xff3A2A22),
                      foreground: kSacredOrange,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text.rich(
                    const TextSpan(
                      children: [
                        TextSpan(text: 'HUB '),
                        TextSpan(text: 'SIGN IN', style: TextStyle(color: kSacredOrange)),
                      ],
                    ),
                    style: AppTextStyles.heading(fontSize: compact ? 36 : 42, color: kCream),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Sign in with the phone number and PIN linked to your hub.',
                    style: AppTextStyles.body(fontSize: 16, color: kMutedOnNavy),
                  ),
                  const SizedBox(height: 22),
                  const FieldLabel('Phone', color: kCream),
                  const SizedBox(height: 8),
                  PhoneNumberTextField(
                    controller: phoneController,
                    selectedCountry: selectedCountry,
                    onCountryChanged: onCountryChanged,
                    enabled: !isLoading,
                  ),
                  const SizedBox(height: 18),
                  const FieldLabel('PIN', color: kCream),
                  const SizedBox(height: 8),
                  PinOtpField(
                    controller: pinController,
                    enabled: !isLoading,
                    onCompleted: onSubmit,
                  ),
                  const SizedBox(height: 24),
                  _SignInButton(
                    isLoading: isLoading,
                    onPressed: onSubmit,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_outline_rounded, color: kMutedOnNavy, size: 15),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Hub staff only. Every sign-in is logged.',
                          style: AppTextStyles.body(fontSize: 14, color: kMutedOnNavy),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockChip extends StatelessWidget {
  const _LockChip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.lock_outline_rounded, color: foreground, size: 14),
          const SizedBox(width: 7),
          Text(
            label.toUpperCase(),
            style: AppTextStyles.eyebrow(fontSize: 12, color: foreground),
          ),
        ],
      ),
    );
  }
}


class _SignInButton extends StatefulWidget {
  final bool isLoading;
  final VoidCallback onPressed;
  const _SignInButton({required this.isLoading, required this.onPressed});

  @override
  State<_SignInButton> createState() => _SignInButtonState();
}

class _SignInButtonState extends State<_SignInButton> with SingleTickerProviderStateMixin {
  late final AnimationController _stripes =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  bool _hovered = false;
  bool _pressed = false;
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.of(context).disableAnimations;
    _syncStripes();
  }

  @override
  void didUpdateWidget(covariant _SignInButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncStripes();
  }

  void _syncStripes() {
    if (widget.isLoading && !_reduceMotion) {
      if (!_stripes.isAnimating) _stripes.repeat();
    } else if (_stripes.isAnimating) {
      _stripes.stop();
      _stripes.value = 0;
    }
  }

  @override
  void dispose() {
    _stripes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busy = widget.isLoading;
    final lifted = _hovered && !_pressed && !busy;
    final reduceMotion = _reduceMotion;
    final fill = lifted ? Color.lerp(kSacredOrange, Colors.white, 0.08)! : kSacredOrange;

    return Semantics(
      button: true,
      enabled: !busy,
      label: busy ? 'Signing in' : 'Sign in',
      child: MouseRegion(
        cursor: busy ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: busy ? null : (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: busy ? null : (_) => setState(() => _pressed = false),
          onTap: busy ? null : widget.onPressed,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(0, lifted ? -1.5 : 0, 0),
            height: 56,
            width: double.infinity,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(99),
              boxShadow: lifted
                  ? [
                      BoxShadow(
                        color: kSacredOrange.withValues(alpha: 0.38),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      )
                    ]
                  : const [],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (busy)
                    AnimatedBuilder(
                      animation: _stripes,
                      builder: (context, _) => CustomPaint(
                        painter: _StripePainter(progress: _stripes.value),
                      ),
                    ),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          busy ? 'Signing in...' : 'Sign in',
                          style: AppTextStyles.heading(fontSize: 22, color: kDeepNavy),
                        ),
                        if (!busy) ...[
                          const SizedBox(width: 8),
                          AnimatedSlide(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 150),
                            offset: Offset(lifted ? 0.25 : 0, 0),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 20,
                              color: kDeepNavy,
                            ),
                          ),
                        ],
                      ],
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

class _StripePainter extends CustomPainter {
  final double progress;
  _StripePainter({required this.progress});

  static const double _period = 23;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = kDeepNavy.withValues(alpha: 0.20);
    final shift = progress * _period;
    final stripe = _period / 2;
    final h = size.height;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (double x = -h - _period + shift; x < size.width + _period; x += _period) {
      final path = Path()
        ..moveTo(x, h)
        ..lineTo(x + stripe, h)
        ..lineTo(x + stripe + h, 0)
        ..lineTo(x + h, 0)
        ..close();
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StripePainter oldDelegate) => oldDelegate.progress != progress;
}
