# Registro publico de canales de apoyo (fuente unica). Lo lee tools/generar-apoyo.ps1.
# Encender o apagar un canal (no edites a mano la linea Id/Estado/Verificado):
#   pwsh tools/generar-apoyo.ps1 -Canal <id> -Estado inactivo|en-verificacion|activo [-Verificado AAAA-MM-DD]
# Tambien genera APOYO.md (la pagina a la que lleva el boton Sponsor). Estados: inactivo (no aparece) | en-verificacion (README con aviso; NO entra a FUNDING.yml) | activo (README y FUNDING.yml).
# 'activo' exige Verificado (fecha de la prueba real, la anota el dueno) o una Excepcion escrita aqui.
# Costos, matriz de costo neto y pruebas viven en el registro privado (_privado/apoyo/canales.yml), no aqui.
@{
    Version = 1
    AvisoVerificacion = @{
        Es = 'En verificación: aún no se ha comprobado su ciclo completo (pago y retiro). Úsalo solo si aceptas que puede fallar o tardar.'
        En = 'Under verification: its full cycle (payment and payout) has not been tested yet. Use it only if you accept that it may fail or be delayed.'
    }
    Pagina = @{
        Es = 'Este proyecto es gratuito y de código abierto (MIT). Apoyarlo es totalmente opcional: no desbloquea nada ni cambia el soporte.'
        En = 'This project is free and open source (MIT). Supporting it is entirely optional: it unlocks nothing and does not change support.'
        Mas = 'More details / Más detalle'
        Volver = 'Back to README / Volver al README'
    }
    Canales = @(
        @{
            Id = 'github-sponsors'; Estado = 'activo'; Verificado = ''
            Excepcion = 'Decision del dueno 2026-12-23: activo sin haber recibido aportes. La prueba real es el primer aporte externo. Revisar si se reporta un fallo o el 2027-03-23'
            Nombre = 'GitHub Sponsors'
            Url = 'https://github.com/sponsors/migopin'
            Es = 'Patrocinio con tu cuenta de GitHub.'
            En = 'Sponsorship with your GitHub account.'
            Funding = @{ github = 'migopin' }
        }
        @{
            Id = 'kofi-paypal'; Estado = 'activo'; Verificado = ''
            Excepcion = 'Decision del dueno 2026-12-19: activo sin prueba propia (los pagos de prueba desde Colombia fallaron; un pagador del exterior aun no se ha probado). Se verifica con el primer aporte externo recibido en PayPal; el retiro sigue pendiente. Revisar si se reporta un fallo o el 2027-01-18'
            Nombre = 'Ko-fi'
            Url = 'https://ko-fi.com/migopin'
            Es = 'Aportes desde el exterior (tarjeta o PayPal); desde Colombia, usa Bre-B.'
            En = 'Contributions from outside Colombia (card or PayPal); from Colombia, use Bre-B.'
            Funding = @{ ko_fi = 'migopin' }
        }
        @{
            Id = 'brebe-nu'; Estado = 'activo'; Verificado = '2026-12-18'
            Nombre = 'Bre-B (Colombia, COP)'
            Llave = '@MGV297'   # Llave Nu (@ + NuPlaca generada por Nu): no lleva datos personales
            Es = 'Aportes en pesos desde Colombia con la Llave indicada.'
            En = 'Contributions in COP from Colombia using the key shown.'
            Funding = @{ custom = 'https://github.com/migopin/scrcpy-lanzador/blob/main/APOYO.md' }   # el boton Sponsor lleva a APOYO.md (la Llave no es una URL; una pagina nueva se nota al hacer clic)
        }
    )
}
