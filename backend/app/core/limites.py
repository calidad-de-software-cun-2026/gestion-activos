# Limitador de peticiones en memoria.
# Capa: core; usado por main. Es una defensa básica contra bucles del cliente.
# En un despliegue con varias instancias cada proceso lleva su propio conteo.

import threading
import time
from collections import OrderedDict


class LimitadorPeticiones:
    """Cuenta peticiones por clave dentro de una ventana de tiempo."""

    def __init__(self, maximo: int, ventana_segundos: float, max_entradas: int = 1000):
        self.maximo = maximo
        self.ventana = ventana_segundos
        self.max_entradas = max_entradas
        self._conteos: OrderedDict[str, list[float]] = OrderedDict()
        self._candado = threading.Lock()

    def permitir(self, clave: str) -> bool:
        """Devuelve True si la petición entra en el límite. Hilo seguro."""

        ahora = time.monotonic()
        with self._candado:
            marcas = self._conteos.get(clave)
            if marcas is None:
                marcas = []
                self._conteos[clave] = marcas
            else:
                self._conteos.move_to_end(clave)

            limite = ahora - self.ventana
            while marcas and marcas[0] < limite:
                marcas.pop(0)

            if len(marcas) >= self.maximo:
                return False

            marcas.append(ahora)
            self._podar()
            return True

    def _podar(self) -> None:
        """Descarta las claves más antiguas cuando el diccionario crece demasiado."""

        while len(self._conteos) > self.max_entradas:
            self._conteos.popitem(last=False)
