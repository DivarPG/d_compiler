#pragma once
#include <string>
#include <vector>

struct ProgramNode;
struct GlobalDeclNode;
struct StmtNode;
struct TypeNode;
struct ExprNode;
struct FunctionNode;
struct ClassNode;
struct ClassMemberNode;
struct VarDeclNode;
struct VarNode;
struct EnumNode;
struct EnumMemberNode;
struct ParamNode;

struct ProgramNode
{
    int node_id = 0;
    std::vector<GlobalDeclNode*> body;
};

//----------------------------- Type -----------------------------

enum GlobalDeclNodeType { G_FUNC, G_VAR, G_CLASS, G_ENUM, G_IMPORT };

struct GlobalDeclNode
{
    int node_id = 0;
    GlobalDeclNodeType type = G_FUNC;
    FunctionNode* function = nullptr;
    VarDeclNode* var_decl = nullptr;
    ClassNode* class_decl = nullptr;
    EnumNode* enum_decl = nullptr;
    std::string* import_path = nullptr;
};

//----------------------------- Type -----------------------------

enum TypeNodeType { T_INT, T_CHAR, T_BOOL, T_STRING, T_ID, T_ARRAY, T_VOID };

struct TypeNode
{
    int node_id = 0;
    TypeNodeType type = T_INT;

    bool is_const = false;
    std::string* id = nullptr;

    TypeNode* element = nullptr;
    std::vector<ExprNode*> dims;
};

//----------------------------- Var -----------------------------

struct VarDeclNode
{
    int node_id = 0;
    TypeNode* type = nullptr;
    std::vector<VarNode*> vars;
};

struct VarNode
{
    int node_id = 0;
    std::string* id = nullptr;
    ExprNode* init = nullptr;
};

//----------------------------- Enum -----------------------------

struct EnumNode
{
    int node_id = 0;
    std::string* id = nullptr;
    std::vector<EnumMemberNode*> members;
};

struct EnumMemberNode
{
    int node_id = 0;
    std::string* id = nullptr;
    ExprNode* init = nullptr;
};

//----------------------------- Stmt -----------------------------

enum StmtNodeType
{
    S_BLOCK, S_EMPTY, S_IF, S_FOR, S_WHILE, S_DO_WHILE,
    S_BREAK, S_CONTINUE, S_VAR, S_EXPR, S_RETURN
};

struct StmtNode
{
    int node_id = 0;
    StmtNodeType type = S_EMPTY;

    std::vector<StmtNode*> stmts; // block stmt
    VarDeclNode* var_decl = nullptr;
    ExprNode* expr = nullptr; //expr + return
    ExprNode* condition = nullptr; // if + loops

    StmtNode* true_branch = nullptr;
    StmtNode* false_branch = nullptr;
    StmtNode* body = nullptr; //loops

    StmtNode* for_init = nullptr;
    ExprNode* for_step = nullptr;
};

//----------------------------- Expr -----------------------------
//НЕОБХОДИМО РАЗОБРАТЬСЯ С NEW SUPER THIS TO_TEXT
enum ExprNodeType
{
    E_ID, E_INT, E_CHAR, E_BOOL, E_STR, E_NULL, E_THIS, E_SUPER, E_ARR_INIT, E_NEW,
    E_TO_TEXT, E_ASSIGN, E_ADD_ASSIGN, E_SUB_ASSIGN, E_MUL_ASSIGN, E_DIV_ASSIGN, E_CONCAT,
    E_EQ, E_NE, E_LESS, E_GREATER, E_LESS_EQUAL, E_GREATER_EQUAL, E_NOT, E_U_MINUS,
    E_PLUS, E_MINUS, E_MUL, E_DIV, E_FUNC_CALL, E_METHOD_CALL, E_FIELD, E_ARR_ACCESS
};

struct ExprNode
{
    int node_id = 0;
    ExprNodeType type = E_NULL;

    int int_value = 0;
    char char_value = '\0';
    bool bool_value = false;
    std::string* str_value = nullptr;

    std::string* id = nullptr;
    std::vector<ExprNode*> args;

    ExprNode* left = nullptr;
    ExprNode* right = nullptr;
};

//----------------------------- Func -----------------------------

struct FunctionNode
{
    int node_id = 0;
    TypeNode* type = nullptr;
    std::string* id = nullptr;
    std::vector<ParamNode*> params;
    bool has_body = false;
    std::vector<StmtNode*> body;
};

struct ParamNode
{
    int node_id = 0;
    std::string* id = nullptr;
    TypeNode* type = nullptr;
};

//----------------------------- Class -----------------------------

struct ClassNode
{
    int node_id = 0;
    std::string* id = nullptr;
    std::string* base_class = nullptr;
    std::vector<ClassMemberNode*> members;
};

enum ClassMemberNodeType
{
    CM_METHOD, CM_FIELD, CM_CONSTRUCTOR,
    CM_DESTRUCTOR, CM_LABEL, CM_GROUP
};

enum Visibility { V_NONE, V_PUBLIC, V_PRIVATE, V_PROTECTED };

struct ClassMemberNode
{
    int node_id = 0;
    ClassMemberNodeType member_type = CM_FIELD;

    bool is_static = false;
    bool is_override = false;
    Visibility visibility = V_NONE;

    VarDeclNode* field = nullptr;
    FunctionNode* method = nullptr;
    std::vector<ClassMemberNode*> members;
};
