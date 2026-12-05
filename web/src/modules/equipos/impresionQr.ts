// Impresión de etiquetas QR en una ventana nueva. Capa: módulo equipos (RF-04).

/** Imprime una sola etiqueta de 5 x 5 cm. Usada por DialogoQrEquipo. */
export function imprimirQr(url: string, codigo: string) {
  const w = window.open('', '_blank');
  if (!w) return false;
  w.document.write(
    `<!doctype html><html><head><title>${codigo}</title><style>@page{size:5cm 5cm;margin:0}body{margin:0;display:flex;align-items:center;justify-content:center;height:100vh}img{width:4.6cm;height:4.6cm;object-fit:contain}</style></head><body><img src="${url}" onload="window.print();window.close()" /></body></html>`,
  );
  w.document.close();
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
  const w = window.open('', '_blank');
  if (!w) throw new Error('Permite las ventanas emergentes para imprimir');
  w.document.write('<p style="font-family:sans-serif">Generando etiquetas…</p>');
  try {
    const items = await Promise.all(
      equipos.map(async (e) => ({
        codigo: e.codigo,
        url: URL.createObjectURL(await descargarQr(e.id)),
      })),
    );
    const imgs = items
      .map((i) => `<div class="et"><img src="${i.url}"/><div>${i.codigo}</div></div>`)
      .join('');
    w.document.open();
    w.document.write(
      `<!doctype html><html><head><title>QRs</title><style>@page{size:A4;margin:1cm}body{font-family:sans-serif}.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}.et{border:1px solid #ddd;padding:8px;text-align:center}img{width:4.5cm;height:4.5cm;object-fit:contain}div{font-size:12px;margin-top:4px}</style></head><body><div class="grid">${imgs}</div><script>window.onload=()=>{window.print();}</script></body></html>`,
    );
    w.document.close();
  } catch (e) {
    w.close();
    throw e;
  }
}
