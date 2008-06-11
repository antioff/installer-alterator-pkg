NAME=pkg
INSTALL=/usr/bin/install

all:
clean:
install: install-backend install-ui install-po install-data install-pkg-sources

include /usr/share/alterator/build/backend.mak
include /usr/share/alterator/build/ui2.mak
include /usr/share/alterator/build/po.mak

install-data:
	install -d $(datadir)/install2
	cp -a preinstall.d $(datadir)/install2
	install -d $(datadir)/alterator-$(NAME)
	cp -a data/* $(datadir)/alterator-$(NAME)

install-pkg-sources:
	install -d $(sysconfdir)/alterator
	cp -a pkg-sources $(sysconfdir)/alterator
