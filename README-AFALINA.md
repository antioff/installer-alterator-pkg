# installer-alterator-pkg для AfLinux: экран выбора групп с RequiresAny

Клон gear-репозитория ALT `https://git.altlinux.org/gears/i/installer-alterator-pkg.git`
(шаг установщика «Дополнительные приложения», выбор групп пакетов).
Ветка **`afalina`** = тег ALT `3.2.8-alt1` (ветка p11) + наш коммит прямо в
исходниках (`alterator-pkg/`, gear упаковывает их правилом `tar:` из
`.gear-rules`, отдельного патча нет):

- `alterator-pkg/backend3/pkg-groups`: читает из .directory новый ключ
  `X-Alterator-RequiresAny` и отдаёт его интерфейсу полем `needs`;
- `alterator-pkg/ui/pkg/groups/index.scm`: функция `pkg-unmark-unsatisfied`:
  группу с `X-Alterator-RequiresAny=A;B` можно отметить, только если
  отмечена A или B. Иначе отметка снимается и показывается сообщение
  (по-русски или по-английски по языку установки). При снятии A и B такие
  группы тоже снимаются. При открытии экрана и смене профиля отметки
  снимаются молча;
- там же: списки групп в `X-Alterator-Conflicts` и `X-Alterator-Depends`
  делятся и по «;» (в ALT только по пробелу, поэтому
  `Conflicts=a;b` раньше не срабатывал);
- spec: `Release: alt1.afalina1` (комментарий к нему ниже, после Obsoletes: начало spec должно быть ASCII) и changelog; этот файл.

Ветку ALT (`p11`) не трогаем.

## Как пользоваться в профиле

В `.directory` группы (mkimage-profiles, `pkg.in/groups/afalina/...`):

```
X-Alterator-RequiresAny=afalina/workstation-lxqt;afalina/workstation-xfce
```

Имена групп как в X-Alterator-Parent: путь от каталога групп без `.directory`.

## Сборка и выкладка

```bash
cd ~/claude-desktop/git/RPM/installer-alterator-pkg
git checkout afalina
~/claude-desktop/git/RPM/build-gear.sh installer-alterator-pkg
```

rpm (installer-alterator-pkg и installer-alterator-pkg-backend) попадают в
`~/claude-desktop/repo/x86_64/RPMS.aflinux`, src.rpm в `~/claude-desktop/repo/srpm`.
В образ пакет попадёт при следующей пересборке ISO (только по команде Антона).

## Обновление на новую версию ALT

### Скриптом

```bash
cd ~/claude-desktop/git/RPM/installer-alterator-pkg
./update-sources.sh          # до версии из p11, если она новее нашей базы
./update-sources.sh -s       # до новейшего тега ветки sisyphus
./update-sources.sh -t ТЕГ   # до указанного тега ALT
./update-sources.sh -s -c    # то же + сборка и выкладка (build-gear.sh)
```

Скрипт (`update-sources.sh` вызывает общий `../update-alt-fork.sh`):
забирает теги ALT, вливает новый тег в ветку `afalina` (`git merge`,
история сохраняется), собирает spec трёхсторонним слиянием (Version,
Release и changelog из ALT, наши вставки сохраняются), ставит Release
`<релиз ALT>.afalina1`, пишет changelog с текстом нашей правки, коммитит и
ставит тег. Если версия не новее: `already up to date` (и пишет, что есть в
sisyphus). При конфликте вне spec ничего не меняет и просит сделать
вручную; при конфликте в spec оставляет слияние незавершённым с метками
конфликта в spec.

После обновления проверить сборку (ложится ли наша правка на новый код):
`~/claude-desktop/git/RPM/build-gear.sh installer-alterator-pkg`; не собралось: поправить,
`git commit`, `gear-create-tag -f`.

### Вручную

1. Новые теги ALT:
   ```bash
   git fetch origin --tags
   git log --oneline origin/p11 -5
   ```
2. Перенести наш коммит на новый тег (например 3.2.9-alt1):
   ```bash
   git checkout afalina
   git rebase --onto 3.2.9-alt1 3.2.8-alt1 afalina
   ```
   Конфликты: в spec взять версию ALT и вернуть наши строки (Release
   `alt1.afalina1` с комментарием, запись changelog); в `pkg-groups` и
   `index.scm` перенести правки, помеченные комментарием `AFALINA`.
3. Пробная сборка: `COMMIT=1 ~/claude-desktop/git/RPM/build-gear.sh installer-alterator-pkg`
   и проверка установщика (экран «Дополнительные приложения»: отметить
   IPMIView без LXQt/XFCE, должно появиться сообщение и отметка снимется).
4. Changelog, коммит, тег, чистая сборка:
   ```bash
   add_changelog -e "- rebuild with AFALINA RequiresAny" installer-alterator-pkg.spec
   git add -A
   gear-commit
   gear-create-tag     # тег <Version>-<Release>
   ~/claude-desktop/git/RPM/build-gear.sh installer-alterator-pkg
   ```

Правка только нашей части при той же версии ALT: Release
`alt1.afalina1` → `alt1.afalina2`, дальше как в шаге 4.
Ошибочный тег: `git tag -d <тег>`, исправить, `gear-create-tag -f`.

## Проверка логики без установщика

Функции из index.scm можно прогнать в guile с заглушками alterator
(woo-get-option, packages, form-value): так проверялась pkg-unmark-unsatisfied
при переносе (IPMIView без среды снимается, с XFCE остаётся).

## Зеркало на GitHub

Репозиторий https://github.com/antioff/installer-alterator-pkg (публичный: форк gear ALT под GPL),
remote `github`. Пушатся все ветки (`afalina` и `sisyphus`) и все теги, включая теги ALT.
Пуш веток и тегов идёт сам в конце каждой
`~/claude-desktop/git/RPM/build-gear.sh installer-alterator-pkg` (и `./update-sources.sh -c`).
После коммита или тега без сборки запушить руками:

```bash
~/claude-desktop/git/RPM/push-github.sh installer-alterator-pkg
```
