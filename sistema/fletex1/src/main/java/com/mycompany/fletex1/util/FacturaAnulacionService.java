package com.mycompany.fletex1.util;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Reglas de negocio para anular o corregir facturas sin borrar el historial.
 */
public final class FacturaAnulacionService {

    private static final BigDecimal CIEN = new BigDecimal("100");
    private static final BigDecimal PORCENTAJE_COMISION = new BigDecimal("30.00");
    private static final Pattern NUMERO = Pattern.compile("[-+]?\\d+(?:\\.\\d+)?");

    private FacturaAnulacionService() {
    }

    public static final class DetallePropuesto {
        public final int idTipoCarga;
        public final int cantidad;
        public final String descripcion;
        public BigDecimal precioServicio;
        public String nombreTipoCarga;

        public DetallePropuesto(int idTipoCarga, int cantidad, String descripcion) {
            this.idTipoCarga = idTipoCarga;
            this.cantidad = cantidad;
            this.descripcion = descripcion == null ? "" : descripcion.trim();
        }
    }

    public static final class Resultado {
        public final String mensaje;
        public final String estadoSolicitud;
        public final Integer idFacturaNueva;

        public Resultado(String mensaje, String estadoSolicitud, Integer idFacturaNueva) {
            this.mensaje = mensaje;
            this.estadoSolicitud = estadoSolicitud;
            this.idFacturaNueva = idFacturaNueva;
        }
    }

    private static final class FacturaBase {
        int idFactura;
        int idPedido;
        int idCliente;
        int idPago;
        BigDecimal total;
        String estado;
    }

    // Crea una solicitud y conserva la factura original sin modificaciones hasta la revisión administrativa.
    public static int crearSolicitud(Connection cn, int idFactura, int idCliente, String tipoSolicitud,
            String motivo, List<DetallePropuesto> detalles) throws Exception {

        if (!"SERVICIO_NO_REALIZADO".equals(tipoSolicitud) && !"CORRECCION_DETALLE".equals(tipoSolicitud)) {
            throw new Exception("Tipo de solicitud no válido.");
        }
        if (motivo == null || motivo.trim().length() < 10) {
            throw new Exception("Explica el motivo de la solicitud con al menos 10 caracteres.");
        }

        FacturaBase factura = cargarFacturaBase(cn, idFactura, true);
        if (factura.idCliente != idCliente) {
            throw new Exception("La factura no pertenece al cliente autenticado.");
        }
        if (!"EMITIDA".equals(factura.estado)) {
            throw new Exception("Solo se puede solicitar la anulación de una factura EMITIDA.");
        }

        int idChoferRevisor = 0;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT p.id_estado_pedido,pg.estado,p.id_chofer FROM pedidos p JOIN pagos pg ON pg.id_pago=? "
                + "WHERE p.id_pedido=? AND p.id_cliente=?")) {
            ps.setInt(1, factura.idPago);
            ps.setInt(2, factura.idPedido);
            ps.setInt(3, idCliente);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No se encontró el pago asociado a la factura.");
                }
                if (rs.getInt(1) != 6 || !"CONFIRMADO".equals(rs.getString(2))) {
                    throw new Exception("La solicitud está disponible únicamente para pedidos pagados y confirmados.");
                }
                idChoferRevisor = rs.getInt(3);
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT 1 FROM solicitudes_anulacion_factura WHERE id_factura=? "
                + "AND estado IN ('REVISION_CHOFER','PENDIENTE','ESPERANDO_PAGO') LIMIT 1")) {
            ps.setInt(1, idFactura);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    throw new Exception("Esta factura ya tiene una solicitud activa.");
                }
            }
        }

        BigDecimal nuevoTotal = BigDecimal.ZERO;
        List<DetallePropuesto> detallesCalculados = new ArrayList<DetallePropuesto>();
        if ("CORRECCION_DETALLE".equals(tipoSolicitud)) {
            detallesCalculados = validarYCalcularDetalles(cn, factura.idPedido, detalles);
            for (DetallePropuesto d : detallesCalculados) {
                nuevoTotal = nuevoTotal.add(d.precioServicio);
            }
            if (nuevoTotal.compareTo(BigDecimal.ZERO) <= 0) {
                throw new Exception("El detalle corregido debe tener un importe válido.");
            }
        }

        BigDecimal diferencia = nuevoTotal.subtract(factura.total);
        int idSolicitud;
        try (PreparedStatement ps = cn.prepareStatement(
                "INSERT INTO solicitudes_anulacion_factura "
                + "(id_factura,id_cliente,tipo_solicitud,motivo,estado,monto_factura_original,monto_nuevo_propuesto,diferencia,id_chofer_revisor,revision_chofer) "
                + "VALUES (?,?,?,?,?,?,?,?,?,?) RETURNING id_solicitud")) {
            ps.setInt(1, idFactura);
            ps.setInt(2, idCliente);
            ps.setString(3, tipoSolicitud);
            ps.setString(4, limitar(motivo.trim(), 2000));
            ps.setString(5, idChoferRevisor > 0 ? "REVISION_CHOFER" : "PENDIENTE");
            ps.setBigDecimal(6, factura.total);
            ps.setBigDecimal(7, nuevoTotal);
            ps.setBigDecimal(8, diferencia);
            if(idChoferRevisor > 0)ps.setInt(9, idChoferRevisor);else ps.setNull(9, java.sql.Types.INTEGER);
            ps.setString(10, idChoferRevisor > 0 ? "PENDIENTE" : "NO_REQUERIDA");
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No se pudo registrar la solicitud.");
                }
                idSolicitud = rs.getInt(1);
            }
        }

        if ("CORRECCION_DETALLE".equals(tipoSolicitud)) {
            try (PreparedStatement ps = cn.prepareStatement(
                    "INSERT INTO solicitud_anulacion_detalle "
                    + "(id_solicitud,id_tipo_carga,cantidad,descripcion,precio_servicio) VALUES (?,?,?,?,?)")) {
                for (DetallePropuesto d : detallesCalculados) {
                    ps.setInt(1, idSolicitud);
                    ps.setInt(2, d.idTipoCarga);
                    ps.setInt(3, d.cantidad);
                    ps.setString(4, limitar(d.descripcion, 1000));
                    ps.setBigDecimal(5, d.precioServicio);
                    ps.addBatch();
                }
                ps.executeBatch();
            }
        }
        return idSolicitud;
    }

    // Resuelve la solicitud. Si el nuevo total aumenta, se espera el pago de la diferencia antes de anular.
    public static Resultado resolverSolicitud(Connection cn, int idSolicitud, int idAdmin,
            boolean aprobar, String observacion) throws Exception {

        String tipo;
        String estado;
        BigDecimal original;
        BigDecimal nuevo;
        int idFactura;
        int idChoferRevisor;
        String revisionChofer;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT tipo_solicitud,estado,monto_factura_original,monto_nuevo_propuesto,id_factura,id_chofer_revisor,revision_chofer "
                + "FROM solicitudes_anulacion_factura WHERE id_solicitud=? FOR UPDATE")) {
            ps.setInt(1, idSolicitud);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("La solicitud no existe.");
                }
                tipo = rs.getString("tipo_solicitud");
                estado = rs.getString("estado");
                original = nvl(rs.getBigDecimal("monto_factura_original"));
                nuevo = nvl(rs.getBigDecimal("monto_nuevo_propuesto"));
                idFactura = rs.getInt("id_factura");
                idChoferRevisor = rs.getInt("id_chofer_revisor");
                revisionChofer = rs.getString("revision_chofer");
            }
        }
        if (!"PENDIENTE".equals(estado)) {
            throw new Exception("La solicitud todavía está en revisión del chofer o ya fue procesada.");
        }
        if(idChoferRevisor > 0 && !"CONFORME".equals(revisionChofer) && !"OBJECION".equals(revisionChofer))
            throw new Exception("El chofer asignado debe registrar su revisión antes de la decisión administrativa.");
        if((!aprobar || "OBJECION".equals(revisionChofer)) && (observacion==null || observacion.trim().length()<10))
            throw new Exception("Explica la decisión administrativa con al menos 10 caracteres.");

        if (!aprobar) {
            try (PreparedStatement ps = cn.prepareStatement(
                    "UPDATE solicitudes_anulacion_factura SET estado='RECHAZADA',fecha_resolucion=CURRENT_TIMESTAMP,"
                    + "id_admin_resuelve=?,observacion_admin=? WHERE id_solicitud=?")) {
                ps.setInt(1, idAdmin);
                ps.setString(2, limitar(observacion, 2000));
                ps.setInt(3, idSolicitud);
                ps.executeUpdate();
            }
            return new Resultado("Solicitud rechazada. La factura original continúa vigente.", "RECHAZADA", null);
        }

        FacturaBase factura = cargarFacturaBase(cn, idFactura, true);
        if (!"EMITIDA".equals(factura.estado)) {
            throw new Exception("La factura original ya no está EMITIDA.");
        }

        if ("SERVICIO_NO_REALIZADO".equals(tipo)) {
            finalizarSinServicio(cn, idSolicitud, idAdmin, observacion, factura);
            return new Resultado("Factura anulada. Se generó un reembolso pendiente por el total abonado.", "APROBADA", null);
        }

        BigDecimal diferencia = nuevo.subtract(original);
        if (diferencia.compareTo(BigDecimal.ZERO) > 0) {
            validarCompatibilidadVehiculo(cn, factura.idPedido, cargarDetallesSolicitud(cn, idSolicitud));
            try (PreparedStatement ps = cn.prepareStatement(
                    "INSERT INTO cobros_adicionales_factura (id_solicitud,id_cliente,monto,estado) "
                    + "SELECT id_solicitud,id_cliente,?,'PENDIENTE' FROM solicitudes_anulacion_factura WHERE id_solicitud=? "
                    + "ON CONFLICT (id_solicitud) DO NOTHING")) {
                ps.setBigDecimal(1, diferencia);
                ps.setInt(2, idSolicitud);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = cn.prepareStatement(
                    "UPDATE solicitudes_anulacion_factura SET estado='ESPERANDO_PAGO',id_admin_resuelve=?,observacion_admin=? "
                    + "WHERE id_solicitud=?")) {
                ps.setInt(1, idAdmin);
                ps.setString(2, limitar(observacion, 2000));
                ps.setInt(3, idSolicitud);
                ps.executeUpdate();
            }
            return new Resultado("Corrección aprobada. El cliente debe abonar la diferencia antes de emitir la nueva factura.", "ESPERANDO_PAGO", null);
        }

        int idNueva = finalizarCorreccion(cn, idSolicitud, idAdmin, observacion, factura);
        if (diferencia.compareTo(BigDecimal.ZERO) < 0) {
            return new Resultado("Factura corregida y sustituida. Se generó un reembolso pendiente por la diferencia.", "APROBADA", idNueva);
        }
        return new Resultado("Factura corregida. La factura anterior quedó anulada y se emitió una nueva.", "APROBADA", idNueva);
    }

    // Registra la transferencia adicional informada por el cliente.
    public static void informarCobroAdicional(Connection cn, int idSolicitud, int idCliente, String referencia) throws Exception {
        if (referencia == null || referencia.trim().length() < 3) {
            throw new Exception("Ingresa la referencia de la transferencia adicional.");
        }
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT s.estado,c.estado FROM solicitudes_anulacion_factura s "
                + "JOIN cobros_adicionales_factura c ON c.id_solicitud=s.id_solicitud "
                + "WHERE s.id_solicitud=? AND s.id_cliente=? FOR UPDATE OF c")) {
            ps.setInt(1, idSolicitud);
            ps.setInt(2, idCliente);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No existe un cobro adicional para esta solicitud.");
                }
                if (!"ESPERANDO_PAGO".equals(rs.getString(1))) {
                    throw new Exception("La solicitud ya no está esperando un pago adicional.");
                }
                String estadoCobro = rs.getString(2);
                if (!("PENDIENTE".equals(estadoCobro) || "RECHAZADO".equals(estadoCobro))) {
                    throw new Exception("La transferencia adicional ya fue informada.");
                }
            }
        }
        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE cobros_adicionales_factura SET estado='EN_VERIFICACION',referencia_transferencia=?,"
                + "fecha_informado=CURRENT_TIMESTAMP,fecha_confirmacion=NULL,id_admin_confirma=NULL WHERE id_solicitud=?")) {
            ps.setString(1, limitar(referencia.trim(), 120));
            ps.setInt(2, idSolicitud);
            ps.executeUpdate();
        }
    }

    // Confirma o rechaza el pago adicional. Al confirmar se emite la factura corregida en la misma transacción.
    public static Resultado resolverCobroAdicional(Connection cn, int idCobro, int idAdmin, boolean confirmar) throws Exception {
        int idSolicitud;
        String estadoCobro;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT id_solicitud,estado FROM cobros_adicionales_factura WHERE id_cobro=? FOR UPDATE")) {
            ps.setInt(1, idCobro);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("El cobro adicional no existe.");
                }
                idSolicitud = rs.getInt(1);
                estadoCobro = rs.getString(2);
            }
        }
        if (!"EN_VERIFICACION".equals(estadoCobro)) {
            throw new Exception("El cobro adicional ya no se encuentra en verificación.");
        }

        if (!confirmar) {
            try (PreparedStatement ps = cn.prepareStatement(
                    "UPDATE cobros_adicionales_factura SET estado='RECHAZADO',fecha_confirmacion=NULL,id_admin_confirma=? WHERE id_cobro=?")) {
                ps.setInt(1, idAdmin);
                ps.setInt(2, idCobro);
                ps.executeUpdate();
            }
            return new Resultado("Transferencia adicional rechazada. El cliente podrá informar otra referencia.", "ESPERANDO_PAGO", null);
        }

        int idFactura;
        String estadoSolicitud;
        String observacion;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT id_factura,estado,observacion_admin FROM solicitudes_anulacion_factura WHERE id_solicitud=? FOR UPDATE")) {
            ps.setInt(1, idSolicitud);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No se encontró la solicitud asociada.");
                }
                idFactura = rs.getInt(1);
                estadoSolicitud = rs.getString(2);
                observacion = rs.getString(3);
            }
        }
        if (!"ESPERANDO_PAGO".equals(estadoSolicitud)) {
            throw new Exception("La solicitud ya no espera el pago adicional.");
        }

        FacturaBase factura = cargarFacturaBase(cn, idFactura, true);
        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE cobros_adicionales_factura SET estado='CONFIRMADO',fecha_confirmacion=CURRENT_TIMESTAMP,id_admin_confirma=? WHERE id_cobro=?")) {
            ps.setInt(1, idAdmin);
            ps.setInt(2, idCobro);
            ps.executeUpdate();
        }
        int idNueva = finalizarCorreccion(cn, idSolicitud, idAdmin, observacion, factura);
        return new Resultado("Pago adicional confirmado. La factura anterior fue anulada y se emitió la factura corregida.", "APROBADA", idNueva);
    }

    // Guarda la cuenta indicada por el cliente para recibir una devolución pendiente.
    public static void registrarDatosReembolso(Connection cn, int idReembolso, int idCliente,
            String banco, String numeroCuenta, String titular) throws Exception {
        banco = limitar(banco, 100);
        numeroCuenta = limitar(numeroCuenta, 100);
        titular = limitar(titular, 150);
        if (banco == null || banco.length() < 2 || numeroCuenta == null || numeroCuenta.length() < 3
                || titular == null || titular.length() < 3) {
            throw new Exception("Completa correctamente el banco, número de cuenta y titular para el reembolso.");
        }
        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE reembolsos SET banco_destino=?,numero_cuenta_destino=?,titular_destino=?,fecha_datos_bancarios=CURRENT_TIMESTAMP "
                + "WHERE id_reembolso=? AND id_cliente=? AND estado='PENDIENTE'")) {
            ps.setString(1, banco);
            ps.setString(2, numeroCuenta);
            ps.setString(3, titular);
            ps.setInt(4, idReembolso);
            ps.setInt(5, idCliente);
            if (ps.executeUpdate() != 1) {
                throw new Exception("El reembolso ya fue procesado o no pertenece al cliente autenticado.");
            }
        }
    }

    // Registra la devolución bancaria realizada por el administrador.
    public static void marcarReembolsoRealizado(Connection cn, int idReembolso, int idAdmin, String referencia) throws Exception {
        if (referencia == null || referencia.trim().length() < 3) {
            throw new Exception("Ingresa la referencia de la devolución.");
        }
        try (PreparedStatement validar = cn.prepareStatement(
                "SELECT banco_destino,numero_cuenta_destino,titular_destino FROM reembolsos WHERE id_reembolso=? AND estado='PENDIENTE' FOR UPDATE")) {
            validar.setInt(1, idReembolso);
            try (ResultSet rs = validar.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("El reembolso ya fue procesado o no existe.");
                }
                if (vacio(rs.getString(1)) || vacio(rs.getString(2)) || vacio(rs.getString(3))) {
                    throw new Exception("El cliente todavía no informó una cuenta bancaria para recibir el reembolso.");
                }
            }
        }
        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE reembolsos SET estado='REALIZADO',referencia_transferencia=?,fecha_realizado=CURRENT_TIMESTAMP,id_admin_realiza=? "
                + "WHERE id_reembolso=? AND estado='PENDIENTE'")) {
            ps.setString(1, limitar(referencia.trim(), 120));
            ps.setInt(2, idAdmin);
            ps.setInt(3, idReembolso);
            if (ps.executeUpdate() != 1) {
                throw new Exception("El reembolso ya fue procesado o no existe.");
            }
        }
    }

    // Registra el ajuste económico pendiente con el chofer cuando su liquidación ya había sido pagada.
    public static void marcarAjusteChoferRealizado(Connection cn, int idAjuste, int idAdmin, String referencia) throws Exception {
        if (referencia == null || referencia.trim().length() < 3) {
            throw new Exception("Ingresa la referencia del ajuste con el chofer.");
        }
        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE ajustes_liquidacion_chofer SET estado='REALIZADO',referencia_transferencia=?,fecha_realizado=CURRENT_TIMESTAMP,id_admin_realiza=? "
                + "WHERE id_ajuste=? AND estado='PENDIENTE' AND tipo='PAGO_ADICIONAL'")) {
            ps.setString(1, limitar(referencia.trim(), 120));
            ps.setInt(2, idAdmin);
            ps.setInt(3, idAjuste);
            if (ps.executeUpdate() != 1) {
                throw new Exception("El ajuste ya fue procesado o no existe.");
            }
        }
    }

    private static FacturaBase cargarFacturaBase(Connection cn, int idFactura, boolean bloquear) throws Exception {
        String sql = "SELECT id_factura,id_pedido,id_cliente,id_pago,total,estado FROM facturas WHERE id_factura=?"
                + (bloquear ? " FOR UPDATE" : "");
        try (PreparedStatement ps = cn.prepareStatement(sql)) {
            ps.setInt(1, idFactura);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("La factura no existe.");
                }
                FacturaBase f = new FacturaBase();
                f.idFactura = rs.getInt("id_factura");
                f.idPedido = rs.getInt("id_pedido");
                f.idCliente = rs.getInt("id_cliente");
                f.idPago = rs.getInt("id_pago");
                f.total = nvl(rs.getBigDecimal("total"));
                f.estado = rs.getString("estado");
                return f;
            }
        }
    }

    // Se consulta el vehiculo concreto del envio, que es el mismo para todas las correcciones.
    public static Map<Integer, String> cargarTiposCargaCompatibles(Connection cn, int idPedido) throws SQLException {
        Map<Integer, String> tipos = new LinkedHashMap<Integer, String>();
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT tc.id_tipo_carga,tc.nombre_carga FROM pedidos p "
                + "JOIN vehiculo_tipos_carga vtc ON vtc.id_vehiculo=p.id_vehiculo "
                + "JOIN tipos_carga tc ON tc.id_tipo_carga=vtc.id_tipo_carga "
                + "WHERE p.id_pedido=? ORDER BY tc.nombre_carga")) {
            ps.setInt(1, idPedido);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    tipos.put(rs.getInt(1), rs.getString(2));
                }
            }
        }
        return tipos;
    }

    private static void validarCompatibilidadVehiculo(Connection cn, int idPedido,
            List<DetallePropuesto> detalles) throws Exception {
        Map<Integer, String> permitidos = cargarTiposCargaCompatibles(cn, idPedido);
        if (permitidos.isEmpty()) {
            throw new Exception("El envío no tiene un vehículo con tipos de carga habilitados. Contacta al administrador para revisar el vehículo asignado.");
        }
        for (DetallePropuesto d : detalles) {
            if (d == null || !permitidos.containsKey(d.idTipoCarga)) {
                throw new Exception("El detalle corregido contiene un tipo de carga que no puede transportar el vehículo asignado al envío.");
            }
        }
    }

    private static List<DetallePropuesto> validarYCalcularDetalles(Connection cn, int idPedido,
            List<DetallePropuesto> detalles) throws Exception {
        if (detalles == null || detalles.isEmpty()) {
            throw new Exception("Agrega al menos un tipo de carga al detalle corregido.");
        }

        Map<Integer, DetallePropuesto> unicos = new LinkedHashMap<Integer, DetallePropuesto>();
        for (DetallePropuesto d : detalles) {
            if (d == null || d.idTipoCarga <= 0) {
                throw new Exception("Existe un tipo de carga no válido.");
            }
            if (d.cantidad <= 0) {
                throw new Exception("La cantidad de cada detalle debe ser mayor a cero.");
            }
            if (d.descripcion.isEmpty() || d.descripcion.length() > 1000) {
                throw new Exception("Cada detalle debe incluir una descripción de entre 1 y 1000 caracteres.");
            }
            if (unicos.containsKey(d.idTipoCarga)) {
                throw new Exception("No repitas el mismo tipo de carga en la corrección.");
            }
            unicos.put(d.idTipoCarga, d);
        }
        validarCompatibilidadVehiculo(cn, idPedido, detalles);

        Map<Integer, BigDecimal> historicos = new LinkedHashMap<Integer, BigDecimal>();
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT id_tipo_carga,COALESCE(precio_servicio,0) FROM pedidos_detalle_carga WHERE id_pedido=?")) {
            ps.setInt(1, idPedido);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    historicos.put(rs.getInt(1), nvl(rs.getBigDecimal(2)));
                }
            }
        }

        double distanciaKm = derivarDistanciaKm(cn, idPedido);
        List<DetallePropuesto> salida = new ArrayList<DetallePropuesto>();
        for (DetallePropuesto d : unicos.values()) {
            BigDecimal base;
            BigDecimal porKm;
            String nombre;
            try (PreparedStatement ps = cn.prepareStatement(
                    "SELECT nombre_carga,COALESCE(tarifa_base,0),COALESCE(tarifa_por_km,0) FROM tipos_carga WHERE id_tipo_carga=?")) {
                ps.setInt(1, d.idTipoCarga);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        throw new Exception("Uno de los tipos de carga ya no existe.");
                    }
                    nombre = rs.getString(1);
                    base = nvl(rs.getBigDecimal(2));
                    porKm = nvl(rs.getBigDecimal(3));
                }
            }
            if (base.compareTo(BigDecimal.ZERO) == 0) {
                base = new BigDecimal("30000");
            }
            if (porKm.compareTo(BigDecimal.ZERO) == 0) {
                porKm = new BigDecimal("5000");
            }

            BigDecimal precioHistorico = historicos.get(d.idTipoCarga);
            if (precioHistorico != null && precioHistorico.compareTo(BigDecimal.ZERO) > 0) {
                d.precioServicio = precioHistorico.setScale(0, RoundingMode.HALF_UP);
            } else {
                BigDecimal bruto = base.add(porKm.multiply(BigDecimal.valueOf(distanciaKm)));
                d.precioServicio = redondearCien(bruto);
            }
            d.nombreTipoCarga = nombre;
            salida.add(d);
        }
        return salida;
    }

    private static double derivarDistanciaKm(Connection cn, int idPedido) throws SQLException {
        double suma = 0.0;
        int cantidad = 0;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT COALESCE(pdc.precio_servicio,0),COALESCE(tc.tarifa_base,0),COALESCE(tc.tarifa_por_km,0) "
                + "FROM pedidos_detalle_carga pdc JOIN tipos_carga tc ON tc.id_tipo_carga=pdc.id_tipo_carga "
                + "WHERE pdc.id_pedido=?")) {
            ps.setInt(1, idPedido);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    double precio = rs.getDouble(1);
                    double base = rs.getDouble(2);
                    double km = rs.getDouble(3);
                    if (km > 0 && precio >= base) {
                        double d = (precio - base) / km;
                        if (d >= 0 && d < 2000) {
                            suma += d;
                            cantidad++;
                        }
                    }
                }
            }
        }
        if (cantidad > 0) {
            return suma / cantidad;
        }

        String origen = null;
        String destino = null;
        try (PreparedStatement ps = cn.prepareStatement("SELECT origen_gps,destino_gps FROM pedidos WHERE id_pedido=?")) {
            ps.setInt(1, idPedido);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    origen = rs.getString(1);
                    destino = rs.getString(2);
                }
            }
        }
        double[] a = coordenadas(origen);
        double[] b = coordenadas(destino);
        if (a != null && b != null) {
            return haversine(a[0], a[1], b[0], b[1]);
        }
        return 0.0;
    }

    private static int finalizarCorreccion(Connection cn, int idSolicitud, int idAdmin,
            String observacion, FacturaBase original) throws Exception {
        if (!"EMITIDA".equals(original.estado)) {
            throw new Exception("La factura original ya no está disponible para sustituir.");
        }

        BigDecimal nuevoTotal;
        String motivo;
        int idCliente;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT monto_nuevo_propuesto,motivo,id_cliente FROM solicitudes_anulacion_factura WHERE id_solicitud=? FOR UPDATE")) {
            ps.setInt(1, idSolicitud);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No se encontró la solicitud.");
                }
                nuevoTotal = nvl(rs.getBigDecimal(1));
                motivo = rs.getString(2);
                idCliente = rs.getInt(3);
            }
        }
        if (nuevoTotal.compareTo(BigDecimal.ZERO) <= 0) {
            throw new Exception("El nuevo total de la factura no es válido.");
        }

        List<DetallePropuesto> detalles = cargarDetallesSolicitud(cn, idSolicitud);
        if (detalles.isEmpty()) {
            throw new Exception("La solicitud no posee detalle corregido.");
        }
        validarCompatibilidadVehiculo(cn, original.idPedido, detalles);

        // Se reemplaza el detalle operativo únicamente después de la aprobación final.
        try (PreparedStatement ps = cn.prepareStatement("DELETE FROM pedidos_detalle_carga WHERE id_pedido=?")) {
            ps.setInt(1, original.idPedido);
            ps.executeUpdate();
        }
        try (PreparedStatement ps = cn.prepareStatement(
                "INSERT INTO pedidos_detalle_carga (id_pedido,id_tipo_carga,cantidad,descripciones,precio_servicio) VALUES (?,?,?,?,?)")) {
            for (DetallePropuesto d : detalles) {
                ps.setInt(1, original.idPedido);
                ps.setInt(2, d.idTipoCarga);
                ps.setInt(3, d.cantidad);
                ps.setString(4, limitar(d.descripcion, 1000));
                ps.setBigDecimal(5, d.precioServicio);
                ps.addBatch();
            }
            ps.executeBatch();
        }
        try (PreparedStatement ps = cn.prepareStatement("UPDATE pedidos SET precio_estimado=? WHERE id_pedido=?")) {
            ps.setBigDecimal(1, nuevoTotal);
            ps.setInt(2, original.idPedido);
            ps.executeUpdate();
        }

        int idNuevaFactura = emitirFacturaSustituta(cn, original, detalles, nuevoTotal);

        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE facturas SET estado='ANULADA',fecha_anulacion=CURRENT_TIMESTAMP,motivo_anulacion=?,id_admin_anula=? "
                + "WHERE id_factura=? AND estado='EMITIDA'")) {
            ps.setString(1, limitar("Corrección aprobada. " + (motivo == null ? "" : motivo), 2000));
            ps.setInt(2, idAdmin);
            ps.setInt(3, original.idFactura);
            if (ps.executeUpdate() != 1) {
                throw new Exception("No se pudo anular la factura original.");
            }
        }

        BigDecimal diferencia = nuevoTotal.subtract(original.total);
        if (diferencia.compareTo(BigDecimal.ZERO) < 0) {
            crearReembolso(cn, idSolicitud, idCliente, original.idPago, diferencia.abs());
        }
        ajustarLiquidacion(cn, idSolicitud, original.idPago, nuevoTotal, false);

        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE solicitudes_anulacion_factura SET estado='APROBADA',fecha_resolucion=CURRENT_TIMESTAMP,"
                + "id_admin_resuelve=?,observacion_admin=?,id_factura_nueva=? WHERE id_solicitud=?")) {
            ps.setInt(1, idAdmin);
            ps.setString(2, limitar(observacion, 2000));
            ps.setInt(3, idNuevaFactura);
            ps.setInt(4, idSolicitud);
            ps.executeUpdate();
        }
        return idNuevaFactura;
    }

    private static void finalizarSinServicio(Connection cn, int idSolicitud, int idAdmin,
            String observacion, FacturaBase factura) throws Exception {
        String motivo;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT motivo FROM solicitudes_anulacion_factura WHERE id_solicitud=?")) {
            ps.setInt(1, idSolicitud);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No se encontró la solicitud.");
                }
                motivo = rs.getString(1);
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE facturas SET estado='ANULADA',fecha_anulacion=CURRENT_TIMESTAMP,motivo_anulacion=?,id_admin_anula=? "
                + "WHERE id_factura=? AND estado='EMITIDA'")) {
            ps.setString(1, limitar("Servicio no realizado. " + (motivo == null ? "" : motivo), 2000));
            ps.setInt(2, idAdmin);
            ps.setInt(3, factura.idFactura);
            if (ps.executeUpdate() != 1) {
                throw new Exception("No se pudo anular la factura.");
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE pedidos SET id_estado_pedido=7,cancelado_por=?,motivo_cancelacion=? WHERE id_pedido=?")) {
            ps.setInt(1, idAdmin);
            ps.setString(2, limitar("Anulación aprobada: servicio no realizado. " + (motivo == null ? "" : motivo), 1000));
            ps.setInt(3, factura.idPedido);
            ps.executeUpdate();
        }

        crearReembolso(cn, idSolicitud, factura.idCliente, factura.idPago, factura.total);
        ajustarLiquidacion(cn, idSolicitud, factura.idPago, BigDecimal.ZERO, true);

        try (PreparedStatement ps = cn.prepareStatement(
                "UPDATE solicitudes_anulacion_factura SET estado='APROBADA',fecha_resolucion=CURRENT_TIMESTAMP,"
                + "id_admin_resuelve=?,observacion_admin=? WHERE id_solicitud=?")) {
            ps.setInt(1, idAdmin);
            ps.setString(2, limitar(observacion, 2000));
            ps.setInt(3, idSolicitud);
            ps.executeUpdate();
        }
    }

    private static int emitirFacturaSustituta(Connection cn, FacturaBase original,
            List<DetallePropuesto> detalles, BigDecimal total) throws Exception {

        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT 1 FROM datos_fiscales_fletex WHERE activo=true ORDER BY id_datos_fiscales DESC LIMIT 1")) {
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No hay datos fiscales activos de FLETEX.");
                }
            }
        }

        int idTimbrado;
        String establecimiento;
        String punto;
        int inicial;
        int actual;
        Integer fin;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT id_timbrado,establecimiento,punto_expedicion,numero_inicial,numero_actual,numero_final "
                + "FROM timbrados WHERE activo=true AND CURRENT_DATE BETWEEN fecha_inicio AND fecha_fin "
                + "ORDER BY id_timbrado DESC LIMIT 1 FOR UPDATE")) {
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No existe un timbrado activo y vigente para emitir la factura corregida.");
                }
                idTimbrado = rs.getInt("id_timbrado");
                establecimiento = rs.getString("establecimiento");
                punto = rs.getString("punto_expedicion");
                inicial = rs.getInt("numero_inicial");
                actual = rs.getInt("numero_actual");
                fin = (Integer) rs.getObject("numero_final");
            }
        }

        int siguiente = Math.max(inicial, actual + 1);
        if (fin != null && siguiente > fin) {
            throw new Exception("El timbrado activo alcanzó su número final.");
        }
        String numeroFactura = establecimiento + "-" + punto + "-" + String.format("%07d", siguiente);
        BigDecimal cero = BigDecimal.ZERO;
        BigDecimal iva10 = total.divide(new BigDecimal("11"), 0, RoundingMode.HALF_UP);

        int idNueva;
        try (PreparedStatement ps = cn.prepareStatement(
                "INSERT INTO facturas (id_pedido,id_cliente,id_pago,id_timbrado,numero_factura,fecha_emision,condicion_venta,"
                + "subtotal_exenta,subtotal_iva_5,subtotal_iva_10,iva_5,iva_10,total_iva,total,estado,id_factura_origen) "
                + "VALUES (?,?,?,?,?,CURRENT_TIMESTAMP,'CONTADO',?,?,?,?,?,?,?,'EMITIDA',?) RETURNING id_factura")) {
            ps.setInt(1, original.idPedido);
            ps.setInt(2, original.idCliente);
            ps.setInt(3, original.idPago);
            ps.setInt(4, idTimbrado);
            ps.setString(5, numeroFactura);
            ps.setBigDecimal(6, cero);
            ps.setBigDecimal(7, cero);
            ps.setBigDecimal(8, total);
            ps.setBigDecimal(9, cero);
            ps.setBigDecimal(10, iva10);
            ps.setBigDecimal(11, iva10);
            ps.setBigDecimal(12, total);
            ps.setInt(13, original.idFactura);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    throw new Exception("No se pudo emitir la factura corregida.");
                }
                idNueva = rs.getInt(1);
            }
        }

        try (PreparedStatement ps = cn.prepareStatement(
                "INSERT INTO factura_detalle (id_factura,cantidad,descripcion,precio,exenta,gravada_5,gravada_10) "
                + "VALUES (?,1,?,?,?,?,?)")) {
            for (DetallePropuesto d : detalles) {
                String descripcion = "Servicio de flete - " + d.nombreTipoCarga + " | Carga declarada: " + d.cantidad;
                if (d.descripcion != null && !d.descripcion.trim().isEmpty()) {
                    descripcion += " | " + d.descripcion.trim();
                }
                ps.setInt(1, idNueva);
                ps.setString(2, limitar(descripcion, 500));
                ps.setBigDecimal(3, d.precioServicio);
                ps.setBigDecimal(4, cero);
                ps.setBigDecimal(5, cero);
                ps.setBigDecimal(6, d.precioServicio);
                ps.addBatch();
            }
            ps.executeBatch();
        }

        try (PreparedStatement ps = cn.prepareStatement("UPDATE timbrados SET numero_actual=? WHERE id_timbrado=?")) {
            ps.setInt(1, siguiente);
            ps.setInt(2, idTimbrado);
            if (ps.executeUpdate() != 1) {
                throw new Exception("No se pudo actualizar la numeración del timbrado.");
            }
        }
        return idNueva;
    }

    private static List<DetallePropuesto> cargarDetallesSolicitud(Connection cn, int idSolicitud) throws SQLException {
        List<DetallePropuesto> detalles = new ArrayList<DetallePropuesto>();
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT d.id_tipo_carga,d.cantidad,COALESCE(d.descripcion,''),d.precio_servicio,tc.nombre_carga "
                + "FROM solicitud_anulacion_detalle d JOIN tipos_carga tc ON tc.id_tipo_carga=d.id_tipo_carga "
                + "WHERE d.id_solicitud=? ORDER BY d.id_detalle")) {
            ps.setInt(1, idSolicitud);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    DetallePropuesto d = new DetallePropuesto(rs.getInt(1), rs.getInt(2), rs.getString(3));
                    d.precioServicio = nvl(rs.getBigDecimal(4));
                    d.nombreTipoCarga = rs.getString(5);
                    detalles.add(d);
                }
            }
        }
        return detalles;
    }

    private static void crearReembolso(Connection cn, int idSolicitud, int idCliente, int idPago, BigDecimal monto) throws SQLException {
        if (monto == null || monto.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }
        try (PreparedStatement ps = cn.prepareStatement(
                "INSERT INTO reembolsos (id_solicitud,id_cliente,id_pago_origen,monto,estado) VALUES (?,?,?,?,'PENDIENTE') "
                + "ON CONFLICT (id_solicitud) DO NOTHING")) {
            ps.setInt(1, idSolicitud);
            ps.setInt(2, idCliente);
            ps.setInt(3, idPago);
            ps.setBigDecimal(4, monto);
            ps.executeUpdate();
        }
    }

    private static void ajustarLiquidacion(Connection cn, int idSolicitud, int idPago,
            BigDecimal nuevoTotal, boolean servicioNoRealizado) throws SQLException {
        int idLiquidacion;
        int idChofer;
        String estado;
        BigDecimal montoAnterior;
        try (PreparedStatement ps = cn.prepareStatement(
                "SELECT id_liquidacion,id_chofer,estado,monto_liquidar FROM liquidaciones_chofer WHERE id_pago=? FOR UPDATE")) {
            ps.setInt(1, idPago);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) {
                    return;
                }
                idLiquidacion = rs.getInt(1);
                idChofer = rs.getInt(2);
                estado = rs.getString(3);
                montoAnterior = nvl(rs.getBigDecimal(4));
            }
        }

        BigDecimal nuevaComision = redondearUnidad(nuevoTotal.multiply(new BigDecimal("0.30")));
        BigDecimal nuevoChofer = servicioNoRealizado ? BigDecimal.ZERO : nuevoTotal.subtract(nuevaComision);

        if ("PENDIENTE".equals(estado)) {
            if (servicioNoRealizado) {
                try (PreparedStatement ps = cn.prepareStatement(
                        "UPDATE liquidaciones_chofer SET estado='ANULADA' WHERE id_liquidacion=?")) {
                    ps.setInt(1, idLiquidacion);
                    ps.executeUpdate();
                }
            } else {
                try (PreparedStatement ps = cn.prepareStatement(
                        "UPDATE liquidaciones_chofer SET monto_total_servicio=?,porcentaje_comision=?,monto_comision=?,monto_liquidar=? "
                        + "WHERE id_liquidacion=?")) {
                    ps.setBigDecimal(1, nuevoTotal);
                    ps.setBigDecimal(2, PORCENTAJE_COMISION);
                    ps.setBigDecimal(3, nuevaComision);
                    ps.setBigDecimal(4, nuevoChofer);
                    ps.setInt(5, idLiquidacion);
                    ps.executeUpdate();
                }
            }
            return;
        }

        if ("PAGADA".equals(estado)) {
            // Se calcula sobre dinero efectivamente recibido, incluyendo ajustes anteriores.
            // Un reintegro informado se verifica antes de aplicar otra correccion economica.
            BigDecimal saldoRecibido = montoAnterior;
            try (PreparedStatement ps = cn.prepareStatement(
                    "SELECT tipo,monto,estado FROM ajustes_liquidacion_chofer WHERE id_liquidacion=? ORDER BY id_ajuste FOR UPDATE")) {
                ps.setInt(1,idLiquidacion);
                try(ResultSet rs=ps.executeQuery()) {
                    while(rs.next()) {
                        if("EN_VERIFICACION".equals(rs.getString(3)))
                            throw new SQLException("Verifica primero el reintegro ya informado por el chofer antes de aplicar otra corrección a esta liquidación.");
                        if("REALIZADO".equals(rs.getString(3))) {
                            BigDecimal monto=nvl(rs.getBigDecimal(2));
                            saldoRecibido="PAGO_ADICIONAL".equals(rs.getString(1))?saldoRecibido.add(monto):saldoRecibido.subtract(monto);
                        }
                    }
                }
            }
            try(PreparedStatement ps=cn.prepareStatement(
                    "UPDATE ajustes_liquidacion_chofer SET estado='ANULADO',id_solicitud_sustituye=? WHERE id_liquidacion=? AND estado='PENDIENTE'")) {
                ps.setInt(1,idSolicitud);ps.setInt(2,idLiquidacion);ps.executeUpdate();
            }
            BigDecimal diferenciaChofer = nuevoChofer.subtract(saldoRecibido);
            if (diferenciaChofer.compareTo(BigDecimal.ZERO) != 0) {
                String tipo = diferenciaChofer.compareTo(BigDecimal.ZERO) > 0 ? "PAGO_ADICIONAL" : "REINTEGRO";
                try (PreparedStatement ps = cn.prepareStatement(
                        "INSERT INTO ajustes_liquidacion_chofer (id_solicitud,id_liquidacion,id_chofer,tipo,monto,estado) "
                        + "VALUES (?,?,?,?,?,'PENDIENTE') ON CONFLICT (id_solicitud) DO NOTHING")) {
                    ps.setInt(1, idSolicitud);
                    ps.setInt(2, idLiquidacion);
                    ps.setInt(3, idChofer);
                    ps.setString(4, tipo);
                    ps.setBigDecimal(5, diferenciaChofer.abs());
                    ps.executeUpdate();
                }
            }
        }
    }

    private static BigDecimal redondearCien(BigDecimal valor) {
        if (valor == null) {
            return BigDecimal.ZERO;
        }
        BigDecimal unidades = valor.divide(CIEN, 0, RoundingMode.HALF_UP);
        return unidades.multiply(CIEN).setScale(0, RoundingMode.UNNECESSARY);
    }

    private static BigDecimal redondearUnidad(BigDecimal valor) {
        return nvl(valor).setScale(0, RoundingMode.HALF_UP);
    }

    private static BigDecimal nvl(BigDecimal valor) {
        return valor == null ? BigDecimal.ZERO : valor;
    }

    private static boolean vacio(String texto) {
        return texto == null || texto.trim().isEmpty();
    }

    private static String limitar(String texto, int max) {
        if (texto == null) {
            return null;
        }
        String limpio = texto.trim();
        return limpio.length() > max ? limpio.substring(0, max) : limpio;
    }

    private static double[] coordenadas(String texto) {
        if (texto == null) {
            return null;
        }
        Matcher m = NUMERO.matcher(texto);
        double[] valores = new double[2];
        int i = 0;
        while (m.find() && i < 2) {
            try {
                valores[i++] = Double.parseDouble(m.group());
            } catch (Exception ignored) {
                return null;
            }
        }
        return i == 2 ? valores : null;
    }

    private static double haversine(double lat1, double lon1, double lat2, double lon2) {
        double r = 6371.0088;
        double dLat = Math.toRadians(lat2 - lat1);
        double dLon = Math.toRadians(lon2 - lon1);
        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                * Math.sin(dLon / 2) * Math.sin(dLon / 2);
        return r * (2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)));
    }
}
