// lib/ui/precise_tap_caret.dart
//
// On iPhone/iPad, Flutter mimics native iOS: a finger tap moves the caret to
// the nearest WORD EDGE instead of the exact letter you touched. In a code
// editor this feels like "the cursor jumps to another place".
//
// Wrap the CodeField with this widget to put the caret exactly under the
// finger. It does nothing on Android, desktop or other platforms.

import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, PointerDownEvent, PointerUpEvent;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderEditable, RenderObject;

class PreciseTapCaret extends StatefulWidget {
  final TextEditingController controller;
  final Widget child;

  const PreciseTapCaret({
    super.key,
    required this.controller,
    required this.child,
  });

  @override
  State<PreciseTapCaret> createState() => _PreciseTapCaretState();
}

class _PreciseTapCaretState extends State<PreciseTapCaret> {
  final GlobalKey _areaKey = GlobalKey();

  Offset? _downPosition;
  Duration? _downTime;
  String? _downText;

  RenderEditable? _findRenderEditable() {
    final RenderObject? root = _areaKey.currentContext?.findRenderObject();
    if (root == null) return null;

    RenderEditable? found;
    void visit(RenderObject node) {
      if (found != null) return;
      if (node is RenderEditable) {
        found = node;
        return;
      }
      node.visitChildren(visit);
    }

    visit(root);
    return found;
  }

  void _onPointerDown(PointerDownEvent event) {
    _downPosition = event.position;
    _downTime = event.timeStamp;
    _downText = widget.controller.text;
  }

  void _onPointerUp(PointerUpEvent event) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    if (event.kind != PointerDeviceKind.touch &&
        event.kind != PointerDeviceKind.unknown) {
      return;
    }

    final Offset? downPosition = _downPosition;
    final Duration? downTime = _downTime;
    final String? downText = _downText;
    _downPosition = null;
    _downTime = null;
    _downText = null;
    if (downPosition == null || downTime == null || downText == null) return;

    final bool isQuick =
        event.timeStamp - downTime < const Duration(milliseconds: 300);
    final bool didNotMove = (event.position - downPosition).distance < 10;
    if (!isQuick || !didNotMove) return; // scroll, drag or long-press

    final Offset globalPoint = event.position;

    // Let Flutter finish its own tap handling first, then fix the caret.
    scheduleMicrotask(() {
      if (!mounted) return;
      final TextEditingController c = widget.controller;

      // Text changed (e.g. an autocomplete item was tapped): leave it alone.
      if (c.text != downText) return;
      // Double-tap selected a word (or a range is selected): leave it alone.
      if (!c.selection.isCollapsed) return;

      final RenderEditable? editable = _findRenderEditable();
      if (editable == null || !editable.attached) return;

      // Ignore taps outside the text area (for example on the line numbers).
      final Offset local = editable.globalToLocal(globalPoint);
      if (!(Offset.zero & editable.size).contains(local)) return;

      final TextPosition pos = editable.getPositionForPoint(globalPoint);
      c.selection = TextSelection.collapsed(
        offset: pos.offset,
        affinity: pos.affinity,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      key: _areaKey,
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      child: widget.child,
    );
  }
}
