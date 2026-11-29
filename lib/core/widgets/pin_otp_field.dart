import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/colors.dart';
import '../theme/text_styles.dart';

/// Four dark PIN boxes for the navy sign-in card.
class PinOtpField extends StatefulWidget {
  final TextEditingController? controller;
  final bool enabled;
  final VoidCallback? onCompleted;

  const PinOtpField({
    super.key,
    this.controller,
    this.enabled = true,
    this.onCompleted,
  });

  @override
  State<PinOtpField> createState() => _PinOtpFieldState();
}

class _PinOtpFieldState extends State<PinOtpField> {
  static const int _length = 4;

  final List<TextEditingController> _digitControllers =
      List.generate(_length, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(_length, (_) => FocusNode());
  final List<bool> _isFilled = List.generate(_length, (_) => false);

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onExternalPinChanged);
    for (final node in _focusNodes) {
      node.addListener(_onFocusChanged);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onExternalPinChanged);
    for (final controller in _digitControllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node
        ..removeListener(_onFocusChanged)
        ..dispose();
    }
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onExternalPinChanged() {
    final pin = widget.controller?.text ?? '';
    final digits = pin.padRight(_length).substring(0, _length).split('');
    for (var i = 0; i < _length; i++) {
      final digit = digits[i].trim();
      if (_digitControllers[i].text == digit) continue;
      _digitControllers[i].text = digit;
      _isFilled[i] = digit.isNotEmpty;
    }
    if (mounted) setState(() {});
  }

  void _syncCombinedPin() {
    final pin = _digitControllers.map((c) => c.text).join();
    if (widget.controller != null && widget.controller!.text != pin) {
      widget.controller!.text = pin;
    }
  }

  void _onDigitChanged(int index, String value) {
    if (value.isNotEmpty) {
      _isFilled[index] = true;
      final nextIndex = index + 1;
      if (nextIndex < _length) {
        FocusScope.of(context).requestFocus(_focusNodes[nextIndex]);
      } else if (_digitControllers.every((c) => c.text.isNotEmpty)) {
        _focusNodes[index].unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
        SystemChannels.textInput.invokeMethod('TextInput.hide');
        _syncCombinedPin();
        setState(() {});
        widget.onCompleted?.call();
        return;
      }
    } else {
      _isFilled[index] = false;
    }
    _syncCombinedPin();
    setState(() {});
  }

  KeyEventResult _onKeyEvent(int index, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.backspace) {
      return KeyEventResult.ignored;
    }
    if (_digitControllers[index].text.isEmpty && index > 0) {
      _digitControllers[index - 1].clear();
      _isFilled[index - 1] = false;
      FocusScope.of(context).requestFocus(_focusNodes[index - 1]);
      _syncCombinedPin();
      setState(() {});
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < _length; i++) {
      if (i > 0) children.add(const SizedBox(width: 12));
      children.add(Expanded(child: _buildBox(i)));
    }
    return Row(children: children);
  }

  Widget _buildBox(int index) {
    final focused = _focusNodes[index].hasFocus;
    return Focus(
      onKeyEvent: (node, event) => _onKeyEvent(index, event),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 62,
        decoration: BoxDecoration(
          color: kNavyInk,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: focused ? kSacredOrange : kNavy3,
            width: 1.5,
          ),
        ),
        child: Center(
          child: TextField(
            controller: _digitControllers[index],
            focusNode: _focusNodes[index],
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            showCursor: true,
            obscureText: true,
            obscuringCharacter: '•',
            maxLength: 1,
            cursorColor: kSacredOrange,
            textAlign: TextAlign.center,
            style: AppTextStyles.label(
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ).copyWith(color: kCream),
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(1),
            ],
            decoration: InputDecoration(
              border: InputBorder.none,
              counterText: '',
              contentPadding: const EdgeInsets.only(bottom: 3, left: 2),
              semanticCounterText: 'PIN digit ${index + 1}',
            ),
            onChanged: (value) => _onDigitChanged(index, value),
            onTap: () {
              _digitControllers[index].selection = TextSelection.fromPosition(
                TextPosition(offset: _digitControllers[index].text.length),
              );
            },
          ),
        ),
      ),
    );
  }
}
