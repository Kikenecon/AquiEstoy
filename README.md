# AquiEstoy

> **¿Dónde carajos estoy?** Encuentra a tu personaje en el mapa al instante, incluso en un BG lleno de gente.

![WoW](https://img.shields.io/badge/WoW-3.3.5a-blue) ![Interface](https://img.shields.io/badge/Interface-30300-informational) ![Autor](https://img.shields.io/badge/autor-Kikenecon-red)

Addon para **World of Warcraft 3.3.5a (Wrath of the Lich King)**, pensado para servidores privados. Cuando abres el mapa, tu posición se marca con un efecto imposible de no ver.

*English: highlights your character on the world map with a big pulsing ring so you never lose yourself in crowded battlegrounds. Type `/ae` for options.*

<p align="center">
  <img src="screenshots/demo.gif" alt="AquiEstoy en acción" width="720">
</p>

## 📸 Capturas

| En un campo de batalla | Ventana de configuración |
|---|---|
| ![Mapa en BG](screenshots/mapa-bg.jpg) | ![Configuración](screenshots/configuracion.jpg) |

## ✨ Características

- 🔴 **Ondas circulares** que salen de tu personaje sin parar, como un radar.
- 💥 **Onda gigante de entrada:** al abrir el mapa, un círculo enorme se cierra sobre ti.
- ✴️ **Brillo central** que late.
- ➕ **Líneas en cruz** (opcional) que atraviesan el mapa y se cruzan donde estás.
- 🗺️ Funciona en el **mapa del mundo** (`M`, grande o pequeño) y en el **mapa de zona / BG** (`Shift+M`).
- 📍 **Tú decides dónde funciona:** en el mundo abierto, campos de batalla, arenas, mazmorras o bandas. Elige cualquier combinación o déjalo siempre activo.
- 🎨 **Ventana de configuración** con vista previa en vivo: 10 colores rápidos o **cualquier color** con la paleta, además de tamaño y velocidad.
- 💾 La configuración se guarda sola.

## 📥 Instalación

1. Descarga el `.zip` desde [**Releases**](https://github.com/Kikenecon/AquiEstoy/releases).
2. Descomprímelo dentro de `World of Warcraft\Interface\AddOns\`.
   Tiene que quedar así: `Interface\AddOns\AquiEstoy\AquiEstoy.toc`.
3. En la pantalla de personajes, pulsa **AddOns** y comprueba que **AquiEstoy** esté marcado.

> ⚠️ Si descargas con el botón verde **Code → Download ZIP**, la carpeta se llamará `AquiEstoy-main`. **Cámbiale el nombre a `AquiEstoy`** o el juego no la cargará.

## ⚙️ Uso

Escribe **`/ae`** (o `/aquiestoy`) para abrir la ventana de configuración. También está en **Menú → Interfaz → AddOns → AquiEstoy**.

| Comando | Qué hace |
|---|---|
| `/ae` | Abre o cierra la ventana de configuración |
| `/ae on` / `/ae off` | Enciende o apaga el addon |
| `/ae color rojo` | Cambia a un color rápido: rojo, naranja, amarillo, verde, cian, azul, morado, rosa, blanco o negro |
| `/ae tam 1.5` | Cambia el tamaño, de 0.5 a 3 |
| `/ae lineas` | Activa o quita las líneas en cruz |
| `/ae intro` | Activa o quita la onda gigante al abrir el mapa |
| `/ae zona` | Activa o quita el efecto en el mapa de zona (Shift+M) |
| `/ae lugar bg` | Activa o quita un tipo de lugar: `mundo`, `bg`, `arena`, `mazmorra` o `banda` |
| `/ae lugar todo` | Lo deja activo en todas partes |
| `/ae ayuda` | Muestra todos los comandos |

### ¿Dónde se activa?

En la parte de abajo de la ventana marcas los lugares donde quieres el efecto. También hay botones rápidos: **Siempre**, **Solo BG y arenas** y **Solo mazmorras y bandas**. Arriba a la derecha de esa sección se ve dónde estás ahora y si el addon está **ACTIVO** o **INACTIVO** ahí.

> Nota: algunas mazmorras antiguas no tienen mapa con posición en 3.3.5. Ahí el juego no da tu ubicación y el efecto no puede mostrarse.

## 🐞 Problemas y sugerencias

Abre un [issue](https://github.com/Kikenecon/AquiEstoy/issues) e incluye tu servidor y el texto del error, si aparece alguno. Para ver los errores en el juego, escribe `/console scriptErrors 1`.

## 👤 Autor

Hecho por **[Kikenecon](https://github.com/Kikenecon)**.
