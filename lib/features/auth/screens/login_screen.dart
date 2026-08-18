import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/colors.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/responsive.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.login(
      _phoneController.text.trim(),
      _pinController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final formWidth = Responsive.isMobile(context) ? double.infinity : 335.0;

    return Scaffold(
      backgroundColor: kBackground,
      body: Center(
        child: SingleChildScrollView(
          padding: Responsive.pagePadding(context),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: formWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Center(
                  child: Container(
                    height: 120,
                    width: 120,
                    decoration: BoxDecoration(
                      color: kRed,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.local_shipping_outlined,
                      size: 64,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Center(
                  child: CustomText(
                    text: 'Khdoum Hub',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: Responsive.isMobile(context) ? 48 : 80),
                const CustomText(
                  text: 'Phone',
                  fontSize: 17,
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  controller: _phoneController,
                  height: 65,
                  hintText: '+923001234567',
                  keyboardType: TextInputType.phone,
                  enabled: !authProvider.isLoading,
                ),
                const SizedBox(height: 38),
                const CustomText(
                  text: 'PIN',
                  fontSize: 17,
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  controller: _pinController,
                  height: 65,
                  hintText: 'PIN',
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  enabled: !authProvider.isLoading,
                  onEditingComplete: _handleSignIn,
                ),
                const SizedBox(height: 38),
                CustomButton(
                  height: 70,
                  title: 'Sign In',
                  isLoading: authProvider.isLoading,
                  onTap: _handleSignIn,
                ),
                if (authProvider.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  CustomText(
                    text: authProvider.errorMessage!,
                    fontSize: 14,
                    color: kRed,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
