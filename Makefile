CFLAGS = -Wall -O2

calc: calc.tab.c lex.yy.c calc.h
	gcc $(CFLAGS) -o calc calc.tab.c lex.yy.c -lm

calc.tab.c calc.tab.h: calc.y calc.h
	bison -d calc.y

lex.yy.c: calc.l calc.tab.h calc.h
	flex calc.l

clean:
	rm -f calc calc.tab.c calc.tab.h lex.yy.c
