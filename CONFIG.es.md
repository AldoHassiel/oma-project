# Referencia de configuración

Todo lo que admite `~/.config/oma-project/config.jsonc`, con sus valores posibles y lo que cambia cada uno. Para una introducción, ver el [README](README.es.md).

*[Read in English](CONFIG.md)*

## El archivo

| | |
|---|---|
| Ruta | `~/.config/oma-project/config.jsonc` (o `config.json` si el primero no existe). Respeta `XDG_CONFIG_HOME`. |
| Formato | JSON, con dos comodidades: líneas que son solo un comentario `//` y comas finales. Un comentario al final de una línea con contenido no está permitido. |
| Cuándo se aplica | La próxima vez que abres el lanzador. No hay que reiniciar nada. |
| Crear y abrir | `oma-project config` |
| Ver lo que está en vigor | `oma-project config show` |
| Ver los valores por defecto | `oma-project config defaults` |
| Revisar | `oma-project doctor` |

### Cómo se combina con los valores por defecto

Tu archivo se superpone a [`defaults.json`](defaults.json):

- **Objetos** (`appearance`, `colors`, `keys`, `actions`, `agents`, `ides`, `templates`, `newProject`, `tempProject`, `git`, `github`, `icons`, `strings`): se fusionan clave a clave. Solo escribes las claves que cambian.
- **Listas** (`projectDirs`, `ignore`, cada lista de teclas, `technologies`): la tuya sustituye a la de fábrica entera.
- **`null`**: borra el valor de fábrica. Sirve para quitar una acción o un editor.
- **Claves desconocidas** en el primer nivel: se ignoran; `oma-project doctor` las señala.

### Si hay un error

Si el archivo no es JSON válido o un ajuste tiene la forma equivocada (por ejemplo `"actions": "x"`), el lanzador se abre con todos los valores por defecto y muestra una notificación. `oma-project doctor` dice dónde está el error.

## Resumen

| Ajuste | Tipo | Por defecto |
|---|---|---|
| [`language`](#language) | texto | `"auto"` |
| [`projectDirs`](#projectdirs) | texto o lista | `["~/Projects"]` |
| [`ignore`](#ignore) | texto o lista | `[]` |
| [`launchKey`](#launchkey) | texto | `"SUPER + ALT + P"` |
| [`startMode`](#startmode-y-shortcutmodifier) | `"search"` / `"shortcuts"` | `"search"` |
| [`shortcutModifier`](#startmode-y-shortcutmodifier) | texto | `"Alt"` |
| [`appearance`](#appearance) | objeto | ver abajo |
| [`keys`](#keys) | objeto | ver abajo |
| [`actions`](#actions) | objeto | ver abajo |
| [`agents`](#agents) | objeto | ver [`defaults.json`](defaults.json) |
| [`ides`](#ides) | objeto | ver [`defaults.json`](defaults.json) |
| [`trash`](#trash) | `true` / `false` | `true` |
| [`newProject`](#newproject) | objeto | `{ "dir": "", "git": true }` |
| [`tempProject`](#tempproject) | objeto | `{ "ttl": "24h", "options": [...], "ask": true }` |
| [`git`](#git) | objeto | `{ "status": true, "fetch": true, "fetchEvery": 5 }` |
| [`github`](#github) | objeto | `{ "switchAuthor": true, "authorsFile": "~/.config/oma-project/authors.conf" }` |
| [`templates`](#templates) | objeto | ver [`templates.json`](templates.json) |
| [`technologies`](#technologies) | lista | `[]` |
| [`icons`](#icons) | objeto | `{}` |
| [`strings`](#strings) | objeto | `{}` |

## `language`

Idioma de los textos del lanzador y de sus notificaciones.

| Valor | Efecto |
|---|---|
| `"auto"` | Usa el idioma elegido en Omarchy (`~/.config/omarchy/language`). Si no hay ninguno, el de la máquina: `LC_ALL`, luego `LC_MESSAGES`, luego `LANG`. |
| Un código: `"es"`, `"en"`, `"pt-BR"`… | Fuerza ese idioma. |

Para `es_MX.UTF-8` se busca el catálogo `es-MX`, después `es` y por último `en`. Las claves que falten en un catálogo salen en inglés. Los catálogos son los de [`i18n/`](i18n) más los tuyos en `~/.config/oma-project/i18n/<código>.json`; si existe el mismo código en los dos sitios, tus claves ganan.

## `projectDirs`

Carpetas cuyas subcarpetas directas son los proyectos. Una ruta o una lista.

- `~` al principio se expande a tu carpeta personal.
- Las carpetas ocultas (que empiezan por `.`) no se listan.
- Los proyectos aparecen en el orden de las carpetas indicadas y, dentro de cada una, alfabéticamente.
- Si no hay ningún proyecto, el lanzador no se abre y avisa con una notificación.
- La variable de entorno `PROJECTS_ROOT`, si está definida, sustituye a este ajuste.

## `ignore`

Nombres de carpeta que no se listan. Un patrón o una lista. Se comparan con el nombre de la carpeta (no con la ruta) y admiten comodines de shell: `*` (cualquier texto), `?` (un carácter), `[abc]`.

```jsonc
"ignore": ["archive", "tmp-*", "*.bak"]
```

## `launchKey`

Tecla de Hyprland que abre el lanzador, con la sintaxis de Omarchy: modificadores y tecla separados por ` + `. Solo admite letras, números, `_`, espacios y `+`.

- No se aplica sola la primera vez: hay que ejecutar `oma-project setup`, que escribe `~/.config/hypr/oma-project.lua`.
- Después de eso, si cambias el valor, el archivo se regenera la siguiente vez que abres el lanzador (con la tecla antigua) o al ejecutar `oma-project setup`.
- Si la tecla ya tenía otra función, `setup` se la quita.

## `startMode` y `shortcutModifier`

`startMode` decide en qué modo se abre el lanzador.

| Valor | Al abrir | Para cambiar de modo |
|---|---|---|
| `"search"` | Lo que escribes filtra la lista, sin riesgo de disparar un atajo con el nombre de un proyecto. `Enter` abre el proyecto. | `Esc` pasa a los atajos conservando el filtro; otro `Esc` cierra. |
| `"shortcuts"` | Cada tecla es un atajo; cualquier carácter que no lo sea empieza una búsqueda. | `/` busca; `Esc` borra el filtro y después cierra. |

También se cambia desde la lista de `?`: la última entrada, «Abrir el lanzador en», alterna entre los dos con `Enter` y reescribe `startMode` en este archivo (lo crea si no existe).

`shortcutModifier` es el modificador con el que un atajo de una sola tecla funciona mientras escribes una búsqueda: con `"Alt"`, `t` es también `Alt+t`, `R` es `Alt+Shift+r` y `?` es `Alt+?`. Admite `"Alt"`, `"Ctrl"`, `"Super"` o `""` para desactivarlo. Con `"Ctrl"`, `Ctrl+p`, `Ctrl+n` y `Ctrl+u` siguen siendo las teclas de movimiento de [`keys`](#keys), que tienen prioridad.

En los dos modos, la tecla de lanzamiento cierra el lanzador si ya está abierto.

## `appearance`

Los tamaños están en píxeles escalados de Omarchy (siguen la escala de la interfaz). Un número no válido o menor o igual que cero se sustituye por el valor por defecto.

| Clave | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `width` | número > 0 | `650` | Ancho de la tarjeta. Nunca supera el ancho de la pantalla menos los márgenes. |
| `maxRows` | entero ≥ 1 | `8` | Filas visibles antes de desplazar. También es el salto de `pageUp` y `pageDown`. |
| `rowHeight` | número > 0 | `52` | Alto mínimo de cada fila. Crece solo si la letra no cabe. |
| `fontFamily` | nombre de fuente o `""` | `""` | Fuente de todo el lanzador. Vacío usa la del menú de Omarchy. Para que se vean los iconos debe ser una Nerd Font. |
| `fontScale` | número > 0 | `1` | Multiplica todos los tamaños de letra e icono (`1.2` = 20 % más grande). |
| `cornerRadius` | número ≥ 0, o `-1` | `-1` | Radio de las esquinas de la tarjeta y de la fila seleccionada. `-1` sigue el tema; `0` las deja rectas. |
| `detail` | `"tech"`, `"path"`, `"both"`, `"none"` | `"tech"` | Segunda línea de cada proyecto: tecnología, ruta (con `~`), ambas, o nada. La búsqueda por tecnología funciona en todos los casos. |
| `showIcons` | `true` / `false` | `true` | Icono de tecnología a la izquierda. |
| `showCounter` | `true` / `false` | `true` | Contador `visibles/total` arriba a la derecha. |
| `showFooter` | `true` / `false` | `true` | Pie con los atajos. Al ocultarlo la tarjeta se acorta. |
| `footer` | objeto | ver abajo | Distribución del pie. |
| `colors` | objeto | todo vacío | Ver abajo. |

### `appearance.colors`

Cada color es un texto: `"#rrggbb"`, `"#aarrggbb"` (con transparencia) o un nombre como `"white"`. Vacío (`""`) sigue el tema actual de Omarchy, y cambia con él.

| Clave | Qué pinta |
|---|---|
| `background` | Fondo de la tarjeta. |
| `text` | Nombres de proyecto, y con menos opacidad: detalle, contador, texto vacío y etiquetas del pie. |
| `border` | Borde de la tarjeta. |
| `scrim` | Velo sobre el resto de la pantalla. Usa `#aarrggbb` para controlar cuánto oscurece; `"#00000000"` lo quita. |
| `selectedBackground` | Fondo de la fila seleccionada. |
| `selectedText` | Nombre e icono de la fila seleccionada, y las teclas del pie. |
| `selectedBorder` | Borde de la fila seleccionada. Su grosor lo da el tema, así que en temas que no lo definen no se ve. |

### `appearance.footer`

El pie es una cuadrícula que se llena por filas, de izquierda a derecha. Cada columna es tan ancha como su atajo más largo.

| Clave | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `columns` | entero ≥ 0 | `0` | Número de columnas. `0` lo calcula solo: tantas columnas como quepan en la tarjeta y, con ese número de filas, las menos posibles para que las filas queden parejas. Si pides más de las que caben, el pie se encoge para no salirse. |
| `rows` | entero ≥ 0 | `0` | Número de filas; las columnas se calculan a partir de él. Solo se usa si `columns` es `0`. |
| `order` | lista de ids | `[]` | Atajos que van primero, en ese orden. Los demás siguen en su orden habitual. |
| `hide` | lista de ids | `["close"]` | Atajos que no se muestran. Siguen funcionando. |

De fábrica el pie es mínimo: abrir (`↵`), proyecto nuevo (`n`), lista de atajos (`?`) y buscar (`/`). El resto se consulta con `?`. Para añadir uno al pie, pon `"footer": true` en su acción; para quitar el pie entero, `"showFooter": false`.

Los ids son los de las [acciones](#actions) (`editor`, `terminal`, `new`, `docker`…) más `search` y `close`. Estos ajustes se aplican al pie de la lista de proyectos; los demás pasos (búsqueda, selector de IDE, proyecto nuevo) tienen pocos atajos y se distribuyen solos.

```jsonc
"appearance": {
  "footer": { "columns": 3, "order": ["help"], "hide": ["search", "close"] }
},
"actions": {
  "terminal": { "footer": true },
  "agent": { "footer": true }
}
```

## `keys`

Teclas para moverse por el lanzador. Cada valor es una tecla o una lista de teclas; una lista sustituye entera a la de fábrica.

| Clave | Por defecto | Qué hace |
|---|---|---|
| `up` | `["Up", "Ctrl+p"]` | Sube una fila; desde la primera, a la última. |
| `down` | `["Down", "Ctrl+n", "Tab"]` | Baja una fila; desde la última, a la primera. |
| `pageUp` | `["PageUp"]` | Sube `maxRows` filas. |
| `pageDown` | `["PageDown"]` | Baja `maxRows` filas. |
| `search` | `["/"]` | Entra en modo búsqueda. |
| `clearSearch` | `["Ctrl+u"]` | Vacía la búsqueda. |
| `close` | `["Escape"]` | Buscando: pasa a los atajos. En los atajos: cierra el lanzador (con `"startMode": "shortcuts"`, primero borra el texto de búsqueda si lo hay). En las demás listas: vuelve atrás. |
| `back` | `["Escape", "Backspace", "Left"]` | En el selector de IDE, vuelve a la lista de proyectos. |

Fijas, no configurables: `Backspace` borra un carácter de la búsqueda; en el selector de IDE, `Enter` abre y `1`–`9` eligen por número.

### Cómo se escribe una tecla

| Forma | Ejemplos | Notas |
|---|---|---|
| Un carácter | `"t"`, `"/"`, `"T"`, `"?"` | Tal cual se teclea; distingue mayúsculas (`"T"` es Shift+t). |
| Tecla con nombre | `"Return"`, `"Escape"`, `"Tab"`, `"Space"`, `"Backspace"`, `"Delete"`, `"Up"`, `"Down"`, `"Left"`, `"Right"`, `"PageUp"`, `"PageDown"`, `"Home"`, `"End"`, `"F1"`–`"F12"` | Sin distinguir mayúsculas. Alias: `Enter`, `Esc`, `Del`, `PgUp`, `PgDn`. |
| Con modificadores | `"Ctrl+p"`, `"Alt+Return"`, `"Shift+Tab"`, `"Ctrl+Shift+g"` | Modificadores: `Ctrl`, `Alt`, `Shift`, `Super`. Los espacios se ignoran. |

### Modos y precedencia

- **Modo atajos** (al abrir con `"startMode": "shortcuts"`, o tras `Esc` desde la búsqueda): todas las teclas funcionan. Cualquier carácter que no sea un atajo empieza una búsqueda.
- **Modo búsqueda** (al abrir, por defecto): los caracteres sueltos se escriben en la búsqueda, aunque sean un atajo. Siguen funcionando las teclas con nombre, las que llevan `Ctrl`, `Alt` o `Super`, y cualquier atajo de una tecla con el [`shortcutModifier`](#startmode-y-shortcutmodifier) (`Alt+t`).
- **Proyecto nuevo**: al elegir plantilla y al escribir el nombre, los caracteres sueltos también son texto. En las listas de opciones funcionan `up`, `down`, `Enter` y `1`–`9`. `close` retrocede un paso.
- Si una tecla está en `keys` y en una acción, gana `keys`. Entre acciones, gana la que aparece antes.

## `actions`

Lo que se puede hacer con el proyecto seleccionado. Es un objeto: la clave es el identificador de la acción y el valor sus propiedades. Las acciones aparecen en el pie en el orden de fábrica, seguidas de las tuyas en el orden del archivo.

| Propiedad | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `key` | tecla o lista ([sintaxis](#cómo-se-escribe-una-tecla)) | ninguna | Atajo. Sin tecla, la acción no se puede lanzar ni sale en el pie. El pie muestra la primera de la lista. |
| `label` | texto | ver abajo | Texto en el pie. |
| `command` | texto | `""` | Comando que se ejecuta en lugar del comportamiento incluido. Obligatorio en acciones nuevas. |
| `terminal` | `true` / `false` | `false` | Con `command`: lo ejecuta dentro de una terminal abierta en el proyecto. |
| `footer` | `true` / `false` | según la acción | Si la acción aparece en el pie. De fábrica solo aparecen `editor`, `new` y `help`; pon `true` para añadir otra. El atajo funciona en ambos casos y siempre sale en la lista de `?`. |
| `target` | `"project"` / `"root"` | `"project"` | Sobre qué actúa: el proyecto seleccionado, o `"root"`, la carpeta donde se buscan los proyectos. Si `projectDirs` tiene varias, el lanzador pregunta cuál; si tiene una, la usa directamente. Con `"root"` no hace falta tener un proyecto seleccionado. |
| `enabled` | `true` / `false` | `true` | `false` quita la acción. Poner la acción a `null` hace lo mismo. |

Etiqueta por defecto: `editor` muestra el programa que va a abrir (`nvim`, `godot`…); `agent`, el nombre de tu agente predeterminado; `pin`, «fijar» o «soltar» según el proyecto seleccionado; el resto, el texto `action.<id>` de [`strings`](#strings) o, si no existe, el identificador.

### Acciones incluidas

| Id | Tecla | Qué hace sin `command` |
|---|---|---|
| `editor` | `Return` | Abre el proyecto con el programa de su tecnología si tiene `open` y está instalado (Godot); si no, con el editor predeterminado de Omarchy. Un clic en una fila hace lo mismo. |
| `terminal` | `t` | Terminal predeterminada en la carpeta del proyecto. |
| `files` | `e` | Nautilus en una ventana nueva; si no está instalado, el gestor de archivos del sistema. |
| `ide` | `i` | Muestra el selector con los editores de [`ides`](#ides). |
| `agent` | `a` | Agente predeterminado de Omarchy en una terminal en el proyecto. Si no hay ninguno elegido, abre el selector de Omarchy. |
| `agents` | `A` (Shift+a) | Muestra los [`agents`](#agents) instalados para abrir el proyecto con otro. |
| `lazygit` | `g` | Está definida con `"command": "lazygit", "terminal": true`. |
| `pin` | `p` | Fija el proyecto o lo suelta. Los fijados aparecen primero, con una marca, y el lanzador sigue abierto. Se guardan en `~/.local/state/oma-project/pins`. |
| `delete` | `d` | Borra el proyecto tras escribir su nombre completo y pulsar `Enter`; `Esc` cancela. Ver [`trash`](#trash). |
| `root-terminal` | `r` | Terminal en la carpeta de proyectos (pregunta cuál si hay varias). Definida con `"target": "root"`. |
| `root-files` | `R` (Shift+r) | Gestor de archivos en la carpeta de proyectos. Definida con `"target": "root"`. |
| `config` | `c` | Abre este archivo de configuración en el editor predeterminado; lo crea con ejemplos si no existe. |
| `help` | `?` | Muestra la lista de todos los atajos. Escribir busca en ella por descripción, palabras relacionadas o tecla. `Enter` ejecuta el seleccionado sobre el proyecto que estaba elegido; `Esc` o `?` vuelven. |
| `new` | `n` | Abre el flujo de proyecto nuevo con las [`templates`](#templates). No necesita un proyecto seleccionado. |
| `temp` | `N` (Shift+n) | El mismo flujo para un proyecto temporal, que se borra solo cuando se le acaba el tiempo. Ver [`tempProject`](#tempproject). |
| `keep` | `K` (Shift+k) | Convierte el proyecto temporal seleccionado en uno normal, y cualquier otro en temporal, tras preguntar cuánto dura. |
| `github` | `G` (Shift+g) | Lista los repositorios de tu cuenta de `gh`, los más recientes primero; escribir filtra y `←` `→` recorren los tuyos, los de tus organizaciones y los que otros comparten contigo. `Enter` clona en la carpeta de [`newProject`](#newproject), en una terminal, y abre el proyecto en el editor, o solo lo abre si uno de tus proyectos ya tiene ese repositorio como `origin`; `Alt+Enter` lo clona como proyecto temporal. También se clona una URL pegada o escrita ahí, de GitHub o de otro sitio. También `oma-project clone <url \| dueño/nombre> [--ttl=24h]`. |
| `accounts` | `u` | Cambia o añade una cuenta de GitHub. Ver [`github`](#github). |
| `pull` | `L` (Shift+l) | Trae los cambios del proyecto: avance directo, o uniendo ambos lados como diga `pull.rebase`. Lo que no se puede unir se deshace. También `oma-project pull <ruta>`. |
| `push` | `P` (Shift+p) | Sube los commits de la rama actual, y la crea en el remoto si es nueva. Nunca fuerza. También `oma-project push <ruta>`. |

Si pones `command` a una acción incluida, sustituye por completo su comportamiento: `editor` deja de mirar la tecnología, `ide` deja de mostrar el selector, `new` deja de abrir las plantillas, `pin` deja de fijar, `delete` deja de pedir confirmación, `config` deja de abrir el archivo y `help` deja de mostrar la lista.

### Comandos

- Se ejecutan con `bash -c`, así que admiten tuberías, `&&` y variables.
- Reciben `OMA_PROJECT_PATH` (ruta completa) y `OMA_PROJECT_NAME` (nombre de la carpeta). Con `"target": "root"` son los de la carpeta de proyectos.
- Con `"terminal": true`, la terminal se abre en la carpeta del proyecto y se cierra cuando el comando termina. Sin terminal, usa `"$OMA_PROJECT_PATH"` en el comando en vez de depender de la carpeta actual.
- Si la primera palabra es un programa que no está instalado, no se ejecuta nada y sale una notificación. Se busca con el `PATH` de tu terminal, igual que en las [plantillas](#el-comando).

```jsonc
"actions": {
  "files": { "key": "f" },
  "ide": { "enabled": false },
  "agent": { "key": ["a", "Ctrl+a"] },
  "lazygit": { "footer": false },
  "docker": { "key": "d", "label": "lazydocker", "command": "lazydocker", "terminal": true },
  "github": { "key": "b", "command": "cd \"$OMA_PROJECT_PATH\" && gh browse" }
}
```

## `agents`

Agentes de programación que ofrece la acción `agents` (tecla `A`, Shift+a). Es un objeto: la clave es el comando y el valor sus propiedades. Solo se muestran los instalados; el predeterminado de Omarchy sale marcado. De fábrica están los 24 que Omarchy sabe instalar (Claude, Codex, OpenCode, Pi, Copilot, Cursor CLI, Grok, Kimi, Qwen Code…), con sus iconos.

| Propiedad | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `name` | texto | el comando | Nombre mostrado. |
| `icon` | glifo o código ([formato](#formato-de-los-iconos)) | sin icono | Icono de la fila. |
| `font` | nombre de fuente | la del lanzador | Fuente del icono. Los iconos de Omarchy usan `"omarchy"`. |
| `command` | texto | el propio comando | Comando que se ejecuta en una terminal dentro del proyecto. |

El agente predeterminado se abre igual que con la tecla de Omarchy, con sus opciones para no detenerse a preguntar. Los demás se abren con su comando tal cual, así que piden permisos como de costumbre; si quieres otra cosa, ponlo en `command`. Poner un agente a `null` lo quita de la lista.

```jsonc
"agents": {
  "codex": { "command": "codex --full-auto" },
  "aider": { "name": "Aider", "icon": "f1719" },
  "grok": null
}
```

## `ides`

Editores que ofrece la acción `ide`. Es un objeto: la clave es el comando que se ejecuta y el valor sus propiedades. Solo se muestran los que están instalados, en el orden de fábrica seguidos de los tuyos; los nueve primeros se eligen con `1`–`9`. El que coincide con el editor predeterminado de Omarchy se marca como tal.

| Propiedad | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `name` | texto | el comando | Nombre mostrado. |
| `icon` | glifo o código ([formato](#formato-de-los-iconos)) | sin icono | Icono de la fila. |
| `tui` | `true` / `false` | `false` | `true` lo abre dentro de una terminal. `nvim`, `vim`, `nano`, `micro`, `hx`, `helix` y `fresh` se abren siempre así. |

Poner un editor a `null` lo quita de la lista. Los de fábrica están en [`defaults.json`](defaults.json).

```jsonc
"ides": {
  "kate": { "name": "Kate", "icon": "f0219" },
  "lvim": { "name": "LunarVim", "icon": "e6ae", "tui": true },
  "windsurf": null
}
```

## `trash`

Qué hace la acción `delete` con el proyecto.

| Valor | Efecto |
|---|---|
| `true` | Lo mueve a la papelera (con `gio trash`), de donde se puede recuperar. Si no se puede mover, no se borra nada y sale una notificación. |
| `false` | Lo borra definitivamente. |

En los dos casos solo se borra una carpeta que esté directamente dentro de una de tus `projectDirs`, y solo si el nombre escrito coincide exactamente.

## `newProject`

Dónde y cómo se crean los proyectos nuevos.

| Clave | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `dir` | ruta o `""` | `""` | Carpeta donde se crean. Vacío usa la primera de `projectDirs`. Se crea si no existe. |
| `git` | `true` / `false` | `true` | Inicia un repositorio git en el proyecto nuevo, salvo que la herramienta ya lo haya hecho o la carpeta esté dentro de otro repositorio. Cada plantilla puede decidir lo contrario con su propio `git`. |

## `tempProject`

Un proyecto temporal sirve para probar algo: se crea como cualquier otro (`N` pregunta la plantilla, el nombre y lo que la plantilla necesite) y se borra solo cuando se le acaba el tiempo.

| Clave | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `ttl` | una duración | `"24h"` | Cuánto dura un proyecto temporal, y la opción que aparece seleccionada. |
| `options` | lista de duraciones | `["1h", "6h", "24h", "3d", "7d"]` | Los tiempos que se ofrecen como última pregunta. Si `ttl` no está entre ellos, se añade. |
| `ask` | `true` / `false` | `true` | `false` se salta la pregunta y usa siempre `ttl`. |

Una duración es un número y una unidad: `m` minutos, `h` horas, `d` días, `w` semanas (`"90m"`, `"12h"`, `"3d"`, `"2w"`). La que no esté escrita así se ignora.

Cómo funciona:

- Un proyecto temporal vive con los demás y muestra bajo su nombre cuánto le queda («caduca en 5 h»). Todas las acciones funcionan sobre él.
- Cuando se acaba el tiempo va a la papelera, o se borra definitivamente si [`trash`](#trash) es `false`, y una notificación lo avisa. Solo se borra una carpeta que esté directamente dentro de una de tus `projectDirs`.
- Lo borra a su hora un temporizador de tu sesión. Si el equipo estaba apagado o habías cerrado sesión, se borra la próxima vez que se abra el lanzador.
- `K` (la acción `keep`) convierte el proyecto temporal seleccionado en uno normal, y cualquier otro en temporal. Borrarlo con `d` funciona como siempre.
- No se ofrecen las plantillas que no crean una carpeta propia (las que tienen `"askName": false`).
- Desde una terminal: `oma-project create <plantilla> <nombre> --ttl=6h`, `oma-project temp <ruta> 6h`, `oma-project keep <ruta>` y `oma-project purge` para borrar ya los caducados. La lista se guarda en `~/.local/state/oma-project/temps`.

```jsonc
"tempProject": { "ttl": "6h", "options": ["1h", "6h", "2d"] },
```

## `git`

Las marcas a la derecha de cada proyecto: `●` cambios sin commit, `↓3` commits por traer, `↑2` commits sin subir. Un proyecto al día no muestra ninguna.

| Clave | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `status` | `true` / `false` | `true` | `false` no muestra marcas ni ejecuta git. |
| `fetch` | `true` / `false` | `true` | `false` no consulta nunca los remotos: `↓` cuenta entonces lo que trajo tu último fetch o pull. |
| `fetchEvery` | minutos | `5` | Cuánto se deja en paz un proyecto tras un fetch, del lanzador o tuyo. |

- El fetch corre en segundo plano al abrir el lanzador y nunca pide contraseñas: si no llega a un remoto, conserva el último estado conocido y lo intenta la próxima vez.
- En una rama que no sigue a ninguna, `↑` cuenta los commits que no tiene ningún remoto.

```jsonc
"git": { "fetchEvery": 30 },
```

## `github`

| Clave | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `switchAuthor` | `true` / `false` | `true` | Si cambiar de cuenta (`u`) cambia también el autor de tus commits, el `user.name` y `user.email` globales de git. |
| `authorsFile` | ruta | `"~/.config/oma-project/authors.conf"` | Dónde se guarda el autor de cada cuenta, uno por línea: `cuenta\|nombre\|email`. |

- La cuenta en uso se anota con el autor que tenga git en ese momento. Una nueva recibe su nombre de GitHub y su dirección privada `noreply`; edita el archivo para cambiarlo.
- El cambio afecta a todo el sistema, como `gh auth switch`. Un repositorio con autor propio lo conserva.
- Desde una terminal: `oma-project account`, `oma-project account <cuenta>` y `oma-project login`.

```jsonc
"github": { "authorsFile": "~/.config/lazygit/autores.conf" },
```

## `templates`

Plantillas que ofrece la acción `new` (tecla `n`, o `oma-project new` desde una terminal). Es un objeto: la clave es el identificador y el valor sus propiedades. Las tuyas se fusionan con las incluidas en [`templates.json`](templates.json): puedes cambiar una propiedad de una incluida, quitarla con `null` o añadir las tuyas, que aparecen al final.

El flujo es: elegir plantilla (se filtra escribiendo, por nombre o grupo), escribir el nombre, responder las preguntas de la plantilla y crear. `Esc` retrocede un paso.

| Propiedad | Valores | Por defecto | Qué cambia |
|---|---|---|---|
| `name` | texto | el identificador | Nombre en la lista. |
| `icon` | glifo o código ([formato](#formato-de-los-iconos)) | sin icono | Icono en la lista. |
| `group` | texto | `""` | Segunda línea en la lista; también sirve para filtrar. |
| `askName` | `true` / `false` | `true` | `false` no pide nombre (para programas que crean el proyecto ellos mismos, como Godot). |
| `requires` | programa o lista | ninguno | Si falta alguno, la plantilla no se muestra. |
| `skeleton` | nombre de carpeta | ninguno | Carpeta base que se copia como proyecto nuevo antes de ejecutar `command`. Ver abajo. |
| `ask` | lista de preguntas | ninguna | Preguntas adicionales al nombre. Ver abajo. |
| `command` | texto | `""` | Comando que crea o termina de preparar el proyecto. Obligatorio si no hay `skeleton`. |
| `terminal` | `true` / `false` | `false` | Ejecuta `command` en una terminal. Necesario si la herramienta pregunta cosas. |
| `then` | id de una acción, o `""` | `""` | Acción que se lanza sobre el proyecto al terminar bien: `editor`, `terminal`, `agent`, o cualquiera de [`actions`](#actions). |
| `git` | `true` / `false` | el de `newProject.git` | Inicia o no un repositorio git en esta plantilla. |
| `enabled` | `true` / `false` | `true` | `false` oculta la plantilla. |

`name`, `group`, y los `label` de preguntas y opciones pueden ser un texto o una clave de [`strings`](#strings) (por ejemplo `ask.packageManager`), que se traduce.

### El nombre del proyecto

Solo admite letras, números, `.`, `_` y `-`, y debe empezar por letra o número; un espacio se convierte en `-`. Si ya existe una carpeta con ese nombre, el lanzador avisa y no continúa.

### Preguntas (`ask`)

Cada pregunta es una lista de opciones. La respuesta llega a `command` como una variable con el nombre del `id`.

| Propiedad | Valores | Qué significa |
|---|---|---|
| `id` | texto que empieza por minúscula, con letras, números y `_` | Nombre de la variable (`pm` → `$pm`). |
| `label` | texto | Título de la pregunta. Por defecto, el `id`. |
| `options` | lista | Cada opción es un texto, o un objeto con `label` (lo que se ve), `value` (lo que recibe el comando; puede ser `""`) y `requires` (programas necesarios). |

Una opción cuyo programa falta no se muestra. Si a una pregunta le queda una sola opción, se responde sola; si no le queda ninguna, la plantilla entera se oculta.

### El comando

- Se ejecuta con `bash -c` en la carpeta de proyectos (`newProject.dir`), no dentro del proyecto. Las herramientas que crean su propia carpeta la crean ahí; con `skeleton`, empieza por `cd "$OMA_NEW_NAME" &&`.
- Variables disponibles: `OMA_NEW_NAME` (nombre), `OMA_NEW_PATH` (ruta completa del proyecto), `OMA_NEW_DIR` (carpeta de proyectos) y una por cada pregunta.
- Si termina con error: en una terminal, el mensaje queda a la vista hasta que pulses una tecla; sin terminal, sale una notificación. No se ejecuta `then`. Lo que se haya creado a medias se deja como está.
- Los programas se buscan con el `PATH` de tu terminal: el lanzador se lo pregunta a tu shell (`$SHELL`), así que lo que añadan tus archivos de inicio (pnpm, bun, gestores de versiones) también cuenta. Lo guarda en `~/.cache/oma-project/path`. Si alguno de tus archivos de inicio (`.bashrc`, `.profile`, `.zshrc`, la configuración de fish o la de mise) es más nuevo que esa copia, lo vuelve a preguntar antes de abrir; si no, usa la copia y la comprueba en segundo plano, y si resulta que cambió, el lanzador ya abierto recibe las listas nuevas. Así, lo que acabas de instalar aparece sin tener que reabrir.

### Carpetas base (`skeleton`)

Una carpeta base se copia entera como proyecto nuevo, y en sus archivos `{{name}}` se sustituye por el nombre del proyecto. Se busca primero en `~/.config/oma-project/skeletons/<nombre>` y después en [`skeletons/`](skeletons) del plugin, así que puedes tener las tuyas o sustituir una incluida.

```jsonc
"newProject": { "dir": "~/Work" },
"templates": {
  "godot": null,
  "react-vite": { "then": "agent" },
  "mi-stack": {
    "name": "Mi stack React", "icon": "f0708", "group": "Frontend",
    "requires": ["git", "pnpm"],
    "command": "git clone --depth 1 https://github.com/<usuario>/react-starter \"$OMA_NEW_NAME\" && cd \"$OMA_NEW_NAME\" && rm -rf .git && pnpm install",
    "terminal": true, "then": "editor"
  },
  "script": {
    "name": "Script de bash", "icon": "e795", "group": "Mínimo",
    "skeleton": "bash-script",
    "ask": [{ "id": "license", "label": "Licencia", "options": ["MIT", { "label": "Ninguna", "value": "" }] }],
    "command": "cd \"$OMA_NEW_NAME\" && chmod +x run.sh && [ -z \"$license\" ] || echo \"$license\" > LICENSE",
    "then": "editor"
  }
}
```

### Plantillas incluidas

| Id | Grupo | Qué hace |
|---|---|---|
| `react-vite` | Frontend | Pregunta lenguaje (TypeScript o JavaScript) y gestor de paquetes; crea con `create-vite` y la plantilla de React. |
| `vite` | Frontend | Pregunta gestor de paquetes; Vite pregunta el framework en la terminal. |
| `angular` | Frontend | Pregunta gestor de paquetes; `ng new` pregunta el resto. |
| `next` | Frontend | Pregunta gestor de paquetes; `create-next-app` pregunta el resto. |
| `astro` | Frontend | Pregunta gestor de paquetes; `create astro` pregunta el resto. |
| `vanilla` | Frontend | Copia `index.html`, `styles.css` y `script.js`. |
| `express` | Backend | Copia una API mínima (`src/index.js`, `package.json`) e instala Express. |
| `fastapi` | Backend | Copia `main.py`; pregunta entorno (uv, o venv + pip) e instala `fastapi[standard]`. |
| `aspnet-api` | Backend | Pregunta estilo (Controllers o Minimal API); `dotnet new webapi`. Necesita el SDK de .NET. |
| `rails` | Full stack | Pregunta base de datos (SQLite, PostgreSQL, MySQL); `rails new`. |
| `laravel` | Full stack | `laravel new`, que pregunta el resto. |
| `symfony` | Full stack | Pregunta tipo (aplicación web, o API/microservicio); `symfony new`. |
| `phoenix` | Full stack | `mix phx.new`. |
| `python` | Mínimo | Copia `main.py`; pregunta entorno (uv, venv o solo archivos). |
| `javascript` | Mínimo | Solo un `index.js`. |
| `node` | Mínimo | `package.json` e `index.js`, sin dependencias. |
| `bun` | Mínimo | `bun init`. |
| `deno` | Mínimo | `deno init`. |
| `rust` | Mínimo | Pregunta tipo (programa o biblioteca); `cargo new`. |
| `go` | Mínimo | Copia `main.go` y ejecuta `go mod init`. |
| `zig` | Mínimo | `zig init`. |
| `dotnet` | Mínimo | Pregunta lenguaje (C# o F#); `dotnet new console`. |
| `java` | Mínimo | Copia `src/Main.java`. |
| `php` | Mínimo | Copia `index.php`. |
| `elixir` | Mínimo | `mix new`. |
| `ocaml` | Mínimo | `dune init proj`. |
| `clojure` | Mínimo | Copia `deps.edn` y `src/core.clj`. |
| `scala` | Mínimo | Copia un proyecto de `scala-cli`. |
| `empty` | Mínimo | Crea la carpeta, sin git, y la abre en el editor. |
| `godot` | Juegos | Abre el gestor de proyectos de Godot; no pide nombre. |

Los gestores de paquetes ofrecidos son pnpm, npm, bun y yarn, cada uno solo si está instalado.

Hay una plantilla por cada entorno de **Instalar > Desarrollo** del menú de Omarchy, y cada una aparece en cuanto su herramienta está instalada. En Elixir, Phoenix y OCaml, que no admiten guiones en el nombre del proyecto, la carpeta conserva el nombre que escribas y el nombre interno usa `_`.

## `technologies`

Reglas para reconocer la tecnología de un proyecto. Es una lista; las tuyas se comprueban antes que las incluidas en [`techs.json`](techs.json) y gana la primera que coincide, así que una regla tuya con el mismo `name` sustituye en la práctica a la incluida (hay que escribirla entera: no se fusionan).

| Propiedad | Valores | Obligatoria | Qué significa |
|---|---|---|---|
| `name` | texto | sí | Nombre mostrado y por el que se puede buscar. |
| `icon` | glifo o código ([formato](#formato-de-los-iconos)) | no | Icono del proyecto. |
| `files` | ruta, glob o lista | sí, salvo que haya `contains` e `in` | Todas las entradas deben existir en la raíz del proyecto. Cada entrada admite comodines (`*.csproj`), subrutas (`src/*.cpp`) y alternativas con `\|` (`pom.xml\|build.gradle`). |
| `contains` | expresión regular | no | Debe aparecer en alguno de los archivos. Sintaxis de `grep -E`, sin distinguir mayúsculas. |
| `in` | ruta, glob o lista | no | Archivos donde buscar `contains`. Sin `in`, se busca en los de `files`. |
| `open` | comando | no | Programa que abre el proyecto con la acción `editor` en lugar del editor. Se usa solo si está instalado; no corre en una terminal. Mismas reglas que los [comandos](#comandos). |

```jsonc
"technologies": [
  { "name": "Zig", "icon": "e6a9", "files": ["build.zig"] },
  { "name": "Tauri", "icon": "f1617", "files": ["package.json"], "contains": "\"@tauri-apps/api\"" },
  { "name": "Unity", "icon": "e721", "files": ["Assets", "ProjectSettings"], "open": "unityhub" }
]
```

### Qué pasa cuando ninguna regla coincide en la raíz

1. Si hay una carpeta `bin/` o `install/`, es **Shell**.
2. Si no, se buscan tecnologías en las subcarpetas hasta dos niveles (sin entrar en `node_modules`). Se muestran hasta dos distintas, como `React + Go`, con el icono de la primera. Un proyecto así no usa el `open` de ninguna.
3. Si no, **Shell** si hay archivos `.sh`, **Git** si hay `.git`, y si no **Carpeta**.

### Caché

La tecnología de cada proyecto se guarda en `~/.cache/oma-project/tech.tsv` y se recalcula cuando cambia la fecha de modificación de su carpeta raíz (al crear o borrar archivos en ella) o cuando cambias las reglas, los iconos o el idioma. Editar el contenido de un archivo, como añadir una dependencia a `package.json`, no la invalida; para forzarlo, borra ese archivo de caché.

## `icons`

Cambia el icono de una tecnología por su nombre, sin reescribir su regla. Vale para las incluidas, para las tuyas y para **Shell**, **Git** y la carpeta genérica (con su nombre en tu idioma: `Carpeta` en español, `Folder` en inglés).

```jsonc
"icons": { "Python": "e73c", "Carpeta": "f07b" }
```

### Formato de los iconos

Un icono es un glifo de [Nerd Font](https://www.nerdfonts.com/cheat-sheet) pegado directamente, o su código hexadecimal de 4 a 6 cifras: `"f0708"`, `"U+F0708"` o `"0xf0708"`.

## `strings`

Sustituye cualquier texto del lanzador. La clave es la del catálogo ([`i18n/es.json`](i18n/es.json)) y el valor el texto nuevo; gana sobre cualquier idioma. `%1` es un hueco que rellena el lanzador.

| Clave | Dónde aparece |
|---|---|
| `placeholder` | Cabecera cuando no hay búsqueda. |
| `empty` | Lista vacía; `%1` es lo buscado. |
| `ide.title` | Cabecera del selector de IDE; `%1` es el proyecto. |
| `ide.default` | Detalle del editor predeterminado en el selector. |
| `ide.none` | Selector sin editores instalados. |
| `agents.title`, `agents.default`, `agents.none` | Selector de agentes: cabecera (`%1` es el proyecto), marca del predeterminado y lista vacía. |
| `action.<id>` | Etiqueta de una acción en el pie (`action.terminal`, `action.files`, `action.ide`, `action.agent`, `action.lazygit`, `action.editor`, o la de una acción tuya). |
| `hint.search`, `hint.close` | Pie en modo atajos. |
| `hint.move`, `hint.shortcuts` | Pie en modo búsqueda (`hint.shortcuts` es la etiqueta de `Esc`). |
| `hint.open`, `hint.choose`, `hint.back` | Pie del selector de IDE y del flujo de proyecto nuevo. |
| `hint.continue`, `hint.create` | Pie al escribir el nombre de un proyecto nuevo. |
| `root.title` | Cabecera al elegir entre varias carpetas de proyectos. |
| `help.title` | Cabecera de la lista de atajos cuando no hay búsqueda. |
| `find.<id>` | Palabras relacionadas que también encuentran un atajo en esa lista (`find.delete`, `find.up`…), separadas por espacios. Sirven también para tus propias acciones. |
| `help.startMode`, `help.startSearch`, `help.startShortcuts` | Entrada de la lista de atajos que cambia el modo inicial, y sus dos valores. |
| `help.<id>` | Descripción de una acción en la lista de atajos (`help.terminal`, `help.pin`…); sin ella se usa su etiqueta. |
| `help.search`, `help.clearSearch`, `help.up`, `help.down`, `help.pageUp`, `help.pageDown`, `help.close` | Teclas de movimiento en la lista de atajos. |
| `hint.run` | Pie de la lista de atajos. |
| `delete.title` | Cabecera al confirmar un borrado; `%1` es el proyecto. |
| `delete.hint`, `delete.hintTrash` | Instrucción de confirmación (borrado definitivo o papelera); `%1` es el proyecto. |
| `delete.mismatch` | El nombre escrito no coincide. |
| `hint.delete`, `hint.cancel` | Pie al confirmar un borrado. |
| `new.title` | Cabecera al elegir plantilla. |
| `new.nameHint` | Ayuda antes de escribir el nombre. |
| `new.exists` | El nombre ya existe; `%1` es el nombre. |
| `new.none` | No hay plantillas disponibles. |
| `new.failed` | Mensaje en la terminal cuando la creación falla. |
| `group.*`, `ask.*`, `opt.*`, `template.empty` | Grupos, preguntas y opciones de las plantillas incluidas. |
| `tech.folder` | Nombre de la tecnología de una carpeta sin reconocer. |
| `bind.description` | Descripción del atajo en Hyprland. |
| `notify.title` | Título de las notificaciones. |
| `notify.noProjects` | No hay proyectos; `%1` son las carpetas. |
| `notify.missingPath` | El proyecto ya no existe; `%1` es la ruta. |
| `notify.notInstalled` | Falta un programa; `%1` es su nombre. |
| `notify.pluginInactive` | El plugin no está habilitado; `%1` es su id. |
| `notify.configError` | La configuración tiene un error. |
| `notify.trashed`, `notify.deleted`, `notify.deleteFailed` | Resultado de un borrado; `%1` es el proyecto. |
| `notify.badName` | Nombre de proyecto no válido; `%1` es el nombre. |
| `notify.noSkeleton` | Falta una carpeta base; `%1` es su nombre. |
| `notify.newFailed` | La creación falló; `%1` es el proyecto. |
| `sync.*` | Resultado de traer o subir, bajo el proyecto. |
| `accounts.*`, `hint.account`, `hint.owner`, `hint.temp`, `hint.switch` | Cuentas de GitHub, y pie de los repositorios. |
| `github.*`, `hint.clone`, `ago.*` | Lista de repositorios de GitHub: cabecera, mensajes, marcas, pie y cuánto hace que cambió cada uno (`%1` es el número). |

## Variables de entorno

| Variable | Efecto |
|---|---|
| `PROJECTS_ROOT` | Una sola carpeta de proyectos, en lugar de `projectDirs`. |
| `XDG_CONFIG_HOME` | Base de la configuración (por defecto `~/.config`). |
| `XDG_CACHE_HOME` | Base de la caché (por defecto `~/.cache`). |
