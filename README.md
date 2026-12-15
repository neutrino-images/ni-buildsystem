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

### Parser- und Scanner-Generatoren
```bash
apt-get install gperf bison flex
```

### Übersetzungen und Dokumentation
```bash
apt-get install gettext autopoint gtk-doc-tools help2man texinfo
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
