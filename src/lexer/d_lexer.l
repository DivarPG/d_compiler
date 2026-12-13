%option noyywrap never-interactive yylineno stack
%x ML_COMMENT
%x COMMENT
%x NESTED_COMMENT
%x STRING
%x CHARACTER
%x STRING_INTERP
%s INTERPOLATION
%x WYSIWYG_DOUBLE
%x WYSIWYG_BACK
%x HEX_STRING

%{
#include <iostream>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <algorithm>
#include <vector>
#include <climits>
#include <cerrno>
#include <unordered_map>
#include "d_parser.tab.hh"

void append_utf8(std::string& s, unsigned long ch);
bool is_valid_unicode(unsigned long ch);
bool resolve_html_code(const std::string& sym_name, std::string& result_str);
bool parse_int_literal(const char* text, long long& out);

std::string remove_underscore(const char* text);
long long to_int(const char* text, int base = 10);
void add_character_value(bool in_character, bool& char_found, bool& string_with_error, int line);

std::string str = "";
    std::string string_buffer = "";
    int comment_depth = 0;
    std::vector<int> interp_depth_stack;
    bool string_with_error = false;
    bool char_found = false;
    int hex_digits = 0; int hex_high = 0;
%}
whitespace [ \t\f\v]
decdigits [0-9][0-9_]*
hexdigits [0-9a-fA-F][0-9a-fA-F_]*
bindigits [01][01_]*

%%

"//" {
    yy_push_state(COMMENT);
}

<COMMENT>[^\r\n]+ {}

<COMMENT>\r\n { yy_pop_state(); }

<COMMENT>\r|\n { yy_pop_state(); }

<COMMENT><<EOF>> { yy_pop_state(); }

"/*" { comment_depth = 1; yy_push_state(ML_COMMENT); }

<ML_COMMENT>"/*" { ++comment_depth; }
<ML_COMMENT>"*/" {
    --comment_depth;
    if (comment_depth == 0) {
        yy_pop_state();
    }
}
<ML_COMMENT>\n {}
<ML_COMMENT>[^*\n]+ {}
<ML_COMMENT>"*" {}
<ML_COMMENT><<EOF>> { std::cerr << "ERROR - unterminated /* */ comment\n"; return 1; }

"/+" { comment_depth = 1; yy_push_state(NESTED_COMMENT);}
<NESTED_COMMENT>"/+" { ++comment_depth; }
<NESTED_COMMENT>"+/" {
    --comment_depth;
    if (comment_depth == 0) {
        yy_pop_state();
    }
}
<NESTED_COMMENT>\n {}
<NESTED_COMMENT>[^+/\n]+ {}
<NESTED_COMMENT>"+" {}
<NESTED_COMMENT>"/" {}
<NESTED_COMMENT><<EOF>> { std::cerr << "ERROR - unterminated /+ +/ comment\n"; return 1; }

\" {
    string_with_error = false;
    yy_push_state(STRING);
    str = "";
}
<STRING,STRING_INTERP,CHARACTER>\\\' { str.append(1, '\'');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\\? { str.append(1, '\?');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\0 { str.append(1, '\0');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\a { str.append(1, '\a');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\n { str.append(1, '\n');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\r { str.append(1, '\r');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\t { str.append(1, '\t');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\f { str.append(1, '\f');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\b { str.append(1, '\b');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\v { str.append(1, '\v');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\\" { str.append(1, '\"');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<STRING,STRING_INTERP,CHARACTER>\\{2} {str.append(1, '\\');
                            add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}

<STRING,STRING_INTERP,CHARACTER>\\[0-7]{1,3} {
    long v = strtol(yytext + 1, NULL, 8);
    if (v > 0xFF) {
        std::cerr << "ERROR - octal escape is greater than \\377: " << yytext << std::endl;;
        string_with_error = true;
    }
    else {
        str += (char)v;
        add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);
    }
}

<STRING,STRING_INTERP,CHARACTER>\\x[0-9a-fA-F]{2} { unsigned long ch = strtoul(yytext + 2, NULL, 16);
                                                    add_character_value(YY_START == CHARACTER,
                                                    char_found, string_with_error, yylineno);
                                                    str.append(1, ch); }

<STRING,STRING_INTERP,CHARACTER>\\u[0-9a-fA-F]{4} {
    unsigned long ch = strtoul(yytext + 2, NULL, 16);
    if (!is_valid_unicode(ch)) {
        std::cerr << "ERROR - invalid code point: " << yytext << std::endl;
        string_with_error = true;
    }
    else {
        append_utf8(str, ch);
        add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);
    }
}

<STRING,STRING_INTERP,CHARACTER>\\U[0-9a-fA-F]{8} {
    unsigned long ch = strtoul(yytext + 2, NULL, 16);
    if (!is_valid_unicode(ch)) {
        std::cerr << "ERROR - invalid code point: " << yytext << std::endl;
        string_with_error = true;
    }
    else {
        append_utf8(str, ch);
        add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);
    }
}

<STRING,STRING_INTERP,CHARACTER>\\&[A-Za-z0-9]+; {
    std::string name(yytext + 2, yyleng - 3), out;

    if (resolve_html_code(name, out)) {
        str += out;
    } else {
        std::cerr << yylineno
                  << ": ERROR - unknown named entity: "
                  << yytext << std::endl;
        string_with_error = true;
    }
}

<STRING,STRING_INTERP,CHARACTER>\\& {
    std::cerr << "ERROR - unnamed character entity:" << yytext << std::endl;
    string_with_error = true;
}

<STRING>\n {std::cerr << "ERROR - EOL in string\n" << std::endl; string_with_error = true;}
<STRING>\\\n {}

<STRING,STRING_INTERP,CHARACTER>\\. {
    std::cerr << yylineno << ": ERROR - unknown escape sequence: " << yytext << std::endl;
    string_with_error = true;
}

<STRING>[^\n\r\\\"]+ { str.append(yytext); }

<STRING>\" {
    yy_pop_state();
    if (!string_with_error) {
        yylval.strLit = new std::string(str);
        return STRING_LITERAL;
    }
}
<STRING><<EOF>> {std::cerr << "ERROR - unclosed quote" << std::endl; string_with_error = true; yy_pop_state(); }

\' {string_with_error = false; char_found = false; yy_push_state(CHARACTER); str="";}
<CHARACTER>[^'\\\n\r] { str.append(yytext);
                        add_character_value(YY_START == CHARACTER, char_found, string_with_error, yylineno);}
<CHARACTER>\' {
    yy_pop_state();
    if(!string_with_error && char_found){
        return CHAR_LITERAL;
    }
    else if(!char_found)
        std::cerr << yylineno << ": ERROR - unterminated character constant" << std::endl;
}
<CHARACTER>\n {std::cerr << "ERROR - EOL in character literal\n" << std::endl;
                string_with_error = true; yy_pop_state();}
<CHARACTER><<EOF>> {std::cerr << "ERROR - unclosed character literal\n";
                    string_with_error = true; yy_pop_state();}

r\" { yy_push_state(WYSIWYG_DOUBLE); str.clear(); }
<WYSIWYG_DOUBLE>[^\"\r\n]+ { str.append(yytext); }
<WYSIWYG_DOUBLE>\r\n|\r|\n { str += '\n'; }
<WYSIWYG_DOUBLE>\" {
    yy_pop_state();
    return STRING_LITERAL;
}
<WYSIWYG_DOUBLE><<EOF>> { std::cerr << yylineno << ": ERROR - unclosed WYSIWYG string" << std::endl; yy_pop_state(); }

\` { yy_push_state(WYSIWYG_BACK); str.clear(); }
<WYSIWYG_BACK>[^\`\r\n]+ { str.append(yytext); }
<WYSIWYG_BACK>\r\n|\r|\n { str += '\n'; }
<WYSIWYG_BACK>\` {
    yy_pop_state();
    return STRING_LITERAL;
}
<WYSIWYG_BACK><<EOF>> { std::cerr << yylineno << ": ERROR - unclosed WYSIWYG string" << std::endl; yy_pop_state(); }

x\" { yy_push_state(HEX_STRING); str.clear(); string_with_error = false; hex_digits = 0; }
<HEX_STRING>[ \t\r\n]+ { }
<HEX_STRING>[0-9a-fA-F] {
    int digit = (yytext[0] <= '9') ? yytext[0] - '0' : (yytext[0] | 0x20) - 'a' + 10;
    if (hex_digits++ % 2 == 0)
        hex_high = digit;
    else
        str += (char)(hex_high * 16 + digit);
}
<HEX_STRING>\" {
    yy_pop_state();
    if (!string_with_error && hex_digits % 2 != 0) {
        std::cerr << yylineno << ": ERROR - odd number of hex digits in hex string" << std::endl;
        string_with_error = true;
    }
    if (!string_with_error){
        return STRING_LITERAL;
    }
}
<HEX_STRING>. {
    if (!string_with_error)
        std::cerr << yylineno << ": ERROR - invalid character in hex string: " << yytext << std::endl;
    string_with_error = true;
}
<HEX_STRING><<EOF>> { std::cerr << yylineno << ": ERROR - unclosed hex string" << std::endl; yy_pop_state(); }

i\" {
    yy_push_state(STRING_INTERP);
    string_buffer.clear();
    std::cout << "[INTERPOLATED STRING START]" << std::endl;
}

<STRING_INTERP>[^\\\"\$]+ { string_buffer.append(yytext); }

<STRING_INTERP>\\\$  { string_buffer.append("$"); }
<STRING_INTERP>\\\"  { string_buffer.append("\""); }
<STRING_INTERP>\\n   { string_buffer.append("\n"); }
<STRING_INTERP>\\t   { string_buffer.append("\t"); }
<STRING_INTERP>\\r   { string_buffer.append("\r"); }
<STRING_INTERP>\\\\  { string_buffer.append("\\"); }
<STRING_INTERP>\\(.|\n) { string_buffer.append(yytext); }

<STRING_INTERP>\$ { string_buffer.append("$"); }

<STRING_INTERP>\$\( {
    if (!string_buffer.empty()) {
        std::cout << "[STRING PART]: " << string_buffer << std::endl;
        string_buffer.clear();
    }
    std::cout << "[INTERPOLATION START]: $(" << std::endl;
    interp_depth_stack.push_back(1);
    yy_push_state(INTERPOLATION);
}

<INTERPOLATION>\( {
    ++interp_depth_stack.back();
    //printOperator(yytext);
}


<INTERPOLATION>\) {
    if (--interp_depth_stack.back() == 0) {
        interp_depth_stack.pop_back();
        std::cout << "[INTERPOLATION END]: )" << std::endl;
        yy_pop_state();
    } else {
        //printOperator(yytext);
    }
}

<STRING_INTERP>\" {
    if (!string_buffer.empty()) {
        std::cout << "[STRING PART]: " << string_buffer << std::endl;
        string_buffer.clear();
    }
    std::cout << "[INTERPOLATED STRING END]" << std::endl;
    yy_pop_state();
}

<STRING_INTERP><<EOF>> {
    std::cerr << "ERROR: unclosed interpolated string" << std::endl;
    yy_pop_state();
}

<INTERPOLATION><<EOF>> {
    std::cerr << "ERROR: unclosed interpolation $()" << std::endl;
    if (!interp_depth_stack.empty()) interp_depth_stack.pop_back();
    yy_pop_state();
}

"bool" { return BOOL;}
"int" { return INT;}
"char" { return CHAR;}
"string" {
    std::cerr << "LEXER: STRING TYPE" << std::endl;
    return STRING_TYPE;
}
"void" { return VOID;}

"class" { return CLASS;}
"enum" { return ENUM;}
"import" { return IMPORT; }
"const" { return CONST; }

"abstract" {  }
"override" { return OVERRIDE;}
"private" { return PRIVATE;}
"protected" { return PROTECTED;}
"public" { return PUBLIC;}
"static" { return STATIC;}

"const" { return CONST;}
"function" {  }

"if" { return IF;}
"else" { return ELSE;}

"while" { return WHILE;}
"do" { return DO;}
"for" { return FOR;}

"continue" { return CONTINUE;}
"break" { return BREAK;}
"return" { return RETURN;}

"true" { yylval.boolLit = 1; return BOOL_LITERAL;}
"false" { yylval.boolLit = 0; return BOOL_LITERAL;}
"null" { return NULL_LITERAL;}

"new" { return NEW;}
"this" { return THIS;}
"super" { return SUPER;}

"." { return yytext[0];}

"/=" { return DIV_ASSIGN;}
"/" { return yytext[0];}

"-=" { return SUB_ASSIGN;}
"-" { return yytext[0];}

"+=" { return ADD_ASSIGN;}
"+" { return yytext[0];}

"<=" { return LE;}
"<" { return yytext[0];}

">=" { return GE;}
">" { return yytext[0];}

"!=" { return NE;}
"!" { return yytext[0];}

"==" { return EQ;}
"=" { return yytext[0];}

"*=" { return MUL_ASSIGN;}
"*" { return yytext[0];}

"(" { return yytext[0];}
")" { return yytext[0];}
"[" { return yytext[0];}
"]" { return yytext[0];}
"{" { return yytext[0];}
"}" { return yytext[0];}

"," { return yytext[0];}
";" { return yytext[0];}
":" { return yytext[0];}

"~" { return yytext[0];}
"$" { return yytext[0];}

[A-Za-z_][A-Za-z0-9_]* {
    yylval.identifier = new std::string(yytext, yyleng);
    return ID;
}
0[xX]{hexdigits} {
    long long v;
    if (!parse_int_literal(yytext, v)) {
        std::cerr << yylineno << ": ERROR - integer literal out of range: " << yytext << "\n";
    }
    yylval.intLit = (int)v;
    return INT_LITERAL;
}
0[bB]{bindigits} {
    long long v;
    if (!parse_int_literal(yytext, v)) {
        std::cerr << yylineno << ": ERROR - integer literal out of range: " << yytext << "\n";
    }
    yylval.intLit = (int)v;
    return INT_LITERAL;
}
{decdigits} {
    long long v;
    if (!parse_int_literal(yytext, v)) {
        std::cerr << yylineno << ": ERROR - integer literal out of range: " << yytext << "\n";
    }
    yylval.intLit = (int)v;
    return INT_LITERAL;
}

[ \t\n]+ {}

<*>. { std::cerr << "Unexpected char \'" << yytext[0] << "\'"<< std::endl;}

%%

void add_character_value(bool in_character, bool& char_found, bool& string_with_error, int line)
{
    if (in_character) {
        if (char_found) {
            string_with_error = true;
            std::cerr << line << ": ERROR - char literal can contain only one symbol" << std::endl;
        }
        else
            char_found = true;
    }
}

long long to_int(const char* text, int base) {
    std::string s = remove_underscore(text);
    return strtoll(s.c_str(), NULL, base);
}

std::string remove_underscore(const char* text) {
    std::string s(text);
    s.erase(std::remove(s.begin(), s.end(), '_'), s.end());
    return s;
}

bool is_valid_unicode(unsigned long ch) {
    return ch <= 0x10FFFF && !(ch >= 0xD800 && ch <= 0xDFFF);
}

void append_utf8(std::string& str, unsigned long ch) {
    if (ch < 0x80) {
        str += (char)ch;
    } else if (ch < 0x800) {
        str += (char)(0xC0 | (ch >> 6));
        str += (char)(0x80 | (ch & 0x3F));
    } else if (ch < 0x10000) {
        str += (char)(0xE0 | (ch >> 12));
        str += (char)(0x80 | ((ch >> 6) & 0x3F));
        str += (char)(0x80 | (ch & 0x3F));
    } else {
        str += (char)(0xF0 | (ch >> 18));
        str += (char)(0x80 | ((ch >> 12) & 0x3F));
        str += (char)(0x80 | ((ch >> 6) & 0x3F));
        str += (char)(0x80 | (ch & 0x3F));
    }
}

bool resolve_html_code(const std::string& sym_name, std::string& result_str) {
    static const std::unordered_map<std::string, unsigned long> symbols = {
        {"euro", 0x20AC}, {"amp", '&'},
        {"lt", '<'}, {"gt", '>'},
        {"quot", '"'}, {"copy", 0xA9},
        {"frac12", 0xBD}, {"alpha", 0x3B1},
        {"Alpha", 0x391},
    };
    auto symbol = symbols.find(sym_name);
    if (symbol == symbols.end())
        return false;
    result_str.clear();
    append_utf8(result_str, symbol->second);
    return true;
}

bool parse_int_literal(const char* text, long long& out) {
    std::string s = remove_underscore(text);
    int base = 10;
    if (s.size() > 2 && s[0]=='0' && (s[1]=='x' || s[1]=='X')) {
        base = 16;
        s.erase(0, 2);
    }
    else if (s.size() > 2 && s[0]=='0' && (s[1]=='b' || s[1]=='B')) {
        base = 2;
        s.erase(0, 2);
    }
    errno = 0;
    out = strtoll(s.c_str(), nullptr, base);
    return errno != ERANGE && out <= INT_MAX;
}