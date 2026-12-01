%token BOOL INT VOID
%token CHAR STRING
%token CLASS ENUM OVERRIDE PRIVATE PROTECTED PUBLIC
%token STATIC CONST IMPORT
%token IF ELSE
%token WHILE DO FOR
%token CONTINUE BREAK RETURN
%token TRUE FALSE NULL
%token NEW THIS SUPER

%token INT_LITERAL
%token STRING_LITERAL CHAR_LITERAL
%token TRUE_LITERAL FALSE_LITERAL
%token NULL_LITERAL
%token ID

%token TO_TEXT

%right '=' ADD_ASSIGN SUB_ASSIGN MUL_ASSIGN DIV_ASSIGN
%left '<' '>' LE GE EQ NE
%left '+' '-' '~'
%left '*' '/'
%precedence UNIMINUS NOT
%precedence NEW_WITHOUT_ARGS
%precedence '.' '(' '['

%start program

%%
/*-------------------GLOBAL-------------------*/
program:
    global_decl_list
    ;

global_decl_list:
    global_decl
    | global_decl_list global_decl
    ;

global_decl:
    function_decl
    | function_def
    | var_decl ';'
    | class_decl
    | enum_decl
    | import_decl
    | ';'
    ;

/*-------------------ENUM-------------------*/
enum_decl:
    ENUM ID '{' comma_enum_members_list '}'
    ;

comma_enum_members_list:
    enum_members_list
    | enum_members_list ','
    ;

enum_members_list:
    enum_member
    | enum_members_list ',' enum_member
    ;

enum_member:
    ID
    | ID '=' expr
    ;

/*-------------------STMT-------------------*/
stmt_list_e:
    /*EMPTY*/
    | stmt_list
    ;

stmt_list:
    stmt
    | stmt_list stmt
    ;

stmt:
    block
    | ';'
    | if_stmt
    | for_stmt
    | while_stmt
    | do_while_stmt
    | break_stmt
    | continue_stmt
    | var_decl ';'
    | expr ';'
    | return_stmt
    | enum_decl
    | function_decl
    | function_def
    | class_decl
    | import_decl
    ;

return_stmt: RETURN ';'
           | RETURN expr ';'
           ;

/*-------------------IF-------------------*/
if_stmt:
    IF '(' expr ')' stmt
    | IF '(' expr ')' stmt ELSE stmt
    ;

/*-------------------LOOPS-------------------*/
while_stmt:
    WHILE '(' expr ')' stmt
    ;

for_stmt:
    FOR '(' for_init_e ';' expr_e ';' expr_e ')' stmt
    ;

for_init_e:
    /*EMPTY*/
    | var_decl
    | expr
    ;

do_while_stmt:
    DO stmt WHILE '(' expr ')' ';'
    ;

continue_stmt:
    CONTINUE ';'
    ;

break_stmt:
    BREAK ';'
    ;

/*-------------------TYPE-------------------*/
type:
    base_type
    | ID
    | array_type
    | type_or_expr
    ;

array_type:
    base_type dim
    | ID '[' ']'
    | type_or_expr '[' ']'
    | array_type dim
    ;

dim:
    '[' ']'
    | '[' expr ']'
    ;

type_or_expr:
      ID '[' expr ']'
    | type_or_expr '[' expr ']'
    ;

base_type:
    INT
    | CHAR
    | STRING
    | BOOL
    ;

/*-------------------VAR DECL-------------------*/

var_decl:
    type var_decl_list
    ;

var_decl_list:
    var
    | var_decl_list ',' var
    ;

var:
    ID
    | ID '=' expr
    ;

/*-------------------EXPR-------------------*/
expr:
    expr '=' expr
    | expr ADD_ASSIGN expr
    | expr SUB_ASSIGN expr
    | expr MUL_ASSIGN expr
    | expr DIV_ASSIGN expr
    | expr EQ expr
    | expr NE expr
    | expr '<' expr
    | expr '>' expr
    | expr LE expr
    | expr GE expr
    | expr '+' expr
    | expr '-' expr
    | expr '*' expr
    | expr '/' expr
    | expr '~' expr
    | '-' expr %prec UNIMINUS
    | '!' expr %prec NOT
    | operand
    ;

operand:
    ID
    | type_or_expr
    | postfix_expr
    ;

postfix_expr:
    primary_expr
    | operand '(' expr_list_e ')'
    | operand '.' ID
    | postfix_expr '[' expr ']'
    ;

primary_expr:
    INT_LITERAL
    | CHAR_LITERAL
    | STRING_LITERAL
    | TRUE_LITERAL
    | FALSE_LITERAL
    | NULL_LITERAL
    | THIS
    | SUPER
    | '(' expr ')'
    | '[' expr_list_e ']'
    | new_expr
    | TO_TEXT '(' expr ')'
    ;

expr_e:
    /*EMPTY*/
    | expr
    ;

expr_list_e:
    /*EMPTY*/
    | expr_list
    ;

expr_list:
    expr
    | expr_list ',' expr
    ;

/*-------------------FUNCTION-------------------*/

function_decl: type ID '(' param_list_e ')' ';'
             | VOID ID '(' param_list_e ')' ';'
             ;

function_def: type ID '(' param_list_e ')' block
            | VOID ID '(' param_list_e ')' block
            ;

block: '{' stmt_list_e '}'
     ;

param_list_e: /* EMPTY */
            | param_list
            ;

param_list: param
          | param_list ',' param
          ;

param: type ID
     ;
/*-------------------CLASS-------------------*/

class_decl: CLASS ID base_class_e '{' class_member_list_e '}'
          ;

base_class_e: /* EMPTY */
            | ':' ID
            ;

class_member_list_e: /* EMPTY */
                   | class_member_list
                   ;

class_member_list: class_member
                 | class_member_list class_member
                 ;

class_member: member_decl
            | STATIC ':'
            | STATIC '{' class_member_list_e '}'
            | STATIC static_member_decl
            | STATIC visibility static_member_decl
            | visibility STATIC static_member_decl
            | visibility ':'
            | visibility '{' class_member_list_e '}'
            | visibility member_decl
            | STATIC visibility ':'
            | STATIC visibility '{' class_member_list_e '}'
            | visibility STATIC ':'
            | visibility STATIC '{' class_member_list_e '}'
            | ';'
            ;

member_decl : var_decl ';'
            | function_decl
            | function_def
            | constructor_def
            | destructor_def
            | override_method_def
            | enum_decl
            | class_decl
            | import_decl
            ;

static_member_decl: var_decl ';'
                  | function_decl
                  | function_def
                  ;

visibility  : PUBLIC
            | PRIVATE
            | PROTECTED
            ;

constructor_def: THIS '(' param_list_e ')' block
               ;

destructor_def: '~' THIS '(' ')' block
              ;

override_method_def: OVERRIDE function_def
                   ;

new_expr: NEW ID %prec NEW_WITHOUT_ARGS
        | NEW ID '(' expr_list_e ')'
        ;

/*-------------------IMPORT-------------------*/
import_decl: IMPORT module_name ';'
           ;

module_name: ID
           | module_name '.' ID
           ;

%%