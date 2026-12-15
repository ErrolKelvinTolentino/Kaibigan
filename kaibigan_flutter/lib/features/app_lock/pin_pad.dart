import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/app_lock_service.dart';

/// Dots plus a big, calm number pad.
///
/// With [autoSubmitLength] set, [onSubmit] fires as soon as that many digits
/// are in (unlocking). Without it, a check key submits once the PIN is long
/// enough (choosing a new PIN).
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.onSubmit,
    this.autoSubmitLength,
    this.enabled = true,
    this.submitLabel = 'Done',
    this.deleteLabel = 'Delete',
  });

  final Future<void> Function(String pin) onSubmit;
  final int? autoSubmitLength;
  final bool enabled;
  final String submitLabel;
  final String deleteLabel;

  @override
  State<PinPad> createState() => PinPadState();
}

class PinPadState extends State<PinPad> {
  String _pin = '';
  bool _busy = false;

  /// Clears the dots, for example after a wrong PIN.
  void clear() => setState(() => _pin = '');

  int get _maxLength => widget.autoSubmitLength ?? AppLockService.maxPinLength;

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final pin = _pin;
    try {
      await widget.onSubmit(pin);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _add(String digit) {
    if (!widget.enabled || _busy || _pin.length >= _maxLength) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += digit);
    if (widget.autoSubmitLength != null &&
        _pin.length == widget.autoSubmitLength) {
      _submit();
    }
  }

  void _delete() {
    if (_busy || _pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dots = widget.autoSubmitLength ?? AppLockService.maxPinLength;
    final canSubmit = widget.autoSubmitLength == null &&
        _pin.length >= AppLockService.minPinLength &&
        widget.enabled &&
        !_busy;

    Widget key(String label, {VoidCallback? onTap, Widget? child, Key? id}) {
      return Padding(
        padding: const EdgeInsets.all(6),
        child: SizedBox(
          width: 72,
          height: 64,
          child: Material(
            color: onTap == null
                ? Colors.transparent
                : (isDark ? AppColors.darkCard : Colors.white),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: onTap == null
                  ? BorderSide.none
                  : BorderSide(
                      color: isDark
                          ? AppColors.darkCardBorder
                          : AppColors.honeyBorder,
                    ),
            ),
            child: InkWell(
              key: id,
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: Semantics(
                button: onTap != null,
                label: label,
                excludeSemantics: true,
                child: Center(
                  child: child ??
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget digit(String value) => key(value,
        onTap: widget.enabled ? () => _add(value) : null,
        id: ValueKey('pin-key-$value'));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: '${_pin.length} of $dots digits entered',
          child: Row(
            key: const ValueKey('pin-dots'),
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < dots; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.symmetric(horizontal: 7),
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length
                        ? AppColors.honeyAmber
                        : Colors.transparent,
                    border: Border.all(
                      color: i < _pin.length
                          ? AppColors.honeyAmber
                          : (isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.honeyBorder),
                      width: 2,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (final value in row) digit(value)],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            widget.autoSubmitLength == null
                ? key(
                    widget.submitLabel,
                    id: const ValueKey('pin-submit'),
                    onTap: canSubmit ? _submit : null,
                    child: Icon(
                      Icons.check_rounded,
                      size: 28,
                      color: canSubmit
                          ? AppColors.sageGreen
                          : Theme.of(context).disabledColor,
                    ),
                  )
                : key(''),
            digit('0'),
            key(
              widget.deleteLabel,
              id: const ValueKey('pin-delete'),
              onTap: _pin.isEmpty ? null : _delete,
              child: const Icon(Icons.backspace_outlined, size: 24),
            ),
          ],
        ),
      ],
    );
  }
}
