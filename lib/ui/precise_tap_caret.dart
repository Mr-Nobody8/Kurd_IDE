// lib/ui/precise_tap_caret.dart
// Kurd IDE - Created by Muhammed Salah
// iPhone/iPad Safari & WebKit fix: places the caret at the exact tapped character
// using RenderEditable.getPositionForPoint and guards against late iOS selection jumps.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

class PreciseTapCaret extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final Widget child;

  const PreciseTapCaret({
    super.key,
    required this.controller,
    this.focusNode,
    required this.child,
  });

  @override
  State<PreciseTapCaret> createState() => _PreciseTapCaretState();
}

class _PreciseTapCaretState extends State<PreciseTapCaret> {
  final GlobalKey _subtreeKey = GlobalKey();
  final List<Timer> _pendingTimers = [];

  int? _activePointer;
  Offset? _downPosition;
  DateTime? _downTime;
  Offset? _lastTapPosition;
  DateTime? _lastTapTime;
  String _textAtTap = '';
  int _tapGeneration = 0;

  @override
  void dispose() {
    _cancelPendingTimers();
    super.dispose();
  }

  void _cancelPendingTimers() {
    for (final timer in _pendingTimers) {
      timer.cancel();
    }
    _pendingTimers.clear();
  }

  RenderEditable? _findRenderEditable(BuildContext? root) {
    if (root == null) return null;
    RenderEditable? found;
    void visitor(Element element) {
      if (found != null) return;
      final ro = element.renderObject;
      if (ro is RenderEditable) {
        found = ro;
        return;
      }
      element.visitChildElements(visitor);
    }

    root.visitChildElements(visitor);
    return found;
  }

  void _applyExactOffset(int targetOffset, int generation) {
    if (!mounted || generation != _tapGeneration) return;
    if (widget.controller.text != _textAtTap) return;
    if (!widget.controller.selection.isCollapsed) return;

    final clamped = targetOffset.clamp(0, widget.controller.text.length);
    if (widget.controller.selection.baseOffset != clamped) {
      widget.controller.selection = TextSelection.collapsed(offset: clamped);
    }
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_activePointer != null) return;
    _tapGeneration++;
    _cancelPendingTimers();
    _activePointer = event.pointer;
    _downPosition = event.position;
    _downTime = DateTime.now();
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _activePointer) return;
    final downPos = _downPosition;
    final downTime = _downTime;
    _activePointer = null;
    _downPosition = null;
    _downTime = null;

    if (downPos == null || downTime == null) return;

    final now = DateTime.now();
    final distance = (event.position - downPos).distance;
    final elapsedMs = now.difference(downTime).inMilliseconds;

    if (distance > 12.0 || elapsedMs > 380) return;

    final prevTapPos = _lastTapPosition;
    final prevTapTime = _lastTapTime;
    _lastTapPosition = event.position;
    _lastTapTime = now;
    if (prevTapPos != null &&
        prevTapTime != null &&
        now.difference(prevTapTime).inMilliseconds < 300 &&
        (event.position - prevTapPos).distance < 24.0) {
      return;
    }

    final editable = _findRenderEditable(_subtreeKey.currentContext);
    if (editable == null || !editable.attached) return;

    final localPos = editable.globalToLocal(event.position);
    if (localPos.dx < 0 || localPos.dy < 0) return;

    final textPos = editable.getPositionForPoint(event.position);
    final targetOffset = textPos.offset.clamp(0, widget.controller.text.length);

    _tapGeneration++;
    final gen = _tapGeneration;
    _textAtTap = widget.controller.text;
    _cancelPendingTimers();

    if (widget.focusNode != null && !widget.focusNode!.hasFocus) {
      widget.focusNode!.requestFocus();
    }

    _applyExactOffset(targetOffset, gen);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyExactOffset(targetOffset, gen);
    });

    for (final delayMs in const [40, 100, 180]) {
      _pendingTimers.add(
        Timer(Duration(milliseconds: delayMs), () {
          _applyExactOffset(targetOffset, gen);
        }),
      );
    }
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer == _activePointer) {
      _activePointer = null;
      _downPosition = null;
      _downTime = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: KeyedSubtree(
        key: _subtreeKey,
        child: widget.child,
      ),
    );
  }
}
