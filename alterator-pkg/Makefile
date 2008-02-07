NAME=pkg
INSTALL=/usr/bin/install

all:
clean:
install: install-backend install-ui install-po install-data install-tools install-html

include /usr/share/alterator/build/backend.mak
include /usr/share/alterator/build/fbi.mak
include /usr/share/alterator/build/html-messages.mak
include /usr/share/alterator/build/ui2.mak
include /usr/share/alterator/build/po.mak

HTML_PO_TEMPLATE=ui/pkg/html-messages.scm

install-data:
	install -d $(datadir)/alterator-$(NAME)
	cp -a data/* $(datadir)/alterator-$(NAME)
	install -d $(datadir)/alterator
	cp -a images $(datadir)/alterator

install-tools:
	install -d $(bindir)
	cp -a tools/* $(bindir)
