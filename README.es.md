# oma-project

Lanzador de proyectos para [Omarchy](https://omarchy.org) que se maneja con el teclado. Pulsas una tecla, eliges un proyecto y lo abres en tu editor, una terminal, el gestor de archivos, otro IDE, tu agente predeterminado o lazygit. También crea proyectos nuevos a partir de plantillas.

*[Read in English](README.md)*

![oma-project mostrando proyectos con el icono de su tecnología](preview.png)

- Lista las carpetas de `~/Projects` (o las que indiques) con el icono de la tecnología de cada una.
- Sigue el tema de Omarchy y el idioma de tu máquina.
- Cada atajo, color, tamaño, acción, editor y tecnología se cambia desde un único archivo de ajustes que las actualizaciones nunca tocan.

## Instalación

```bash
omarchy plugin add https://github.com/AldoHassiel/oma-project.git --enable
~/.config/omarchy/plugins/aldo.oma-project/bin/oma-project install   # deja `oma-project` en tu PATH
oma-project setup                                                    # asigna SUPER + ALT + P
```

Necesita `jq`, que Omarchy ya trae. `lazygit` solo hace falta para su atajo, y `gh` (con la sesión iniciada con `gh auth login`) para tus repositorios de GitHub.

Desde una copia del repositorio: `bin/oma-project install && oma-project setup`.

## Atajos

| Tecla | Qué hace |
|---|---|
| `↵` | Abre en el editor predeterminado (los proyectos de Godot se abren en Godot) |
| `t` | Terminal en el proyecto |
| `e` | Gestor de archivos |
| `i` | Elegir otro IDE |
| `a` | Agente predeterminado (`omarchy default agent`) en el proyecto |
| `A` | Elegir otro agente instalado |
| `g` | lazygit en el proyecto |
| `n` | Proyecto nuevo desde una plantilla |
| `N` | Proyecto temporal: como `n`, pero se borra solo (a las 24 h por defecto) |
| `K` | Conservar un proyecto temporal, o hacer temporal cualquier otro |
| `G` | Repositorios de GitHub: clonar uno tuyo, o cualquiera por su URL |
| `L` / `P` | Traer / subir los commits del proyecto, sin salir del lanzador |
| `u` | Cambiar o añadir una cuenta de GitHub |
| `p` | Fijar o soltar el proyecto; los fijados van primero |
| `d` | Borrar el proyecto (a la papelera), tras escribir su nombre |
| `r` / `R` | Carpeta de proyectos en una terminal / en el gestor de archivos |
| `c` | Abrir los ajustes del lanzador en el editor |
| `?` | Lista de todos los atajos |
| Escribir | Buscar por nombre o tecnología |
| `↑` `↓` `Tab` `Ctrl+p` `Ctrl+n` | Moverse |
| `Esc` | De la búsqueda a los atajos, y de los atajos a cerrar |

El pie solo muestra los atajos esenciales; `?` abre la lista completa, y desde ella `Enter` ejecuta el que elijas. Escribe en ella para buscar por lo que hace un atajo o algo relacionado («papelera» encuentra el de borrar).

Ninguna búsqueda necesita las palabras exactas: dan igual los acentos, los espacios y las erratas pequeñas.

Las listas dan la vuelta: tras la última fila viene la primera, y al revés.

El lanzador se abre en modo búsqueda: lo que escribes filtra la lista y `Enter` abre el proyecto. Los atajos de una letra se usan tras pulsar `Esc`, o directamente con `Alt` (`Alt+t`, `Alt+n`). Si prefieres que se abra con los atajos activos, pon `"startMode": "shortcuts"` o cámbialo desde la lista de `?`. La tecla de lanzamiento también lo cierra.

## Git y GitHub

Cada proyecto muestra a la derecha lo que tiene pendiente, y nada si está al día:

| Marca | Significado |
| --- | --- |
| `●` | Cambios sin commit |
| `↓3` | 3 commits por traer |
| `↑2` | 2 commits sin subir |

El lanzador se abre al instante con el último estado conocido y lo actualiza mientras está abierto. La consulta a los remotos es un `git fetch` en segundo plano: nunca cambia tu rama ni tus archivos.

`L` trae y `P` sube los commits sin abrir el proyecto, y el resultado aparece bajo su nombre. Nunca fuerzan nada: si hay conflictos, o tus cambios lo impiden, el proyecto queda como estaba y se explica por qué. Los commits se hacen en el proyecto.

`G` lista los repositorios que ve tu cuenta de `gh`, los tuyos y los de tus organizaciones y colaboraciones; `←` `→` muestran un dueño cada vez. `Enter` clona el seleccionado en tu carpeta de proyectos y lo abre en el editor, y `Alt+Enter` lo clona como proyecto temporal. Para clonar cualquier otro repositorio, pega ahí su URL, o directamente sobre la lista de proyectos.

`u` cambia de cuenta de GitHub o inicia sesión con otra. Cambia la cuenta con la que traes y subes y, con ella, el autor de tus commits. Ver [CONFIG.es.md](CONFIG.es.md#github).

## Ajustes

```bash
oma-project config            # crea y abre ~/.config/oma-project/config.jsonc
oma-project config defaults   # todos los ajustes con su valor por defecto
oma-project config show       # lo que está en vigor ahora mismo
oma-project doctor            # revisa tu configuración y la instalación
```

La referencia completa de cada ajuste está en [CONFIG.es.md](CONFIG.es.md).

El archivo contiene solo lo que quieras distinto; lo demás conserva su valor por defecto. Vive fuera de la carpeta del plugin, así que `omarchy plugin update` nunca choca con él. Los cambios se aplican la próxima vez que abras el lanzador. Los comentarios van en su propia línea y se admiten comas finales. Si el archivo tiene un error, el lanzador se abre igualmente con los valores por defecto y te avisa.

```jsonc
{
  "launchKey": "SUPER + SHIFT + O",
  "projectDirs": ["~/Projects", "~/Work"],
  "ignore": ["archive", "tmp-*"],

  "appearance": {
    "width": 760,
    "maxRows": 10,
    "detail": "both",
    "colors": { "selectedText": "#a6e3a1" }
  },

  "keys": { "up": ["Up", "k"], "down": ["Down", "j"] },

  "actions": {
    "files": { "key": "f" },
    "ide": { "enabled": false },
    "docker": { "key": "d", "label": "lazydocker", "command": "lazydocker", "terminal": true }
  }
}
```

| Ajuste | Significado |
|---|---|
| `launchKey` | Tecla de Hyprland que abre el lanzador. La aplica `oma-project setup` y después se mantiene sincronizada. |
| `projectDirs` | Carpetas cuyas subcarpetas son tus proyectos. |
| `ignore` | Nombres de carpeta que se omiten; `*` coincide con cualquier cosa. |
| `language` | `auto` (por defecto) o un código como `en` o `es`. |
| `startMode` | `search` (por defecto) abre escribiendo; `shortcuts` abre con los atajos activos. |
| `shortcutModifier` | Modificador para usar un atajo de una tecla mientras buscas (`Alt` por defecto). |
| `appearance` | `width`, `maxRows`, `rowHeight`, `fontFamily`, `fontScale`, `cornerRadius` (`-1` sigue el tema), `detail` (`tech`, `path`, `both` o `none`), `showIcons`, `showCounter`, `showFooter`, `footer` (columnas, filas, orden y atajos ocultos del pie) y `colors`. |
| `appearance.colors` | `background`, `text`, `border`, `scrim`, `selectedBackground`, `selectedText`, `selectedBorder`. Vacío sigue el tema. |
| `keys` | `up`, `down`, `pageUp`, `pageDown`, `search`, `clearSearch`, `close`, `back`. Cada uno es una tecla o una lista. |
| `actions` | Lo que puedes hacer con un proyecto; ver abajo. |
| `ides` | Editores que ofrece «otro IDE»; ver abajo. |
| `agents` | Agentes que ofrece «otro agente»; trae los 24 de Omarchy. Ver [CONFIG.es.md](CONFIG.es.md#agents). |
| `trash` | `true` (por defecto) manda los proyectos borrados a la papelera; `false` los borra definitivamente. |
| `tempProject` | Cuánto duran los proyectos temporales (`N`): `{ "ttl": "24h" }`. Ver [CONFIG.es.md](CONFIG.es.md#tempproject). |
| `git` | Marcas de lo que cada proyecto tiene por traer, subir o confirmar: `{ "status": true, "fetch": true, "fetchEvery": 5 }`. Ver [CONFIG.es.md](CONFIG.es.md#git). |
| `templates`, `newProject` | Plantillas para proyectos nuevos; ver abajo. |
| `technologies`, `icons` | Detección de tecnologías; ver abajo. |
| `strings` | Cambia cualquier texto del lanzador, por su clave en [`i18n/es.json`](i18n/es.json). |

Las teclas se escriben `t`, `Return`, `Escape`, `Tab`, `Space`, `F2`, `Ctrl+p`, `Alt+Return`, `Shift+Tab`. Un carácter suelto distingue mayúsculas, así que `T` es Shift+t.

### Acciones

Las acciones incluidas son `editor`, `terminal`, `files`, `ide`, `agent`, `agents`, `lazygit`, `new`, `temp`, `github`, `accounts`, `pull`, `push`, `pin`, `keep`, `delete`, `root-terminal`, `root-files`, `config` y `help`. En cualquiera puedes poner `key` (una tecla o una lista), `label`, `footer: false` para ocultar su ayuda o `enabled: false` para desactivarla.

Con `command` la acción ejecuta ese comando en su lugar, y así también se añaden acciones nuevas. El comando corre con `bash` en la carpeta del proyecto, con `OMA_PROJECT_PATH` y `OMA_PROJECT_NAME` definidas. Con `"terminal": true` corre dentro de una terminal.

```jsonc
"actions": {
  "files": { "command": "thunar ." },
  "agent": { "command": "codex", "terminal": true },
  "github": { "key": "b", "command": "gh browse" }
}
```

### Proyectos nuevos

`n` pregunta la plantilla, el nombre y lo que la plantilla necesite (gestor de paquetes, lenguaje…), crea el proyecto en tu carpeta de proyectos y lo abre. Incluye plantillas de frontend (React + Vite, Vite, Angular, Next.js, Astro, HTML + CSS + JS), backend (Express, FastAPI, ASP.NET Core Web API), full stack (Rails, Laravel, Symfony, Phoenix) y mínimas para cada entorno de desarrollo que Omarchy instala (Python, JavaScript, Node.js, Bun, Deno, Rust, Go, Zig, .NET, Java, PHP, Elixir, OCaml, Clojure, Scala, carpeta vacía), además de Godot. Solo se muestran las que puedes usar con lo que tienes instalado.

Las plantillas son datos: un comando, una carpeta base que se copia, o ambos. Añade las tuyas o cambia las incluidas en `templates`:

```jsonc
"templates": {
  "mi-stack": {
    "name": "Mi stack React", "icon": "f0708", "group": "Frontend",
    "command": "git clone --depth 1 https://github.com/<usuario>/react-starter \"$OMA_NEW_NAME\" && cd \"$OMA_NEW_NAME\" && rm -rf .git && pnpm install",
    "terminal": true, "then": "editor"
  }
}
```

Todas las propiedades, las preguntas y las carpetas base están en [CONFIG.es.md](CONFIG.es.md#templates).

### Editores

`ides` enumera los programas que ofrece «otro IDE»; solo aparecen los instalados. Añade uno por su comando o quita uno con `null`. `"tui": true` lo abre en una terminal.

```jsonc
"ides": {
  "kate": { "name": "Kate", "icon": "f0219" },
  "windsurf": null
}
```

### Tecnologías e iconos

Tus `technologies` se comprueban antes que las incluidas en [`techs.json`](techs.json), así que también sirven para sustituirlas. Gana la primera regla que coincide.

```jsonc
"technologies": [
  { "name": "Zig", "icon": "e6a9", "files": ["build.zig"] },
  { "name": "Tauri", "icon": "f1617", "files": ["package.json"], "contains": "\"@tauri-apps/api\"" },
  { "name": "Unity", "icon": "e721", "files": ["Assets", "ProjectSettings"], "open": "unityhub" }
],
"icons": { "Python": "e73c" }
```

| Campo | Significado |
|---|---|
| `name` | Se muestra bajo el proyecto y se puede buscar. |
| `icon` | Un glifo de [Nerd Font](https://www.nerdfonts.com/cheat-sheet) o su código (`f0708`, `U+F0708`). |
| `files` | Rutas o globs que deben existir todos en el proyecto. `a\|b` significa cualquiera de los dos. |
| `contains` | Una expresión regular (sin distinguir mayúsculas) que debe aparecer en esos archivos. |
| `in` | Busca `contains` en estos archivos en su lugar. |
| `open` | Comando que abre el proyecto con Enter en vez del editor, si está instalado. |

`icons` cambia el icono de cualquier tecnología por su nombre, también de las incluidas.

### Idiomas

El lanzador usa el idioma configurado en Omarchy o, si no elegiste ninguno, el de la máquina (`LANG`), y recurre al inglés si no lo tiene. Incluye inglés y español. Para añadir otro, copia [`i18n/en.json`](i18n/en.json) a `~/.config/oma-project/i18n/<código>.json` (`fr.json`, `pt-BR.json`) y traduce los valores; las claves que falten salen en inglés. Se agradece un pull request que lo añada a `i18n/`.

## Cómo funciona

`bin/oma-project` combina tu configuración con [`defaults.json`](defaults.json) ([`lib/resolve.jq`](lib/resolve.jq)), detecta la tecnología de cada proyecto (con caché según la fecha de modificación de la carpeta) y entrega la lista a la interfaz de [`Launcher.qml`](Launcher.qml), que corre dentro del shell de Omarchy. La interfaz devuelve cada acción a `oma-project run`.

`oma-project setup` escribe `~/.config/hypr/oma-project.lua` y añade una línea `require("hypr.oma-project")` a `~/.config/hypr/hyprland.lua`. Nunca edita los archivos propios de Omarchy.

La interfaz se queda cargada en el shell para abrirse al instante. Si una actualización cambia su aspecto y no lo ves, ejecuta `omarchy restart shell`.

Las pruebas se ejecutan con `tests/run.sh`, `tests/git.sh`, `tests/sync.sh` y `tests/search.sh`; no dependen unas de otras.

## Desinstalar

```bash
oma-project uninstall                      # quita el atajo y el comando
omarchy plugin remove aldo.oma-project
```

Tus ajustes se quedan en `~/.config/oma-project` hasta que los borres.

## Licencia

MIT
