#!/bin/sh -eu
# Обновить пакет installer-alterator-pkg на новую версию из ALT и перенести на неё нашу правку
# (ветка afalina). Вся работа в общем скрипте ../update-alt-fork.sh, здесь
# только параметры пакета: каталог и имя двоичного пакета для поиска версии
# в p11 (apt-cache show installer-alterator-pkg).
#
#   ./update-sources.sh          до версии из p11 (если она новее нашей базы)
#   ./update-sources.sh -s       до новейшей версии из sisyphus
#   ./update-sources.sh -t ТЕГ   до указанного тега ALT (например 3.2.9-alt1)
#   -c                           ещё собрать и выложить (build-gear.sh)
# Подробно: раздел «Обновление на новую версию ALT» в README-AFALINA.md.
D="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
exec "$D/../update-alt-fork.sh" -d "$D" -b installer-alterator-pkg "$@"
