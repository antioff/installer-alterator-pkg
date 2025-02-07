NAME=pkg
INSTALL=/usr/bin/install

all:
clean:
install: install-module install-data

include /usr/share/alterator/build/module.mak

install-data:
	install -d $(datadir)/install2
	cp -a initinstall.d postinstall.d $(datadir)/install2
	mkdir $(datadir)/install2/prepkg.d
	install -d $(libexecdir)/alterator/hooks/pkg-preinstall.d
	install -d $(bindir)
	install -m644 alterator-pkg-functions $(bindir)/alterator-pkg-functions
