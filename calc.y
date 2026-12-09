%{
/* calc.y - grammar, semantic actions and symbol table (Yacc/Bison part) */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <math.h>
#ifdef _WIN32
#include <io.h>
#define isatty _isatty
#else
#include <unistd.h>
#endif

int  yylex(void);
void yyerror(const char *msg);
static void err(const char *fmt, ...);
static int  bad(double v);
static double fact(double x);
static void prompt(void);
%}

%code requires { #include "calc.h" }

%union {
    double num;
    Sym   *sym;
}

%token <num> NUM
%token <sym> NAME FUNC
%token HELP VARS
%type  <num> expr

/* lowest precedence first */
%right '='
%left  '+' '-'
%left  '*' '/' '%'
%right UMINUS
%right '^'
%left  '!'

%%

input:
      /* empty */
    | input line
    ;

line:
      '\n'                { prompt(); }
    | expr '\n'           { lookup("ans")->value = $1; lookup("ans")->defined = 1;
                            printf("= %.10g\n", $1); prompt(); }
    | HELP '\n'           { print_help(); prompt(); }
    | VARS '\n'           { list_vars(); prompt(); }
    | error '\n'          { yyerrok; prompt(); }
    ;

expr:
      NUM                 { $$ = $1; }
    | NAME                {
                              if (!$1->defined) { err("undefined variable '%s'", $1->name); YYERROR; }
                              $$ = $1->value;
                          }
    | NAME '=' expr       {
                              if ($1->kind == S_CONST) { err("cannot change constant '%s'", $1->name); YYERROR; }
                              $1->value = $3; $1->defined = 1; $$ = $3;
                          }
    | expr '+' expr       { $$ = $1 + $3; }
    | expr '-' expr       { $$ = $1 - $3; }
    | expr '*' expr       { $$ = $1 * $3; }
    | expr '/' expr       {
                              if ($3 == 0) { err("division by zero"); YYERROR; }
                              $$ = $1 / $3;
                          }
    | expr '%' expr       {
                              if ($3 == 0) { err("remainder by zero"); YYERROR; }
                              $$ = fmod($1, $3);
                          }
    | expr '^' expr       { $$ = pow($1, $3); if (bad($$)) YYERROR; }
    | expr '!'            { $$ = fact($1);    if (bad($$)) YYERROR; }
    | '-' expr %prec UMINUS { $$ = -$2; }
    | '+' expr %prec UMINUS { $$ = $2; }
    | '(' expr ')'        { $$ = $2; }
    | FUNC '(' expr ')'   {
                              if ($1->nargs != 1) { err("%s() needs 2 arguments", $1->name); YYERROR; }
                              $$ = $1->f1($3);
                              if (bad($$)) YYERROR;
                          }
    | FUNC '(' expr ',' expr ')' {
                              if ($1->nargs != 2) { err("%s() needs 1 argument", $1->name); YYERROR; }
                              $$ = $1->f2($3, $5);
                              if (bad($$)) YYERROR;
                          }
    ;

%%

/* ---------- error helpers ---------- */
static void err(const char *fmt, ...) {
    va_list ap;
    fprintf(stderr, "error: ");
    va_start(ap, fmt); vfprintf(stderr, fmt, ap); va_end(ap);
    fputc('\n', stderr);
}
void yyerror(const char *msg) { err("%s", msg); }

static int bad(double v) {
    if (isnan(v) || isinf(v)) { err("math error (result is not a finite number)"); return 1; }
    return 0;
}

static double fact(double x) {
    if (x < 0 || x != floor(x) || x > 170) return NAN;
    double r = 1;
    for (int i = 2; i <= (int)x; i++) r *= i;
    return r;
}

/* ---------- extra math functions ---------- */
static double f_log10(double x) { return log10(x); }
static double f_ln(double x)    { return log(x); }
static double f_rad(double x)   { return x * M_PI / 180.0; }
static double f_deg(double x)   { return x * 180.0 / M_PI; }
static double f_max(double a, double b) { return a > b ? a : b; }
static double f_min(double a, double b) { return a < b ? a : b; }

/* ---------- symbol table ---------- */
static Sym *table = NULL;

static Sym *add(const char *name, int kind) {
    Sym *s = calloc(1, sizeof *s);
    s->name = strdup(name);
    s->kind = kind;
    s->next = table;
    table = s;
    return s;
}

Sym *lookup(const char *name) {
    for (Sym *s = table; s; s = s->next)
        if (strcmp(s->name, name) == 0) return s;
    return add(name, S_VAR);
}

static void fn1(const char *n, double (*f)(double)) { Sym *s = add(n, S_FN); s->nargs = 1; s->f1 = f; }
static void fn2(const char *n, double (*f)(double, double)) { Sym *s = add(n, S_FN); s->nargs = 2; s->f2 = f; }
static void cst(const char *n, double v) { Sym *s = add(n, S_CONST); s->value = v; s->defined = 1; }

void init_symbols(void) {
    cst("pi", M_PI);
    cst("e",  M_E);
    fn1("sin", sin);   fn1("cos", cos);   fn1("tan", tan);
    fn1("asin", asin); fn1("acos", acos); fn1("atan", atan);
    fn1("sinh", sinh); fn1("cosh", cosh); fn1("tanh", tanh);
    fn1("sqrt", sqrt); fn1("cbrt", cbrt); fn1("exp", exp);
    fn1("ln", f_ln);   fn1("log", f_log10); fn1("log2", log2);
    fn1("abs", fabs);  fn1("floor", floor); fn1("ceil", ceil); fn1("round", round);
    fn1("rad", f_rad); fn1("deg", f_deg);
    fn2("pow", pow);   fn2("max", f_max); fn2("min", f_min);
    fn2("atan2", atan2); fn2("hypot", hypot);
}

void list_vars(void) {
    int n = 0;
    for (Sym *s = table; s; s = s->next)
        if (s->kind != S_FN && s->defined) {
            printf("%s = %.10g%s\n", s->name, s->value, s->kind == S_CONST ? "  (constant)" : "");
            n++;
        }
    if (!n) printf("(no variables yet)\n");
}

void print_help(void) {
    puts("Operators : + - * / % ^ !   and ( )     (^ is power, % is remainder, ! is factorial)");
    puts("Variables : x = 5      then use x in later lines;  'ans' is the last result");
    puts("Constants : pi, e");
    puts("Functions : sin cos tan asin acos atan sinh cosh tanh sqrt cbrt exp ln log log2");
    puts("            abs floor ceil round rad deg   |   pow(a,b) max(a,b) min(a,b) atan2(y,x) hypot(a,b)");
    puts("            (trig works in radians: use rad(30) to convert degrees)");
    puts("Commands  : vars (list variables), help, quit / exit      # starts a comment");
}

static void prompt(void) {
    if (isatty(0)) { printf("> "); fflush(stdout); }
}

int main(void) {
    init_symbols();
    if (isatty(0)) printf("Advanced calculator. Type 'help' for features, 'quit' to leave.\n");
    prompt();
    return yyparse();
}
