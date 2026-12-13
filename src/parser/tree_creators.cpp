#include "tree_creators.hpp"
#include <cstdio>
#include <iostream>
#include <utility>

static int next_id = 0;

template <class T>
static T* make_node()
{
    T* n = new T();
    n->node_id = next_id++;
    return n;
}

template <class T>
static void take_vector(std::vector<T>& dst, std::vector<T>* src)
{
    if (src)
    {
        dst = std::move(*src);
        delete src;
    }
}

ProgramNode* create_program(std::vector<GlobalDeclNode*>* body)
{
    ProgramNode* prog = make_node<ProgramNode>();
    take_vector(prog->body, body);
    return prog;
}

//--------------------------------- GlobalDecl ---------------------------------

GlobalDeclNode* create_global_func(FunctionNode* func)
{
    GlobalDeclNode* node = make_node<GlobalDeclNode>();
    node->type = G_FUNC;
    node->function = func;
    return node;
}

GlobalDeclNode* create_global_var(VarDeclNode* var)
{
    GlobalDeclNode* node = make_node<GlobalDeclNode>();
    node->type = G_VAR;
    node->var_decl = var;
    return node;
}

GlobalDeclNode* create_class_decl(ClassNode* cls)
{
    GlobalDeclNode* node = make_node<GlobalDeclNode>();
    node->type = G_CLASS;
    node->class_decl = cls;
    return node;
}

GlobalDeclNode* create_enum_decl(EnumNode* enm)
{
    GlobalDeclNode* node = make_node<GlobalDeclNode>();
    node->type = G_ENUM;
    node->enum_decl = enm;
    return node;
}

GlobalDeclNode* create_import(std::string* path)
{
    GlobalDeclNode* node = make_node<GlobalDeclNode>();
    node->type = G_IMPORT;
    node->import_path = path;
    return node;
}

//--------------------------------- Type ---------------------------------

TypeNode* create_base_type(TypeNodeType t)
{
    TypeNode* node = make_node<TypeNode>();
    node->type = t;
    return node;
}

TypeNode* create_user_type(std::string* name)
{
    TypeNode* node = make_node<TypeNode>();
    node->type = T_ID;
    node->id = name;
    return node;
}

TypeNode* add_dimension(TypeNode* t, ExprNode* size)
{
    if (t->type != T_ARRAY)
    {
        TypeNode* arr = make_node<TypeNode>();
        arr->type = T_ARRAY;
        arr->element = t;
        t = arr;
    }
    t->dims.push_back(size);
    return t;
}

TypeNode* expr_to_type(ExprNode* e)
{
    std::vector<ExprNode*> dims;
    while (e->type == E_ARR_ACCESS)
    {
        dims.push_back(e->right);
        e = e->left;
    }
    if (e->type != E_ID)
    {
        fprintf(stderr, "internal error: expression cannot be converted to a type\n");
        exit(1);
    }
    TypeNode* t = create_user_type(e->id);
    for (auto it = dims.rbegin(); it != dims.rend(); ++it)
        t = add_dimension(t, *it);
    return t;
}

//--------------------------------- Var ---------------------------------

VarDeclNode* create_var_decl(TypeNode* type, std::vector<VarNode*>* vars)
{
    VarDeclNode* n = make_node<VarDeclNode>();
    n->type = type;
    take_vector(n->vars, vars);
    return n;
}

VarNode* create_var(std::string* id, ExprNode* init)
{
    VarNode* n = make_node<VarNode>();
    n->id = id;
    n->init = init;
    return n;
}

//--------------------------------- Enum ---------------------------------

EnumNode* create_enum(std::string* name, std::vector<EnumMemberNode*>* members)
{
    EnumNode* n = make_node<EnumNode>();
    n->id = name;
    take_vector(n->members, members);
    return n;
}

EnumMemberNode* create_enum_member(std::string* name, ExprNode* expr)
{
    EnumMemberNode* n = make_node<EnumMemberNode>();
    n->id = name;
    n->init = expr;
    return n;
}

//--------------------------------- Stmt ---------------------------------

static StmtNode* make_stmt(StmtNodeType t)
{
    StmtNode* n = make_node<StmtNode>();
    n->type = t;
    return n;
}

StmtNode* create_block_stmt(std::vector<StmtNode*>* stmts)
{
    StmtNode* n = make_stmt(S_BLOCK);
    take_vector(n->stmts, stmts);
    return n;
}

StmtNode* create_empty_stmt() { return make_stmt(S_EMPTY); }
StmtNode* create_break_stmt() { return make_stmt(S_BREAK); }
StmtNode* create_continue_stmt() { return make_stmt(S_CONTINUE); }

StmtNode* create_if_stmt(ExprNode* cond, StmtNode* tr, StmtNode* fal)
{
    StmtNode* n = make_stmt(S_IF);
    n->condition = cond;
    n->true_branch = tr;
    n->false_branch = fal;
    return n;
}

StmtNode* create_for_stmt(StmtNode* init, ExprNode* cond, ExprNode* for_step, StmtNode* body)
{
    StmtNode* n = make_stmt(S_FOR);
    n->for_init = init;
    n->condition = cond;
    n->for_step = for_step;
    n->body = body;
    return n;
}

StmtNode* create_while_stmt(ExprNode* cond, StmtNode* body)
{
    StmtNode* n = make_stmt(S_WHILE);
    n->condition = cond;
    n->body = body;
    return n;
}

StmtNode* create_do_while_stmt(ExprNode* cond, StmtNode* body)
{
    StmtNode* n = make_stmt(S_DO_WHILE);
    n->condition = cond;
    n->body = body;
    return n;
}

StmtNode* create_var_stmt(VarDeclNode* decl)
{
    StmtNode* n = make_stmt(S_VAR);
    n->var_decl = decl;
    return n;
}

StmtNode* create_expr_stmt(ExprNode* expr)
{
    StmtNode* n = make_stmt(S_EXPR);
    n->expr = expr;
    return n;
}

StmtNode* create_return_stmt(ExprNode* expr)
{
    StmtNode* n = make_stmt(S_RETURN);
    n->expr = expr;
    return n;
}

//--------------------------------- Expr ---------------------------------

static ExprNode* make_expr(ExprNodeType t)
{
    ExprNode* n = make_node<ExprNode>();
    n->type = t;
    return n;
}

ExprNode* create_id_expr(std::string* value)
{
    ExprNode* n = make_expr(E_ID);
    n->id = value;
    return n;
}

ExprNode* create_int_expr(int value)
{
    ExprNode* n = make_expr(E_INT);
    n->int_value = value;
    return n;
}

ExprNode* create_char_expr(char value)
{
    ExprNode* n = make_expr(E_CHAR);
    n->char_value = value;
    return n;
}

ExprNode* create_bool_expr(bool value)
{
    ExprNode* n = make_expr(E_BOOL);
    n->bool_value = value;
    return n;
}

ExprNode* create_str_expr(std::string* value)
{
    std::cerr << "STRING RECEIVED: "
              << (value ? *value : "nullptr") << std::endl;

    ExprNode* n = make_expr(E_STR);
    n->str_value = value;
    return n;
}

ExprNode* create_null_expr() { return make_expr(E_NULL); }
ExprNode* create_this_expr() { return make_expr(E_THIS); }
ExprNode* create_super_expr() { return make_expr(E_SUPER); }

ExprNode* create_arr_init_expr(std::vector<ExprNode*>* elems)
{
    ExprNode* n = make_expr(E_ARR_INIT);
    take_vector(n->args, elems);
    return n;
}

ExprNode* create_new_expr(std::string* class_name, std::vector<ExprNode*>* args)
{
    ExprNode* n = make_expr(E_NEW);
    n->id = class_name;
    take_vector(n->args, args);
    return n;
}

ExprNode* create_to_text_expr() //!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
{
    ExprNode* n = make_expr(E_TO_TEXT);
    return n;
}

ExprNode* create_bin_expr(ExprNodeType type, ExprNode* l, ExprNode* r)
{
    ExprNode* n = make_expr(type);
    n->left = l;
    n->right = r;
    return n;
}

ExprNode* create_un_expr(ExprNodeType type, ExprNode* e)
{
    ExprNode* n = make_expr(type);
    n->left = e;
    return n;
}

ExprNode* create_func_call_expr(std::string* id, std::vector<ExprNode*>* args)
{
    ExprNode* n = make_expr(E_FUNC_CALL);
    n->id = id;
    take_vector(n->args, args);
    return n;
}

ExprNode* create_method_call_expr(ExprNode* expr, std::string* id, std::vector<ExprNode*>* args)
{
    ExprNode* n = make_expr(E_METHOD_CALL);
    n->left = expr;
    n->id = id;
    take_vector(n->args, args);
    return n;
}

ExprNode* create_field_expr(ExprNode* expr, std::string* id)
{
    ExprNode* n = make_expr(E_FIELD);
    n->left = expr;
    n->id = id;
    return n;
}

ExprNode* create_arr_access_expr(ExprNode* base, ExprNode* index)
{
    ExprNode* n = make_expr(E_ARR_ACCESS);
    n->left = base;
    n->right = index;
    return n;
}

//--------------------------------- Func ---------------------------------

FunctionNode* create_func(TypeNode* t, std::string* id,
                          std::vector<ParamNode*>* params, StmtNode* body)
{
    FunctionNode* n = make_node<FunctionNode>();
    n->type = t;
    n->id = id;
    take_vector(n->params, params);
    if (body)
    {
        n->has_body = true;
        n->body = std::move(body->stmts);
        delete body;
    }
    return n;
}

ParamNode* create_param(TypeNode* t, std::string* id)
{
    ParamNode* n = make_node<ParamNode>();
    n->type = t;
    n->id = id;
    return n;
}

//--------------------------------- Class ---------------------------------

ClassNode* create_class(std::string* id, std::string* base_class,
                        std::vector<ClassMemberNode*>* members)
{
    ClassNode* n = make_node<ClassNode>();
    n->id = id;
    n->base_class = base_class;
    take_vector(n->members, members);
    return n;
}

static ClassMemberNode* make_member(ClassMemberNodeType t)
{
    ClassMemberNode* n = make_node<ClassMemberNode>();
    n->member_type = t;
    return n;
}

ClassMemberNode* create_field_member(VarDeclNode* field)
{
    ClassMemberNode* n = make_member(CM_FIELD);
    n->field = field;
    return n;
}

ClassMemberNode* create_method_member(FunctionNode* method)
{
    ClassMemberNode* n = make_member(CM_METHOD);
    n->method = method;
    return n;
}

ClassMemberNode* create_constructor_member(FunctionNode* ctor)
{
    ClassMemberNode* n = make_member(CM_CONSTRUCTOR);
    n->method = ctor;
    return n;
}

ClassMemberNode* create_destructor_member(FunctionNode* dtor)
{
    ClassMemberNode* n = make_member(CM_DESTRUCTOR);
    n->method = dtor;
    return n;
}

ClassMemberNode* create_label_member(Visibility vis, bool is_static)
{
    ClassMemberNode* n = make_member(CM_LABEL);
    n->visibility = vis;
    n->is_static = is_static;
    return n;
}

ClassMemberNode* create_group_member(Visibility vis, bool is_static,
                                     std::vector<ClassMemberNode*>* members)
{
    ClassMemberNode* n = make_member(CM_GROUP);
    n->visibility = vis;
    n->is_static = is_static;
    take_vector(n->members, members);
    return n;
}

ClassMemberNode* apply_modifiers(ClassMemberNode* m, Visibility vis, bool is_static)
{
    if (vis != V_NONE)
        m->visibility = vis;
    if (is_static)
        m->is_static = true;
    return m;
}
