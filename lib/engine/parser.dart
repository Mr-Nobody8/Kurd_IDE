// lib/engine/parser.dart
// Kurd Java IDE - Created by Muhammed Salah

import 'lexer.dart';

class ProgramNode {
  final List<String> imports;
  final List<ClassDeclNode> classes;
  ProgramNode({required this.imports, required this.classes});
}

class ClassDeclNode {
  final String name;
  final String? superClass;
  final List<FieldDeclNode> fields;
  final List<ConstructorDeclNode> constructors;
  final List<MethodDeclNode> methods;
  final int line;

  ClassDeclNode({
    required this.name,
    this.superClass,
    required this.fields,
    required this.constructors,
    required this.methods,
    required this.line,
  });
}

class FieldDeclNode {
  final String name;
  final String typeName;
  final bool isStatic;
  final ExprNode? initializer;
  final int line;

  FieldDeclNode({
    required this.name,
    required this.typeName,
    required this.isStatic,
    this.initializer,
    required this.line,
  });
}

class ParamNode {
  final String name;
  final String typeName;
  ParamNode({required this.name, required this.typeName});
}

class ConstructorDeclNode {
  final String name;
  final List<ParamNode> params;
  final BlockStmtNode body;
  final int line;

  ConstructorDeclNode({
    required this.name,
    required this.params,
    required this.body,
    required this.line,
  });
}

class MethodDeclNode {
  final String name;
  final String returnType;
  final bool isStatic;
  final List<ParamNode> params;
  final BlockStmtNode body;
  final int line;

  MethodDeclNode({
    required this.name,
    required this.returnType,
    required this.isStatic,
    required this.params,
    required this.body,
    required this.line,
  });
}

abstract class StmtNode {
  final int line;
  StmtNode(this.line);
}

class BlockStmtNode extends StmtNode {
  final List<StmtNode> statements;
  BlockStmtNode(this.statements, int line) : super(line);
}

class VarDeclItem {
  final String name;
  final ExprNode? initializer;
  VarDeclItem(this.name, this.initializer);
}

class VarDeclStmtNode extends StmtNode {
  final String typeName;
  final List<VarDeclItem> declarations;
  VarDeclStmtNode(this.typeName, this.declarations, int line) : super(line);
}

class IfStmtNode extends StmtNode {
  final ExprNode condition;
  final StmtNode thenBranch;
  final StmtNode? elseBranch;
  IfStmtNode(this.condition, this.thenBranch, this.elseBranch, int line) : super(line);
}

class SwitchCaseNode {
  final ExprNode? value; // null for default
  final List<StmtNode> statements;
  SwitchCaseNode(this.value, this.statements);
}

class SwitchStmtNode extends StmtNode {
  final ExprNode expression;
  final List<SwitchCaseNode> cases;
  SwitchStmtNode(this.expression, this.cases, int line) : super(line);
}

class ForStmtNode extends StmtNode {
  final StmtNode? init;
  final ExprNode? condition;
  final List<ExprNode> update;
  final StmtNode body;
  ForStmtNode(this.init, this.condition, this.update, this.body, int line) : super(line);
}

class ForEachStmtNode extends StmtNode {
  final String typeName;
  final String varName;
  final ExprNode iterable;
  final StmtNode body;
  ForEachStmtNode(this.typeName, this.varName, this.iterable, this.body, int line) : super(line);
}

class WhileStmtNode extends StmtNode {
  final ExprNode condition;
  final StmtNode body;
  WhileStmtNode(this.condition, this.body, int line) : super(line);
}

class DoWhileStmtNode extends StmtNode {
  final StmtNode body;
  final ExprNode condition;
  DoWhileStmtNode(this.body, this.condition, int line) : super(line);
}

class TryCatchStmtNode extends StmtNode {
  final BlockStmtNode tryBlock;
  final String? catchType;
  final String? catchVar;
  final BlockStmtNode? catchBlock;
  final BlockStmtNode? finallyBlock;
  TryCatchStmtNode(
    this.tryBlock,
    this.catchType,
    this.catchVar,
    this.catchBlock,
    this.finallyBlock,
    int line,
  ) : super(line);
}

class ReturnStmtNode extends StmtNode {
  final ExprNode? value;
  ReturnStmtNode(this.value, int line) : super(line);
}

class BreakStmtNode extends StmtNode {
  BreakStmtNode(int line) : super(line);
}

class ContinueStmtNode extends StmtNode {
  ContinueStmtNode(int line) : super(line);
}

class ThrowStmtNode extends StmtNode {
  final ExprNode value;
  ThrowStmtNode(this.value, int line) : super(line);
}

class ExprStmtNode extends StmtNode {
  final ExprNode expression;
  ExprStmtNode(this.expression, int line) : super(line);
}

abstract class ExprNode {
  final int line;
  ExprNode(this.line);
}

class LiteralExprNode extends ExprNode {
  final Object? value;
  LiteralExprNode(this.value, int line) : super(line);
}

class IdentifierExprNode extends ExprNode {
  final String name;
  IdentifierExprNode(this.name, int line) : super(line);
}

class ThisExprNode extends ExprNode {
  ThisExprNode(int line) : super(line);
}

class SuperExprNode extends ExprNode {
  final List<ExprNode>? args;
  SuperExprNode(this.args, int line) : super(line);
}

class AssignExprNode extends ExprNode {
  final ExprNode target;
  final String operator;
  final ExprNode value;
  AssignExprNode(this.target, this.operator, this.value, int line) : super(line);
}

class TernaryExprNode extends ExprNode {
  final ExprNode condition;
  final ExprNode thenExpr;
  final ExprNode elseExpr;
  TernaryExprNode(this.condition, this.thenExpr, this.elseExpr, int line) : super(line);
}

class BinaryExprNode extends ExprNode {
  final ExprNode left;
  final String operator;
  final ExprNode right;
  BinaryExprNode(this.left, this.operator, this.right, int line) : super(line);
}

class UnaryExprNode extends ExprNode {
  final String operator;
  final ExprNode operand;
  UnaryExprNode(this.operator, this.operand, int line) : super(line);
}

class UpdateExprNode extends ExprNode {
  final String operator;
  final ExprNode operand;
  final bool prefix;
  UpdateExprNode(this.operator, this.operand, this.prefix, int line) : super(line);
}

class CastExprNode extends ExprNode {
  final String targetType;
  final ExprNode operand;
  CastExprNode(this.targetType, this.operand, int line) : super(line);
}

class CallExprNode extends ExprNode {
  final ExprNode? callee;
  final String methodName;
  final List<ExprNode> args;
  CallExprNode(this.callee, this.methodName, this.args, int line) : super(line);
}

class MemberAccessExprNode extends ExprNode {
  final ExprNode object;
  final String property;
  MemberAccessExprNode(this.object, this.property, int line) : super(line);
}

class ArrayAccessExprNode extends ExprNode {
  final ExprNode array;
  final ExprNode index;
  ArrayAccessExprNode(this.array, this.index, int line) : super(line);
}

class NewObjectExprNode extends ExprNode {
  final String className;
  final List<ExprNode> args;
  NewObjectExprNode(this.className, this.args, int line) : super(line);
}

class NewArrayExprNode extends ExprNode {
  final String elementType;
  final List<ExprNode> dimensions;
  final ArrayInitExprNode? initializer;
  NewArrayExprNode(this.elementType, this.dimensions, this.initializer, int line) : super(line);
}

class ArrayInitExprNode extends ExprNode {
  final List<ExprNode> elements;
  ArrayInitExprNode(this.elements, int line) : super(line);
}

class JavaParser {
  final List<Token> tokens;
  int _current = 0;

  JavaParser(this.tokens);

  ProgramNode parse() {
    final imports = <String>[];
    final classes = <ClassDeclNode>[];

    if (_match([TokenType.kwPackage])) {
      while (!_check(TokenType.semicolon) && !_isAtEnd()) {
        _advance();
      }
      _consume(TokenType.semicolon, "Expected ';' after package");
    }

    while (_match([TokenType.kwImport])) {
      final buffer = StringBuffer();
      while (!_check(TokenType.semicolon) && !_isAtEnd()) {
        buffer.write(_advance().lexeme);
      }
      _consume(TokenType.semicolon, "Expected ';' after import");
      imports.add(buffer.toString());
    }

    while (!_isAtEnd()) {
      classes.add(_parseClassDeclaration());
    }

    return ProgramNode(imports: imports, classes: classes);
  }

  ClassDeclNode _parseClassDeclaration() {
    _parseModifiers();
    final classTok = _consume(TokenType.kwClass, "Expected 'class'");
    final nameTok = _consume(TokenType.identifier, 'Expected class name');
    String? superClass;

    if (_match([TokenType.kwExtends])) {
      superClass = _consume(TokenType.identifier, 'Expected superclass name').lexeme;
    }

    if (_match([TokenType.kwImplements])) {
      _consume(TokenType.identifier, 'Expected interface name');
      while (_match([TokenType.comma])) {
        _consume(TokenType.identifier, 'Expected interface name');
      }
    }

    _consume(TokenType.lBrace, "Expected '{' before class body");

    final fields = <FieldDeclNode>[];
    final constructors = <ConstructorDeclNode>[];
    final methods = <MethodDeclNode>[];

    while (!_check(TokenType.rBrace) && !_isAtEnd()) {
      if (_match([TokenType.semicolon])) continue;
      final isStatic = _parseModifiers();

      // Constructor check
      if (_check(TokenType.identifier) &&
          _peek().lexeme == nameTok.lexeme &&
          _peekAt(1).type == TokenType.lParen) {
        final ctorTok = _advance();
        final params = _parseParameterList();
        final body = _parseBlock();
        constructors.add(ConstructorDeclNode(
          name: ctorTok.lexeme,
          params: params,
          body: body,
          line: ctorTok.line,
        ));
        continue;
      }

      final typeName = _parseType();
      final memberTok = _consume(TokenType.identifier, 'Expected member name');

      if (_check(TokenType.lParen)) {
        final params = _parseParameterList();
        final body = _parseBlock();
        methods.add(MethodDeclNode(
          name: memberTok.lexeme,
          returnType: typeName,
          isStatic: isStatic,
          params: params,
          body: body,
          line: memberTok.line,
        ));
      } else {
        String fieldType = typeName;
        while (_match([TokenType.lBracket])) {
          _consume(TokenType.rBracket, "Expected ']'");
          fieldType += '[]';
        }
        ExprNode? init;
        if (_match([TokenType.assign])) {
          init = _check(TokenType.lBrace) ? _parseArrayInitializer() : _parseExpression();
        }
        fields.add(FieldDeclNode(
          name: memberTok.lexeme,
          typeName: fieldType,
          isStatic: isStatic,
          initializer: init,
          line: memberTok.line,
        ));
        _consume(TokenType.semicolon, "Expected ';' after field declaration");
      }
    }

    _consume(TokenType.rBrace, "Expected '}' after class body");
    return ClassDeclNode(
      name: nameTok.lexeme,
      superClass: superClass,
      fields: fields,
      constructors: constructors,
      methods: methods,
      line: classTok.line,
    );
  }

  bool _parseModifiers() {
    bool isStatic = false;
    while (_check(TokenType.kwPublic) ||
        _check(TokenType.kwPrivate) ||
        _check(TokenType.kwProtected) ||
        _check(TokenType.kwStatic) ||
        _check(TokenType.kwFinal) ||
        _check(TokenType.kwAbstract)) {
      if (_advance().type == TokenType.kwStatic) {
        isStatic = true;
      }
    }
    return isStatic;
  }

  List<ParamNode> _parseParameterList() {
    _consume(TokenType.lParen, "Expected '('");
    final params = <ParamNode>[];
    if (!_check(TokenType.rParen)) {
      do {
        _parseModifiers();
        var typeName = _parseType();
        final nameTok = _consume(TokenType.identifier, 'Expected parameter name');
        while (_match([TokenType.lBracket])) {
          _consume(TokenType.rBracket, "Expected ']'");
          typeName += '[]';
        }
        params.add(ParamNode(name: nameTok.lexeme, typeName: typeName));
      } while (_match([TokenType.comma]));
    }
    _consume(TokenType.rParen, "Expected ')'");
    return params;
  }

  String _parseType() {
    String baseType = '';
    if (_isPrimitiveType(_peek().type) || _check(TokenType.kwVoid)) {
      baseType = _advance().lexeme;
    } else if (_check(TokenType.identifier)) {
      baseType = _advance().lexeme;
      while (_match([TokenType.dot])) {
        baseType += '.${_consume(TokenType.identifier, "Expected type name").lexeme}';
      }
      if (_match([TokenType.lt])) {
        baseType += '<';
        int depth = 1;
        while (depth > 0 && !_isAtEnd()) {
          if (_check(TokenType.lt)) depth++;
          if (_check(TokenType.gt)) depth--;
          baseType += _advance().lexeme;
        }
      }
    } else {
      throw JavaSyntaxException("Expected type name, found '${_peek().lexeme}'", _peek().line);
    }

    while (_check(TokenType.lBracket) && _peekAt(1).type == TokenType.rBracket) {
      _advance();
      _advance();
      baseType += '[]';
    }
    return baseType;
  }

  bool _isPrimitiveType(TokenType t) {
    return t == TokenType.kwInt ||
        t == TokenType.kwDouble ||
        t == TokenType.kwFloat ||
        t == TokenType.kwLong ||
        t == TokenType.kwBoolean ||
        t == TokenType.kwChar ||
        t == TokenType.kwByte ||
        t == TokenType.kwShort;
  }

  BlockStmtNode _parseBlock() {
    final brace = _consume(TokenType.lBrace, "Expected '{'");
    final stmts = <StmtNode>[];
    while (!_check(TokenType.rBrace) && !_isAtEnd()) {
      stmts.add(_parseStatement());
    }
    _consume(TokenType.rBrace, "Expected '}'");
    return BlockStmtNode(stmts, brace.line);
  }

  StmtNode _parseStatement() {
    final line = _peek().line;
    if (_check(TokenType.lBrace)) return _parseBlock();
    if (_match([TokenType.kwIf])) return _parseIfStatement(line);
    if (_match([TokenType.kwSwitch])) return _parseSwitchStatement(line);
    if (_match([TokenType.kwFor])) return _parseForStatement(line);
    if (_match([TokenType.kwWhile])) return _parseWhileStatement(line);
    if (_match([TokenType.kwDo])) return _parseDoWhileStatement(line);
    if (_match([TokenType.kwTry])) return _parseTryCatchStatement(line);

    if (_match([TokenType.kwReturn])) {
      ExprNode? val;
      if (!_check(TokenType.semicolon)) {
        val = _parseExpression();
      }
      _consume(TokenType.semicolon, "Expected ';' after return");
      return ReturnStmtNode(val, line);
    }
    if (_match([TokenType.kwBreak])) {
      _consume(TokenType.semicolon, "Expected ';' after break");
      return BreakStmtNode(line);
    }
    if (_match([TokenType.kwContinue])) {
      _consume(TokenType.semicolon, "Expected ';' after continue");
      return ContinueStmtNode(line);
    }
    if (_match([TokenType.kwThrow])) {
      final val = _parseExpression();
      _consume(TokenType.semicolon, "Expected ';' after throw");
      return ThrowStmtNode(val, line);
    }

    if (_isVarDeclarationStart()) {
      final decl = _parseVarDeclStmt();
      _consume(TokenType.semicolon, "Expected ';' after variable declaration");
      return decl;
    }

    final expr = _parseExpression();
    _consume(TokenType.semicolon, "Expected ';' after expression");
    return ExprStmtNode(expr, line);
  }

  bool _isVarDeclarationStart() {
    int offset = 0;
    if (_peekAt(offset).type == TokenType.kwFinal) offset++;
    final tok = _peekAt(offset);
    if (_isPrimitiveType(tok.type)) return true;
    if (tok.type == TokenType.identifier) {
      int i = offset + 1;
      while (_peekAt(i).type == TokenType.dot && _peekAt(i + 1).type == TokenType.identifier) {
        i += 2;
      }
      if (_peekAt(i).type == TokenType.lt) {
        int depth = 1;
        i++;
        while (depth > 0 && _peekAt(i).type != TokenType.eof) {
          if (_peekAt(i).type == TokenType.lt) depth++;
          if (_peekAt(i).type == TokenType.gt) depth--;
          i++;
        }
      }
      while (_peekAt(i).type == TokenType.lBracket && _peekAt(i + 1).type == TokenType.rBracket) {
        i += 2;
      }
      return _peekAt(i).type == TokenType.identifier;
    }
    return false;
  }

  VarDeclStmtNode _parseVarDeclStmt() {
    final line = _peek().line;
    _match([TokenType.kwFinal]);
    final typeName = _parseType();
    final items = <VarDeclItem>[];
    do {
      final nameTok = _consume(TokenType.identifier, 'Expected variable name');
      while (_match([TokenType.lBracket])) {
        _consume(TokenType.rBracket, "Expected ']'");
      }
      ExprNode? init;
      if (_match([TokenType.assign])) {
        init = _check(TokenType.lBrace) ? _parseArrayInitializer() : _parseExpression();
      }
      items.add(VarDeclItem(nameTok.lexeme, init));
    } while (_match([TokenType.comma]));
    return VarDeclStmtNode(typeName, items, line);
  }

  IfStmtNode _parseIfStatement(int line) {
    _consume(TokenType.lParen, "Expected '(' after 'if'");
    final cond = _parseExpression();
    _consume(TokenType.rParen, "Expected ')'");
    final thenBranch = _parseStatement();
    StmtNode? elseBranch;
    if (_match([TokenType.kwElse])) {
      elseBranch = _parseStatement();
    }
    return IfStmtNode(cond, thenBranch, elseBranch, line);
  }

  SwitchStmtNode _parseSwitchStatement(int line) {
    _consume(TokenType.lParen, "Expected '(' after 'switch'");
    final expr = _parseExpression();
    _consume(TokenType.rParen, "Expected ')'");
    _consume(TokenType.lBrace, "Expected '{'");
    final cases = <SwitchCaseNode>[];
    while (!_check(TokenType.rBrace) && !_isAtEnd()) {
      if (_match([TokenType.kwCase])) {
        final val = _parseExpression();
        _consume(TokenType.colon, "Expected ':'");
        final stmts = <StmtNode>[];
        while (!_check(TokenType.kwCase) &&
            !_check(TokenType.kwDefault) &&
            !_check(TokenType.rBrace) &&
            !_isAtEnd()) {
          stmts.add(_parseStatement());
        }
        cases.add(SwitchCaseNode(val, stmts));
      } else if (_match([TokenType.kwDefault])) {
        _consume(TokenType.colon, "Expected ':'");
        final stmts = <StmtNode>[];
        while (!_check(TokenType.kwCase) &&
            !_check(TokenType.kwDefault) &&
            !_check(TokenType.rBrace) &&
            !_isAtEnd()) {
          stmts.add(_parseStatement());
        }
        cases.add(SwitchCaseNode(null, stmts));
      } else {
        throw JavaSyntaxException("Expected 'case' or 'default'", _peek().line);
      }
    }
    _consume(TokenType.rBrace, "Expected '}'");
    return SwitchStmtNode(expr, cases, line);
  }

  StmtNode _parseForStatement(int line) {
    _consume(TokenType.lParen, "Expected '(' after 'for'");
    final saved = _current;
    if (_isVarDeclarationStart()) {
      _match([TokenType.kwFinal]);
      final typeName = _parseType();
      if (_check(TokenType.identifier)) {
        final varTok = _advance();
        if (_match([TokenType.colon])) {
          final iterable = _parseExpression();
          _consume(TokenType.rParen, "Expected ')'");
          final body = _parseStatement();
          return ForEachStmtNode(typeName, varTok.lexeme, iterable, body, line);
        }
      }
    }
    _current = saved;

    StmtNode? init;
    if (_match([TokenType.semicolon])) {
      init = null;
    } else if (_isVarDeclarationStart()) {
      init = _parseVarDeclStmt();
      _consume(TokenType.semicolon, "Expected ';'");
    } else {
      init = ExprStmtNode(_parseExpression(), _peek().line);
      _consume(TokenType.semicolon, "Expected ';'");
    }

    ExprNode? cond;
    if (!_check(TokenType.semicolon)) {
      cond = _parseExpression();
    }
    _consume(TokenType.semicolon, "Expected ';'");

    final updates = <ExprNode>[];
    if (!_check(TokenType.rParen)) {
      do {
        updates.add(_parseExpression());
      } while (_match([TokenType.comma]));
    }
    _consume(TokenType.rParen, "Expected ')'");
    final body = _parseStatement();
    return ForStmtNode(init, cond, updates, body, line);
  }

  WhileStmtNode _parseWhileStatement(int line) {
    _consume(TokenType.lParen, "Expected '('");
    final cond = _parseExpression();
    _consume(TokenType.rParen, "Expected ')'");
    final body = _parseStatement();
    return WhileStmtNode(cond, body, line);
  }

  DoWhileStmtNode _parseDoWhileStatement(int line) {
    final body = _parseStatement();
    _consume(TokenType.kwWhile, "Expected 'while'");
    _consume(TokenType.lParen, "Expected '('");
    final cond = _parseExpression();
    _consume(TokenType.rParen, "Expected ')'");
    _consume(TokenType.semicolon, "Expected ';'");
    return DoWhileStmtNode(body, cond, line);
  }

  TryCatchStmtNode _parseTryCatchStatement(int line) {
    final tryBlock = _parseBlock();
    String? catchType;
    String? catchVar;
    BlockStmtNode? catchBlock;
    BlockStmtNode? finallyBlock;

    if (_match([TokenType.kwCatch])) {
      _consume(TokenType.lParen, "Expected '('");
      catchType = _parseType();
      catchVar = _consume(TokenType.identifier, 'Expected exception variable').lexeme;
      _consume(TokenType.rParen, "Expected ')'");
      catchBlock = _parseBlock();
    }
    if (_match([TokenType.kwFinally])) {
      finallyBlock = _parseBlock();
    }
    return TryCatchStmtNode(tryBlock, catchType, catchVar, catchBlock, finallyBlock, line);
  }

  ExprNode _parseExpression() => _parseAssignment();

  ExprNode _parseAssignment() {
    final expr = _parseTernary();
    if (_match([
      TokenType.assign,
      TokenType.plusAssign,
      TokenType.minusAssign,
      TokenType.starAssign,
      TokenType.slashAssign,
      TokenType.modAssign,
    ])) {
      final op = _previous();
      final value = _parseAssignment();
      return AssignExprNode(expr, op.lexeme, value, op.line);
    }
    return expr;
  }

  ExprNode _parseTernary() {
    final expr = _parseLogicalOr();
    if (_match([TokenType.question])) {
      final line = _previous().line;
      final thenExpr = _parseExpression();
      _consume(TokenType.colon, "Expected ':'");
      final elseExpr = _parseTernary();
      return TernaryExprNode(expr, thenExpr, elseExpr, line);
    }
    return expr;
  }

  ExprNode _parseLogicalOr() {
    var expr = _parseLogicalAnd();
    while (_match([TokenType.or])) {
      final op = _previous();
      expr = BinaryExprNode(expr, op.lexeme, _parseLogicalAnd(), op.line);
    }
    return expr;
  }

  ExprNode _parseLogicalAnd() {
    var expr = _parseEquality();
    while (_match([TokenType.and])) {
      final op = _previous();
      expr = BinaryExprNode(expr, op.lexeme, _parseEquality(), op.line);
    }
    return expr;
  }

  ExprNode _parseEquality() {
    var expr = _parseComparison();
    while (_match([TokenType.eq, TokenType.neq])) {
      final op = _previous();
      expr = BinaryExprNode(expr, op.lexeme, _parseComparison(), op.line);
    }
    return expr;
  }

  ExprNode _parseComparison() {
    var expr = _parseAdditive();
    while (_match([TokenType.lt, TokenType.gt, TokenType.lte, TokenType.gte])) {
      final op = _previous();
      expr = BinaryExprNode(expr, op.lexeme, _parseAdditive(), op.line);
    }
    return expr;
  }

  ExprNode _parseAdditive() {
    var expr = _parseMultiplicative();
    while (_match([TokenType.plus, TokenType.minus])) {
      final op = _previous();
      expr = BinaryExprNode(expr, op.lexeme, _parseMultiplicative(), op.line);
    }
    return expr;
  }

  ExprNode _parseMultiplicative() {
    var expr = _parseUnary();
    while (_match([TokenType.star, TokenType.slash, TokenType.mod])) {
      final op = _previous();
      expr = BinaryExprNode(expr, op.lexeme, _parseUnary(), op.line);
    }
    return expr;
  }

  ExprNode _parseUnary() {
    if (_check(TokenType.lParen) && _isPrimitiveType(_peekAt(1).type) && _peekAt(2).type == TokenType.rParen) {
      final lp = _advance();
      final targetType = _parseType();
      _consume(TokenType.rParen, "Expected ')'");
      return CastExprNode(targetType, _parseUnary(), lp.line);
    }
    if (_match([TokenType.increment, TokenType.decrement])) {
      final op = _previous();
      return UpdateExprNode(op.lexeme, _parseUnary(), true, op.line);
    }
    if (_match([TokenType.bang, TokenType.minus, TokenType.plus])) {
      final op = _previous();
      return UnaryExprNode(op.lexeme, _parseUnary(), op.line);
    }
    return _parsePostfix();
  }

  ExprNode _parsePostfix() {
    var expr = _parsePrimary();
    while (true) {
      if (_match([TokenType.dot])) {
        final nameTok = _consume(TokenType.identifier, "Expected member name");
        if (_match([TokenType.lParen])) {
          expr = CallExprNode(expr, nameTok.lexeme, _parseArgList(), nameTok.line);
        } else {
          expr = MemberAccessExprNode(expr, nameTok.lexeme, nameTok.line);
        }
      } else if (_match([TokenType.lBracket])) {
        final line = _previous().line;
        final idx = _parseExpression();
        _consume(TokenType.rBracket, "Expected ']'");
        expr = ArrayAccessExprNode(expr, idx, line);
      } else if (_match([TokenType.increment, TokenType.decrement])) {
        final op = _previous();
        expr = UpdateExprNode(op.lexeme, expr, false, op.line);
      } else {
        break;
      }
    }
    return expr;
  }

  ExprNode _parsePrimary() {
    final tok = _peek();
    if (_match([
      TokenType.numberLiteral,
      TokenType.stringLiteral,
      TokenType.charLiteral,
      TokenType.kwTrue,
      TokenType.kwFalse,
      TokenType.kwNull,
    ])) {
      return LiteralExprNode(tok.literal, tok.line);
    }
    if (_match([TokenType.kwThis])) {
      return ThisExprNode(tok.line);
    }
    if (_match([TokenType.kwSuper])) {
      if (_match([TokenType.lParen])) {
        return SuperExprNode(_parseArgList(), tok.line);
      }
      return SuperExprNode(null, tok.line);
    }
    if (_match([TokenType.kwNew])) {
      return _parseNewExpr(tok.line);
    }
    if (_match([TokenType.lParen])) {
      final expr = _parseExpression();
      _consume(TokenType.rParen, "Expected ')'");
      return expr;
    }
    if (_match([TokenType.identifier])) {
      if (_match([TokenType.lParen])) {
        return CallExprNode(null, tok.lexeme, _parseArgList(), tok.line);
      }
      return IdentifierExprNode(tok.lexeme, tok.line);
    }
    throw JavaSyntaxException("Unexpected token '${tok.lexeme}'", tok.line, tok.column);
  }

  ExprNode _parseNewExpr(int line) {
    String baseType = '';
    if (_isPrimitiveType(_peek().type)) {
      baseType = _advance().lexeme;
    } else {
      baseType = _consume(TokenType.identifier, 'Expected class name').lexeme;
      while (_match([TokenType.dot])) {
        baseType += '.${_consume(TokenType.identifier, "Expected type").lexeme}';
      }
      if (_match([TokenType.lt])) {
        int depth = 1;
        while (depth > 0 && !_isAtEnd()) {
          if (_check(TokenType.lt)) depth++;
          if (_check(TokenType.gt)) depth--;
          _advance();
        }
      }
    }

    if (_check(TokenType.lBracket)) {
      final dims = <ExprNode>[];
      while (_match([TokenType.lBracket])) {
        if (!_check(TokenType.rBracket)) {
          dims.add(_parseExpression());
        }
        _consume(TokenType.rBracket, "Expected ']'");
      }
      ArrayInitExprNode? init;
      if (_check(TokenType.lBrace)) {
        init = _parseArrayInitializer();
      }
      return NewArrayExprNode(baseType, dims, init, line);
    }

    _consume(TokenType.lParen, "Expected '('");
    return NewObjectExprNode(baseType, _parseArgList(), line);
  }

  ArrayInitExprNode _parseArrayInitializer() {
    final brace = _consume(TokenType.lBrace, "Expected '{'");
    final elements = <ExprNode>[];
    if (!_check(TokenType.rBrace)) {
      do {
        if (_check(TokenType.rBrace)) break;
        elements.add(_check(TokenType.lBrace) ? _parseArrayInitializer() : _parseExpression());
      } while (_match([TokenType.comma]));
    }
    _consume(TokenType.rBrace, "Expected '}'");
    return ArrayInitExprNode(elements, brace.line);
  }

  List<ExprNode> _parseArgList() {
    final args = <ExprNode>[];
    if (!_check(TokenType.rParen)) {
      do {
        args.add(_parseExpression());
      } while (_match([TokenType.comma]));
    }
    _consume(TokenType.rParen, "Expected ')'");
    return args;
  }

  bool _match(List<TokenType> types) {
    for (final t in types) {
      if (_check(t)) {
        _advance();
        return true;
      }
    }
    return false;
  }

  Token _consume(TokenType type, String message) {
    if (_check(type)) return _advance();
    final tok = _peek();
    throw JavaSyntaxException("$message (found '${tok.lexeme}')", tok.line, tok.column);
  }

  bool _check(TokenType type) => !_isAtEnd() && _peek().type == type;

  Token _advance() {
    if (!_isAtEnd()) _current++;
    return _previous();
  }

  bool _isAtEnd() => _peek().type == TokenType.eof;

  Token _peek() => tokens[_current];

  Token _peekAt(int offset) {
    final idx = _current + offset;
    return idx >= tokens.length ? tokens.last : tokens[idx];
  }

  Token _previous() => tokens[_current - 1];
}
