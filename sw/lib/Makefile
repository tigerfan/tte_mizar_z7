CC = gcc
CFLAGS = -Wall -Wextra -O2 -I.
AR = ar

all: libtte.a

libtte.a: tte_lib.o
	$(AR) rcs $@ $^

tte_lib.o: tte_lib.c tte_lib.h
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f *.o libtte.a
