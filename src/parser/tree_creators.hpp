#pragma once
#include "tree_nodes.hpp"

ProgramNode* create_program(std::vector<GlobalDeclNode*>* body);

GlobalDeclNode* create_global_func(FunctionNode* func);
GlobalDeclNode* create_global_var(VarDeclNode* var);
GlobalDeclNode* create_class_decl(ClassNode* cls);
GlobalDeclNode* create_enum_decl(EnumNode* enm);
GlobalDeclNode* create_import(std::string* path);

TypeNode* create_base_type(TypeNodeType t);
TypeNode* create_user_type(std::string* name);
TypeNode* add_dimension(TypeNode* t, ExprNode* size);
TypeNode* expr_to_type(ExprNode* e);

VarDeclNode* create_var_decl(TypeNode* type, std::vector<VarNode*>* vars);
VarNode* create_var(std::string* id, ExprNode* init);

EnumNode* create_enum(std::string* name, std::vector<EnumMemberNode*>* members); //??
EnumMemberNode* create_enum_member(std::string* name, ExprNode* expr);

StmtNode* create_block_stmt(std::vector<StmtNode*>* stmts); //??
StmtNode* create_empty_stmt();
StmtNode* create_if_stmt(ExprNode* cond, StmtNode* tr, StmtNode* fal);
StmtNode* create_for_stmt(StmtNode* init, ExprNode* cond, ExprNode* for_step, StmtNode* body);
StmtNode* create_while_stmt(ExprNode* cond, StmtNode* body);
StmtNode* create_do_while_stmt(ExprNode* cond, StmtNode* body);
StmtNode* create_break_stmt(); //??
StmtNode* create_continue_stmt(); //??
StmtNode* create_var_stmt(VarDeclNode* decl);
StmtNode* create_expr_stmt(ExprNode* expr);
StmtNode* create_return_stmt(ExprNode* expr);

ExprNode* create_id_expr(std::string* value);
ExprNode* create_int_expr(int value);
ExprNode* create_char_expr(char value);
ExprNode* create_bool_expr(bool value);
ExprNode* create_str_expr(std::string* value);
ExprNode* create_null_expr();
ExprNode* create_this_expr(); //??
ExprNode* create_super_expr(); //?/
ExprNode* create_arr_init_expr(std::vector<ExprNode*>* elems); //??
ExprNode* create_new_expr(std::string* class_name, std::vector<ExprNode*>* args);
ExprNode* create_to_text_expr(); //TO DO!!!!!!!!!!!!!!!!!!!!!!!!
ExprNode* create_bin_expr(ExprNodeType type, ExprNode* l, ExprNode* r);
ExprNode* create_un_expr(ExprNodeType type, ExprNode* e);
ExprNode* create_func_call_expr(std::string* id, std::vector<ExprNode*>* args); //??
ExprNode* create_method_call_expr(ExprNode* expr, std::string* id, std::vector<ExprNode*>* args); //??
ExprNode* create_field_expr(ExprNode* expr, std::string* id); //??
ExprNode* create_arr_access_expr(ExprNode* base, ExprNode* index);

FunctionNode* create_func(TypeNode* t, std::string* id,
                          std::vector<ParamNode*>* params, StmtNode* body); //??
ParamNode* create_param(TypeNode* t, std::string* id);

ClassNode* create_class(std::string* id, std::string* base_class,
                        std::vector<ClassMemberNode*>* members);
ClassMemberNode* create_field_member(VarDeclNode* field);
ClassMemberNode* create_method_member(FunctionNode* method);
ClassMemberNode* create_constructor_member(FunctionNode* ctor);
ClassMemberNode* create_destructor_member(FunctionNode* dtor);
ClassMemberNode* create_label_member(Visibility vis, bool is_static);
ClassMemberNode* create_group_member(Visibility vis, bool is_static,
                                     std::vector<ClassMemberNode*>* members);
ClassMemberNode* apply_modifiers(ClassMemberNode* m, Visibility vis, bool is_static);
