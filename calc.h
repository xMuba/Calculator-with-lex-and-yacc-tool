/* calc.h - shared declarations (symbol table) */
#ifndef CALC_H
#define CALC_H

enum { S_VAR, S_CONST, S_FN };

typedef struct Sym {
    char *name;
    int   kind;                       /* S_VAR, S_CONST or S_FN              */
    int   defined;                    /* variables: has a value been set?    */
    double value;                     /* value of a variable / constant      */
    int   nargs;                      /* functions: 1 or 2 arguments         */
    double (*f1)(double);
    double (*f2)(double, double);
    struct Sym *next;
} Sym;

Sym *lookup(const char *name);        /* find a name, or create a variable   */
void init_symbols(void);
void list_vars(void);
void print_help(void);

#endif
