// lib/engine/lexer.dart
// Kurd Java IDE - Created by Muhammed Salah

enum TokenType {
  // Keywords
  kwPackage,
  kwImport,
  kwPublic,
  kwPrivate,
  kwProtected,
  kwStatic,
  kwFinal,
  kwAbstract,
  kwClass,
  kwExtends,
  kwImplements,
  kwVoid,
  kwInt,
  kwDouble,
  kwFloat,
  kwLong,
  kwBoolean,
  kwChar,
  kwByte,
  kwShort,
  kwIf,
  kwElse,
  kwSwitch,
  kwCase,
  kwDefault,
  kwFor,
  kwWhile,
  kwDo,
  kwBreak,
  kwContinue,
  kwReturn,
  kwNew,
  kwThis,
  kwSuper,
  kwNull,
  kwTrue,
  kwFalse,
  kwTry,
  kwCatch,
  kwFinally,
  kwThrow,
  kwInstanceof,

  // Identifiers & Literals
  identifier,
  numberLiteral,
  stringLiteral,
  charLiteral,

  // Punctuation
  lParen,
  rParen,
  lBrace,
  rBrace,
  lBracket,
  rBracket,
  semicolon,
  comma,
  dot,
  colon,
  question,

  // Operators
  assign,
  plusAssign,
  minusAssign,
  starAssign,
  slashAssign,
  modAssign,
  plus,
  minus,
  star,
  slash,
  mod,
  increment,
  decrement,
  eq,
  neq,
  lt,
  gt,
  lte,
  gte,
  and,
  or,
  bitAnd,
  bitOr,
  bitXor,
  bang,

  eof,
}

class Token {
  final TokenType type;
  final String lexeme;
  final Object? literal;
  final int line;
  final int column;

  const Token({
    required this.type,
    required this.lexeme,
    this.literal,
    required this.line,
    required this.column,
  });

  @override
  String toString() => 'Token($type, "$lexeme", line: $line)';
}

class JavaSyntaxException implements Exception {
  final String message;
  final int line;
  final int column;

  JavaSyntaxException(this.message, this.line, [this.column = 1]);

  @override
  String toString() => 'SyntaxError [Line $line]: $message';
}

class JavaLexer {
  final String source;
  final List<Token> _tokens = [];
  int _start = 0;
  int _current = 0;
  int _line = 1;
  int _col = 1;
  int _startCol = 1;

  static const Map<String, TokenType> _keywords = {
    'package': TokenType.kwPackage,
    'import': TokenType.kwImport,
    'public': TokenType.kwPublic,
    'private': TokenType.kwPrivate,
    'protected': TokenType.kwProtected,
    'static': TokenType.kwStatic,
    'final': TokenType.kwFinal,
    'abstract': TokenType.kwAbstract,
    'class': TokenType.kwClass,
    'extends': TokenType.kwExtends,
    'implements': TokenType.kwImplements,
    'void': TokenType.kwVoid,
    'int': TokenType.kwInt,
    'double': TokenType.kwDouble,
    'float': TokenType.kwFloat,
    'long': TokenType.kwLong,
    'boolean': TokenType.kwBoolean,
    'char': TokenType.kwChar,
    'byte': TokenType.kwByte,
    'short': TokenType.kwShort,
    'if': TokenType.kwIf,
    'else': TokenType.kwElse,
    'switch': TokenType.kwSwitch,
    'case': TokenType.kwCase,
    'default': TokenType.kwDefault,
    'for': TokenType.kwFor,
    'while': TokenType.kwWhile,
    'do': TokenType.kwDo,
    'break': TokenType.kwBreak,
    'continue': TokenType.kwContinue,
    'return': TokenType.kwReturn,
    'new': TokenType.kwNew,
    'this': TokenType.kwThis,
    'super': TokenType.kwSuper,
    'null': TokenType.kwNull,
    'true': TokenType.kwTrue,
    'false': TokenType.kwFalse,
    'try': TokenType.kwTry,
    'catch': TokenType.kwCatch,
    'finally': TokenType.kwFinally,
    'throw': TokenType.kwThrow,
    'instanceof': TokenType.kwInstanceof,
  };

  JavaLexer(this.source);

  List<Token> tokenize() {
    while (!_isAtEnd()) {
      _start = _current;
      _startCol = _col;
      _scanToken();
    }
    _tokens.add(Token(
      type: TokenType.eof,
      lexeme: '',
      line: _line,
      column: _col,
    ));
    return _tokens;
  }

  void _scanToken() {
    final c = _advance();
    switch (c) {
      case '(':
        _addToken(TokenType.lParen);
        break;
      case ')':
        _addToken(TokenType.rParen);
        break;
      case '{':
        _addToken(TokenType.lBrace);
        break;
      case '}':
        _addToken(TokenType.rBrace);
        break;
      case '[':
        _addToken(TokenType.lBracket);
        break;
      case ']':
        _addToken(TokenType.rBracket);
        break;
      case ';':
        _addToken(TokenType.semicolon);
        break;
      case ',':
        _addToken(TokenType.comma);
        break;
      case '.':
        _addToken(TokenType.dot);
        break;
      case ':':
        _addToken(TokenType.colon);
        break;
      case '?':
        _addToken(TokenType.question);
        break;
      case '^':
        _addToken(TokenType.bitXor);
        break;
      case '+':
        if (_match('+')) {
          _addToken(TokenType.increment);
        } else if (_match('=')) {
          _addToken(TokenType.plusAssign);
        } else {
          _addToken(TokenType.plus);
        }
        break;
      case '-':
        if (_match('-')) {
          _addToken(TokenType.decrement);
        } else if (_match('=')) {
          _addToken(TokenType.minusAssign);
        } else {
          _addToken(TokenType.minus);
        }
        break;
      case '*':
        _addToken(_match('=') ? TokenType.starAssign : TokenType.star);
        break;
      case '%':
        _addToken(_match('=') ? TokenType.modAssign : TokenType.mod);
        break;
      case '!':
        _addToken(_match('=') ? TokenType.neq : TokenType.bang);
        break;
      case '=':
        _addToken(_match('=') ? TokenType.eq : TokenType.assign);
        break;
      case '<':
        _addToken(_match('=') ? TokenType.lte : TokenType.lt);
        break;
      case '>':
        _addToken(_match('=') ? TokenType.gte : TokenType.gt);
        break;
      case '&':
        _addToken(_match('&') ? TokenType.and : TokenType.bitAnd);
        break;
      case '|':
        _addToken(_match('|') ? TokenType.or : TokenType.bitOr);
        break;
      case '/':
        if (_match('/')) {
          while (_peek() != '\n' && !_isAtEnd()) {
            _advance();
          }
        } else if (_match('*')) {
          while (!_isAtEnd()) {
            if (_peek() == '*' && _peekNext() == '/') {
              _advance();
              _advance();
              break;
            }
            if (_peek() == '\n') {
              _line++;
              _col = 0;
            }
            _advance();
          }
        } else if (_match('=')) {
          _addToken(TokenType.slashAssign);
        } else {
          _addToken(TokenType.slash);
        }
        break;
      case '@':
        while (_isAlphaNumeric(_peek())) {
          _advance();
        }
        break;
      case ' ':
      case '\r':
      case '\t':
        break;
      case '\n':
        _line++;
        _col = 1;
        break;
      case '"':
        _scanString();
        break;
      case "'":
        _scanChar();
        break;
      default:
        if (_isDigit(c)) {
          _scanNumber();
        } else if (_isAlpha(c)) {
          _scanIdentifier();
        } else {
          throw JavaSyntaxException("Unexpected character '$c'", _line, _startCol);
        }
    }
  }

  void _scanString() {
    final startLine = _line;
    final buffer = StringBuffer();
    while (_peek() != '"' && !_isAtEnd()) {
      if (_peek() == '\n') {
        throw JavaSyntaxException('Unterminated string literal', startLine, _startCol);
      }
      if (_peek() == '\\') {
        _advance();
        final esc = _advance();
        switch (esc) {
          case 'n':
            buffer.write('\n');
            break;
          case 't':
            buffer.write('\t');
            break;
          case 'r':
            buffer.write('\r');
            break;
          case '"':
            buffer.write('"');
            break;
          case "'":
            buffer.write("'");
            break;
          case '\\':
            buffer.write('\\');
            break;
          default:
            buffer.write(esc);
        }
      } else {
        buffer.write(_advance());
      }
    }
    if (_isAtEnd()) {
      throw JavaSyntaxException('Unterminated string literal', startLine, _startCol);
    }
    _advance(); // closing quote
    _addToken(TokenType.stringLiteral, buffer.toString());
  }

  void _scanChar() {
    final startLine = _line;
    String value = '';
    if (_peek() == '\\') {
      _advance();
      final esc = _advance();
      switch (esc) {
        case 'n':
          value = '\n';
          break;
        case 't':
          value = '\t';
          break;
        case 'r':
          value = '\r';
          break;
        case "'":
          value = "'";
          break;
        case '\\':
          value = '\\';
          break;
        default:
          value = esc;
      }
    } else if (_peek() != "'" && !_isAtEnd()) {
      value = _advance();
    } else {
      throw JavaSyntaxException('Invalid char literal', startLine, _startCol);
    }
    if (_peek() != "'") {
      throw JavaSyntaxException("Expected closing single quote for char literal", startLine, _startCol);
    }
    _advance();
    _addToken(TokenType.charLiteral, value);
  }

  void _scanNumber() {
    while (_isDigit(_peek()) || _peek() == '_') {
      _advance();
    }
    bool isFloat = false;
    if (_peek() == '.' && _isDigit(_peekNext())) {
      isFloat = true;
      _advance();
      while (_isDigit(_peek()) || _peek() == '_') {
        _advance();
      }
    }
    final suffix = _peek();
    if ('LlFfDd'.contains(suffix) && suffix.isNotEmpty) {
      if ('FfDd'.contains(suffix)) isFloat = true;
      _advance();
    }
    final raw = source
        .substring(_start, _current)
        .replaceAll('_', '')
        .replaceAll(RegExp(r'[LlFfDd]$'), '');
    final num numVal = isFloat ? double.parse(raw) : int.parse(raw);
    _addToken(TokenType.numberLiteral, numVal);
  }

  void _scanIdentifier() {
    while (_isAlphaNumeric(_peek())) {
      _advance();
    }
    final text = source.substring(_start, _current);
    final type = _keywords[text] ?? TokenType.identifier;
    if (type == TokenType.kwTrue) {
      _addToken(type, true);
    } else if (type == TokenType.kwFalse) {
      _addToken(type, false);
    } else {
      _addToken(type);
    }
  }

  bool _match(String expected) {
    if (_isAtEnd()) return false;
    if (source[_current] != expected) return false;
    _current++;
    _col++;
    return true;
  }

  String _peek() => _isAtEnd() ? '' : source[_current];

  String _peekNext() => (_current + 1 >= source.length) ? '' : source[_current + 1];

  bool _isAlpha(String c) {
    if (c.isEmpty) return false;
    final code = c.codeUnitAt(0);
    return (code >= 65 && code <= 90) ||
        (code >= 97 && code <= 122) ||
        c == '_' ||
        c == '\$';
  }

  bool _isDigit(String c) {
    if (c.isEmpty) return false;
    final code = c.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  bool _isAlphaNumeric(String c) => _isAlpha(c) || _isDigit(c);

  bool _isAtEnd() => _current >= source.length;

  String _advance() {
    final c = source[_current++];
    _col++;
    return c;
  }

  void _addToken(TokenType type, [Object? literal]) {
    final text = source.substring(_start, _current);
    _tokens.add(Token(
      type: type,
      lexeme: text,
      literal: literal,
      line: _line,
      column: _startCol,
    ));
  }
}
