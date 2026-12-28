# NI \o/ - Neutrino-Images Buildsystem #

## Für die Einrichtung unter Debian sind folgende Pakete nötig

### Versionsverwaltung
```bash
apt-get install git
```

### Download
```bash
apt-get install curl wget
```

### Archive und Kompression
```bash
apt-get install tar zip unzip bzip2 gzip xz-utils
```

### Shell-Werkzeuge
```bash
apt-get install gawk grep sed findutils bc file ncurses-bin
```

### Build-Werkzeuge
```bash
apt-get install build-essential ccache automake autoconf libtool libtool-bin \
	patch pkg-config
```

### Übersetzungen und Dokumentation
```bash
apt-get install gettext autopoint gtk-doc-tools
```

### Bibliotheken
```bash
apt-get install libncurses-dev libglib2.0-dev libssl-dev
```

### Optional

QtWebEngine (openhbbtvbrowser): ein 32-Bit-fähiger Host-Compiler für den
V8-Snapshot von 32-Bit-ARM
```bash
apt-get install g++-multilib
```

## 1) Buildsystem initialisieren
```bash
git clone https://github.com/neutrino-images/ni-buildsystem.git
```
```bash
cd ni-buildsystem
```

## 2) Archivverzeichnis erstellen
```bash
mkdir -p $HOME/archives
```
```bash
ln -s $HOME/archives download
```

## 3) Buildsystem konfigurieren
```bash
make local-files
```
config.local auf die eigenen Bedürfnisse anpassen. BOXMODEL **muss** gesetzt werden!

## 4) Buildumgebung prüfen
```bash
make toolcheck
```

## 5) Buildsystem initialisieren und Toolchain bauen
```bash
make init
```

## 6) Image(s) bauen
```bash
make image
```
oder
```bash
make images
```

## 7) Aktualisieren und aufräumen
```bash
make update
```
```bash
make clean
```

Jede Box hat ihre eigenen Verzeichnisse: `.build/<Toolchain>/<BOXMODEL>`
(darin das Root-Dateisystem `root`, `root/<BOXMODEL>` ist ein Link darauf;
so teilen sich die Boxen einer Toolchain die Treffer von ccache), `.deps/<BOXMODEL>`,
`.files-list/<BOXMODEL>` und `host/boxmodels/<BOXMODEL>` (pkg-config,
Config-Skripte und Qt-Host-Tools der Box). `make clean` räumt nur die der eingestellten Box
auf.

Gemeinsam für alle Boxen bleiben aber `host` und `source`; die Zweige in
`source` (Kernel, ffmpeg, libstb-hal, neutrino) stellt `make clean` für die
eingestellte Box ein. Nach einem Wechsel des BOXMODEL deshalb zuerst
```bash
make clean
```
Was sich nicht geändert hat, wird danach aus `.pkg-cache` ausgepackt.

Jedes Paket wird nach dem Bauen als .ipk gepackt (`staging/pkg-image`, die
Add-ons in `staging/pkg-addons`) und in `.pkg-cache` abgelegt; unverändert
wird es nach `make clean` von dort ausgepackt statt neu gebaut. Den Cache
aller Boxen löscht
```bash
make pkg-cache-clean
```

Die Verzeichnisse aller Boxen löscht
```bash
make boxes-clean
```
`make distclean` löscht dazu `staging` und `.pkg-cache` (wie
`make staging-clean pkg-cache-clean boxes-clean clean`).

Ein Baum aus der Zeit davor wird einmal umgestellt:
```bash
make old-layout-clean
```
```bash
make bootstrap
```
