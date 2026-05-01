TOKEN_NUM   = :NUM
TOKEN_PLUS  = :PLUS
TOKEN_MINUS = :MINUS
TOKEN_STAR  = :STAR
TOKEN_SLASH = :SLASH
TOKEN_CARET = :CARET
TOKEN_LPAREN = :LPAREN
TOKEN_RPAREN = :RPAREN
TOKEN_EOF   = :EOF
 
Token = Struct.new(:type, :value)

class Lexer
  def initialize(input)
    @input = input.strip
    @pos = 0
    @tokens = []
    tokenize
  end
 
  def tokens
    @tokens
  end
 
  private
 
  def tokenize
    while @pos < @input.length
      ch = @input[@pos]
 
      if ch =~ /\s/
        @pos += 1
      elsif ch =~ /[0-9]/
        start = @pos
        @pos += 1 while @pos < @input.length && @input[@pos] =~ /[0-9]/
        @tokens << Token.new(TOKEN_NUM, @input[start...@pos])
      elsif ch == '+'
        @tokens << Token.new(TOKEN_PLUS, '+'); @pos += 1
      elsif ch == '-'
        @tokens << Token.new(TOKEN_MINUS, '-'); @pos += 1
      elsif ch == '*'
        @tokens << Token.new(TOKEN_STAR, '*'); @pos += 1
      elsif ch == '/'
        @tokens << Token.new(TOKEN_SLASH, '/'); @pos += 1
      elsif ch == '^'
        @tokens << Token.new(TOKEN_CARET, '^'); @pos += 1
      elsif ch == '('
        @tokens << Token.new(TOKEN_LPAREN, '('); @pos += 1
      elsif ch == ')'
        @tokens << Token.new(TOKEN_RPAREN, ')'); @pos += 1
      else
        raise "Caractere inválido: '#{ch}' na posição #{@pos}"
      end
    end
    @tokens << Token.new(TOKEN_EOF, nil)
  end
end

class Parser
  def initialize(tokens)
    @tokens = tokens
    @pos = 0
  end
 
  def parse
    result = parse_e
    expect(TOKEN_EOF)
    result
  end
 
  private
 
  def current
    @tokens[@pos]
  end
 
  def consume
    tok = @tokens[@pos]
    @pos += 1
    tok
  end
 
  def expect(type)
    tok = consume
    raise "Esperado #{type}, obteve #{tok.type} ('#{tok.value}')" unless tok.type == type
    tok
  end
 
  def parse_e
    left = parse_t
    while current.type == TOKEN_PLUS || current.type == TOKEN_MINUS
      op_tok = consume
      right = parse_t
      op = op_tok.type == TOKEN_PLUS ? "soma" : "diferenca"
      left = [op, left, right]
    end
    left
  end
 
  def parse_t
    left = parse_p
    while current.type == TOKEN_STAR || current.type == TOKEN_SLASH
      op_tok = consume
      right = parse_p
      op = op_tok.type == TOKEN_STAR ? "multiplicacao" : "divisao"
      left = [op, left, right]
    end
    left
  end
 
  def parse_p
    base = parse_u
    if current.type == TOKEN_CARET
      consume
      exp = parse_p
      ["potencia", base, exp]
    else
      base
    end
  end
 
  def parse_u
    if current.type == TOKEN_MINUS
      consume
      operand = parse_u
      ["negacao", operand]
    else
      parse_f
    end
  end
 
  def parse_f
    if current.type == TOKEN_LPAREN
      consume
      if current.type == TOKEN_RPAREN
        raise "Parênteses vazios '()' não são válidos"
      end
      inner = parse_e
      expect(TOKEN_RPAREN)
      ["parenteses", inner]
    elsif current.type == TOKEN_NUM
      tok = consume
      ["numero", tok.value]
    else
      tok = current
      raise "Token inesperado: #{tok.type} ('#{tok.value}')"
    end
  end
end
 
def ast_to_s(node, indent = 0)
  pad = "  " * indent
  if node.is_a?(Array)
    op = node[0]
    if node.length == 2
      "#{pad}[#{op}\n#{ast_to_s(node[1], indent + 1)}#{pad}]"
    else
      "#{pad}[#{op}\n#{ast_to_s(node[1], indent + 1)}#{ast_to_s(node[2], indent + 1)}#{pad}]"
    end
  else
    "#{pad}#{node}\n"
  end
end
 
def ast_compact(node)
  if node.is_a?(Array)
    op = node[0]
    if node.length == 2
      "[\"#{op}\", #{ast_compact(node[1])}]"
    else
      "[\"#{op}\", #{ast_compact(node[1])}, #{ast_compact(node[2])}]"
    end
  else
    node 
  end
end
 
def recognize(expr)
  puts "\n#{"="*60}"
  puts "Expressão: #{expr}"
  puts "-"*60
 
  begin
    lexer  = Lexer.new(expr)
    parser = Parser.new(lexer.tokens)
    ast    = parser.parse
 
    puts "✅ ACEITA"
    puts "AST: #{ast_compact(ast)}"
    puts "\nÁrvore formatada:"
    puts ast_to_s(ast)
    { accepted: true, ast: ast }
  rescue => e
    puts "❌ REJEITADA"
    puts "Motivo: #{e.message}"
    { accepted: false, error: e.message }
  end
end
 
puts "\n#{"#"*60}"
puts "# EXEMPLOS VÁLIDOS"
puts "#"*60
 
recognize("(1 + 4) * 2^4")
recognize("7 / ( 1 - 3 )")
recognize("9^(1 * 6 / 2 + 4)")
recognize("2 + 4 ^ -4 / 4")
recognize("4+5*2")
recognize("9^(1 * -2 + 3) - 3 / ( 6 + 3 )")
 
puts "\n#{"#"*60}"
puts "# EXEMPLOS INVÁLIDOS"
puts "#"*60
 
recognize("^ 2 + 4")
recognize("9 * 2 +")
recognize("9 + + 3")
recognize("( ) * 3")
recognize("( 3 + 3")