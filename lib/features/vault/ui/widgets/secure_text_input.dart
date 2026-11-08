import 'package:flutter/material.dart';

/// Context-menu actions allowed in vault text fields.
///
/// Copy, cut, share, look up and web search are removed, because they hand
/// vault text to the system clipboard or to other apps.
const Set<ContextMenuButtonType> _allowedActions = {
  ContextMenuButtonType.paste,
  ContextMenuButtonType.selectAll,
  ContextMenuButtonType.delete,
};

/// Context-menu builder for vault text fields that offers no way to copy
/// text out of the app.
Widget secureContextMenuBuilder(
  BuildContext context,
  EditableTextState editableTextState,
) {
  return AdaptiveTextSelectionToolbar.buttonItems(
    anchors: editableTextState.contextMenuAnchors,
    buttonItems: editableTextState.contextMenuButtonItems
        .where((item) => _allowedActions.contains(item.type))
        .toList(),
  );
}

/// Blocks copy and cut via hardware keyboard shortcuts (⌘C / Ctrl+C).
class NoCopyShortcuts extends StatelessWidget {
  /// Wraps [child] so copy and cut shortcuts do nothing.
  const NoCopyShortcuts({super.key, required this.child});

  /// The text fields to protect.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: <Type, Action<Intent>>{
        CopySelectionTextIntent: DoNothingAction(consumesKey: true),
      },
      child: child,
    );
  }
}
