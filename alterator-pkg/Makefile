NAME=pkg
INSTALL=/usr/bin/install

all:
clean:
install: install-module install-data install-pkg-sources

include /usr/share/alterator/build/module.mak

install-data:
	install -d $(datadir)/install2
	cp -a preinstall.d $(datadir)/install2
	install -d $(datadir)/alterator-$(NAME)
	cp -a data/* $(datadir)/alterator-$(NAME)

install-pkg-sources:
	install -d $(sysconfdir)/alterator
	cp -a pkg-sources $(sysconfdir)/alterator
