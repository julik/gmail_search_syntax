module GmailSearchSyntax
  class Token
    attr_reader :type, :value, :position

    def initialize(type, value, position)
      @type = type
      @value = value
      @position = position
    end

    def to_s
      inspect
    end

    def inspect
      {type: @type, value: @value, offset: @position}.inspect
    end
  end

  class Tokenizer
    OPERATORS = %w[
      from to cc bcc subject after before older newer older_than newer_than
      label category has list filename in is deliveredto size larger smaller
      rfc822msgid
    ].freeze

    LOGICAL_OPERATORS = %w[OR AND AROUND].freeze

    def initialize(input)
      @input = input
      @position = 0
      @tokens = []
    end

    def tokenize
      while @position < @input.length
        skip_whitespace

        break if @position >= @input.length

        # Every token made in this pass starts here; a value read right
        # after an operator's colon records its own start below.
        @token_start = @position
        char = current_char

        case char
        when "("
          add_token(:lparen, char)
          advance
        when ")"
          add_token(:rparen, char)
          advance
        when "{"
          add_token(:lbrace, char)
          advance
        when "}"
          add_token(:rbrace, char)
          advance
        when "-"
          next_char = peek_char
          prev_char = (@position > 0) ? @input[@position - 1] : nil
          # Negation requires: non-whitespace follows AND (start of input, whitespace or an opening bracket precedes)
          # Gmail behavior: "Coxlee-Gammage" → Coxlee AND Gammage (hyphen is word separator)
          #                 "Coxlee -Gammage" → Coxlee AND NOT Gammage (space+hyphen = negation)
          if next_char && next_char !~ /\s/ && (prev_char.nil? || prev_char =~ /[\s({]/)
            add_token(:minus, char)
          end
          # Embedded hyphen (preceded by non-whitespace) - skip it as word separator.
          # A hyphen standing on its own ("a - b") separates words just the same.
          advance
        when "+"
          add_token(:plus, char)
          advance
        when '"'
          read_quoted_string
        when ":"
          add_token(:colon, char)
          advance
          # After a colon following an operator word, read the value including hyphens
          # Gmail: label:foo-bar → operator "label" with value "foo-bar"
          if in_operator_context? && @position < @input.length && current_char !~ /[\s(){}]/
            @token_start = @position
            read_operator_value
          end
        else
          read_word
        end
      end

      @token_start = @position
      add_token(:eof, nil)
      @tokens
    end

    private

    def current_char
      @input[@position]
    end

    def peek_char(offset = 1)
      @input[@position + offset]
    end

    def advance
      @position += 1
    end

    def skip_whitespace
      while @position < @input.length && @input[@position] =~ /\s/
        advance
      end
    end

    # Tokens carry the offset they start at, so the parser can tell "foo:bar"
    # from "foo: bar".
    def add_token(type, value)
      @tokens << Token.new(type, value, @token_start || @position)
    end

    # Check if we're in operator context (last non-colon token is an operator word)
    def in_operator_context?
      # Find the last token before the colon we just added
      return false if @tokens.size < 2
      prev_token = @tokens[-2]
      prev_token.type == :word && OPERATORS.include?(prev_token.value.downcase)
    end

    # Phone numbers and postcodes may start with a 0, which an Integer can't carry
    def number_from(digits)
      integer = digits.to_i
      (integer.to_s == digits) ? integer : digits
    end

    # Read an operator value, which can include hyphens
    # Gmail treats label:foo-bar as operator "label" with value "foo-bar"
    def read_operator_value
      # Handle quoted strings normally
      if current_char == '"'
        read_quoted_string
        return
      end

      # Handle parentheses/braces - these start grouped values
      if current_char == "(" || current_char == "{"
        return # Let the main loop handle these
      end

      value = ""
      while @position < @input.length
        char = current_char
        break if /[\s():{}]/.match?(char)
        # Include hyphens in operator values (unlike regular words)

        if char == "\\"
          advance
          if @position < @input.length
            next_char = current_char
            value += case next_char
            when '"', "\\"
              next_char
            else
              "\\" + next_char
            end
            advance
          end
        else
          value += char
          advance
        end
      end

      return if value.empty?

      # Classify the value
      if /@/.match?(value)
        add_token(:email, value)
      elsif /\A\d+\z/.match?(value)
        add_token(:number, number_from(value))
      elsif value =~ /^\d{4}\/\d{2}\/\d{2}$/ || value =~ /^\d{2}\/\d{2}\/\d{4}$/
        add_token(:date, value)
      elsif /^(\d+)([dmy])$/.match?(value)
        add_token(:relative_time, value)
      else
        add_token(:word, value)
      end
    end

    def read_quoted_string
      advance # Skip opening quote

      value = ""
      while @position < @input.length
        char = current_char

        if char == "\\"
          # Handle escape sequences
          advance
          if @position < @input.length
            next_char = current_char
            value += case next_char
            when '"', "\\"
              # Escaped quote or backslash - add the literal character
              next_char
            else
              # Other escapes - keep the backslash and the character
              "\\" + next_char
            end
            advance
          end
        elsif char == '"'
          # Unescaped quote - end of string
          break
        else
          value += char
          advance
        end
      end

      advance if @position < @input.length && current_char == '"' # Skip closing quote

      add_token(:quoted_string, value)
    end

    def read_word
      value = ""

      while @position < @input.length
        char = current_char
        break if /[\s():{}]/.match?(char)
        break if char == "-"

        if char == "\\"
          # Handle escape sequences in unquoted tokens
          advance
          if @position < @input.length
            next_char = current_char
            value += case next_char
            when '"', "\\"
              # Escaped quote or backslash - add the literal character
              next_char
            else
              # Other escapes - keep the backslash and the character
              "\\" + next_char
            end
            advance
          end
        else
          value += char
          advance
        end
      end

      return if value.empty?

      if LOGICAL_OPERATORS.include?(value)
        add_token(value.downcase.to_sym, value)
      elsif /@/.match?(value)
        add_token(:email, value)
      elsif /\A\d+\z/.match?(value)
        add_token(:number, number_from(value))
      elsif value =~ /^\d{4}\/\d{2}\/\d{2}$/ || value =~ /^\d{2}\/\d{2}\/\d{4}$/
        add_token(:date, value)
      elsif /^(\d+)([dmy])$/.match?(value)
        add_token(:relative_time, value)
      else
        add_token(:word, value)
      end
    end
  end
end
