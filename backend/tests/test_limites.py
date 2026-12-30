# Pruebas del limitador de peticiones.
# Capa: tests; valida el rate limiting en memoria de main.

from app.core.limites import LimitadorPeticiones


def test_permite_hasta_el_maximo_y_luego_bloquea():
    """El limitador deja pasar N peticiones y bloquea la siguiente."""

    limitador = LimitadorPeticiones(maximo=3, ventana_segundos=60)

    assert [limitador.permitir("ip-1") for _ in range(3)] == [True, True, True]
    assert limitador.permitir("ip-1") is False


def test_cada_ip_lleva_su_propio_conteo():
    """Una IP no consume el cupo de otra."""

    limitador = LimitadorPeticiones(maximo=1, ventana_segundos=60)

    assert limitador.permitir("ip-1") is True
    assert limitador.permitir("ip-2") is True
    assert limitador.permitir("ip-1") is False


def test_descarta_las_claves_mas_antiguas_al_crecer():
    """El diccionario no crece sin límite."""

    limitador = LimitadorPeticiones(maximo=10, ventana_segundos=60, max_entradas=2)

    assert limitador.permitir("ip-1") is True
    assert limitador.permitir("ip-2") is True
    assert limitador.permitir("ip-3") is True
    assert len(limitador._conteos) == 2
