NAME=pkg
INSTALL=/usr/bin/install

all:
clean:
install: install-module install-data install-pkg-sources

include /usr/share/alterator/build/module.mak

install-data:
	install -d $(datadir)/install2
	cp -a initinstall.d preinstall.d postinstall.d $(datadir)/install2

install-pkg-sources:
	install -d $(sysconfdir)/alterator
	cp -a pkg-sources $(sysconfdir)/alterator
