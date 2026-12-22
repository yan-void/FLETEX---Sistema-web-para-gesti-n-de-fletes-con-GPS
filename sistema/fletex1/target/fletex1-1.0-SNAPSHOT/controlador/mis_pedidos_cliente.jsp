<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="org.json.JSONArray"%>
<%@page import="org.json.JSONObject"%>
<%
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
%>
<%@ include file="conexion.jsp" %>

<%
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);

    HttpSession sesionClienteCtrl = request.getSession(false);
    if (sesionClienteCtrl == null || !"1".equals(String.valueOf(sesionClienteCtrl.getAttribute("logueado")))) {
        response.setStatus(401);
        out.print("{\"estado\":\"error\",\"mensaje\":\"Debes iniciar sesión.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    boolean clienteEsAdmin = Boolean.TRUE.equals(sesionClienteCtrl.getAttribute("es_admin"));
    String clienteModo = sesionClienteCtrl.getAttribute("modo_actual") != null
        ? String.valueOf(sesionClienteCtrl.getAttribute("modo_actual")) : "CLIENTE";
    if (clienteEsAdmin || !"CLIENTE".equals(clienteModo)) {
        response.setStatus(403);
        out.print("{\"estado\":\"error\",\"mensaje\":\"Esta operación está disponible únicamente en modo cliente.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    Integer idClienteSesionCtrl = null;
    try { idClienteSesionCtrl = Integer.valueOf(String.valueOf(sesionClienteCtrl.getAttribute("id_usuario"))); }
    catch (Exception e) {
        try { idClienteSesionCtrl = Integer.valueOf(String.valueOf(sesionClienteCtrl.getAttribute("id"))); }
        catch (Exception ignore) {}
    }
    if (idClienteSesionCtrl == null) {
        response.setStatus(401);
        out.print("{\"estado\":\"error\",\"mensaje\":\"No se pudo identificar al cliente de la sesión.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }

    String tipoop = request.getParameter("tipo");
    // No se confía en idcliente enviado por el navegador.
    String idClienteParam = String.valueOf(idClienteSesionCtrl);
    String idPedidoParam = request.getParameter("idpedido");
    String motivo = request.getParameter("motivo");

    // Listar pedidos del cliente.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        PreparedStatement pst = null;
        ResultSet rs = null;
        try {
            int idCliente = Integer.parseInt(idClienteParam);

            // El nombre del chofer se obtiene desde el usuario asociado al pedido.
            String sql =
                "SELECT p.id_pedido, ep.nombre_estado AS estado, " +
                "COALESCE(ci_o.nombre_ciudad || ' - ' || b_o.nombre_barrio, 'N/A') AS origen, " +
                "COALESCE(ci_d.nombre_ciudad || ' - ' || b_d.nombre_barrio, 'N/A') AS destino, " +
                "p.precio_estimado AS precio, " +
                "(SELECT COUNT(*) FROM pedido_articulos_carga ac WHERE ac.id_pedido=p.id_pedido AND ac.es_adicional=TRUE AND ac.conformidad_cliente='PENDIENTE') AS adicionales_pendientes, " +
                "TO_CHAR(p.fecha_hora_envio, 'DD/MM/YYYY HH24:MI') AS fecha_envio, " +
                "TO_CHAR(p.fecha_hora_envio, 'YYYY-MM-DD') AS fecha_iso, " +
                "COALESCE(u.nombre || ' ' || u.apellido, 'Sin asignar') AS chofer, " +
                "u.puntuacion AS chofer_puntuacion, " +
                "(SELECT COUNT(*) FROM calificaciones cc WHERE cc.calificado_id = u.id_usuario) AS chofer_calificaciones, " +
                "COALESCE(mv.nombre_marca || ' ' || modv.nombre_modelo, '') AS vehiculo, " +
                "COALESCE(v.chapa, '') AS chapa, " +
                "COALESCE(cv.nombre_color, '') AS color_vehiculo, " +
                "COALESCE(tv.nombre_tipo, '') AS tipo_vehiculo, " +
                "COALESCE(p.origen_gps, '') AS origen_gps, " +
                "COALESCE(p.destino_gps, '') AS destino_gps, " +
                "EXISTS (SELECT 1 FROM calificaciones cal WHERE cal.id_pedido = p.id_pedido AND cal.calificador_id = p.id_cliente) AS cliente_califico, " +
                "(SELECT f2.id_factura FROM facturas f2 WHERE f2.id_pedido=p.id_pedido AND f2.estado='EMITIDA' ORDER BY f2.id_factura DESC LIMIT 1) AS factura_emitida_id, " +
                "(SELECT f2.numero_factura FROM facturas f2 WHERE f2.id_pedido=p.id_pedido AND f2.estado='EMITIDA' ORDER BY f2.id_factura DESC LIMIT 1) AS factura_emitida_numero, " +
                "EXISTS (SELECT 1 FROM facturas fh WHERE fh.id_pedido=p.id_pedido) AS tiene_factura_historial, " +
                "(SELECT sa.estado FROM solicitudes_anulacion_factura sa JOIN facturas fs ON fs.id_factura=sa.id_factura WHERE fs.id_pedido=p.id_pedido ORDER BY sa.id_solicitud DESC LIMIT 1) AS solicitud_factura_estado " +
                "FROM pedidos p " +
                "LEFT JOIN estados_pedido ep ON p.id_estado_pedido = ep.id_estado_pedido " +
                "LEFT JOIN ciudades ci_o ON p.origen_ciudad = ci_o.id_ciudad " +
                "LEFT JOIN barrios b_o ON p.origen_barrio = b_o.id_barrio " +
                "LEFT JOIN ciudades ci_d ON p.destino_ciudad = ci_d.id_ciudad " +
                "LEFT JOIN barrios b_d ON p.destino_barrio = b_d.id_barrio " +
                "LEFT JOIN usuarios u ON p.id_chofer = u.id_usuario " +
                "LEFT JOIN vehiculos v ON p.id_vehiculo = v.id_vehiculo " +
                "LEFT JOIN marcas_vehiculo mv ON v.id_marca = mv.id_marca " +
                "LEFT JOIN modelos_vehiculo modv ON v.id_modelo = modv.id_modelo " +
                "LEFT JOIN colores_vehiculo cv ON v.id_color = cv.id_color " +
                "LEFT JOIN tipos_vehiculo tv ON v.id_tipo_vehiculo = tv.id_tipo_vehiculo " +
                "WHERE p.id_cliente = ? " +
                "ORDER BY p.fecha_creacion DESC";

            pst = conn.prepareStatement(sql);
            pst.setInt(1, idCliente);
            rs = pst.executeQuery();

            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_pedido"));
                obj.put("adicionales_pendientes", rs.getInt("adicionales_pendientes"));
                obj.put("estado", rs.getString("estado") != null ? rs.getString("estado") : "");
                obj.put("origen", rs.getString("origen") != null ? rs.getString("origen") : "N/A");
                obj.put("destino", rs.getString("destino") != null ? rs.getString("destino") : "N/A");
                obj.put("precio", rs.getObject("precio") != null ? rs.getDouble("precio") : 0);
                obj.put("fecha_envio", rs.getString("fecha_envio") != null ? rs.getString("fecha_envio") : "");
                obj.put("fecha_iso", rs.getString("fecha_iso") != null ? rs.getString("fecha_iso") : "");
                obj.put("chofer", rs.getString("chofer") != null ? rs.getString("chofer") : "Sin asignar");
                obj.put("chofer_puntuacion", rs.getObject("chofer_puntuacion") != null ? rs.getDouble("chofer_puntuacion") : 0);
                obj.put("chofer_calificaciones", rs.getInt("chofer_calificaciones"));
                obj.put("vehiculo", rs.getString("vehiculo") != null ? rs.getString("vehiculo") : "");
                obj.put("chapa", rs.getString("chapa") != null ? rs.getString("chapa") : "");
                obj.put("color_vehiculo", rs.getString("color_vehiculo") != null ? rs.getString("color_vehiculo") : "");
                obj.put("tipo_vehiculo", rs.getString("tipo_vehiculo") != null ? rs.getString("tipo_vehiculo") : "");
                obj.put("origen_gps", rs.getString("origen_gps") != null ? rs.getString("origen_gps") : "");
                obj.put("destino_gps", rs.getString("destino_gps") != null ? rs.getString("destino_gps") : "");
                obj.put("cliente_califico", rs.getBoolean("cliente_califico"));
                obj.put("factura_emitida_id", rs.getObject("factura_emitida_id") != null ? rs.getInt("factura_emitida_id") : 0);
                obj.put("factura_emitida_numero", rs.getString("factura_emitida_numero") != null ? rs.getString("factura_emitida_numero") : "");
                obj.put("tiene_factura_historial", rs.getBoolean("tiene_factura_historial"));
                obj.put("solicitud_factura_estado", rs.getString("solicitud_factura_estado") != null ? rs.getString("solicitud_factura_estado") : "");
                jsonArray.put(obj);
            }

            out.print(jsonArray.toString());
        } catch (Exception e) {
            // Siempre devolver JSON válido para que jQuery no caiga en error de parseo.
            JSONObject error = new JSONObject();
            error.put("error", true);
            error.put("mensaje", e.getMessage() != null ? e.getMessage() : "Error al consultar pedidos");
            out.print(error.toString());
            e.printStackTrace();
        } finally {
            try { if (rs != null) rs.close(); } catch (Exception ignored) {}
            try { if (pst != null) pst.close(); } catch (Exception ignored) {}
            try { if (conn != null && !conn.isClosed()) conn.close(); } catch (Exception ignored) {}
        }
    }

    // Detalle.
    else if ("detalle".equals(tipoop)) {
        JSONObject respuesta = new JSONObject();
        PreparedStatement pst = null;
        ResultSet rs = null;
        try {
            int idPedido = Integer.parseInt(idPedidoParam);
            int idCliente = Integer.parseInt(idClienteParam);

            String sql =
                "SELECT p.*, ep.nombre_estado AS estado, " +
                "ci_o.nombre_ciudad AS origen_ciudad, b_o.nombre_barrio AS origen_barrio, " +
                "ci_d.nombre_ciudad AS destino_ciudad, b_d.nombre_barrio AS destino_barrio, " +
                "COALESCE(u.nombre || ' ' || u.apellido, 'Sin asignar') AS chofer_nombre " +
                "FROM pedidos p " +
                "LEFT JOIN estados_pedido ep ON p.id_estado_pedido = ep.id_estado_pedido " +
                "LEFT JOIN ciudades ci_o ON p.origen_ciudad = ci_o.id_ciudad " +
                "LEFT JOIN barrios b_o ON p.origen_barrio = b_o.id_barrio " +
                "LEFT JOIN ciudades ci_d ON p.destino_ciudad = ci_d.id_ciudad " +
                "LEFT JOIN barrios b_d ON p.destino_barrio = b_d.id_barrio " +
                "LEFT JOIN usuarios u ON p.id_chofer = u.id_usuario " +
                "WHERE p.id_pedido = ? AND p.id_cliente = ?";

            pst = conn.prepareStatement(sql);
            pst.setInt(1, idPedido);
            pst.setInt(2, idCliente);
            rs = pst.executeQuery();

            if (!rs.next()) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Pedido no encontrado o no pertenece al cliente");
            } else {
                respuesta.put("estado", rs.getString("estado"));
                respuesta.put("origen", rs.getString("origen_ciudad") + " - " + rs.getString("origen_barrio"));
                respuesta.put("destino", rs.getString("destino_ciudad") + " - " + rs.getString("destino_barrio"));
                respuesta.put("origen_gps", rs.getString("origen_gps") != null ? rs.getString("origen_gps") : "");
                respuesta.put("destino_gps", rs.getString("destino_gps") != null ? rs.getString("destino_gps") : "");
                respuesta.put("chofer_nombre", rs.getString("chofer_nombre"));
                respuesta.put("precio", rs.getObject("precio_estimado") != null ? rs.getDouble("precio_estimado") : 0);
                respuesta.put("id_estado", rs.getInt("id_estado_pedido"));
            }
        } catch (Exception e) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage() != null ? e.getMessage() : "Error");
        } finally {
            try { if (rs != null) rs.close(); } catch (Exception ignored) {}
            try { if (pst != null) pst.close(); } catch (Exception ignored) {}
            try { if (conn != null && !conn.isClosed()) conn.close(); } catch (Exception ignored) {}
        }
        out.print(respuesta.toString());
    }

    // Cancelar pedido.
    else if ("cancelar_pedido".equals(tipoop)) {
        JSONObject respuesta = new JSONObject();
        PreparedStatement pst = null;
        ResultSet rs = null;
        try {
            int idPedido = Integer.parseInt(idPedidoParam);
            int idCliente = Integer.parseInt(idClienteParam);

            if (motivo == null || motivo.trim().isEmpty()) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Debes ingresar un motivo");
                out.print(respuesta.toString());
                return;
            }

            pst = conn.prepareStatement("SELECT id_cliente, id_estado_pedido FROM pedidos WHERE id_pedido = ?");
            pst.setInt(1, idPedido);
            rs = pst.executeQuery();

            if (!rs.next() || rs.getInt("id_cliente") != idCliente) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "No tienes permiso");
                out.print(respuesta.toString());
                return;
            }

            if (rs.getInt("id_estado_pedido") != 1 && rs.getInt("id_estado_pedido") != 2) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Este pedido ya no se puede cancelar");
                out.print(respuesta.toString());
                return;
            }
            rs.close();
            rs = null;
            pst.close();
            pst = null;

            pst = conn.prepareStatement("UPDATE pedidos SET id_estado_pedido = 7, cancelado_por = ?, motivo_cancelacion = ? WHERE id_pedido = ? AND id_cliente = ?");
            pst.setInt(1, idCliente);
            pst.setString(2, motivo.trim());
            pst.setInt(3, idPedido);
            pst.setInt(4, idCliente);
            pst.executeUpdate();

            respuesta.put("estado", "ok");
            respuesta.put("mensaje", "Pedido cancelado correctamente");
        } catch (Exception e) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage() != null ? e.getMessage() : "Error al cancelar");
        } finally {
            try { if (rs != null) rs.close(); } catch (Exception ignored) {}
            try { if (pst != null) pst.close(); } catch (Exception ignored) {}
            try { if (conn != null && !conn.isClosed()) conn.close(); } catch (Exception ignored) {}
        }
        out.print(respuesta.toString());
    }
%>
