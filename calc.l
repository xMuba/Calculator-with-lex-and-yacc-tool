%{
/* calc.l - lexical analyzer (Lex/Flex part of the calculator) */
#include <stdlib.h>
#include <string.h>
#include "calc.h"
#include "calc.tab.h"
%}

%option noyywrap nounput noinput

D       [0-9]
NUMBER  ({D}+(\.{D}*)?|\.{D}+)([eE][+-]?{D}+)?
ID      [A-Za-z_][A-Za-z0-9_]*

%%

[ \t\r]+        { /* skip blanks (and \r from Windows line ends) */ }
"#".*           { /* comment until end of line */ }
{NUMBER}        { yylval.num = atof(yytext); return NUM; }
{ID}            {
                    if (!strcmp(yytext, "quit") || !strcmp(yytext, "exit")) return 0;
                    if (!strcmp(yytext, "help")) return HELP;
                    if (!strcmp(yytext, "vars")) return VARS;
                    yylval.sym = lookup(yytext);
                    return yylval.sym->kind == S_FN ? FUNC : NAME;
                }
\n              { return '\n'; }
.               { return yytext[0]; /* operators; unknown chars -> parser error */ }

%%
