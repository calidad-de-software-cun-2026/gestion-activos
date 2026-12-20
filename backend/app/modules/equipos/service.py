# Lógica de negocio de equipos.
# Capa: módulo equipos/service; usada por router de equipos (RF-03).

import io
import logging

import qrcode
from PIL import Image, ImageDraw, ImageFont

from app.core.errores import ErrorDeNegocio, datos_de

logger = logging.getLogger(__name__)

# Rutas habituales de fuentes en Linux, Windows y macOS (se usa la primera que cargue).
FUENTES_COMUNES = (
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    "C:\\Windows\\Fonts\\arial.ttf",
    "C:\\Windows\\Fonts\\segoeui.ttf",
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/System/Library/Fonts/Helvetica.ttc",
    "/Library/Fonts/Arial.ttf",
)


def _cargar_fuente(tamano: int):
    """Carga la primera fuente disponible o devuelve None. Uso interno del QR."""

    for ruta in FUENTES_COMUNES:
        try:
            return ImageFont.truetype(ruta, tamano)
        except OSError:
            continue
        except Exception:  # pragma: no cover - error inesperado de Pillow
            logger.warning("No se pudo cargar la fuente %s", ruta, exc_info=True)
    logger.debug("Sin fuentes del sistema; se usará la fuente por defecto")
    return None


def _recortar_texto(draw, texto: str, fuente, ancho_maximo: int) -> str:
    """Recorta el texto con elipsis para que entre en el ancho disponible."""

    if not texto:
        return texto

    def _ancho(cadena: str) -> int:
        bbox = draw.textbbox((0, 0), cadena, font=fuente)
        return bbox[2] - bbox[0]

    if _ancho(texto) <= ancho_maximo:
        return texto

    sufijo = "..."
    recorte = texto
    while recorte and _ancho(recorte + sufijo) > ancho_maximo:
        recorte = recorte[:-1]
    return (recorte + sufijo) if recorte else ""


def obtener_equipo_o_404(supabase_admin, equipo_id: str):
    """Obtiene un equipo por id o lanza 404. Usada por endpoint QR (RF-03)."""

    resp = (
        supabase_admin.table("equipos")
        .select("id,codigo,tipo")
        .eq("id", equipo_id)
        .maybe_single()
        .execute()
    )
    equipo = datos_de(resp)
    if not equipo:
        raise ErrorDeNegocio("Equipo no encontrado", 404)
    return equipo


def generar_qr_png(codigo: str, tipo: str) -> bytes:
    """Genera PNG de etiqueta QR. Usada por GET /equipos/{id}/qr (RF-03)."""

    qr = qrcode.QRCode(error_correction=qrcode.constants.ERROR_CORRECT_M, box_size=10, border=4)
    qr.add_data(codigo)  # Regla RF-03: QR contiene solo el código.
    qr.make(fit=True)
    img_qr = qr.make_image(fill_color="black", back_color="white").convert("RGB")
    img_qr = img_qr.resize((480, 480))

    ancho = 600
    alto = 680
    lienzo = Image.new("RGB", (ancho, alto), "white")
    lienzo.paste(img_qr, ((ancho - 480) // 2, 40))
    draw = ImageDraw.Draw(lienzo)

    # Se intenta una lista de fuentes del sistema; si ninguna existe, se usa Pillow.
    fuente_codigo = _cargar_fuente(36) or ImageFont.load_default()
    fuente_tipo = _cargar_fuente(24) or ImageFont.load_default()

    ancho_maximo_texto = ancho - 40
    texto_codigo = _recortar_texto(draw, codigo, fuente_codigo, ancho_maximo_texto)
    texto_tipo = _recortar_texto(draw, tipo or "", fuente_tipo, ancho_maximo_texto)
    bbox_c = draw.textbbox((0, 0), texto_codigo, font=fuente_codigo)
    bbox_t = draw.textbbox((0, 0), texto_tipo, font=fuente_tipo)
    wc = bbox_c[2] - bbox_c[0]
    wt = bbox_t[2] - bbox_t[0]
    draw.text(((ancho - wc) / 2, 540), texto_codigo, fill="black", font=fuente_codigo)
    draw.text(((ancho - wt) / 2, 590), texto_tipo, fill="black", font=fuente_tipo)

    buffer = io.BytesIO()
    lienzo.save(buffer, format="PNG")
    return buffer.getvalue()
