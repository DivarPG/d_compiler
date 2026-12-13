#pragma once
#include "tree_nodes.hpp"

// Печатает всё дерево в формате Graphviz dot в stdout.
void print_program_dot(ProgramNode* node);

void print_global_decl_dot(GlobalDeclNode* node);
void print_type_dot(TypeNode* node);
void print_var_decl_dot(VarDeclNode* node);
void print_var_dot(VarNode* node);
void print_enum_dot(EnumNode* node);
void print_enum_member_dot(EnumMemberNode* node);
void print_stmt_dot(StmtNode* node);
void print_expr_dot(ExprNode* node);
void print_function_dot(FunctionNode* node, const char* kind);
void print_param_dot(ParamNode* node);
void print_class_dot(ClassNode* node);
void print_class_member_dot(ClassMemberNode* node);
