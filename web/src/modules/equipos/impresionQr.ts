// Impresión de etiquetas QR en una ventana nueva. Capa: módulo equipos (RF-04).

const ESTILO_ETIQUETA =
  '@page{size:5cm 5cm;margin:0}body{margin:0;display:flex;align-items:center;justify-content:center;height:100vh}img{width:4.6cm;height:4.6cm;object-fit:contain}';
const ESTILO_HOJA =
  '@page{size:A4;margin:1cm}body{font-family:sans-serif}.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}.et{border:1px solid #ddd;padding:8px;text-align:center}img{width:4.5cm;height:4.5cm;object-fit:contain}div{font-size:12px;margin-top:4px}';

/** Deja la ventana nueva sin acceso a la original (equivalente a noopener). */
function abrirVentana() {
  const w = window.open('', '_blank');
  if (!w) return null;
  w.opener = null;
  return w;
}

/** Reemplaza el contenido del documento construyendo el DOM, sin interpolar HTML. */
function prepararDocumento(w: Window, titulo: string, estilo: string) {
  const doc = w.document;
  doc.head.textContent = '';
  doc.body.textContent = '';
  doc.body.removeAttribute('style');
  const tituloEl = doc.createElement('title');
  tituloEl.textContent = titulo;
  doc.head.appendChild(tituloEl);
  const style = doc.createElement('style');
  style.textContent = estilo;
  doc.head.appendChild(style);
  return doc;
}

/** Imprime una sola etiqueta de 5 x 5 cm. Usada por DialogoQrEquipo. */
export function imprimirQr(url: string, codigo: string) {
  const w = abrirVentana();
  if (!w) return false;
  const doc = prepararDocumento(w, codigo, ESTILO_ETIQUETA);
  const img = doc.createElement('img');
  img.addEventListener(
    'load',
    () => {
      w.print();
      w.close();
    },
    { once: true },
  );
  img.src = url;
  doc.body.appendChild(img);
  return true;
}

/**
 * Imprime varias etiquetas en una hoja A4. La ventana se abre antes de descargar los QR:
 * después de un await el navegador la bloquearía como emergente.
 */
export async function imprimirEtiquetas(
  equipos: { id: string; codigo: string }[],
  descargarQr: (id: string) => Promise<Blob>,
) {
  const w = abrirVentana();
  if (!w) throw new Error('Permite las ventanas emergentes para imprimir');

  const doc = w.document;
  doc.title = 'QRs';
  doc.body.textContent = '';
  const espera = doc.createElement('p');
  espera.style.fontFamily = 'sans-serif';
  espera.textContent = 'Generando etiquetas…';
  doc.body.appendChild(espera);

  try {
    const items = await Promise.all(
      equipos.map(async (e) => ({
        codigo: e.codigo,
        url: URL.createObjectURL(await descargarQr(e.id)),
      })),
    );

    const docFinal = prepararDocumento(w, 'QRs', ESTILO_HOJA);
    const grid = docFinal.createElement('div');
    grid.className = 'grid';

    const cargas = items.map((item) => {
      const etiqueta = docFinal.createElement('div');
      etiqueta.className = 'et';
      const img = docFinal.createElement('img');
      const texto = docFinal.createElement('div');
      texto.textContent = item.codigo;
      etiqueta.append(img, texto);
      grid.appendChild(etiqueta);

      return new Promise<void>((resolver) => {
        img.addEventListener('load', () => resolver(), { once: true });
        img.addEventListener('error', () => resolver(), { once: true });
        img.src = item.url;
      });
    });

    docFinal.body.appendChild(grid);
    await Promise.all(cargas);
    w.focus();
    w.print();
    // El navegador ya cargó las imágenes: se liberan las URLs de objeto.
    items.forEach((item) => URL.revokeObjectURL(item.url));
  } catch (e) {
    w.close();
    throw e;
  }
}
