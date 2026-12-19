# Registro publico de canales de apoyo (fuente unica). Lo lee tools/generar-apoyo.ps1.
# Encender o apagar un canal (no edites a mano la linea Id/Estado/Verificado):
#   pwsh tools/generar-apoyo.ps1 -Canal <id> -Estado inactivo|en-verificacion|activo [-Verificado AAAA-MM-DD]
# Estados: inactivo (no aparece) | en-verificacion (README con aviso; NO entra a FUNDING.yml) | activo (README y FUNDING.yml).
# 'activo' exige Verificado (fecha de la prueba real, la anota el dueno) o una Excepcion escrita aqui.
# Costos, matriz de costo neto y pruebas viven en el registro privado (_privado/apoyo/canales.yml), no aqui.
@{
    Version = 1
    AvisoVerificacion = @{
        Es = 'En verificación: aún no se ha comprobado su ciclo completo (pago y retiro). Úsalo solo si aceptas que puede fallar o tardar.'
        En = 'Under verification: its full cycle (payment and payout) has not been tested yet. Use it only if you accept that it may fail or be delayed.'
    }
    Canales = @(
        @{
            Id = 'kofi-paypal'; Estado = 'activo'; Verificado = ''
            Excepcion = 'Decision del dueno 2026-12-19: activo sin prueba propia (los pagos de prueba desde Colombia fallaron; un pagador del exterior aun no se ha probado). Se verifica con el primer aporte externo recibido en PayPal; el retiro sigue pendiente. Revisar si se reporta un fallo o el 2027-01-18'
            Nombre = 'Ko-fi'
            Url = 'https://ko-fi.com/miguelepst'
            Es = 'Aportes desde el exterior (tarjeta o PayPal); desde Colombia, usa Bre-B.'
            En = 'Contributions from outside Colombia (card or PayPal); from Colombia, use Bre-B.'
            Funding = @{ ko_fi = 'miguelepst' }
        }
        @{
            Id = 'brebe-nu'; Estado = 'activo'; Verificado = '2026-12-18'
            Nombre = 'Bre-B (Colombia, COP)'
            Llave = '@MGV297'   # Llave Nu (@ + NuPlaca generada por Nu): no lleva datos personales
            Es = 'Aportes en pesos desde Colombia con la Llave indicada.'
            En = 'Contributions in COP from Colombia using the key shown.'
            Funding = @{ custom = 'https://github.com/Miguelepst/scrcpy-lanzador#apoyo--support' }   # el boton Sponsor lleva a la seccion de apoyo del README (la Llave no es una URL)
        }
    )
}
