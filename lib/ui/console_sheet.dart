// lib/ui/console_sheet.dart
// Kurd Java IDE - Created by Muhammed Salah

import 'package:flutter/material.dart';

class ConsoleLine {
  final String text;
  final bool isError;
  final bool isUserInput;

  const ConsoleLine({
    required this.text,
    this.isError = false,
    this.isUserInput = false,
  });
}

class ConsoleSheet extends StatefulWidget {
  final bool isDarkMode;
  final bool isKurdish;
  final bool isRunning;
  final bool isAwaitingInput;
  final List<ConsoleLine> lines;
  final VoidCallback onRun;
  final VoidCallback onStop;
  final VoidCallback onClear;
  final ValueChanged<String> onSubmitInput;

  const ConsoleSheet({
    super.key,
    required this.isDarkMode,
    required this.isKurdish,
    required this.isRunning,
    required this.isAwaitingInput,
    required this.lines,
    required this.onRun,
    required this.onStop,
    required this.onClear,
    required this.onSubmitInput,
  });

  @override
  State<ConsoleSheet> createState() => _ConsoleSheetState();
}

class _ConsoleSheetState extends State<ConsoleSheet> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();

  void _handleSend() {
    final val = _inputController.text;
    _inputController.clear();
    widget.onSubmitInput(val);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bgColor = widget.isDarkMode ? const Color(0xFF181818) : const Color(0xFFF8F8F8);
    final borderColor = widget.isDarkMode ? const Color(0xFF333333) : const Color(0xFFDDDDDD);

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.52,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header bar with Run, Stop, Clear buttons
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: borderColor)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.terminal, size: 18, color: Color(0xFF007ACC)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.isKurdish ? 'کۆنسۆڵی دەرئەنجام (Console)' : 'Output Console',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: widget.isRunning ? null : widget.onRun,
                    icon: const Icon(Icons.play_arrow, size: 17, color: Color(0xFF16A34A)),
                    label: Text(widget.isKurdish ? 'کارپێکردن' : 'Run'),
                  ),
                  TextButton.icon(
                    onPressed: widget.isRunning ? widget.onStop : null,
                    icon: const Icon(Icons.stop, size: 17, color: Color(0xFFF14C4C)),
                    label: Text(widget.isKurdish ? 'وەستاندن' : 'Stop'),
                  ),
                  IconButton(
                    tooltip: widget.isKurdish ? 'سڕینەوە' : 'Clear Console',
                    onPressed: widget.onClear,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                  ),
                ],
              ),
            ),

            // Strict LTR Console Output Area
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: SelectableText.rich(
                    TextSpan(
                      children: widget.lines.map((line) {
                        return TextSpan(
                          text: line.text,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13.5,
                            height: 1.45,
                            color: line.isError
                                ? const Color(0xFFF14C4C)
                                : line.isUserInput
                                    ? const Color(0xFF4EC9B0)
                                    : (widget.isDarkMode
                                        ? const Color(0xFFD4D4D4)
                                        : const Color(0xFF1E1E1E)),
                            fontWeight: line.isError || line.isUserInput
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),

            // Real-Time Scanner Input Bar (active when Completer<String> is awaiting input)
            if (widget.isAwaitingInput)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: widget.isDarkMode ? const Color(0xFF252526) : Colors.white,
                    border: Border(top: BorderSide(color: const Color(0xFF007ACC), width: 1.5)),
                  ),
                  child: Row(
                    children: [
                      const Text(
                        'Scanner > ',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4EC9B0),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _inputController,
                          focusNode: _inputFocusNode,
                          autofocus: true,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
                          decoration: const InputDecoration(
                            hintText: 'Type Scanner input and press Enter...',
                            isDense: true,
                            border: InputBorder.none,
                          ),
                          onSubmitted: (_) => _handleSend(),
                        ),
                      ),
                      FilledButton(
                        onPressed: _handleSend,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF007ACC),
                        ),
                        child: const Text('Enter'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
