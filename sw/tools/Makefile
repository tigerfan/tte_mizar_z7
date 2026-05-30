CC = gcc
CFLAGS = -Wall -Wextra -O2 -I../lib
LDFLAGS = -L../lib -ltte

all: tte_config

tte_config: tte_config.c ../lib/libtte.a
	$(CC) $(CFLAGS) -o $@ $< $(LDFLAGS)

clean:
	rm -f tte_config
