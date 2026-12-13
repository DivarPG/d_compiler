%code requires {
    #include <string>
    #include <vector>
    #include "tree_nodes.hpp"
}

%{
    #include <cstdio>
    #include "tree_creators.hpp"
    #include "tree_dot_visual.hpp"
    #include <cstdlib>
    #include <string>
    extern int yylineno;
    void yyerror(const char* s)
    {
        fprintf(stderr, "PARSER ERROR: %s at line %d\n", s, yylineno);
    }
    extern int yylex(void);
    extern FILE* yyin;
    ProgramNode *result = nullptr;
%}

%union {
    int                     intLit;
    char                    charLit;
    bool                    boolLit;
    std::string*            strLit;
    std::string*            identifier;

    Visibility   vis;

    ProgramNode*     program;
    GlobalDeclNode*  global_decl;
    TypeNode*        type;
    VarDeclNode*     var_decl;
    VarNode*         var;
    EnumNode*        enum_decl;
    EnumMemberNode*  enum_member;
    StmtNode*        stmt;
    ExprNode*        expr;
    FunctionNode*    func;
    ParamNode*       param;
    ClassNode*       cls;
    ClassMemberNode* class_member;

    std::vector<GlobalDeclNode*>*   global_decls;
    std::vector<VarNode*>*          vars;
    std::vector<EnumMemberNode*>*   enum_members;
    std::vector<StmtNode*>*         stmts;
    std::vector<ExprNode*>*         exprs;
    std::vector<ParamNode*>*        params;
    std::vector<ClassMemberNode*>*  class_members;
}

%token BOOL INT VOID
%token CHAR STRING_TYPE
%token CLASS ENUM OVERRIDE PRIVATE PROTECTED PUBLIC
%token STATIC CONST IMPORT
%token IF ELSE
%token WHILE DO FOR
%token CONTINUE BREAK RETURN
%token NEW THIS SUPER

%token<intLit> INT_LITERAL
%token<charLit> CHAR_LITERAL
%token<boolLit> BOOL_LITERAL
%token<strLit> STRING_LITERAL
%token NULL_LITERAL
%token<identifier> ID

%token TO_TEXT

%right '=' ADD_ASSIGN SUB_ASSIGN MUL_ASSIGN DIV_ASSIGN
%left '<' '>' LE GE EQ NE
%left '+' '-' '~'
%left '*' '/'
%precedence UNIMINUS NOT
%precedence NEW_WITHOUT_ARGS
%precedence '.' '(' '['

// -------------- types --------------

%type<program> program
%type<global_decls> global_decl_list
%type<global_decl> global_decl import_decl
%type<identifier> module_name

%type<global_decl> enum_decl
%type<enum_members> comma_enum_members_list enum_members_list
%type<enum_member> enum_member

%type<stmts> stmt_list_e stmt_list
%type<stmt> stmt block if_stmt while_stmt for_stmt do_while_stmt
            break_stmt continue_stmt return_stmt for_init_e

%type<type> type array_type base_type

%type<var_decl> var_decl
%type<vars> var_decl_list
%type<var> var

%type<expr> expr expr_e type_or_expr expr_arr_access new_expr
%type<exprs> expr_list_e expr_list

%type<func> function_decl function_def
%type<params> param_list_e param_list
%type<param> param

%type<global_decl> class_decl
%type<identifier> base_class_e
%type<class_members> class_member_list_e class_member_list
%type<class_member> class_member member_decl static_member_decl
                    constructor_def destructor_def override_method_def
%type<vis> visibility

// ----------------------------

%start program

%%
/*-------------------GLOBAL-------------------*/
program:
    global_decl_list { $$ = create_program($1); result = $$; }
    ;

global_decl_list:
    global_decl { $$ = new std::vector<GlobalDeclNode*>(); if ($1) $$->push_back($1); }
    | global_decl_list global_decl { $$ = $1; if ($2) $$->push_back($2); }
    ;

global_decl:
    function_decl { $$ = create_global_func($1); }
    | function_def { $$ = create_global_func($1); }
    | var_decl ';' { $$ = create_global_var($1); }
    | class_decl { $$ = $1; }
    | enum_decl { $$ = $1; }
    | import_decl { $$ = $1; }
    | ';' { $$ = nullptr; }
    ;

/*-------------------ENUM-------------------*/
enum_decl:
    ENUM ID '{' comma_enum_members_list '}'
        { $$ = create_enum_decl(create_enum($2, $4));}
    ;

comma_enum_members_list:
    enum_members_list { $$ = $1; }
    | enum_members_list ',' { $$ = $1; }
    ;

enum_members_list:
    enum_member { $$ = new std::vector<EnumMemberNode*>(); $$->push_back($1);}
    | enum_members_list ',' enum_member { $$ = $1; $$->push_back($3);}
    ;

enum_member:
    ID {$$ = create_enum_member($1, nullptr);}
    | ID '=' expr {$$ = create_enum_member($1, $3);}
    ;

/*-------------------STMT-------------------*/
stmt_list_e:
    /*EMPTY*/ { $$ = new std::vector<StmtNode*>(); }
    | stmt_list { $$ = $1; }
    ;

stmt_list:
    stmt { $$ = new std::vector<StmtNode*>(); $$->push_back($1); }
    | stmt_list stmt { $$ = $1; $$->push_back($2); }
    ;

stmt:
    block { $$ = $1; }
    | ';' { $$ = create_empty_stmt(); }
    | if_stmt { $$ = $1; }
    | for_stmt { $$ = $1; }
    | while_stmt { $$ = $1; }
    | do_while_stmt { $$ = $1; }
    | break_stmt { $$ = $1; }
    | continue_stmt { $$ = $1; }
    | var_decl ';' { $$ = create_var_stmt($1); }
    | expr ';' { $$ = create_expr_stmt($1); }
    | return_stmt { $$ = $1; }
    ;

return_stmt: RETURN ';' { $$ = create_return_stmt(nullptr); }
           | RETURN expr ';' { $$ = create_return_stmt($2); }
           ;

/*-------------------IF-------------------*/
if_stmt:
    IF '(' expr ')' stmt { $$ = create_if_stmt($3, $5, nullptr);}
    | IF '(' expr ')' stmt ELSE stmt { $$ = create_if_stmt($3, $5, $7);}
    ;

/*-------------------LOOPS-------------------*/
while_stmt:
    WHILE '(' expr ')' stmt {$$ = create_while_stmt($3, $5);}
    ;

for_stmt:
    FOR '(' for_init_e ';' expr_e ';' expr_e ')' stmt
        {$$ = create_for_stmt($3, $5, $7, $9);}
    ;

for_init_e:
    /*EMPTY*/ { $$ = nullptr; }
    | var_decl { $$ = create_var_stmt($1); }
    | expr { $$ = create_expr_stmt($1); }
    ;

do_while_stmt:
    DO stmt WHILE '(' expr ')' ';' { $$ = create_do_while_stmt($5, $2); }
    ;

continue_stmt:
    CONTINUE ';' { $$ = create_continue_stmt(); }
    ;

break_stmt:
    BREAK ';' { $$ = create_break_stmt(); }
    ;

/*-------------------TYPE-------------------*/
type:
    base_type { $$ = $1; }
    | array_type { $$ = $1; }
    | type_or_expr { $$ = expr_to_type($1); }
    | CONST type { $$ = $2; $$->is_const = true; }
    ;

array_type:
    base_type '[' expr ']' { $$ = add_dimension($1, $3); }
    | array_type '[' expr ']' { $$ = add_dimension($1, $3); }
    ;

type_or_expr:
      ID { $$ = create_id_expr($1); }
    | type_or_expr '[' expr ']' { $$ = create_arr_access_expr($1, $3); }
    ;

base_type:
    INT { $$ = create_base_type(T_INT); }
    | CHAR { $$ = create_base_type(T_CHAR); }
    | BOOL { $$ = create_base_type(T_BOOL); }
    | STRING_TYPE { $$ = create_base_type(T_STRING); }
    ;

/*-------------------VAR DECL-------------------*/

var_decl:
    type var_decl_list { $$ = create_var_decl($1, $2); }
    ;

var_decl_list:
    var { $$ = new std::vector<VarNode*>(); $$->push_back($1); }
    | var_decl_list ',' var { $$ = $1; $$->push_back($3); }
    ;

var:
    ID { $$ = create_var($1, nullptr); }
    | ID '=' expr { $$ = create_var($1, $3); }
    ;

/*-------------------EXPR-------------------*/
expr:
    INT_LITERAL { $$ = create_int_expr($1); }
    | CHAR_LITERAL { $$ = create_char_expr($1); }
    | BOOL_LITERAL { $$ = create_bool_expr($1); }
    | STRING_LITERAL { $$ = create_str_expr($1); }
    | NULL_LITERAL { $$ = create_null_expr(); }
    | type_or_expr { $$ = $1; }
    | THIS { $$ = create_this_expr(); }
    | SUPER { $$ = create_super_expr(); }
    | '(' expr ')'     { $$ = $2; }
    | '[' expr_list_e ']' { $$ = create_arr_init_expr($2); }
    | new_expr { $$ = $1; }
    | TO_TEXT '(' expr ')' { $$ = create_to_text_expr(); }
    | expr '=' expr { $$ = create_bin_expr(E_ASSIGN, $1, $3); }
    | expr ADD_ASSIGN expr { $$ = create_bin_expr(E_ADD_ASSIGN, $1, $3); }
    | expr SUB_ASSIGN expr { $$ = create_bin_expr(E_SUB_ASSIGN, $1, $3); }
    | expr MUL_ASSIGN expr { $$ = create_bin_expr(E_MUL_ASSIGN, $1, $3); }
    | expr DIV_ASSIGN expr { $$ = create_bin_expr(E_DIV_ASSIGN, $1, $3); }
    | expr EQ expr { $$ = create_bin_expr(E_EQ, $1, $3); }
    | expr NE expr { $$ = create_bin_expr(E_NE, $1, $3); }
    | expr '<' expr { $$ = create_bin_expr(E_LESS, $1, $3); }
    | expr '>' expr { $$ = create_bin_expr(E_GREATER, $1, $3); }
    | expr LE expr { $$ = create_bin_expr(E_LESS_EQUAL, $1, $3); }
    | expr GE expr { $$ = create_bin_expr(E_GREATER_EQUAL, $1, $3); }
    | expr '+' expr { $$ = create_bin_expr(E_PLUS, $1, $3); }
    | expr '-' expr { $$ = create_bin_expr(E_MINUS, $1, $3); }
    | expr '*' expr { $$ = create_bin_expr(E_MUL, $1, $3); }
    | expr '/' expr { $$ = create_bin_expr(E_DIV, $1, $3); }
    | expr '~' expr { $$ = create_bin_expr(E_CONCAT, $1, $3); }
    | ID '(' expr_list_e ')' { $$ = create_func_call_expr($1, $3); }
    | expr '.' ID '(' expr_list_e ')' { $$ = create_method_call_expr($1, $3, $5); }
    | expr '.' ID { $$ = create_field_expr($1, $3); }
    | expr_arr_access { $$ = $1; }
    | '-' expr %prec UNIMINUS { $$ = create_un_expr(E_U_MINUS, $2); }
    | '!' expr %prec NOT { $$ = create_un_expr(E_NOT, $2); }
    ;

expr_arr_access:
    ID '(' expr_list_e ')' '[' expr ']'
        { $$ = create_arr_access_expr(create_func_call_expr($1, $3), $6); }
    | expr '.' ID '(' expr_list_e ')' '[' expr ']'
        { $$ = create_arr_access_expr(create_method_call_expr($1, $3, $5), $8); }
    | expr '.' ID '[' expr ']'
        { $$ = create_arr_access_expr(create_field_expr($1, $3), $5); }
    | '(' expr ')' '[' expr ']' { $$ = create_arr_access_expr($2, $5); }
    | expr_arr_access '[' expr ']' { $$ = create_arr_access_expr($1, $3); }
    ;

expr_e:
    /*EMPTY*/ { $$ = nullptr; }
    | expr { $$ = $1; }
    ;

expr_list_e:
    /*EMPTY*/ { $$ = new std::vector<ExprNode*>(); }
    | expr_list { $$ = $1; }
    ;

expr_list:
    expr { $$ = new std::vector<ExprNode*>(); $$->push_back($1); }
    | expr_list ',' expr { $$ = $1; $$->push_back($3); }
    ;

/*-------------------FUNCTION-------------------*/

function_decl: type ID '(' param_list_e ')' ';' { $$ = create_func($1, $2, $4, nullptr); }
             | VOID ID '(' param_list_e ')' ';'
                { $$ = create_func(create_base_type(T_VOID), $2, $4, nullptr); }
             ;

function_def: type ID '(' param_list_e ')' block { $$ = create_func($1, $2, $4, $6); }
            | VOID ID '(' param_list_e ')' block
                { $$ = create_func(create_base_type(T_VOID), $2, $4, $6); }
            ;

block: '{' stmt_list_e '}' { $$ = create_block_stmt($2); }
     ;

param_list_e: /* EMPTY */ { $$ = new std::vector<ParamNode*>(); }
            | param_list { $$ = $1; }
            ;

param_list: param { $$ = new std::vector<ParamNode*>(); $$->push_back($1); }
          | param_list ',' param { $$ = $1; $$->push_back($3); }
          ;

param: type ID { $$ = create_param($1, $2); }
     ;
/*-------------------CLASS-------------------*/

class_decl: CLASS ID base_class_e '{' class_member_list_e '}'
                { $$ = create_class_decl(create_class($2, $3, $5)); }
          ;

base_class_e: /* EMPTY */ { $$ = nullptr; }
            | ':' ID { $$ = $2; }
            ;

class_member_list_e: /* EMPTY */ { $$ = new std::vector<ClassMemberNode*>(); }
                   | class_member_list { $$ = $1; }
                   ;

class_member_list: class_member { $$ = new std::vector<ClassMemberNode*>(); if ($1) $$->push_back($1); }
                 | class_member_list class_member { $$ = $1; if ($2) $$->push_back($2); }
                 ;

class_member: member_decl { $$ = $1; }
            | STATIC ':' { $$ = create_label_member(V_NONE, true); }
            | STATIC '{' class_member_list_e '}' { $$ = create_group_member(V_NONE, true, $3); }
            | STATIC static_member_decl { $$ = apply_modifiers($2, V_NONE, true); }
            | STATIC visibility static_member_decl { $$ = apply_modifiers($3, $2, true); }
            | visibility STATIC static_member_decl { $$ = apply_modifiers($3, $1, true); }
            | visibility ':' { $$ = create_label_member($1, false); }
            | visibility '{' class_member_list_e '}' { $$ = create_group_member($1, false, $3); }
            | visibility member_decl { $$ = apply_modifiers($2, $1, false); }
            | STATIC visibility ':'  { $$ = create_label_member($2, true); }
            | STATIC visibility '{' class_member_list_e '}' { $$ = create_group_member($2, true, $4); }
            | visibility STATIC ':' { $$ = create_label_member($1, true); }
            | visibility STATIC '{' class_member_list_e '}' { $$ = create_group_member($1, true, $4); }
            | ';' { $$ = nullptr; }
            ;

member_decl : var_decl ';' { $$ = create_field_member($1); }
            | function_decl { $$ = create_method_member($1); }
            | function_def { $$ = create_method_member($1); }
            | constructor_def { $$ = $1; }
            | destructor_def { $$ = $1; }
            | override_method_def { $$ = $1; }
            ;

static_member_decl: var_decl ';' { $$ = create_field_member($1); }
                  | function_decl { $$ = create_method_member($1); }
                  | function_def { $$ = create_method_member($1); }
                  ;

visibility  : PUBLIC { $$ = V_PUBLIC; }
            | PRIVATE { $$ = V_PRIVATE; }
            | PROTECTED { $$ = V_PROTECTED; }
            ;

constructor_def: THIS '(' param_list_e ')' block
                    { $$ = create_constructor_member(create_func(nullptr, new std::string("this"), $3, $5)); }
               ;

destructor_def: '~' THIS '(' ')' block
                    { $$ = create_destructor_member(create_func(nullptr, new std::string("~this"), nullptr, $5)); }
              ;

override_method_def: OVERRIDE function_def { $$ = create_method_member($2); $$->is_override = true; }
                   ;

new_expr: NEW ID %prec NEW_WITHOUT_ARGS { $$ = create_new_expr($2, nullptr); }
        | NEW ID '(' expr_list_e ')' { $$ = create_new_expr($2, $4); }
        ;

/*-------------------IMPORT-------------------*/
import_decl: IMPORT module_name ';' { $$ = create_import($2); }
           ;

module_name: ID { $$ = $1; }
           | module_name '.' ID { $$ = $1; $$->append("."); $$->append(*$3); delete $3; }
           ;

%%

int main(int argc, char* argv[])
{
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <input_file>\n", argv[0]);
        return 1;
    }

    yyin = fopen(argv[1], "r");

    if (!yyin) {
        perror("Cannot open input file");
        return 1;
    }

    int rc = yyparse();
    fclose(yyin);

    fprintf(stderr, "DEBUG: yyparse rc = %d\n", rc);
    fprintf(stderr, "DEBUG: result = %p\n", (void*)result);

    if (rc != 0 || !result) {
        fprintf(stderr, "FAILED\n");
        return 1;
    }
    fprintf(stderr, "result = %p\n", (void*)result);
    fprintf(stderr, "body size = %zu\n", result->body.size());
    print_program_dot(result);
    return 0;
}