import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/bv_icons.dart';
import '../../../../design/bv_text.dart';
import '../../../../design/widgets/bv_app_icon.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../logic/pin_rules.dart';

/// Whether the screen is small (iPhone SE class): smaller keypad and icon.
bool isCompactScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).height < 700;

/// Full PIN screen layout: optional notice · app icon · title · PIN dots ·
/// message · optional hint · keypad · optional footer.
///
/// A custom keypad is used instead of the system keyboard, so the keyboard
/// never sees (or learns from) the PIN. Changing [errorSignal] shakes the
/// dots and clears them; changing [clearSignal] clears them silently.
class PinEntry extends StatefulWidget {
  /// Creates the layout.
  const PinEntry({
    super.key,
    required this.title,
    required this.onCompleted,
    this.message,
    this.messageIsError = true,
    this.hint,
    this.notice,
    this.footer,
    this.enabled = true,
    this.errorSignal = 0,
    this.clearSignal = 0,
  });

  /// Prompt ("Enter your PIN").
  final String title;

  /// Called with the full PIN, ~200 ms after the last digit.
  final ValueChanged<String> onCompleted;

  /// Message line under the dots.
  final String? message;

  /// Message in `danger` (true) or `muted` (false).
  final bool messageIsError;

  /// Permanent hint row (info icon + text).
  final String? hint;

  /// Card shown at the top.
  final Widget? notice;

  /// Widget below the keypad (e.g. "Use Face ID").
  final Widget? footer;

  /// Whether the keys accept input.
  final bool enabled;

  /// Change to shake the dots and clear the entry.
  final int errorSignal;

  /// Change to clear the entry without shaking.
  final int clearSignal;

  @override
  State<PinEntry> createState() => _PinEntryState();
}

class _PinEntryState extends State<PinEntry>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  Timer? _submit;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void didUpdateWidget(PinEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.errorSignal != widget.errorSignal) {
      HapticFeedback.mediumImpact();
      _shake.forward(from: 0).whenComplete(() {
        if (mounted) setState(() => _pin = '');
      });
    } else if (oldWidget.clearSignal != widget.clearSignal) {
      setState(() => _pin = '');
    }
  }

  @override
  void dispose() {
    _submit?.cancel();
    _shake.dispose();
    super.dispose();
  }

  void _add(String digit) {
    if (!widget.enabled || _pin.length >= PinRules.length) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += digit);
    if (_pin.length == PinRules.length) {
      final pin = _pin;
      _submit = Timer(const Duration(milliseconds: 200), () {
        if (mounted) widget.onCompleted(pin);
      });
    }
  }

  void _removeLast() {
    if (!widget.enabled || _pin.isEmpty || _pin.length == PinRules.length) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    final compact = isCompactScreen(context);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    if (widget.notice != null) ...[
                      const SizedBox(height: 12),
                      widget.notice!,
                    ],
                    const Spacer(),
                    const SizedBox(height: 12),
                    BvAppIcon(size: compact ? 44 : 64),
                    SizedBox(height: compact ? 12 : 18),
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: BvText.title(context),
                    ),
                    const SizedBox(height: 20),
                    _dots(c),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 40),
                      child: Text(
                        widget.message ?? '',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.35,
                          color: widget.messageIsError ? c.danger : c.muted,
                        ),
                      ),
                    ),
                    if (widget.hint != null)
                      _hint(context, constraints.maxWidth - 48),
                    const Spacer(),
                    const SizedBox(height: 16),
                    _keypad(context, compact),
                    SizedBox(height: 52, child: Center(child: widget.footer)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dots(BvColors c) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.pinDigitsEntered(_pin.length),
      child: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            math.sin(_shake.value * math.pi * 6) * 10 * (1 - _shake.value),
            0,
          ),
          child: child,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < PinRules.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 14,
                height: 14,
                margin: EdgeInsets.only(left: i == 0 ? 0 : 16),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < _pin.length ? c.secure : Colors.transparent,
                  border: Border.all(
                    color: i < _pin.length ? c.secure : c.muted,
                    width: 1.5,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The hint, at most 320 wide. Padding (not a ConstrainedBox) narrows it,
  /// because IntrinsicHeight ignores a ConstrainedBox's width limit and would
  /// measure the text too wide, i.e. too short.
  Widget _hint(BuildContext context, double available) => Padding(
    padding: EdgeInsets.symmetric(
      horizontal: math.max(0, (available - 320) / 2),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: BvIcon(BvIcons.info, size: 16, color: context.bv.muted),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(widget.hint!, style: BvText.footnote(context))),
      ],
    ),
  );

  Widget _keypad(BuildContext context, bool compact) {
    final l10n = AppLocalizations.of(context);
    final size = compact ? 62.0 : 78.0;
    final rowGap = compact ? 10.0 : 16.0;
    final colGap = compact ? 20.0 : 26.0;
    Widget row(List<Widget> keys) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) SizedBox(width: colGap),
          keys[i],
        ],
      ],
    );
    Widget digit(String d) => _PinKey(
      size: size,
      label: d,
      enabled: widget.enabled,
      onTap: () => _add(d),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row([digit('1'), digit('2'), digit('3')]),
        SizedBox(height: rowGap),
        row([digit('4'), digit('5'), digit('6')]),
        SizedBox(height: rowGap),
        row([digit('7'), digit('8'), digit('9')]),
        SizedBox(height: rowGap),
        row([
          SizedBox.square(dimension: size),
          digit('0'),
          SizedBox.square(
            dimension: size,
            child: IconButton(
              onPressed: widget.enabled ? _removeLast : null,
              tooltip: l10n.pinDeleteDigit,
              icon: BvIcon(
                BvIcons.backspace,
                size: 26,
                color: context.bv.muted,
              ),
            ),
          ),
        ]),
      ],
    );
  }
}

class _PinKey extends StatefulWidget {
  const _PinKey({
    required this.size,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final double size;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_PinKey> createState() => _PinKeyState();
}

class _PinKeyState extends State<_PinKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: widget.enabled
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: widget.enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onTap();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          width: widget.size,
          height: widget.size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _pressed ? c.surface3 : c.surface,
            border: Border.all(color: c.border),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w400,
              color: widget.enabled ? c.text : c.muted,
            ),
          ),
        ),
      ),
    );
  }
}
