import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../logic/pin_rules.dart';

/// Numeric keypad with PIN dots.
///
/// A custom keypad is used instead of a text field, so the system keyboard
/// never sees (or learns from) the PIN. Change the widget's key to clear it.
class PinPad extends StatefulWidget {
  /// Creates the keypad. [onCompleted] is called once all digits are in.
  const PinPad({super.key, required this.onCompleted, this.enabled = true});

  /// Called with the full PIN.
  final ValueChanged<String> onCompleted;

  /// Whether the keys accept input.
  final bool enabled;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> {
  String _pin = '';

  void _add(String digit) {
    if (!widget.enabled || _pin.length >= PinRules.length) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += digit);
    if (_pin.length == PinRules.length) widget.onCompleted(_pin);
  }

  void _removeLast() {
    if (!widget.enabled || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: l10n.pinDigitsEntered(_pin.length),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < PinRules.length; i++)
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < _pin.length ? colors.primary : null,
                    border: Border.all(color: colors.primary, width: 2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (final d in row) _key(d)],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 88, height: 88),
            _key('0'),
            SizedBox(
              width: 88,
              height: 88,
              child: IconButton(
                onPressed: widget.enabled ? _removeLast : null,
                tooltip: l10n.pinDeleteDigit,
                icon: const Icon(Icons.backspace_outlined),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _key(String digit) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: SizedBox(
        width: 72,
        height: 72,
        child: FilledButton.tonal(
          onPressed: widget.enabled ? () => _add(digit) : null,
          style: FilledButton.styleFrom(
            shape: const CircleBorder(),
            padding: EdgeInsets.zero,
            textStyle: Theme.of(context).textTheme.headlineSmall,
          ),
          child: Text(digit),
        ),
      ),
    );
  }
}
