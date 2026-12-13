#include "tree_dot_visual.hpp"
#include <cstdio>
#include <string>

// ------------------------------------------------------------ вспомогательное

// экранирование текста для метки dot: \ " и переводы строк, непечатаемые символы
static std::string esc(const std::string& s)
{
    std::string r;
    for (unsigned char c : s) {
        switch (c) {
            case '\\': r += "\\\\"; break;
            case '"':  r += "\\\""; break;
            case '\n': r += "\\n";  break;
            case '\r': r += "\\r";  break;
            case '\t': r += "\\t";  break;
            default:
                if (c < 0x20) { char b[8]; snprintf(b, sizeof b, "\\x%02X", c); r += b; }
                else r += (char)c;
        }
    }
    return r;
}

static const char* DECL_STYLE = "shape=rect style=filled fillcolor=\"#e8eefc\"";
static const char* STMT_STYLE = "shape=rect";
static const char* EXPR_STYLE = "shape=ellipse";
static const char* TYPE_STYLE = "shape=rect style=rounded";

static void emit_node(int id, const std::string& label, const char* style)
{
    printf("%d [label=\"%s\" fontname=\"courier\" %s];\n", id, esc(label).c_str(), style);
}

static void edge(int from, int to, const std::string& label = "")
{
    if (label.empty()) printf("%d -> %d;\n", from, to);
    else               printf("%d -> %d [label=\"%s\"];\n", from, to, esc(label).c_str());
}

static std::string num(int i) { return std::to_string(i); }

static std::string name_of(const std::string* s) { return s ? *s : std::string("?"); }

// "public static override" и т.п.; пустая строка, если модификаторов нет
static std::string modifiers(const ClassMemberNode* m)
{
    std::string r;
    auto add = [&r](const char* w) { if (!r.empty()) r += ' '; r += w; };
    switch (m->visibility) {
        case V_PUBLIC:    add("public");    break;
        case V_PRIVATE:   add("private");   break;
        case V_PROTECTED: add("protected"); break;
        default: break;
    }
    if (m->is_static)   add("static");
    if (m->is_override) add("override");
    return r;
}

// ------------------------------------------------------------ program / global

// GlobalDeclNode - тонкая обёртка: рисуем сразу то, что внутри.
// Для функции, переменных, класса и enum отдельного узла-обёртки на картинке нет.
static int global_target_id(GlobalDeclNode* g)
{
    switch (g->type) {
        case G_FUNC:  return g->function->node_id;
        case G_VAR:   return g->var_decl->node_id;
        case G_CLASS: return g->class_decl->node_id;
        case G_ENUM:  return g->enum_decl->node_id;
        case G_IMPORT: return g->node_id;
    }
    return g->node_id;
}

void print_program_dot(ProgramNode* node)
{
    printf("digraph {\n");
    emit_node(node->node_id, "PROGRAM", DECL_STYLE);

    int idx = 1;
    for (GlobalDeclNode* g : node->body) {
        edge(node->node_id, global_target_id(g), num(idx++));
        print_global_decl_dot(g);
    }
    printf("}\n");
}

void print_global_decl_dot(GlobalDeclNode* node)
{
    switch (node->type) {
        case G_FUNC:   print_function_dot(node->function, "Func"); break;
        case G_VAR:    print_var_decl_dot(node->var_decl);         break;
        case G_CLASS:  print_class_dot(node->class_decl);          break;
        case G_ENUM:   print_enum_dot(node->enum_decl);            break;
        case G_IMPORT: emit_node(node->node_id, "Import: " + name_of(node->import_path), DECL_STYLE); break;
    }
}

// ------------------------------------------------------------ type

void print_type_dot(TypeNode* node)
{
    std::string c = node->is_const ? "const " : "";
    switch (node->type) {
        case T_INT:    emit_node(node->node_id, "Type: " + c + "int",    TYPE_STYLE); break;
        case T_CHAR:   emit_node(node->node_id, "Type: " + c + "char",   TYPE_STYLE); break;
        case T_BOOL:   emit_node(node->node_id, "Type: " + c + "bool",   TYPE_STYLE); break;
        case T_STRING: emit_node(node->node_id, "Type: " + c + "string", TYPE_STYLE); break;
        case T_VOID:   emit_node(node->node_id, "Type: " + c + "void",   TYPE_STYLE); break;
        case T_ID:     emit_node(node->node_id, "Type: " + c + name_of(node->id), TYPE_STYLE); break;
        case T_ARRAY:
            emit_node(node->node_id, "Type: " + c + "array, rank " + num((int)node->dims.size()), TYPE_STYLE);
            edge(node->node_id, node->element->node_id, "element type");
            print_type_dot(node->element);
            for (size_t i = 0; i < node->dims.size(); ++i) {
                edge(node->node_id, node->dims[i]->node_id, "dim " + num((int)i + 1));
                print_expr_dot(node->dims[i]);
            }
            break;
    }
}

// ------------------------------------------------------------ variables

void print_var_decl_dot(VarDeclNode* node)
{
    emit_node(node->node_id, "VarDecl", DECL_STYLE);

    edge(node->node_id, node->type->node_id, "type");
    print_type_dot(node->type);

    int idx = 1;
    for (VarNode* v : node->vars) {
        edge(node->node_id, v->node_id, "var " + num(idx++));
        print_var_dot(v);
    }
}

void print_var_dot(VarNode* node)
{
    emit_node(node->node_id, "Var: " + name_of(node->id), STMT_STYLE);
    if (node->init) {
        edge(node->node_id, node->init->node_id, "init");
        print_expr_dot(node->init);
    }
}

// ------------------------------------------------------------ enum

void print_enum_dot(EnumNode* node)
{
    emit_node(node->node_id, "Enum: " + name_of(node->id), DECL_STYLE);
    int idx = 1;
    for (EnumMemberNode* m : node->members) {
        edge(node->node_id, m->node_id, "member " + num(idx++));
        print_enum_member_dot(m);
    }
}

void print_enum_member_dot(EnumMemberNode* node)
{
    emit_node(node->node_id, "EnumMember: " + name_of(node->id), STMT_STYLE);
    if (node->init) {
        edge(node->node_id, node->init->node_id, "value");
        print_expr_dot(node->init);
    }
}

// ------------------------------------------------------------ statements

void print_stmt_dot(StmtNode* node)
{
    switch (node->type) {
        case S_BLOCK: {
            emit_node(node->node_id, "Block", STMT_STYLE);
            int idx = 1;
            for (StmtNode* s : node->stmts) {
                edge(node->node_id, s->node_id, num(idx++));
                print_stmt_dot(s);
            }
            break;
        }
        case S_EMPTY:    emit_node(node->node_id, "Empty",    STMT_STYLE); break;
        case S_BREAK:    emit_node(node->node_id, "Break",    STMT_STYLE); break;
        case S_CONTINUE: emit_node(node->node_id, "Continue", STMT_STYLE); break;

        case S_VAR:
            emit_node(node->node_id, "VarStmt", STMT_STYLE);
            edge(node->node_id, node->var_decl->node_id);
            print_var_decl_dot(node->var_decl);
            break;

        case S_EXPR:
            emit_node(node->node_id, "ExprStmt", STMT_STYLE);
            edge(node->node_id, node->expr->node_id);
            print_expr_dot(node->expr);
            break;

        case S_RETURN:
            emit_node(node->node_id, "Return", STMT_STYLE);
            if (node->expr) {
                edge(node->node_id, node->expr->node_id, "value");
                print_expr_dot(node->expr);
            }
            break;

        case S_IF:
            emit_node(node->node_id, "If", STMT_STYLE);
            edge(node->node_id, node->condition->node_id, "condition");
            print_expr_dot(node->condition);
            edge(node->node_id, node->true_branch->node_id, "then");
            print_stmt_dot(node->true_branch);
            if (node->false_branch) {
                edge(node->node_id, node->false_branch->node_id, "else");
                print_stmt_dot(node->false_branch);
            }
            break;

        case S_WHILE:
        case S_DO_WHILE:
            emit_node(node->node_id, node->type == S_WHILE ? "While" : "DoWhile", STMT_STYLE);
            edge(node->node_id, node->condition->node_id, "condition");
            print_expr_dot(node->condition);
            edge(node->node_id, node->body->node_id, "body");
            print_stmt_dot(node->body);
            break;

        case S_FOR:
            emit_node(node->node_id, "For", STMT_STYLE);
            if (node->for_init) {
                edge(node->node_id, node->for_init->node_id, "init");
                print_stmt_dot(node->for_init);
            }
            if (node->condition) {
                edge(node->node_id, node->condition->node_id, "condition");
                print_expr_dot(node->condition);
            }
            if (node->for_step) {
                edge(node->node_id, node->for_step->node_id, "step");
                print_expr_dot(node->for_step);
            }
            edge(node->node_id, node->body->node_id, "body");
            print_stmt_dot(node->body);
            break;
    }
}

// ------------------------------------------------------------ expressions

static const char* bin_label(ExprNodeType t)
{
    switch (t) {
        case E_ASSIGN:         return "=";
        case E_ADD_ASSIGN:     return "+=";
        case E_SUB_ASSIGN:     return "-=";
        case E_MUL_ASSIGN:     return "*=";
        case E_DIV_ASSIGN:     return "/=";
        case E_CONCAT:         return "~";
        case E_EQ:             return "==";
        case E_NE:             return "!=";
        case E_LESS:           return "<";
        case E_GREATER:        return ">";
        case E_LESS_EQUAL:     return "<=";
        case E_GREATER_EQUAL:  return ">=";
        case E_PLUS:           return "+";
        case E_MINUS:          return "-";
        case E_MUL:            return "*";
        case E_DIV:            return "/";
        default:               return nullptr;
    }
}

static void print_args(ExprNode* node, const char* what)
{
    int idx = 1;
    for (ExprNode* a : node->args) {
        edge(node->node_id, a->node_id, std::string(what) + " " + num(idx++));
        print_expr_dot(a);
    }
}

void print_expr_dot(ExprNode* node)
{
    if (const char* op = bin_label(node->type)) {
        emit_node(node->node_id, op, EXPR_STYLE);
        edge(node->node_id, node->left->node_id, "left");
        print_expr_dot(node->left);
        edge(node->node_id, node->right->node_id, "right");
        print_expr_dot(node->right);
        return;
    }

    switch (node->type) {
        case E_INT:  emit_node(node->node_id, "Int: " + num(node->int_value), EXPR_STYLE); break;
        case E_CHAR: emit_node(node->node_id, "Char: '" + std::string(1, node->char_value) + "'", EXPR_STYLE); break;
        case E_BOOL: emit_node(node->node_id, std::string("Bool: ") + (node->bool_value ? "true" : "false"), EXPR_STYLE); break;
        case E_STR:  emit_node(node->node_id, "Str: \"" + name_of(node->str_value) + "\"", EXPR_STYLE); break;
        case E_NULL: emit_node(node->node_id, "null",  EXPR_STYLE); break;
        case E_THIS: emit_node(node->node_id, "this",  EXPR_STYLE); break;
        case E_SUPER:emit_node(node->node_id, "super", EXPR_STYLE); break;
        case E_ID:   emit_node(node->node_id, "Id: " + name_of(node->id), EXPR_STYLE); break;

        case E_ARR_INIT:
            emit_node(node->node_id, "ArrayLiteral", EXPR_STYLE);
            print_args(node, "elem");
            break;

        case E_NEW:
            emit_node(node->node_id, "New: " + name_of(node->id), EXPR_STYLE);
            print_args(node, "arg");
            break;

        case E_TO_TEXT:
            emit_node(node->node_id, "to_text", EXPR_STYLE);
            edge(node->node_id, node->left->node_id, "operand");
            print_expr_dot(node->left);
            break;

        case E_NOT:
        case E_U_MINUS:
            emit_node(node->node_id, node->type == E_NOT ? "!" : "unary -", EXPR_STYLE);
            edge(node->node_id, node->left->node_id, "operand");
            print_expr_dot(node->left);
            break;

        case E_FUNC_CALL:
            emit_node(node->node_id, "Call: " + name_of(node->id), EXPR_STYLE);
            print_args(node, "arg");
            break;

        case E_METHOD_CALL:
            emit_node(node->node_id, "MethodCall: " + name_of(node->id), EXPR_STYLE);
            edge(node->node_id, node->left->node_id, "object");
            print_expr_dot(node->left);
            print_args(node, "arg");
            break;

        case E_FIELD:
            emit_node(node->node_id, "Field: " + name_of(node->id), EXPR_STYLE);
            edge(node->node_id, node->left->node_id, "object");
            print_expr_dot(node->left);
            break;

        case E_ARR_ACCESS:
            emit_node(node->node_id, "Index [ ]", EXPR_STYLE);
            edge(node->node_id, node->left->node_id, "base");
            print_expr_dot(node->left);
            edge(node->node_id, node->right->node_id, "index");
            print_expr_dot(node->right);
            break;

        default: // бинарные операции обработаны выше
            break;
    }
}

// ------------------------------------------------------------ functions

void print_param_dot(ParamNode* node)
{
    emit_node(node->node_id, "Param: " + name_of(node->id), STMT_STYLE);
    edge(node->node_id, node->type->node_id, "type");
    print_type_dot(node->type);
}

// kind: "Func", "Method", "Constructor", ... (может содержать модификаторы)
void print_function_dot(FunctionNode* node, const char* kind)
{
    std::string label = std::string(kind) + ": " + name_of(node->id);
    if (!node->has_body) label += " (no body)";
    emit_node(node->node_id, label, DECL_STYLE);

    if (node->type) {
        edge(node->node_id, node->type->node_id, "return type");
        print_type_dot(node->type);
    }

    int idx = 1;
    for (ParamNode* p : node->params) {
        edge(node->node_id, p->node_id, "param " + num(idx++));
        print_param_dot(p);
    }

    idx = 1;
    for (StmtNode* s : node->body) {
        edge(node->node_id, s->node_id, "stmt " + num(idx++));
        print_stmt_dot(s);
    }
}

// ------------------------------------------------------------ classes

void print_class_dot(ClassNode* node)
{
    std::string label = "Class: " + name_of(node->id);
    if (node->base_class) label += " : " + *node->base_class;
    emit_node(node->node_id, label, DECL_STYLE);

    int idx = 1;
    for (ClassMemberNode* m : node->members) {
        // у методов, конструкторов и деструкторов отдельного узла-обёртки нет
        int target = (m->member_type == CM_METHOD || m->member_type == CM_CONSTRUCTOR ||
                      m->member_type == CM_DESTRUCTOR) ? m->method->node_id : m->node_id;
        edge(node->node_id, target, "member " + num(idx++));
        print_class_member_dot(m);
    }
}

void print_class_member_dot(ClassMemberNode* node)
{
    std::string mods = modifiers(node);
    std::string suffix = mods.empty() ? "" : " [" + mods + "]";

    switch (node->member_type) {
        case CM_METHOD:
            print_function_dot(node->method, ("Method" + suffix).c_str());
            break;
        case CM_CONSTRUCTOR:
            print_function_dot(node->method, ("Constructor" + suffix).c_str());
            break;
        case CM_DESTRUCTOR:
            print_function_dot(node->method, ("Destructor" + suffix).c_str());
            break;
        case CM_FIELD:
            emit_node(node->node_id, "Field" + suffix, DECL_STYLE);
            edge(node->node_id, node->field->node_id);
            print_var_decl_dot(node->field);
            break;
        case CM_LABEL:
            emit_node(node->node_id, "Label" + suffix, DECL_STYLE);
            break;
        case CM_GROUP: {
            emit_node(node->node_id, "Group" + suffix, DECL_STYLE);
            int idx = 1;
            for (ClassMemberNode* m : node->members) {
                int target = (m->member_type == CM_METHOD || m->member_type == CM_CONSTRUCTOR ||
                              m->member_type == CM_DESTRUCTOR) ? m->method->node_id : m->node_id;
                edge(node->node_id, target, "member " + num(idx++));
                print_class_member_dot(m);
            }
            break;
        }
    }
}