# Lógica de negocio de equipos.
# Capa: módulo equipos/service; usada por router de equipos (RF-03).

import io

import qrcode
from PIL import Image, ImageDraw, ImageFont

from app.core.errores import ErrorDeNegocio, datos_de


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

    try:
        fuente_codigo = ImageFont.truetype("arial.ttf", 36)
        fuente_tipo = ImageFont.truetype("arial.ttf", 24)
    except Exception:
        fuente_codigo = ImageFont.load_default()
        fuente_tipo = ImageFont.load_default()

    texto_codigo = codigo
    texto_tipo = tipo or ""
    bbox_c = draw.textbbox((0, 0), texto_codigo, font=fuente_codigo)
    bbox_t = draw.textbbox((0, 0), texto_tipo, font=fuente_tipo)
    wc = bbox_c[2] - bbox_c[0]
    wt = bbox_t[2] - bbox_t[0]
    draw.text(((ancho - wc) / 2, 540), texto_codigo, fill="black", font=fuente_codigo)
    draw.text(((ancho - wt) / 2, 590), texto_tipo, fill="black", font=fuente_tipo)

    buffer = io.BytesIO()
    lienzo.save(buffer, format="PNG")
    return buffer.getvalue()
