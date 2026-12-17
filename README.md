# Packeta — Docker dev prostředí pro VirtueMart

Lokální vývojové prostředí v Dockeru pro modul **Packeta** (plugin `vmshipment/zasilkovna`)
do VirtueMart na Joomle. Stack umí víc **instancí** vedle sebe, každou s jinou verzí Joomly
(Joomla + Apache + PHP + Xdebug), nad společnou MariaDB. Traefik, Adminer a Mailpit jsou
sdílené se sousedními dev stacky (ps-docker, wp-docker).

## Pro koho je tento README

- **Vývojář, který sem přichází poprvé** — projdi shora dolů sekce
  [Instance](#instance), [Předpoklady](#předpoklady), [Rychlý start](#rychlý-start).
  Skončíš s funkčním dev prostředím, na kterém můžeš začít pracovat na modulu.
- **Vývojář, který už projekt zná a hledá referenci** — přeskoč rovnou na
  [Skripty](#skripty), [Reset VM tabulek pro re-install](#reset-vm-tabulek-pro-re-install),
  nebo [PhpStorm setup](#phpstorm-setup).

## Instance

| Instance | Joomla | PHP | VirtueMart | Adresa | Databáze | Modul Packeta |
|---|---|---|---|---|---|---|
| `j5` | 5 (`joomla:5-php8.3-apache`) | 8.3 | 4 — zip `install/com_virtuemart.4.*.zip` (verze je v názvu) | https://j5.localhost | `joomla` | ano (bind mounty) |
| `j6` | 6 (`joomla:6-php8.4-apache`) | 8.4 | 5 RC — stáhni z [dev.virtuemart.net](https://dev.virtuemart.net) | https://j6.localhost | `joomla_j6` | ne |

Instance je soubor `compose.<instance>.yml` (sdílený základ v `compose.base-joomla.yml`).
Skripty i `make` pracují s instancí z proměnné `J`, bez ní s `DEFAULT_J` z `.env`:

```bash
make up              # výchozí instance (DEFAULT_J, typicky j5)
make up J=j6         # jiná instance
J=j6 ./scripts/php-www-data.sh -v
```

Kód Joomly instance je v `src/<instance>/`, DB snapshoty v `db-snapshots/<instance>/`.

Společné služby:

| Služba | Kde | Kdo ji spouští |
|---|---|---|
| MariaDB 12 (`vm_db`) | `localhost:3310` z hosta (`DB_PORT`), `root` / `asdf` | `docker-compose.yml` tohoto repa |
| Traefik (HTTPS na 80/443) | — | `compose-shared.yml`, projekt `devshared` |
| Adminer | http://adminer.localhost — server `vm_db`, user `root`, heslo `asdf` | `devshared` |
| Mailpit | http://mailpit.localhost | `devshared` |

`compose-shared.yml` je záměrně identický s ps-docker a wp-docker — kterýkoli stack ho nahodí
(`make up`), druhé spuštění nic nedělá. Při změně ho uprav ve všech repech.

Modul samotný cílí kompatibilitu **Joomla 4 + 5, VirtueMart 4, PHP 8.1 – 8.5**.
Jak přidat další instanci, je v sekci [Přidání instance](#přidání-instance).

## Předpoklady

- Docker / Docker Desktop
- macOS nebo Linux (na macOS sjednocujeme UID/GID s hostitelem — typicky `501:20`)
- [mkcert](https://github.com/FiloSottile/mkcert) pro lokální HTTPS certifikát (viz krok 4)
- volné porty 80 a 443 (drží je sdílený Traefik)

## Rychlý start

Předpokládá Docker, git a ssh klíč nastavený pro GitHub. Sekvence od nuly pro instanci `j5`;
u jiné instance přidej k příkazům `J=<instance>`.

### 1. Naklonovat tento repo

```bash
mkdir -p ~/dev && cd ~/dev
git clone git@github.com:zemekoule/virtuemart-docker.git
cd virtuemart-docker
```

(`~/dev` je doporučení, použij libovolný adresář — zbytek README předpokládá,
že jsi v rootu naklonovaného repa `virtuemart-docker/`.)

### 2. Naklonovat modul Packeta do `modules/packeta/`

Modul má vlastní upstream repo ([`Zasilkovna/virtuemart3`](https://github.com/Zasilkovna/virtuemart3))
a v tomto repu je gitignored (`/modules/` v `.gitignore`). Klonujeme ho samostatně:

```bash
git clone git@github.com:Zasilkovna/virtuemart3.git modules/packeta
```

Bez tohohle kroku nebude bind-mount do Joomly mít co mountovat a
`install-module.sh` nebude mít co zazipovat.

### 3. Vytvořit `.env` z příkladu a vyplnit UID/GID

```bash
cp .env.example .env
```

Edituj `.env` a nastav `ENV_UID` a `ENV_GID` podle hostitele:

- **Linux:** typicky `1000:1000` (zjisti přes `id -u` a `id -g`)
- **macOS:** typicky `501:20` (`id -u` / `id -g` pro jistotu)

Tím se UID/GID `www-data` v kontejneru sjednotí s tvým user, aby soubory
v `./src/` a `./modules/` měly správného vlastníka.

### 4. Certifikát pro HTTPS

Web běží jen přes HTTPS (blíž produkci). TLS ukončuje sdílený Traefik, certifikát pro
`<instance>.localhost` vyrobí [mkcert](https://github.com/FiloSottile/mkcert) a podepíše ho
lokální certifikační autoritou, které pak prohlížeč věří. Jednorázově na stroji:

```bash
brew install mkcert      # macOS; Linux: balíček mkcert, Windows: choco/scoop/winget
mkcert -install          # přidá lokální CA mezi důvěryhodné (může chtít heslo)
```

Pak v rootu repa:

```bash
make certs               # → ~/.dev-certs/virtuemart-docker.pem pro všechny instance
```

Po přidání nové instance spusť `make certs` znovu. Bez certifikátu `up.sh` skončí s chybou.

### 5. Build image a start instance

```bash
make up                  # nebo ./scripts/up.sh
```

Nahodí sdílené služby, MariaDB a instanci. První build trvá pár minut (build PHP + Xdebug
+ SOAP). Joomla auto-installer proběhne při prvním startu (průběh: `make logs`), pak otevři
**https://j5.localhost/administrator** (`admin` / `adminadmin1234`).

> **DB credentials `root` / `asdf` zatím neměň.** Hodnoty jsou hardcoded
> v `docker-compose.yml`, `compose.base-joomla.yml` i v několika skriptech (`db-snapshot.sh`,
> `db-restore.sh`, `reinstall-module.sh`, `configure-vm-after-install.sh`).
> Dokud skripty nebudou brát credentials z `.env`, změna v jednom místě
> rozbije ostatní.

### 6. Nainstalovat VirtueMart

> **Proč ručně, a ne skriptem jako modul (krok 11)?** VM má vlastní AIO
> instalátor s post-install UI workflow (welcome screen + šedý odkaz
> *Install Sample Data*) a Joomla CLI ho nedokončí (instalátor VM přesměrovává).
> Na první instalaci jednou za `reset-env.sh` se automatizace nevyplatí —
> dál už si stav držíme přes [`db-snapshot.sh`](#scriptsdb-snapshotsh-name).
> Modul Packeta naopak instalujeme/reinstalujeme často během vývoje,
> proto má vlastní [`install-module.sh`](#scriptsinstall-modulesh).

V adminu klikni: **Sidebar System → System Dashboard → sekce Install → Extensions → tab Upload Package File**.
Do dropzóny přetáhni zip VirtueMartu pro danou instanci (viz [Instance](#instance)).

> **VirtueMart 5 RC (j6):** instalace balíčku skončí po komponentě a přesměruje na
> *Updating & Data migration*. Rozšíření a šablony z balíčku (`*_ext_aio.zip`,
> `vmadmin_*.zip`, `vmbasic.zip`) se nedoinstalují — rozbal je ze zipu a nahraj stejným
> formulářem zvlášť.

> **Nezavírej zatím** VM AIO welcome screen a **neklikej** na "Install Sample Data" —
> nejdřív další krok.

### 7. Spustit `configure-vm-after-install.sh`

```bash
make configure-vm        # nebo ./scripts/configure-vm-after-install.sh
```

Skript přes SQL/mkdir enabluje shipment plugin `weight_countries` (bez něj
sample importer padá v PHP 8+) a vytvoří + nastaví VM Safe Path (bez něj VM
hází warningy na každé admin stránce). Detaily v
[dokumentaci skriptu](#scriptsconfigure-vm-after-installsh).

### 8. Naimportovat VM sample data

Vrať se na záložku s VM AIO welcome screenem (Joomla admin → *Extensions: Install*)
a klikni na šedý inline odkaz **"Install Sample Data"** v sekci
*"Installing VirtueMart Plugins and Modules"*. Po importu přistaneš na stránce
*Updating & Data migration* s green hláškou `Sample data installed!!`.

### 9. Nastavit SMTP a debug mode

```bash
make configure-mail      # mail přes sdílený Mailpit
make configure-debug     # $debug=true + error_reporting=maximum
```

Ověř, že mail pipeline funguje:

```bash
make send-mail
```

Zpráva se objeví v Mailpitu na http://mailpit.localhost.

### 10. Udělat baseline DB snapshot

```bash
make db-snapshot NAME=clean-joomla-vm
```

Dump skončí v `./db-snapshots/j5/clean-joomla-vm.sql`. Z toho stavu se kdykoli
vrátíš přes `make db-restore NAME=clean-joomla-vm` (bez nového VM install
workflow).

### 11. Nainstalovat modul Packeta

Jen do instance s bind mounty modulu (`j5`):

```bash
make install-module
```

Modul je teď v Joomle jako plugin (`folder=vmshipment, element=zasilkovna`).
Defaultně `enabled=0` — povolit musíš v adminu: **Extensions → Plugins**,
filter `vmshipment`, klik na status u *Packeta*.

### Hotovo

Dev prostředí je připravené. Můžeš:

- Otevřít projekt v PhpStormu — viz [PhpStorm setup](#phpstorm-setup).
- Editovat soubory v `modules/packeta/` — díky bind-mountům jsou změny
  okamžitě live ve většině zdrojů: kořen modulu (hlavně `zasilkovna.php`),
  `media/admin/com_virtuemart/views/zasilkovna/` (view templates) a
  `media/admin/com_virtuemart/models/zasilkovna_src/` (class library).
  Reinstall (`make reinstall-module`) je třeba při změně manifestu
  (`zasilkovna.xml`), `install.sql` nebo souborů, které install rozkopírovává
  do VM admin mimo bind-mountnuté cesty (`controllers/zasilkovna.php`,
  `models/zasilkovna*.php` mimo `zasilkovna_src/`, `models/rules/minvalue.php`,
  `fields/vmzasilkovna*.php`, `media/admin/*.ini` jazykové soubory).
- Kdykoli vrátit DB do baseline přes `make db-restore NAME=clean-joomla-vm`.
- Plně resetovat instanci přes `make reset-env` (volitelně
  `ARGS=--with-image` pro rebuild od Dockerfile).

## Přidání instance

1. Zkopíruj `compose.j6.yml` na `compose.<instance>.yml` a uprav v něm verze (`JOOMLA_TAG`,
   `PHP_VERSION` — kombinace viz [`joomla` na Docker Hubu](https://hub.docker.com/_/joomla/tags)),
   `container_name: vm_<instance>`, `JOOMLA_DB_NAME`, mount `./src/<instance>` a Traefik
   labely (název routeru a `Host(\`<instance>.localhost\`)`).
2. Chceš-li v instanci modul, převezmi bind mounty modulu z `compose.j5.yml`.
3. `make certs` (cert pro novou adresu) a `make up J=<instance>`.

VirtueMart 4 — novější zip stáhni z [dev.virtuemart.net](https://dev.virtuemart.net),
nahraď `install/com_virtuemart.4.*.zip` (v repu chceme jen jeden) a commitni. Ostatní soubory
v `install/` (VirtueMart 5 RC, OPC apod.) git ignoruje.

MariaDB — verze v `docker-compose.yml`. Pozor na zpětnou kompatibilitu DB dat (`./db/`)
při downgrade.

## Přechod ze single-verze stacku

Checkout, který běžel před zavedením instancí, má Joomlu přímo v `src/` a databázi s hostem
`dev_db`. `up.sh` ho pozná a skončí chybou; převod na instanci `j5` (data zůstanou):

1. Před `git pull` zastav starý stack: `docker compose down`. Po pullu ještě
   `docker compose down --remove-orphans` (smaže staré kontejnery Admineru a Mailpitu).
2. Přesuň Joomlu a snapshoty: `mv src src-old && mkdir src && mv src-old src/j5`,
   `mkdir -p db-snapshots/j5 && mv db-snapshots/*.sql db-snapshots/j5/`.
3. V `src/j5/configuration.php` změň `$host` z `dev_db` na `vm_db`.
4. V `.env` přidej `DEFAULT_J=j5` a smaž `JOOMLA_TAG`, `PHP_VERSION`, `WEB_PORT`, `ADMINER_PORT`.
5. `make certs` a `make up`. Web je pak na https://j5.localhost, staré `certs/` a `mailpit/`
   už nejsou potřeba.

## Skripty

Všechny skripty jsou ve složce `scripts/` a lze je spouštět z libovolného adresáře —
interně si přejdou do rootu projektu. Instanci berou z proměnné `J` (`J=j6 ./scripts/…`),
bez ní z `DEFAULT_J` v `.env`. Každý má i `make` cíl (`make help`), kterému se instance
předává stejně (`make shell J=j6`).

### `scripts/up.sh`

Nahodí sdílené služby (projekt `devshared`), MariaDB a instanci. Pokud chybí `.env`, vytvoří ho
zkopírováním z `.env.example` a vypíše upozornění, ať si zkontroluješ `ENV_UID/GID`.
Bez certifikátu z `make certs` skončí chybou. První build trvá pár minut, další startují
z cache prakticky okamžitě.

```bash
./scripts/up.sh
J=j6 ./scripts/up.sh
```

### `scripts/down-all.sh`

Zastaví a odstraní kontejnery všech instancí a MariaDB. Data v `./db` a `./src` jsou bind
mounty na hostu, takže `down` je neodstraní — po dalším `up.sh` prostředí pokračuje tam, kde
skončilo. Sdílené služby (`devshared`) nechává běžet, používají je i jiné stacky.
Jen jednu instanci zastaví `make down J=<instance>`.

```bash
./scripts/down-all.sh
```

### `scripts/reset-env.sh [--with-image]`

**Resetuje jednu instanci do stavu „úplně prvního spuštění"**. Užitečné při testování
celého dev workflow od nuly nebo když se instance zasekla v nějakém stavu.

```bash
./scripts/reset-env.sh                    # výchozí instance, image zachová
J=j6 ./scripts/reset-env.sh --with-image  # + smaže i image instance (force rebuild)
```

Smaže (po potvrzení):

- kontejner instance
- obsah `./src/<instance>/` (Joomla install)
- databázi instance (**vč. VirtueMart sample dat a všech custom dat**)
- `./packeta.zip` (pokud existuje)

Zachová: ostatní instance, `.env`, `db-snapshots/` (tvoje baseline dumpy), `modules/packeta/`
(zdrojový kód modulu).

Po dokončení spusť `./scripts/up.sh` pro čistou instalaci od nuly.

### `scripts/restart.sh`

Restart kontejneru instance. Užitečné po změnách v `php.ini` / `xdebug.ini` (oba jsou
bind-mountnuté, takže stačí restart Apache uvnitř kontejneru, což `restart` zařídí).

```bash
./scripts/restart.sh
```

> Po změně `compose.*.yml` (např. nový bind-mount) `restart` **nestačí** —
> kontejner se nerekreate-ne. Použij `./scripts/up.sh`, ten změny config detekuje
> a kontejner podle nich znovu vytvoří.

### `scripts/build.sh [docker compose build args]`

Rebuild image instance podle `Dockerfile`. Užitečné po změnách v `Dockerfile`, `apt` balíčcích,
PECL extensions atd. Argumenty se propustí dál:

```bash
./scripts/build.sh                    # build s cache
./scripts/build.sh --no-cache         # úplný rebuild
./scripts/build.sh --pull             # stáhnout nejnovější base image
```

### `scripts/bash-www-data.sh` / `scripts/bash-root.sh`

Interaktivní bash uvnitř kontejneru instance (`vm_<instance>`). `bash-www-data` jako uživatel `www-data`
(s UID/GID sjednoceným s hostem — soubory vytvořené v kontejneru budou na hostu mít
správného vlastníka). `bash-root` jako root (na `apt-get`, `pecl install` apod.).

```bash
./scripts/bash-www-data.sh
./scripts/bash-root.sh
```

### `scripts/php-www-data.sh <args>`

Spustí PHP CLI v kontejneru jako `www-data`. Argumenty se propustí. Joomla CLI má pracovní
adresář `/var/www/html`, takže `cli/joomla.php` cesta funguje rovnou.

```bash
./scripts/php-www-data.sh -v
./scripts/php-www-data.sh cli/joomla.php list extension
./scripts/php-www-data.sh cli/joomla.php extension:list --type=plugin
```

### `scripts/xdebug-php-www-data.sh <args>`

To samé, ale s aktivovaným Xdebug triggerem (`XDEBUG_TRIGGER=1` env). Xdebug je
v `xdebug.ini` nastavený jako `start_with_request=trigger`, takže bez triggeru se
nespustí. Pro debug breakpointu v IDE: nejprve v PhpStormu *Listen for PHP Debug
Connections* (poslouchá na portu 9003), pak spustit:

```bash
./scripts/xdebug-php-www-data.sh cli/joomla.php extension:list
```

### `scripts/pack-module.sh`

Zazipuje obsah `modules/packeta/` do `./packeta.zip` v rootu projektu. Manifest
`zasilkovna.xml` skončí v kořeni zipu (formát očekávaný Joomla installerem).
Vyloučené ze zipu: `.git/`, `.claude/`, `.gitignore`, `.gitattributes`, `.DS_Store`.

```bash
./scripts/pack-module.sh
```

Před spuštěním kontroluje, že `modules/packeta/zasilkovna.xml` existuje — bez manifestu
by Joomla zip stejně odmítla.

### `scripts/install-module.sh`

Zazipuje modul a nainstaluje ho do běžící Joomly přes Joomla CLI (`cli/joomla.php
extension:install`). Postup:

1. Zavolá `pack-module.sh` → vytvoří `packeta.zip`
2. Zkopíruje zip do kontejneru instance (`/tmp/packeta.zip`)
3. Spustí Joomla CLI install (`extension:install --path /tmp/packeta.zip`)
4. Smaže tmp soubor v kontejneru

```bash
./scripts/install-module.sh
```

Po úspěšné instalaci je plugin v `#__extensions` jako `folder=vmshipment,
element=zasilkovna`. Defaultně `enabled=0` — povolit musíš v adminu:
**Extensions → Plugins**, filter `vmshipment`, klik na status pluginu *Packeta*.

> `compose.j5.yml` bind-mountuje plugin (`./modules/packeta` →
> `/var/www/html/plugins/vmshipment/zasilkovna`) plus dva exkluzivní podadresáře
> ve VM admin tree (`views/zasilkovna/` a `models/zasilkovna_src/`). Reinstall
> je tedy potřeba jen při změně manifestu (`zasilkovna.xml`), `install.sql`,
> jazykových `.ini` souborů, nebo souborů, které `install.zasilkovna.php`
> přes `recurse_copy` kopíruje do mimo bind-mountnutých cest VM adminu
> (controllers, většina models, fields, rules). Pro běžné editace
> view templates a tříd v `models/zasilkovna_src/` je vše live.

### `scripts/configure-joomla-debug.sh`

Zapne v Joomle `$debug = true` a `$error_reporting = 'maximum'` — místo generického
*"An error has occurred"* uvidíš plný stack trace a všechny PHP deprecation
warningy. Patchuje `configuration.php` přes PHP one-shot v kontejneru (idempotentně,
stejný pattern jako `configure-joomla-mail.sh`).

```bash
./scripts/configure-joomla-debug.sh
```

> Defaultní hodnoty po Joomla auto-installu jsou `$debug = false` a
> `$error_reporting = 'default'`. Debug mode není v DB ale v `configuration.php`
> souboru, takže `db-restore.sh` ho nezasáhne — pokud script jednou spustíš,
> debug zůstane on.

### `scripts/configure-vm-after-install.sh`

Po nahrání VirtueMart zipu (krok 6 v [Rychlém startu](#rychlý-start))
spustit **před kliknutím na "Install Sample Data"** na VM welcome screen.
Skript udělá dvě věci, které VM defaultně nezařídí sám:

1. **Enable plugin `vmshipment - weight_countries`** (SQL UPDATE). Bez něj
   sample importer padne v PHP 8+ na *"Attempt to assign property name on
   null"* v `helpers/vdispatcher.php:240`.
2. **Setup Safe Path** — mkdir `<webroot>/administrator/components/com_virtuemart/safepath/`
   (+ podsložky `keys/`, `invoices/`) a zápis cesty do
   `joom_virtuemart_configs.config` (`forSale_path`). Bez toho VM hází nag
   warningy *"Safe Path is not configured yet"* a *"folder invoices does
   not exist..."* na každé admin stránce.

```bash
./scripts/configure-vm-after-install.sh
```

Idempotentní:

- Plugin update má `WHERE enabled = 0` — druhý běh nezasahuje.
- `mkdir -p` je no-op, pokud adresář existuje.
- `forSale_path` přepis používá `preg_replace` v PHP one-shotu; pokud je
  hodnota už cílová, zapíše se zpráva *"forSale_path už nastaveno...
  (skip)"* a žádný DB write se nedělá.

Pokud sem v budoucnu přibudou další "extra" nastavení po čisté instalaci
VM (která sample importer / běh storefrontu vyžaduje), patří do tohoto
skriptu.

### `scripts/configure-joomla-mail.sh`

Nastaví Joomla mail config tak, aby odesílal přes sdílený Mailpit (kontejner `mailpit`
v síti `dev_shared`, SMTP `:1025`). Patchuje `configuration.php` přes PHP one-shot v kontejneru —
nikoli ruční editací. **Idempotentní**, bezpečné opakované volání.

```bash
./scripts/configure-joomla-mail.sh
```

Změní (pokud ještě nejsou):

- `$mailer = 'smtp'`
- `$smtphost = 'mailpit'`
- `$smtpport = 1025`
- `$smtpauth = false` (Mailpit auth nevyžaduje)
- `$smtpsecure = 'none'` (lokálně bez TLS)
- `$mailfrom = 'admin@example.com'`, `$fromname = 'VirtueMart Dev'`

Po nastavení ověř end-to-end pipeline přes `./scripts/send-test-mail.sh` —
script naloaduje Joomla framework, zavolá `Factory::getMailer()->Send()`
a zachycená zpráva se objeví v Mailpitu na http://mailpit.localhost.
(Joomla 5 v admin UI samostatné "Send Test Mail" tlačítko nemá, takže test
provádíme z CLI.)

> **Pozor**: mail config je v `configuration.php` (soubor), ne v DB —
> `db-snapshot.sh` / `db-restore.sh` ho nezasáhne. Přepnutí mezi DB snapshoty
> tedy mail config zachová.
>
> `php.ini` má `disable_functions = mail`, takže Joomla nemůže silent fallback
> na PHP `mail()` — musí jít přes SMTP.

### `scripts/send-test-mail.sh`

Pošle testovací e-mail přes Joomla mailer (`Factory::getMailer()->Send()`).
Užitečné pro ověření, že `configure-joomla-mail.sh` + SMTP konfigurace fungují
end-to-end — pokud script vypíše *"Odesláno OK"* a zpráva se objeví v Mailpitu,
celá pipeline (configuration.php → Joomla mailer → mailpit:1025) je v pořádku.

```bash
./scripts/send-test-mail.sh
```

Script naloaduje Joomla framework stejným patternem jako `cli/joomla.php`
(bootstrap Console application, alias session.cli). Joomla 5 v admin UI vlastní
"Send Test Mail" tlačítko nemá, takže test provádíme z CLI.

### `scripts/reinstall-module.sh`

**Force clean reinstall** — smaže DB stopy modulu (extension row + plug-in tabulky)
a spustí čistý install. Použij, když chceš ověřit chování modulu od úplné nuly
(typicky po změně `install.sql` nebo `zasilkovna.xml`).

```bash
./scripts/reinstall-module.sh
```

Co dělá:

1. Před destruktivním krokem se ptá na potvrzení a vypíše, co všechno smaže.
2. `DELETE FROM #__extensions WHERE folder='vmshipment' AND element='zasilkovna'`
3. `DROP TABLE` na `#__virtuemart_shipment_plg_zasilkovna`, `#__virtuemart_zasilkovna_carriers`
   (a legacy `_branches` / `_backup`, pokud existují)
4. Spustí `install-module.sh` — Joomla teď nenajde extension row, takže to **není
   update path, ale install path** → `install.sql` se spustí znovu od nuly.

> **NEpoužívá Joomla `extension:remove` záměrně.** S aktivním plugin bind-mountem
> by Joomla při uninstallu mazala soubory v `/plugins/vmshipment/zasilkovna/`,
> což přes bind mount znamená smazat source files v `modules/packeta/` na hostu.
>
> Data v plug-in tabulkách (carrier configs, pickup points) přijdou pryč. Pokud je
> chceš zachovat, udělej napřed `./scripts/db-snapshot.sh <name>`.

### `scripts/db-snapshot.sh <name>`

Vytvoří dump databáze instance do `./db-snapshots/<instance>/<name>.sql`. Dump obsahuje
`CREATE DATABASE` + `USE` (díky flagu `--databases`), `--single-transaction`,
`--routines --triggers --events`.

```bash
./scripts/db-snapshot.sh clean-joomla-vm     # vytvořit/přepsat snapshot
./scripts/db-snapshot.sh                     # bez argumentu vypíše existující
```

Před přepsáním existujícího snapshotu se ptá. Snapshoty jsou v `db-snapshots/`
(gitignored), tj. nesdílejí se přes git — slouží lokálnímu rychlému resetu prostředí.

### `scripts/db-restore.sh <name>`

Obnoví databázi instance ze snapshotu v `./db-snapshots/<instance>/`. Drop staré DB → import
dumpu (dump sám zařídí `CREATE DATABASE` + `USE`). Kontejner instance se zastavovat nemusí,
connection se znovu naváže při dalším requestu.

```bash
./scripts/db-restore.sh clean-joomla-vm      # restore
./scripts/db-restore.sh                      # bez argumentu vypíše dostupné
```

Před destruktivním krokem se ptá. Po restoru ti admin odhlásí — sessions jsou
uložené v DB.

### 1. Otevřít projekt

Kořen projektu otevři jako PhpStorm projekt:

```
/Users/<ty>/.../virtuemart-docker
```

Modul Packeta je vidět v `modules/packeta/`. Joomla instalace v `src/<instance>/` jsou
generované (gitignored) a slouží jen jako runtime — kód neupravuj přímo v `src/`.

### 2. CLI interpreter přes Docker Compose

**Settings → PHP → CLI Interpreter → `+` → From Docker, Vagrant, …** → vyber
**Docker Compose**:

- Server: Docker
- Configuration files: `./compose.j5.yml` (instance, ve které debuguješ)
- Service: `joomla`
- Environment variables: `COMPOSE_PROJECT_NAME=vm-j5` (skripty pouštějí instanci jako
  projekt `vm-<instance>`; bez toho PhpStorm běžící kontejner nenajde)
- Lifecycle: *Connect to existing container (`docker-compose exec`)*

PhpStorm si detekuje PHP 8.3, Xdebug 3.5+, Composer. Tento interpreter pak používej
pro **Settings → PHP → Composer** i pro Run/Debug konfigurace.

> **macOS Apple Silicon — chyba parsování compose souboru?** Pokud
> dialog hlásí *"Cannot run program `/usr/local/bin/docker`"*, Docker
> binary u tebe žije jinde (typicky `~/.docker/bin/docker`). Docker
> Desktop ho na novějších macOS instalacích defaultně nesymlinkuje do
> `/usr/local/bin/`. Fix:
>
> ```bash
> sudo ln -s ~/.docker/bin/docker /usr/local/bin/docker
> sudo ln -s ~/.docker/bin/docker-compose /usr/local/bin/docker-compose
> ```
>
> Pak v PhpStormu zavři dialog (Cancel) a otevři znovu — Service dropdown
> by se měl naplnit (`joomla`).

### 3. Server pro web debug

**Settings → PHP → Servers → `+`**:

- Name: **`virtuemart.local`** (j5) / **`j6.local`** (j6) — **musí** souhlasit
  s `PHP_IDE_CONFIG: "serverName=…"` v `compose.<instance>.yml`, jinak Xdebug nepoužije
  správný mapping.
- Host: `j5.localhost` / `j6.localhost`, Port: `443`, Debugger: Xdebug
- Use path mappings: **✓**

Path mappings:

| Lokální cesta (host) | Server cesta (kontejner) |
|---|---|
| `<repo>/src/j5` (resp. `src/j6`) | `/var/www/html` |
| `<repo>/modules/packeta` (jen j5) | `/var/www/html/plugins/vmshipment/zasilkovna` |

První mapping pokrývá celý Joomla runtime (Joomla CLI, core, VM core). Druhý
mapuje plugin file na cestu, ze které Joomla loaduje vmshipment pluginy
během webových requestů — důležité pro breakpointy v `modules/packeta/zasilkovna.php`.

> **Proč ne třetí mapping na `/var/www/packeta-dev`?** Bind mount té cesty
> v `compose.j5.yml` existuje (pro `pack-module.sh` / composer / lint),
> ale **nedebuguje se přes ni** — žádný PHP runtime v kontejneru tu cestu
> aktivně neexekučuje. Navíc PhpStorm Server config **neumožňuje stejnou
> lokální cestu mapovat dvakrát** (`modules/packeta` je už mappovaný pro
> plugin cestu), takže by to ani technicky nešlo.

### 4. Xdebug

V `xdebug.ini` máme `xdebug.mode=debug`, `xdebug.start_with_request=trigger`,
`xdebug.discover_client_host=1`. Tj. Xdebug se nespouští u každého requestu, jen na
trigger.

**PhpStorm**:

- **Settings → PHP → Debug**: Debug port `9003` (default Xdebug 3).
- Aktivuj listener přes menu **Run → Start Listening for PHP Debug Connections**
  (v PhpStormu 2024+ tahle položka v default toolbaru není; alternativně přes
  Find Action `Cmd+Shift+A` → "Start Listening"). Po aktivaci se položka
  přepne na *"Stop Listening for PHP Debug Connections"*.

**Web debug**:

- Nainstaluj browser extension *Xdebug helper* (Chrome / Firefox) a klikni na ni
  → *Debug*. Tím se přidá cookie `XDEBUG_TRIGGER=1`. Pak request přes PhpStorm.

**CLI debug** modul / Joomla CLI:

```bash
./scripts/xdebug-php-www-data.sh cli/joomla.php extension:list
```

Script nastavuje `XDEBUG_TRIGGER=1` env, takže Xdebug se připojí na PhpStorm listener.

### 5. Joomla / VirtueMart sources jako "external library"

`src/` je gitignored runtime, ale často potřebuješ skočit do Joomla / VirtueMart kódu
přes Ctrl+klik. Označ `src/<instance>/` (typicky `src/j5/`) jako external library / source root
— jen jednu instanci, jinak PhpStorm najde každou třídu Joomly dvakrát:

**Pravý klik na `src/j5/` → Mark Directory as → Library Root** (nebo Sources Root).

Nebo přidej přes **Settings → Directories → Add Content Root** → `src/j5/`, a označ
příslušné podadresáře (`administrator/`, `libraries/`, …) jako Sources.

Volba: pokud nechceš mít `src/` v indexu (zpomaluje fulltext search), použij Library Root.