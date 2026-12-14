// lib/ui/editor_screen.dart
// Kurd IDE - Created by Muhammed Salah

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:highlight/languages/java.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import '../engine/lexer.dart';
import '../engine/parser.dart';
import '../engine/interpreter.dart';
import '../utils/disk_saver.dart';
import 'console_sheet.dart';
import 'precise_tap_caret.dart';

class EditorScreen extends StatefulWidget {
  final bool isDarkMode;
  final bool isKurdish;
  final double fontSize;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLanguage;
  final ValueChanged<double> onChangeFontSize;

  const EditorScreen({
    super.key,
    required this.isDarkMode,
    required this.isKurdish,
    required this.fontSize,
    required this.onToggleTheme,
    required this.onToggleLanguage,
    required this.onChangeFontSize,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  static const String _storageKey = 'kurd_ide_files_map';

  late CodeController _codeController;
  final FocusNode _editorFocusNode = FocusNode();
  final List<String> _undoStack = [];
  final List<String> _redoStack = [];
  bool _isInternalChange = false;

  Map<String, String> _filesMap = {};
  List<String> get _fileNames => _filesMap.keys.toList()..sort();
  String _activeFileName = 'Main.java';

  JavaInterpreter? _interpreter;
  bool _isRunning = false;
  bool _isAwaitingScannerInput = false;
  final List<ConsoleLine> _consoleLines = [];
  final ValueNotifier<int> _consoleVersion = ValueNotifier<int>(0);

  void _refreshConsole() {
    if (mounted) {
      setState(() {});
    }
    _consoleVersion.value++;
  }

  static const Map<String, String> _starterTemplates = {
    'Main.java': '''// Kurd IDE - Created by Muhammed Salah
public class Main {
    public static void main(String[] args) {
        System.out.println("Welcome to Kurd IDE (100% Offline)!");
        System.out.println("Created by Muhammed Salah");

        int sum = 0;
        for (int i = 1; i <= 5; i++) {
            sum += i;
            System.out.println("Step " + i + " -> sum = " + sum);
        }
        System.out.printf("Math.sqrt(%d) = %.3f%n", sum, Math.sqrt(sum));
    }
}
''',
    'InputDemo.java': '''// Real-Time Scanner Input Demo - Created by Muhammed Salah
import java.util.Scanner;

public class InputDemo {
    public static void main(String[] args) {
        Scanner sc = new Scanner(System.in);
        System.out.print("Enter your name: ");
        String name = sc.nextLine();

        System.out.print("Enter your birth year: ");
        int year = sc.nextInt();

        int age = 2026 - year;
        System.out.println("Hello " + name + "! You are " + age + " years old.");
    }
}
''',
    'OOPDemo.java': '''// OOP & Inheritance Demo - Created by Muhammed Salah
import java.util.ArrayList;

class Developer {
    String name;
    Developer(String name) {
        this.name = name;
    }
    public String info() {
        return "Developer: " + this.name;
    }
}

class CompilerEngineer extends Developer {
    String language;
    CompilerEngineer(String name, String language) {
        super(name);
        this.language = language;
    }
    @Override
    public String info() {
        return super.info() + " (" + this.language + ")";
    }
}

public class OOPDemo {
    public static void main(String[] args) {
        ArrayList<CompilerEngineer> list = new ArrayList<CompilerEngineer>();
        list.add(new CompilerEngineer("Muhammed Salah", "Dart & Java"));
        list.add(new CompilerEngineer("Kurd Dev", "Offline AST Engine"));

        for (CompilerEngineer eng : list) {
            System.out.println(eng.info());
        }
    }
}
''',
  };

  @override
  void initState() {
    super.initState();
    _filesMap = Map<String, String>.from(_starterTemplates);
    _codeController = CodeController(
      text: _starterTemplates['Main.java']!,
      language: java,
    );
    _undoStack.add(_codeController.text);
    _codeController.addListener(_onCodeChanged);
    _initFileStorage();
  }

  @override
  void dispose() {
    _codeController.removeListener(_onCodeChanged);
    _codeController.dispose();
    _editorFocusNode.dispose();
    _consoleVersion.dispose();
    super.dispose();
  }

  void _onCodeChanged() {
    if (_isInternalChange) return;
    final current = _codeController.text;
    if (_undoStack.isEmpty || _undoStack.last != current) {
      _undoStack.add(current);
      if (_undoStack.length > 60) _undoStack.removeAt(0);
      _redoStack.clear();
    }
  }

  Future<void> _initFileStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _filesMap = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {
        _filesMap = Map<String, String>.from(_starterTemplates);
      }
    } else {
      _filesMap = Map<String, String>.from(_starterTemplates);
      await _persistFiles();
    }

    if (_filesMap.isEmpty) {
      _filesMap = Map<String, String>.from(_starterTemplates);
      await _persistFiles();
    }

    final initialFile = _filesMap.containsKey('Main.java')
        ? 'Main.java'
        : _fileNames.first;
    _loadFile(initialFile);
  }

  Future<void> _persistFiles() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_filesMap));
  }

  void _loadFile(String fileName) {
    if (!_filesMap.containsKey(fileName)) return;
    final content = _filesMap[fileName]!;
    final oldController = _codeController;
    oldController.removeListener(_onCodeChanged);

    _isInternalChange = true;
    _codeController = CodeController(
      text: content,
      language: java,
    );
    _codeController.addListener(_onCodeChanged);
    _isInternalChange = false;

    _undoStack
      ..clear()
      ..add(content);
    _redoStack.clear();
    setState(() => _activeFileName = fileName);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldController.dispose();
    });
  }

  Future<void> _saveCurrentFile({bool showMessage = true}) async {
    _filesMap[_activeFileName] = _codeController.text;
    await _persistFiles();
    final savedPath =
        await syncFileToDisk(_activeFileName, _codeController.text);
    if (!mounted || !showMessage) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          savedPath != null
              ? (widget.isKurdish
                  ? 'لە بەرنامە و کۆمپیوتەر سەیڤ کرا: $savedPath'
                  : 'Saved to app & disk: $savedPath')
              : (widget.isKurdish
                  ? 'فایلەکە پاشەکەوت کرا'
                  : 'Saved $_activeFileName'),
        ),
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  Future<void> _saveFileAs() async {
    await _saveCurrentFile(showMessage: false);
    final savedPath =
        await saveFileAsToDisk(_activeFileName, _codeController.text);
    if (!mounted || savedPath == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isKurdish
              ? 'وەک فایل سەیڤ کرا: $savedPath'
              : 'Saved as file: $savedPath',
        ),
        duration: const Duration(milliseconds: 1600),
      ),
    );
  }

  Future<void> _createNewFileDialog() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isKurdish ? 'فایلی جاڤای نوێ' : 'New Java File'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'MyClass.java'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(widget.isKurdish ? 'پاشگەزبوونەوە' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(widget.isKurdish ? 'دروستکردن' : 'Create'),
          ),
        ],
      ),
    );

    if (name != null && name.isNotEmpty) {
      final safe = name.replaceAll(RegExp(r'[^a-zA-Z0-9_.]'), '');
      if (safe.isEmpty) return;
      final cleanName = safe.endsWith('.java') ? safe : '$safe.java';
      final className = cleanName.replaceAll('.java', '');
      final content =
          'public class $className {\n    public static void main(String[] args) {\n        System.out.println("Hello from $className!");\n    }\n}\n';
      _filesMap[cleanName] = content;
      await _persistFiles();
      await syncFileToDisk(cleanName, content);
      _loadFile(cleanName);
    }
  }

  Future<void> _renameFileDialog(String oldName) async {
    final ctrl = TextEditingController(text: oldName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isKurdish ? 'گۆڕینی ناوی فایل' : 'Rename File'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(widget.isKurdish ? 'پاشگەزبوونەوە' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(widget.isKurdish ? 'گۆڕین' : 'Rename'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      final safe = newName.replaceAll(RegExp(r'[^a-zA-Z0-9_.]'), '');
      if (safe.isEmpty) return;
      final cleanNew = safe.endsWith('.java') ? safe : '$safe.java';
      if (_filesMap.containsKey(oldName) && oldName != cleanNew) {
        final content = oldName == _activeFileName
            ? _codeController.text
            : _filesMap[oldName]!;
        _filesMap.remove(oldName);
        _filesMap[cleanNew] = content;
        await _persistFiles();
        await syncFileToDisk(cleanNew, content);
        _loadFile(cleanNew);
      }
    }
  }

  Future<void> _deleteFile(String fileName) async {
    if (_filesMap.length <= 1) return;
    _filesMap.remove(fileName);
    await _persistFiles();
    if (_activeFileName == fileName) {
      _loadFile(_fileNames.first);
    } else {
      setState(() {});
    }
  }

  void _undo() {
    if (_undoStack.length > 1) {
      _redoStack.add(_undoStack.removeLast());
      _isInternalChange = true;
      _codeController.text = _undoStack.last;
      _isInternalChange = false;
    }
  }

  void _redo() {
    if (_redoStack.isNotEmpty) {
      final next = _redoStack.removeLast();
      _undoStack.add(next);
      _isInternalChange = true;
      _codeController.text = next;
      _isInternalChange = false;
    }
  }

  void _insertSymbol(String symbol) {
    final text = _codeController.text;
    final sel = _codeController.selection;
    final start = sel.start >= 0 ? sel.start : text.length;
    final end = sel.end >= 0 ? sel.end : text.length;

    String insertText = symbol;
    int cursorOffset = symbol.length;

    if (symbol == 'Tab') {
      insertText = '    ';
      cursorOffset = 4;
    } else if (symbol == 'sout') {
      insertText = 'System.out.println("");';
      cursorOffset = 20;
    } else if (symbol == '{') {
      insertText = '{}';
      cursorOffset = 1;
    } else if (symbol == '(') {
      insertText = '()';
      cursorOffset = 1;
    } else if (symbol == '[') {
      insertText = '[]';
      cursorOffset = 1;
    } else if (symbol == '"') {
      insertText = '""';
      cursorOffset = 1;
    }

    final updated = text.replaceRange(start, end, insertText);
    _codeController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + cursorOffset),
    );
  }

  Future<void> _runJavaCode({bool openSheet = true}) async {
    await _saveCurrentFile(showMessage: false);
    try {
      _interpreter?.stop();
    } catch (_) {}

    _consoleLines.clear();
    _isRunning = true;
    _isAwaitingScannerInput = false;
    _refreshConsole();

    if (openSheet) {
      _openConsoleBottomSheet();
    }

    final interpreter = JavaInterpreter(
      onOutput: (text, {bool isError = false}) {
        if (!mounted) return;
        _consoleLines.add(ConsoleLine(text: text, isError: isError));
        _refreshConsole();
      },
      onInputStateChanged: (awaiting) {
        if (!mounted) return;
        _isAwaitingScannerInput = awaiting;
        _refreshConsole();
      },
    );
    _interpreter = interpreter;

    try {
      final tokens = JavaLexer(_codeController.text).tokenize();
      final ast = JavaParser(tokens).parse();
      await interpreter.execute(ast);
    } catch (e) {
      if (mounted) {
        _consoleLines.add(ConsoleLine(text: '\n$e\n', isError: true));
        _refreshConsole();
      }
    } finally {
      if (mounted) {
        _isRunning = false;
        _isAwaitingScannerInput = false;
        _refreshConsole();
      }
    }
  }

  void _openConsoleBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ValueListenableBuilder<int>(
        valueListenable: _consoleVersion,
        builder: (context, _, __) {
          return ConsoleSheet(
            isDarkMode: widget.isDarkMode,
            isKurdish: widget.isKurdish,
            isRunning: _isRunning,
            isAwaitingInput: _isAwaitingScannerInput,
            lines: List<ConsoleLine>.from(_consoleLines),
            onRun: () => _runJavaCode(openSheet: false),
            onStop: () {
              try {
                _interpreter?.stop();
              } catch (_) {}
              _isRunning = false;
              _isAwaitingScannerInput = false;
              _consoleLines.add(ConsoleLine(text: '\n[Stopped]\n', isError: true));
              _refreshConsole();
            },
            onClear: () {
              _consoleLines.clear();
              _refreshConsole();
            },
            onSubmitInput: (value) {
              _consoleLines.add(ConsoleLine(text: '$value\n', isUserInput: true));
              _refreshConsole();
              _interpreter?.submitScannerInput(value);
            },
          );
        },
      ),
    );
  }

  void _showAboutCreatorDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'Kurd IDE',
      applicationVersion: '1.0.0 (Offline Engine)',
      children: const [
        Text('Created by Muhammed Salah'),
        SizedBox(height: 8),
        Text(
          '100% Offline Pure-Dart Java Lexer, AST Parser, and Async Interpreter supporting OOP, inheritance, arrays, ArrayList, and interactive Scanner input.',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final symbols = [
      'Tab', '{', '}', '(', ')', '[', ']', ';', '"', '=', '<', '>', '!', '.', 'sout'
    ];
    final names = _fileNames;

    // Prevent iPhone Safari auto-zoom (< 16px) from shifting tap coordinates
    final bool isIosWeb = kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final double effectiveFontSize =
        isIosWeb && widget.fontSize < 16.0 ? 16.0 : widget.fontSize;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          _activeFileName,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: widget.isKurdish ? 'گەڕانەوە' : 'Undo',
            icon: const Icon(Icons.undo, size: 19),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            visualDensity: VisualDensity.compact,
            onPressed: _undo,
          ),
          IconButton(
            tooltip: widget.isKurdish ? 'پێشخستن' : 'Redo',
            icon: const Icon(Icons.redo, size: 19),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            visualDensity: VisualDensity.compact,
            onPressed: _redo,
          ),
          IconButton(
            tooltip: widget.isKurdish ? 'بچووککردنی فۆنت' : 'Decrease Font',
            icon: const Icon(Icons.text_decrease, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            visualDensity: VisualDensity.compact,
            onPressed: () => widget.onChangeFontSize(widget.fontSize - 1),
          ),
          IconButton(
            tooltip: widget.isKurdish ? 'گەورەکردنی فۆنت' : 'Increase Font',
            icon: const Icon(Icons.text_increase, size: 18),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            visualDensity: VisualDensity.compact,
            onPressed: () => widget.onChangeFontSize(widget.fontSize + 1),
          ),
          IconButton(
            tooltip: widget.isKurdish ? 'پاشەکەوتکردن' : 'Save',
            icon: const Icon(Icons.save_outlined, size: 19),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            visualDensity: VisualDensity.compact,
            onPressed: () => _saveCurrentFile(),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4.0, right: 6.0),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                minimumSize: const Size(0, 34),
              ),
              onPressed: () => _runJavaCode(openSheet: true),
              icon: const Icon(Icons.play_arrow, size: 16),
              label: Text(
                widget.isKurdish ? 'کارپێکردن' : 'Run',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: const Color(0xFF007ACC),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Kurd IDE',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Offline Java IDE',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.add_box_outlined),
                title: Text(widget.isKurdish ? 'فایلی جاڤای نوێ' : 'New Java File'),
                onTap: () {
                  Navigator.pop(context);
                  _createNewFileDialog();
                },
              ),
              ListTile(
                leading: const Icon(Icons.save_as_outlined),
                title: Text(widget.isKurdish
                    ? 'پاشەکەوتکردن وەک فایل (.java)'
                    : 'Save As File (.java)'),
                onTap: () {
                  Navigator.pop(context);
                  _saveFileAs();
                },
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: names.length,
                  itemBuilder: (ctx, i) {
                    final name = names[i];
                    final isSelected = name == _activeFileName;
                    return ListTile(
                      selected: isSelected,
                      leading: const Icon(Icons.code, size: 20),
                      title: Text(name, style: const TextStyle(fontFamily: 'monospace')),
                      onTap: () {
                        Navigator.pop(context);
                        _saveCurrentFile(showMessage: false);
                        _loadFile(name);
                      },
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) {
                          if (action == 'rename') _renameFileDialog(name);
                          if (action == 'delete') _deleteFile(name);
                          if (action == 'share') {
                            Share.share(_filesMap[name] ?? '', subject: name);
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'rename',
                            child: Text(widget.isKurdish ? 'گۆڕینی ناو' : 'Rename'),
                          ),
                          PopupMenuItem(
                            value: 'share',
                            child: Text(widget.isKurdish ? 'هاوبەشکردن' : 'Share Code'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(widget.isKurdish ? 'سڕینەوە' : 'Delete'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode),
                title: Text(
                  widget.isDarkMode
                      ? (widget.isKurdish ? 'دۆخی ڕووناک (Light+)' : 'Switch to Light Mode')
                      : (widget.isKurdish ? 'دۆخی تاریک (Dark+)' : 'Switch to VS Code Dark+'),
                ),
                onTap: widget.onToggleTheme,
              ),
              ListTile(
                leading: const Icon(Icons.translate),
                title: Text(widget.isKurdish ? 'Language: English' : 'زمان: کوردی (سۆرانی)'),
                onTap: widget.onToggleLanguage,
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(widget.isKurdish ? 'دەربارەی بەرنامە' : 'About Kurd IDE'),
                onTap: _showAboutCreatorDialog,
              ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                color: widget.isDarkMode ? const Color(0xFF181818) : const Color(0xFFEAEAEA),
                child: const Text(
                  'Created by Muhammed Salah',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: CodeTheme(
                data: CodeThemeData(
                  styles: widget.isDarkMode ? _vsCodeDarkSyntax : _vsCodeLightSyntax,
                ),
                // iPhone/iPad fix: put the caret exactly under the finger
                // and override late iOS WebKit word-edge caret snapping.
                child: PreciseTapCaret(
                  controller: _codeController,
                  focusNode: _editorFocusNode,
                  child: CodeField(
                    key: ValueKey(_activeFileName),
                    controller: _codeController,
                    focusNode: _editorFocusNode,
                    gutterStyle: const GutterStyle(
                      showLineNumbers: true,
                      showErrors: false,
                      showFoldingHandles: false,
                    ),
                    textStyle: TextStyle(
                      fontFamily: 'Menlo',
                      fontFamilyFallback: const ['Courier New', 'monospace'],
                      fontSize: effectiveFontSize,
                      height: 1.45,
                      fontWeight: FontWeight.normal,
                      fontStyle: FontStyle.normal,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: widget.isDarkMode ? const Color(0xFF252526) : const Color(0xFFF3F3F3),
                border: Border(
                  top: BorderSide(
                    color: widget.isDarkMode ? const Color(0xFF333333) : const Color(0xFFE0E0E0),
                  ),
                ),
              ),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                itemCount: symbols.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (ctx, idx) {
                  final sym = symbols[idx];
                  final isSpecial = sym == 'Tab' || sym == 'sout';
                  return InkWell(
                    onTap: () => _insertSymbol(sym),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSpecial
                            ? const Color(0xFF007ACC)
                            : (widget.isDarkMode
                                ? const Color(0xFF333337)
                                : const Color(0xFFFFFFFF)),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        sym,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSpecial
                              ? Colors.white
                              : (widget.isDarkMode ? Colors.white : Colors.black87),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const Map<String, TextStyle> _vsCodeDarkSyntax = {
    'root': TextStyle(backgroundColor: Color(0xFF1E1E1E), color: Color(0xFFD4D4D4)),
    'keyword': TextStyle(color: Color(0xFF569CD6)),
    'built_in': TextStyle(color: Color(0xFF4EC9B0)),
    'type': TextStyle(color: Color(0xFF4EC9B0)),
    'literal': TextStyle(color: Color(0xFF569CD6)),
    'number': TextStyle(color: Color(0xFFB5CEA8)),
    'string': TextStyle(color: Color(0xFFCE9178)),
    'comment': TextStyle(color: Color(0xFF6A9955)),
    'title': TextStyle(color: Color(0xFFDCDCAA)),
  };

  static const Map<String, TextStyle> _vsCodeLightSyntax = {
    'root': TextStyle(backgroundColor: Color(0xFFFFFFFF), color: Color(0xFF1E1E1E)),
    'keyword': TextStyle(color: Color(0xFF0000FF)),
    'built_in': TextStyle(color: Color(0xFF267F99)),
    'type': TextStyle(color: Color(0xFF267F99)),
    'literal': TextStyle(color: Color(0xFF0000FF)),
    'number': TextStyle(color: Color(0xFF098658)),
    'string': TextStyle(color: Color(0xFFA31515)),
    'comment': TextStyle(color: Color(0xFF008000)),
    'title': TextStyle(color: Color(0xFF795E26)),
  };
}
