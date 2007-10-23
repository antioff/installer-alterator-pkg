NAME=pkg
INSTALL=/usr/bin/install

all:
clean:
install: install-backend install-ui install-data install-tools

include /usr/share/alterator/build/backend.mak
include /usr/share/alterator/build/ui2.mak

install-data:
	install -d $(datadir)/alterator-$(NAME)
	cp -a data/* $(datadir)/alterator-$(NAME)

install-tools:
	install -d $(bindir)
	cp -a tools/* $(bindir)
