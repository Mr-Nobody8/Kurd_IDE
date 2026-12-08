// lib/engine/interpreter.dart
// Kurd Java IDE - Created by Muhammed Salah

import 'dart:async';
import 'dart:math' as math;
import 'parser.dart';

class JavaRuntimeException implements Exception {
  final String message;
  final int line;
  JavaRuntimeException(this.message, this.line);

  @override
  String toString() => 'RuntimeError [Line $line]: $message';
}

class _ReturnSignal {
  final Object? value;
  _ReturnSignal(this.value);
}

class _BreakSignal {}
class _ContinueSignal {}
class _StopSignal {}

class Environment {
  final Map<String, Object?> _values = {};
  final Environment? parent;

  Environment([this.parent]);

  void define(String name, Object? value) {
    _values[name] = value;
  }

  bool has(String name) {
    if (_values.containsKey(name)) return true;
    return parent?.has(name) ?? false;
  }

  Object? get(String name, int line) {
    if (_values.containsKey(name)) return _values[name];
    if (parent != null) return parent!.get(name, line);
    throw JavaRuntimeException("Undefined variable '$name'", line);
  }

  void assign(String name, Object? value, int line) {
    if (_values.containsKey(name)) {
      _values[name] = value;
      return;
    }
    if (parent != null) {
      parent!.assign(name, value, line);
      return;
    }
    throw JavaRuntimeException("Undefined variable '$name'", line);
  }
}

class JavaObjectInstance {
  final String className;
  final Map<String, Object?> fields = {};
  JavaObjectInstance(this.className);
}

class JavaScannerInstance {}

class JavaClassRef {
  final String name;
  JavaClassRef(this.name);
}

class JavaSystemOutRef {}

class JavaInterpreter {
  final void Function(String text, {bool isError}) onOutput;
  final void Function(bool awaitingInput) onInputStateChanged;

  final Map<String, ClassDeclNode> _classes = {};
  final Map<String, Map<String, Object?>> _staticFields = {};
  final List<String> _scannerTokenQueue = [];

  Completer<String>? _activeInputCompleter;
  bool _stopped = false;
  int _tickCount = 0;

  JavaInterpreter({
    required this.onOutput,
    required this.onInputStateChanged,
  });

  /// Resolves the active Scanner Completer<String> when the user presses Enter in the Console.
  void submitScannerInput(String line) {
    if (_activeInputCompleter != null && !_activeInputCompleter!.isCompleted) {
      onInputStateChanged(false);
      _activeInputCompleter!.complete(line);
      _activeInputCompleter = null;
    }
  }

  /// Stops execution immediately (cancels infinite loops or pending Scanner input).
  void stop() {
    _stopped = true;
    if (_activeInputCompleter != null && !_activeInputCompleter!.isCompleted) {
      onInputStateChanged(false);
      _activeInputCompleter!.completeError(_StopSignal());
      _activeInputCompleter = null;
    }
  }

  Future<String> _awaitScannerLine() async {
    _activeInputCompleter = Completer<String>();
    onInputStateChanged(true);
    return await _activeInputCompleter!.future;
  }

  Future<void> _checkTick() async {
    if (_stopped) throw _StopSignal();
    _tickCount++;
    if (_tickCount % 250 == 0) {
      await Future<void>.delayed(Duration.zero);
      if (_stopped) throw _StopSignal();
    }
  }

  Future<void> execute(ProgramNode program) async {
    _stopped = false;
    _tickCount = 0;
    _scannerTokenQueue.clear();
    _classes.clear();
    _staticFields.clear();

    if (program.classes.isEmpty) {
      throw JavaRuntimeException('No class found in file', 1);
    }

    for (final cls in program.classes) {
      _classes[cls.name] = cls;
      _staticFields[cls.name] = {};
    }

    for (final cls in program.classes) {
      final env = Environment();
      for (final field in cls.fields) {
        if (field.isStatic) {
          final val = field.initializer != null
              ? await _evalExpr(field.initializer!, env, null, cls.name)
              : _defaultValue(field.typeName);
          _staticFields[cls.name]![field.name] = val;
        }
      }
    }

    ClassDeclNode? mainClass;
    MethodDeclNode? mainMethod;
    for (final cls in program.classes) {
      for (final m in cls.methods) {
        if (m.name == 'main' && m.isStatic) {
          mainClass = cls;
          mainMethod = m;
          break;
        }
      }
      if (mainMethod != null) break;
    }

    if (mainClass == null || mainMethod == null) {
      throw JavaRuntimeException(
        'Main method not found. Define: public static void main(String[] args)',
        program.classes.first.line,
      );
    }

    final mainEnv = Environment();
    if (mainMethod.params.isNotEmpty) {
      mainEnv.define(mainMethod.params.first.name, <Object?>[]);
    }

    try {
      await _execBlock(mainMethod.body, mainEnv, null, mainClass.name);
    } on _ReturnSignal {
      return;
    } on _StopSignal {
      onOutput('\n[Execution stopped by user]\n', isError: true);
    }
  }

  Object? _defaultValue(String typeName) {
    if (typeName.endsWith('[]')) return null;
    switch (typeName) {
      case 'int':
      case 'long':
      case 'short':
      case 'byte':
        return 0;
      case 'double':
      case 'float':
        return 0.0;
      case 'boolean':
        return false;
      case 'char':
        return '';
      default:
        return null;
    }
  }

  Object? _coerce(Object? value, String typeName) {
    if (value == null) return null;
    if ((typeName == 'int' || typeName == 'long') && value is num) {
      return value.toInt();
    }
    if ((typeName == 'double' || typeName == 'float') && value is num) {
      return value.toDouble();
    }
    if (typeName == 'char' && value is num) {
      return String.fromCharCode(value.toInt());
    }
    return value;
  }

  Future<void> _execBlock(
    BlockStmtNode block,
    Environment env,
    JavaObjectInstance? thisObj,
    String currentClass,
  ) async {
    for (final stmt in block.statements) {
      await _execStmt(stmt, env, thisObj, currentClass);
    }
  }

  Future<void> _execStmt(
    StmtNode stmt,
    Environment env,
    JavaObjectInstance? thisObj,
    String currentClass,
  ) async {
    await _checkTick();

    if (stmt is BlockStmtNode) {
      await _execBlock(stmt, Environment(env), thisObj, currentClass);
    } else if (stmt is VarDeclStmtNode) {
      for (final decl in stmt.declarations) {
        final raw = decl.initializer != null
            ? await _evalExpr(decl.initializer!, env, thisObj, currentClass)
            : _defaultValue(stmt.typeName);
        env.define(decl.name, _coerce(raw, stmt.typeName));
      }
    } else if (stmt is IfStmtNode) {
      final cond = await _evalExpr(stmt.condition, env, thisObj, currentClass);
      if (cond == true) {
        await _execStmt(stmt.thenBranch, env, thisObj, currentClass);
      } else if (stmt.elseBranch != null) {
        await _execStmt(stmt.elseBranch!, env, thisObj, currentClass);
      }
    } else if (stmt is SwitchStmtNode) {
      final switchVal = await _evalExpr(stmt.expression, env, thisObj, currentClass);
      final switchEnv = Environment(env);
      bool matched = false;
      int defaultIdx = -1;

      for (int i = 0; i < stmt.cases.length; i++) {
        final c = stmt.cases[i];
        if (c.value == null) {
          defaultIdx = i;
          continue;
        }
        if (!matched) {
          final caseVal = await _evalExpr(c.value!, switchEnv, thisObj, currentClass);
          if (switchVal == caseVal) matched = true;
        }
        if (matched) {
          try {
            for (final s in c.statements) {
              await _execStmt(s, switchEnv, thisObj, currentClass);
            }
          } on _BreakSignal {
            return;
          }
        }
      }
      if (!matched && defaultIdx != -1) {
        for (int i = defaultIdx; i < stmt.cases.length; i++) {
          try {
            for (final s in stmt.cases[i].statements) {
              await _execStmt(s, switchEnv, thisObj, currentClass);
            }
          } on _BreakSignal {
            return;
          }
        }
      }
    } else if (stmt is ForStmtNode) {
      final forEnv = Environment(env);
      if (stmt.init != null) {
        await _execStmt(stmt.init!, forEnv, thisObj, currentClass);
      }
      while (true) {
        await _checkTick();
        if (stmt.condition != null) {
          final cond = await _evalExpr(stmt.condition!, forEnv, thisObj, currentClass);
          if (cond != true) break;
        }
        try {
          await _execStmt(stmt.body, Environment(forEnv), thisObj, currentClass);
        } on _BreakSignal {
          break;
        } on _ContinueSignal {
          // continue to update
        }
        for (final u in stmt.update) {
          await _evalExpr(u, forEnv, thisObj, currentClass);
        }
      }
    } else if (stmt is ForEachStmtNode) {
      final iterable = await _evalExpr(stmt.iterable, env, thisObj, currentClass);
      if (iterable is! List) {
        throw JavaRuntimeException('For-each target must be an Array or ArrayList', stmt.line);
      }
      for (final item in iterable) {
        await _checkTick();
        final loopEnv = Environment(env);
        loopEnv.define(stmt.varName, _coerce(item, stmt.typeName));
        try {
          await _execStmt(stmt.body, loopEnv, thisObj, currentClass);
        } on _BreakSignal {
          break;
        } on _ContinueSignal {
          continue;
        }
      }
    } else if (stmt is WhileStmtNode) {
      while (true) {
        await _checkTick();
        final cond = await _evalExpr(stmt.condition, env, thisObj, currentClass);
        if (cond != true) break;
        try {
          await _execStmt(stmt.body, Environment(env), thisObj, currentClass);
        } on _BreakSignal {
          break;
        } on _ContinueSignal {
          continue;
        }
      }
    } else if (stmt is DoWhileStmtNode) {
      do {
        await _checkTick();
        try {
          await _execStmt(stmt.body, Environment(env), thisObj, currentClass);
        } on _BreakSignal {
          break;
        } on _ContinueSignal {
          // check condition
        }
        final cond = await _evalExpr(stmt.condition, env, thisObj, currentClass);
        if (cond != true) break;
      } while (true);
    } else if (stmt is TryCatchStmtNode) {
      try {
        await _execBlock(stmt.tryBlock, Environment(env), thisObj, currentClass);
      } catch (e) {
        if (e is _ReturnSignal || e is _BreakSignal || e is _ContinueSignal || e is _StopSignal) {
          rethrow;
        }
        if (stmt.catchBlock != null && stmt.catchVar != null) {
          final catchEnv = Environment(env);
          catchEnv.define(stmt.catchVar!, e.toString());
          await _execBlock(stmt.catchBlock!, catchEnv, thisObj, currentClass);
        } else {
          rethrow;
        }
      } finally {
        if (stmt.finallyBlock != null) {
          await _execBlock(stmt.finallyBlock!, Environment(env), thisObj, currentClass);
        }
      }
    } else if (stmt is ReturnStmtNode) {
      final val = stmt.value != null
          ? await _evalExpr(stmt.value!, env, thisObj, currentClass)
          : null;
      throw _ReturnSignal(val);
    } else if (stmt is BreakStmtNode) {
      throw _BreakSignal();
    } else if (stmt is ContinueStmtNode) {
      throw _ContinueSignal();
    } else if (stmt is ThrowStmtNode) {
      final val = await _evalExpr(stmt.value, env, thisObj, currentClass);
      throw JavaRuntimeException(val.toString(), stmt.line);
    } else if (stmt is ExprStmtNode) {
      await _evalExpr(stmt.expression, env, thisObj, currentClass);
    }
  }

  Future<Object?> _evalExpr(
    ExprNode expr,
    Environment env,
    JavaObjectInstance? thisObj,
    String currentClass,
  ) async {
    await _checkTick();

    if (expr is LiteralExprNode) return expr.value;
    if (expr is ThisExprNode) {
      if (thisObj == null) {
        throw JavaRuntimeException("Cannot use 'this' in a static context", expr.line);
      }
      return thisObj;
    }
    if (expr is SuperExprNode) {
      if (thisObj == null) {
        throw JavaRuntimeException("Cannot use 'super' in a static context", expr.line);
      }
      if (expr.args != null) {
        final cls = _classes[currentClass];
        if (cls?.superClass != null) {
          final args = <Object?>[];
          for (final a in expr.args!) {
            args.add(await _evalExpr(a, env, thisObj, currentClass));
          }
          await _invokeConstructor(cls!.superClass!, thisObj, args, expr.line);
        }
      }
      return thisObj;
    }
    if (expr is IdentifierExprNode) {
      if (env.has(expr.name)) return env.get(expr.name, expr.line);
      if (thisObj != null && thisObj.fields.containsKey(expr.name)) {
        return thisObj.fields[expr.name];
      }
      if (_staticFields[currentClass]?.containsKey(expr.name) ?? false) {
        return _staticFields[currentClass]![expr.name];
      }
      if (_classes.containsKey(expr.name) ||
          ['System', 'Math', 'Integer', 'Double', 'String'].contains(expr.name)) {
        return JavaClassRef(expr.name);
      }
      throw JavaRuntimeException("Cannot find symbol '${expr.name}'", expr.line);
    }
    if (expr is AssignExprNode) {
      final rightVal = await _evalExpr(expr.value, env, thisObj, currentClass);
      return await _applyAssign(expr.target, expr.operator, rightVal, env, thisObj, currentClass, expr.line);
    }
    if (expr is TernaryExprNode) {
      final cond = await _evalExpr(expr.condition, env, thisObj, currentClass);
      return cond == true
          ? await _evalExpr(expr.thenExpr, env, thisObj, currentClass)
          : await _evalExpr(expr.elseExpr, env, thisObj, currentClass);
    }
    if (expr is UnaryExprNode) {
      final v = await _evalExpr(expr.operand, env, thisObj, currentClass);
      if (expr.operator == '!') return !(v == true);
      if (expr.operator == '-' && v is num) return -v;
      if (expr.operator == '+' && v is num) return v;
      throw JavaRuntimeException("Invalid unary operator '${expr.operator}'", expr.line);
    }
    if (expr is UpdateExprNode) {
      final cur = await _evalExpr(expr.operand, env, thisObj, currentClass) as num;
      final next = expr.operator == '++' ? cur + 1 : cur - 1;
      await _applyAssign(expr.operand, '=', next, env, thisObj, currentClass, expr.line);
      return expr.prefix ? next : cur;
    }
    if (expr is CastExprNode) {
      final v = await _evalExpr(expr.operand, env, thisObj, currentClass);
      return _coerce(v, expr.targetType);
    }
    if (expr is BinaryExprNode) {
      if (expr.operator == '&&') {
        final l = await _evalExpr(expr.left, env, thisObj, currentClass);
        if (l != true) return false;
        return (await _evalExpr(expr.right, env, thisObj, currentClass)) == true;
      }
      if (expr.operator == '||') {
        final l = await _evalExpr(expr.left, env, thisObj, currentClass);
        if (l == true) return true;
        return (await _evalExpr(expr.right, env, thisObj, currentClass)) == true;
      }
      final l = await _evalExpr(expr.left, env, thisObj, currentClass);
      final r = await _evalExpr(expr.right, env, thisObj, currentClass);
      return _evalBinary(l, expr.operator, r, expr.line);
    }
    if (expr is ArrayInitExprNode) {
      final list = <Object?>[];
      for (final e in expr.elements) {
        list.add(await _evalExpr(e, env, thisObj, currentClass));
      }
      return list;
    }
    if (expr is NewArrayExprNode) {
      if (expr.initializer != null) {
        return await _evalExpr(expr.initializer!, env, thisObj, currentClass);
      }
      final len = (await _evalExpr(expr.dimensions.first, env, thisObj, currentClass) as num).toInt();
      return List<Object?>.filled(len, _defaultValue(expr.elementType), growable: true);
    }
    if (expr is ArrayAccessExprNode) {
      final arr = await _evalExpr(expr.array, env, thisObj, currentClass);
      final idx = (await _evalExpr(expr.index, env, thisObj, currentClass) as num).toInt();
      if (arr is List) {
        if (idx < 0 || idx >= arr.length) {
          throw JavaRuntimeException('ArrayIndexOutOfBoundsException: $idx', expr.line);
        }
        return arr[idx];
      }
      throw JavaRuntimeException('Target is not an array', expr.line);
    }
    if (expr is MemberAccessExprNode) {
      final target = await _evalExpr(expr.object, env, thisObj, currentClass);
      if (target is List && expr.property == 'length') return target.length;
      if (target is JavaClassRef && target.name == 'System' && expr.property == 'out') {
        return JavaSystemOutRef();
      }
      if (target is JavaClassRef && target.name == 'System' && expr.property == 'in') {
        return 'System.in';
      }
      if (target is JavaClassRef && target.name == 'Math') {
        if (expr.property == 'PI') return math.pi;
        if (expr.property == 'E') return math.e;
      }
      if (target is JavaObjectInstance && target.fields.containsKey(expr.property)) {
        return target.fields[expr.property];
      }
      throw JavaRuntimeException("Unknown property '${expr.property}'", expr.line);
    }
    if (expr is NewObjectExprNode) {
      final args = <Object?>[];
      for (final a in expr.args) {
        args.add(await _evalExpr(a, env, thisObj, currentClass));
      }
      return await _instantiate(expr.className, args, expr.line);
    }
    if (expr is CallExprNode) {
      final args = <Object?>[];
      for (final a in expr.args) {
        args.add(await _evalExpr(a, env, thisObj, currentClass));
      }
      if (expr.callee == null) {
        return await _invokeUserMethod(currentClass, thisObj, expr.methodName, args, expr.line);
      }
      if (expr.callee is SuperExprNode) {
        final superCls = _classes[currentClass]?.superClass;
        if (superCls == null) {
          throw JavaRuntimeException('No superclass for super call', expr.line);
        }
        return await _invokeUserMethod(superCls, thisObj, expr.methodName, args, expr.line);
      }
      final target = await _evalExpr(expr.callee!, env, thisObj, currentClass);
      return await _invokeTargetMethod(target, expr.methodName, args, expr.line);
    }
    throw JavaRuntimeException('Unsupported expression', expr.line);
  }

  Future<Object?> _applyAssign(
    ExprNode target,
    String op,
    Object? rightVal,
    Environment env,
    JavaObjectInstance? thisObj,
    String currentClass,
    int line,
  ) async {
    Object? combine(Object? oldVal) {
      if (op == '=') return rightVal;
      final baseOp = op.substring(0, op.length - 1);
      return _evalBinary(oldVal, baseOp, rightVal, line);
    }

    if (target is IdentifierExprNode) {
      if (env.has(target.name)) {
        final next = combine(env.get(target.name, line));
        env.assign(target.name, next, line);
        return next;
      }
      if (thisObj != null && thisObj.fields.containsKey(target.name)) {
        final next = combine(thisObj.fields[target.name]);
        thisObj.fields[target.name] = next;
        return next;
      }
      throw JavaRuntimeException("Undefined variable '${target.name}'", line);
    }
    if (target is MemberAccessExprNode) {
      final obj = await _evalExpr(target.object, env, thisObj, currentClass);
      if (obj is JavaObjectInstance) {
        final next = combine(obj.fields[target.property]);
        obj.fields[target.property] = next;
        return next;
      }
    }
    if (target is ArrayAccessExprNode) {
      final arr = await _evalExpr(target.array, env, thisObj, currentClass) as List;
      final idx = (await _evalExpr(target.index, env, thisObj, currentClass) as num).toInt();
      final next = combine(arr[idx]);
      arr[idx] = next;
      return next;
    }
    throw JavaRuntimeException('Invalid assignment target', line);
  }

  Object? _evalBinary(Object? left, String op, Object? right, int line) {
    if (op == '+') {
      if (left is String || right is String) {
        return '${left ?? "null"}${right ?? "null"}';
      }
      return (left as num) + (right as num);
    }
    if (op == '==') return left == right;
    if (op == '!=') return left != right;

    final l = left as num;
    final r = right as num;
    switch (op) {
      case '-':
        return l - r;
      case '*':
        return l * r;
      case '/':
        if (r == 0) throw JavaRuntimeException('ArithmeticException: / by zero', line);
        if (l is int && r is int) return l ~/ r;
        return l / r;
      case '%':
        if (r == 0) throw JavaRuntimeException('ArithmeticException: % by zero', line);
        return l % r;
      case '<':
        return l < r;
      case '>':
        return l > r;
      case '<=':
        return l <= r;
      case '>=':
        return l >= r;
      default:
        throw JavaRuntimeException("Unsupported operator '$op'", line);
    }
  }

  Future<Object?> _instantiate(String className, List<Object?> args, int line) async {
    final clean = className.replaceAll(RegExp(r'<.*>$'), '');
    if (clean == 'Scanner' || clean == 'java.util.Scanner') {
      return JavaScannerInstance();
    }
    if (clean == 'ArrayList' || clean == 'java.util.ArrayList') {
      return <Object?>[];
    }
    final cls = _classes[clean];
    if (cls == null) {
      throw JavaRuntimeException("Class '$clean' not found", line);
    }
    final instance = JavaObjectInstance(clean);
    await _initFields(clean, instance);
    await _invokeConstructor(clean, instance, args, line);
    return instance;
  }

  Future<void> _initFields(String className, JavaObjectInstance instance) async {
    final cls = _classes[className];
    if (cls == null) return;
    if (cls.superClass != null) {
      await _initFields(cls.superClass!, instance);
    }
    final env = Environment();
    for (final f in cls.fields) {
      if (!f.isStatic) {
        instance.fields[f.name] = f.initializer != null
            ? await _evalExpr(f.initializer!, env, instance, className)
            : _defaultValue(f.typeName);
      }
    }
  }

  Future<void> _invokeConstructor(
    String className,
    JavaObjectInstance instance,
    List<Object?> args,
    int line,
  ) async {
    final cls = _classes[className];
    if (cls == null || cls.constructors.isEmpty) return;
    final ctor = cls.constructors.firstWhere(
      (c) => c.params.length == args.length,
      orElse: () => throw JavaRuntimeException("No matching constructor for '$className'", line),
    );
    final env = Environment();
    for (int i = 0; i < ctor.params.length; i++) {
      env.define(ctor.params[i].name, _coerce(args[i], ctor.params[i].typeName));
    }
    try {
      await _execBlock(ctor.body, env, instance, className);
    } on _ReturnSignal {
      return;
    }
  }

  Future<Object?> _invokeTargetMethod(
    Object? target,
    String methodName,
    List<Object?> args,
    int line,
  ) async {
    if (target is JavaSystemOutRef) {
      if (methodName == 'println') {
        onOutput('${args.isNotEmpty ? args.first : ""}\n');
        return null;
      }
      if (methodName == 'print') {
        onOutput('${args.isNotEmpty ? args.first : ""}');
        return null;
      }
      if (methodName == 'printf') {
        if (args.isEmpty) return null;
        onOutput(_formatPrintf(args.first.toString(), args.sublist(1)));
        return null;
      }
    }

    if (target is JavaScannerInstance) {
      if (methodName == 'close') return null;
      if (methodName == 'nextLine') {
        if (_scannerTokenQueue.isNotEmpty) {
          final rest = _scannerTokenQueue.join(' ');
          _scannerTokenQueue.clear();
          return rest;
        }
        return await _awaitScannerLine();
      }
      while (_scannerTokenQueue.isEmpty) {
        final raw = await _awaitScannerLine();
        final parts = raw.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
        _scannerTokenQueue.addAll(parts);
      }
      final tok = _scannerTokenQueue.removeAt(0);
      if (methodName == 'next') return tok;
      if (methodName == 'nextInt') {
        final parsed = int.tryParse(tok);
        if (parsed == null) {
          throw JavaRuntimeException('InputMismatchException: Expected int, got "$tok"', line);
        }
        return parsed;
      }
      if (methodName == 'nextDouble') {
        final parsed = double.tryParse(tok);
        if (parsed == null) {
          throw JavaRuntimeException('InputMismatchException: Expected double, got "$tok"', line);
        }
        return parsed;
      }
    }

    if (target is List) {
      switch (methodName) {
        case 'add':
          target.add(args.first);
          return true;
        case 'get':
          return target[(args.first as num).toInt()];
        case 'set':
          target[(args[0] as num).toInt()] = args[1];
          return null;
        case 'remove':
          return target.removeAt((args.first as num).toInt());
        case 'size':
          return target.length;
        case 'clear':
          target.clear();
          return null;
        case 'isEmpty':
          return target.isEmpty;
      }
    }

    if (target is String) {
      switch (methodName) {
        case 'length':
          return target.length;
        case 'toUpperCase':
          return target.toUpperCase();
        case 'toLowerCase':
          return target.toLowerCase();
        case 'trim':
          return target.trim();
        case 'charAt':
          return target[(args.first as num).toInt()];
        case 'substring':
          return args.length == 1
              ? target.substring((args[0] as num).toInt())
              : target.substring((args[0] as num).toInt(), (args[1] as num).toInt());
        case 'contains':
          return target.contains(args.first.toString());
        case 'equals':
          return target == args.first;
        case 'replace':
          return target.replaceAll(args[0].toString(), args[1].toString());
      }
    }

    if (target is JavaClassRef) {
      if (target.name == 'Math') {
        final a = (args.isNotEmpty ? args[0] as num : 0).toDouble();
        final b = (args.length > 1 ? args[1] as num : 0).toDouble();
        switch (methodName) {
          case 'abs':
            return (args.first as num).abs();
          case 'max':
            return math.max(args[0] as num, args[1] as num);
          case 'min':
            return math.min(args[0] as num, args[1] as num);
          case 'pow':
            return math.pow(a, b).toDouble();
          case 'sqrt':
            return math.sqrt(a);
          case 'round':
            return a.round();
          case 'floor':
            return a.floorToDouble();
          case 'ceil':
            return a.ceilToDouble();
          case 'random':
            return math.Random().nextDouble();
        }
      }
      if (target.name == 'Integer' && methodName == 'parseInt') {
        return int.parse(args.first.toString().trim());
      }
      if (target.name == 'Double' && methodName == 'parseDouble') {
        return double.parse(args.first.toString().trim());
      }
      if (_classes.containsKey(target.name)) {
        return await _invokeUserMethod(target.name, null, methodName, args, line);
      }
    }

    if (target is JavaObjectInstance) {
      return await _invokeUserMethod(target.className, target, methodName, args, line);
    }

    throw JavaRuntimeException("Unknown method '$methodName'", line);
  }

  Future<Object?> _invokeUserMethod(
    String className,
    JavaObjectInstance? instance,
    String methodName,
    List<Object?> args,
    int line,
  ) async {
    String? curr = className;
    MethodDeclNode? found;
    String? ownerClass;

    while (curr != null) {
      final cls = _classes[curr];
      if (cls == null) break;
      for (final m in cls.methods) {
        if (m.name == methodName && m.params.length == args.length) {
          found = m;
          ownerClass = curr;
          break;
        }
      }
      if (found != null) break;
      curr = cls.superClass;
    }

    if (found == null || ownerClass == null) {
      throw JavaRuntimeException("Method '$methodName' not found in '$className'", line);
    }

    final env = Environment();
    for (int i = 0; i < found.params.length; i++) {
      env.define(found.params[i].name, _coerce(args[i], found.params[i].typeName));
    }

    try {
      await _execBlock(found.body, env, instance, ownerClass);
      return null;
    } on _ReturnSignal catch (ret) {
      return _coerce(ret.value, found.returnType);
    }
  }

  String _formatPrintf(String fmt, List<Object?> args) {
    int idx = 0;
    return fmt.replaceAllMapped(RegExp(r'%(?:\.(\d+))?([sdfc%n])'), (m) {
      final prec = m.group(1);
      final spec = m.group(2);
      if (spec == '%') return '%';
      if (spec == 'n') return '\n';
      final arg = idx < args.length ? args[idx++] : '';
      if (spec == 'd') return ((arg as num?)?.toInt() ?? 0).toString();
      if (spec == 'f') {
        final p = prec != null ? int.parse(prec) : 6;
        return ((arg as num?)?.toDouble() ?? 0.0).toStringAsFixed(p);
      }
      return arg.toString();
    });
  }
}
