<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="java.sql.PreparedStatement"%>
<%@page import="java.sql.Statement"%>
<%@page import="org.json.JSONArray"%>
<%@page import="org.json.JSONObject"%>
<%@ include file="conexion.jsp" %>
<%
    request.setCharacterEncoding("UTF-8");
    response.setCharacterEncoding("UTF-8");
%>

<%
    HttpSession sesionChoferCtrl = request.getSession(false);
    if (sesionChoferCtrl == null || !"1".equals(String.valueOf(sesionChoferCtrl.getAttribute("logueado")))) {
        response.setStatus(401);
        out.print("{\"estado\":\"error\",\"mensaje\":\"Debes iniciar sesión.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    boolean solicitudesEsAdmin = Boolean.TRUE.equals(sesionChoferCtrl.getAttribute("es_admin"));
    boolean solicitudesEsChofer = Boolean.TRUE.equals(sesionChoferCtrl.getAttribute("es_chofer"));
    String solicitudesModo = sesionChoferCtrl.getAttribute("modo_actual") != null
        ? String.valueOf(sesionChoferCtrl.getAttribute("modo_actual")) : "CLIENTE";
    if (solicitudesEsAdmin || !solicitudesEsChofer || !"CHOFER".equals(solicitudesModo)) {
        response.setStatus(403);
        out.print("{\"estado\":\"error\",\"mensaje\":\"Esta operación está disponible únicamente en modo chofer.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    Integer idChoferSesionCtrl = null;
    try { idChoferSesionCtrl = Integer.valueOf(String.valueOf(sesionChoferCtrl.getAttribute("id_usuario"))); }
    catch (Exception e) {
        try { idChoferSesionCtrl = Integer.valueOf(String.valueOf(sesionChoferCtrl.getAttribute("id"))); }
        catch (Exception ignore) {}
    }
    if (idChoferSesionCtrl == null) {
        response.setStatus(401);
        out.print("{\"estado\":\"error\",\"mensaje\":\"No se pudo identificar al chofer de la sesión.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }

    String tipoop = request.getParameter("tipo");
    String idPedidoParam = request.getParameter("idpedido");
    // Siempre se usa el chofer autenticado; se ignora cualquier idchofer del navegador.
    String idChoferParam = String.valueOf(idChoferSesionCtrl);
    String idVehiculoParam = request.getParameter("idvehiculo");
    
    Statement st = null;
    PreparedStatement pst = null;
    ResultSet rs = null;
    st = conn.createStatement();
    
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
    
    // Obtener id del chofer desde la sesión.
    if ("obtener_id_chofer".equals(tipoop)) {
        JSONObject obj = new JSONObject();
        try {
            HttpSession sesion = request.getSession(false);
            int idUsuario = 0;
            int idChofer = 0;
            String nombreChofer = "";
            
            if (sesion != null && sesion.getAttribute("id") != null) {
                idUsuario = Integer.parseInt(sesion.getAttribute("id").toString());
                
                // Verificar si el usuario es chofer
                rs = st.executeQuery("SELECT id_chofer FROM choferes WHERE id_chofer = " + idUsuario);
                if (rs.next()) {
                    idChofer = rs.getInt("id_chofer");
                    // Obtener nombre del chofer
                    rs = st.executeQuery("SELECT nombre, apellido FROM usuarios WHERE id_usuario = " + idUsuario);
                    if (rs.next()) {
                        nombreChofer = rs.getString("nombre") + " " + rs.getString("apellido");
                    }
                }
            }
            
            obj.put("id", idChofer);
            obj.put("id_usuario", idUsuario);
            obj.put("nombre", nombreChofer);
            obj.put("es_chofer", idChofer > 0);
            out.print(obj.toString());
        } catch (Exception e) {
            obj.put("id", 0);
            obj.put("es_chofer", false);
            out.print(obj.toString());
        }
    }
    
    // Listar vehículos del chofer.
    else if ("listar_vehiculos".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            int idChofer = Integer.parseInt(idChoferParam);
            rs = st.executeQuery(
                "SELECT v.id_vehiculo, m.nombre_marca, md.nombre_modelo, v.chapa " +
                "FROM vehiculos v " +
                "INNER JOIN marcas_vehiculo m ON v.id_marca = m.id_marca " +
                "INNER JOIN modelos_vehiculo md ON v.id_modelo = md.id_modelo " +
                "WHERE v.id_chofer = " + idChofer + " " +
                (idPedidoParam != null && !idPedidoParam.isEmpty() ?
                 "AND v.id_tipo_vehiculo=(SELECT id_tipo_vehiculo_solicitado FROM pedidos WHERE id_pedido="+Integer.parseInt(idPedidoParam)+") " +
                 "AND NOT EXISTS (SELECT 1 FROM (SELECT DISTINCT id_tipo_carga FROM pedidos_detalle_carga WHERE id_pedido="+Integer.parseInt(idPedidoParam)+") req WHERE NOT EXISTS (SELECT 1 FROM vehiculo_tipos_carga vtc WHERE vtc.id_vehiculo=v.id_vehiculo AND vtc.id_tipo_carga=req.id_tipo_carga)) " : "") +
                "ORDER BY m.nombre_marca, md.nombre_modelo"
            );
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_vehiculo"));
                obj.put("descripcion", rs.getString("nombre_marca") + " " + rs.getString("nombre_modelo") + " (" + rs.getString("chapa") + ")");
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    
    // Agenda / cupos del chofer.
    else if ("agenda".equals(tipoop)) {
        JSONObject respuesta = new JSONObject();
        JSONArray viajes = new JSONArray();
        try {
            HttpSession sesion = request.getSession(false);
            int idChoferSesion = 0;
            if (sesion != null) {
                Object idObj = sesion.getAttribute("id_usuario");
                if (idObj == null) idObj = sesion.getAttribute("id");
                if (idObj != null) idChoferSesion = Integer.parseInt(idObj.toString());
            }

            if (idChoferSesion <= 0) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Sesión no válida");
                out.print(respuesta.toString());
            } else {
                pst = conn.prepareStatement(
                    "SELECT p.id_pedido, ep.nombre_estado, p.fecha_hora_envio, " +
                    "TO_CHAR(p.fecha_hora_envio, 'DD/MM/YYYY HH24:MI') AS fecha_envio, " +
                    "TO_CHAR(p.fecha_hora_envio, 'YYYY-MM-DD\"T\"HH24:MI:SS') AS fecha_envio_iso " +
                    "FROM pedidos p INNER JOIN estados_pedido ep ON ep.id_estado_pedido=p.id_estado_pedido " +
                    "WHERE p.id_chofer=? AND (p.id_estado_pedido IN (4,5,3) OR (p.id_estado_pedido=8 AND p.fecha_fin_envio IS NULL)) " +
                    "ORDER BY CASE WHEN p.id_estado_pedido IN (5,3,8) THEN 0 ELSE 1 END, p.fecha_hora_envio ASC, p.id_pedido ASC"
                );
                pst.setInt(1, idChoferSesion);
                rs = pst.executeQuery();
                int orden = 0;
                while (rs.next()) {
                    orden++;
                    JSONObject v = new JSONObject();
                    v.put("id", rs.getInt("id_pedido"));
                    v.put("estado", rs.getString("nombre_estado"));
                    v.put("fecha_envio", rs.getString("fecha_envio"));
                    v.put("fecha_envio_iso", rs.getString("fecha_envio_iso"));
                    v.put("orden", orden);
                    v.put("es_prioritario", orden == 1);
                    viajes.put(v);
                }
                respuesta.put("estado", "ok");
                respuesta.put("maximo", 3);
                respuesta.put("cupos_usados", orden);
                respuesta.put("cupos_disponibles", Math.max(0, 3 - orden));
                respuesta.put("proximo_id", orden > 0 ? viajes.getJSONObject(0).getInt("id") : JSONObject.NULL);
                respuesta.put("viajes", viajes);
                out.print(respuesta.toString());
            }
        } catch (Exception e) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage());
            out.print(respuesta.toString());
            e.printStackTrace();
        }
    }

    // Listar pedidos solicitados.
    else if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            // SOLICITADO = id_estado_pedido = 2
            String sql = "SELECT p.id_pedido, u.nombre || ' ' || u.apellido as cliente, " +
                         "u.puntuacion AS cliente_puntuacion, " +
                         "(SELECT COUNT(*) FROM calificaciones c WHERE c.calificado_id = u.id_usuario) AS cliente_calificaciones, " +
                         "ep.nombre_estado as estado, " +
                         "ci_origen.nombre_ciudad || ' - ' || b_origen.nombre_barrio as origen, " +
                         "ci_destino.nombre_ciudad || ' - ' || b_destino.nombre_barrio as destino, " +
                         "p.precio_estimado as precio, " +
                         "TO_CHAR(p.fecha_hora_envio, 'DD/MM/YYYY HH24:MI') as fecha_envio, " +
                         "TO_CHAR(p.fecha_hora_envio, 'YYYY-MM-DD\"T\"HH24:MI:SS') as fecha_envio_iso " +
                         "FROM pedidos p " +
                         "INNER JOIN usuarios u ON p.id_cliente = u.id_usuario " +
                         "INNER JOIN estados_pedido ep ON p.id_estado_pedido = ep.id_estado_pedido " +
                         "INNER JOIN ciudades ci_origen ON p.origen_ciudad = ci_origen.id_ciudad " +
                         "INNER JOIN barrios b_origen ON p.origen_barrio = b_origen.id_barrio " +
                         "INNER JOIN ciudades ci_destino ON p.destino_ciudad = ci_destino.id_ciudad " +
                         "INNER JOIN barrios b_destino ON p.destino_barrio = b_destino.id_barrio " +
                         "WHERE p.id_estado_pedido = 2 " + // SOLICITADO
                         "AND EXISTS (SELECT 1 FROM vehiculos v WHERE v.id_chofer="+idChoferSesionCtrl+" AND v.id_tipo_vehiculo=p.id_tipo_vehiculo_solicitado " +
                         "AND NOT EXISTS (SELECT 1 FROM (SELECT DISTINCT id_tipo_carga FROM pedidos_detalle_carga WHERE id_pedido=p.id_pedido) req WHERE NOT EXISTS (SELECT 1 FROM vehiculo_tipos_carga vtc WHERE vtc.id_vehiculo=v.id_vehiculo AND vtc.id_tipo_carga=req.id_tipo_carga))) " +
                         "ORDER BY p.fecha_creacion DESC";
            
            rs = st.executeQuery(sql);
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_pedido"));
                obj.put("cliente", rs.getString("cliente"));
                obj.put("cliente_puntuacion", rs.getDouble("cliente_puntuacion"));
                obj.put("cliente_calificaciones", rs.getInt("cliente_calificaciones"));
                obj.put("estado", rs.getString("estado"));
                obj.put("origen", rs.getString("origen"));
                obj.put("destino", rs.getString("destino"));
                obj.put("precio", rs.getDouble("precio"));
                obj.put("fecha_envio", rs.getString("fecha_envio"));
                obj.put("fecha_envio_iso", rs.getString("fecha_envio_iso") != null ? rs.getString("fecha_envio_iso") : "");
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    
    // Obtener detalle del pedido.
    else if ("detalle".equals(tipoop)) {
        try {
            int idPedido = Integer.parseInt(idPedidoParam);
            JSONObject respuesta = new JSONObject();
            
            String sql = "SELECT p.*, u.nombre || ' ' || u.apellido as cliente, " +
                         "u.puntuacion AS cliente_puntuacion, " +
                         "(SELECT COUNT(*) FROM calificaciones c WHERE c.calificado_id = u.id_usuario) AS cliente_calificaciones, " +
                         "tv.nombre_tipo as tipo_vehiculo, mp.nombre_metodo as metodo_pago, " +
                         "ep.nombre_estado as estado, " +
                         "ci_o.nombre_ciudad as origen_ciudad, b_o.nombre_barrio as origen_barrio, " +
                         "ci_d.nombre_ciudad as destino_ciudad, b_d.nombre_barrio as destino_barrio, " +
                         "TO_CHAR(p.fecha_hora_envio, 'DD/MM/YYYY HH24:MI') as fecha_envio " +
                         "FROM pedidos p " +
                         "INNER JOIN usuarios u ON p.id_cliente = u.id_usuario " +
                         "INNER JOIN tipos_vehiculo tv ON p.id_tipo_vehiculo_solicitado = tv.id_tipo_vehiculo " +
                         "INNER JOIN metodos_pago mp ON p.id_metodo_pago = mp.id_metodo_pago " +
                         "INNER JOIN estados_pedido ep ON p.id_estado_pedido = ep.id_estado_pedido " +
                         "INNER JOIN ciudades ci_o ON p.origen_ciudad = ci_o.id_ciudad " +
                         "INNER JOIN barrios b_o ON p.origen_barrio = b_o.id_barrio " +
                         "INNER JOIN ciudades ci_d ON p.destino_ciudad = ci_d.id_ciudad " +
                         "INNER JOIN barrios b_d ON p.destino_barrio = b_d.id_barrio " +
                         "WHERE p.id_pedido = " + idPedido;
            
            rs = st.executeQuery(sql);
            if (rs.next()) {
                respuesta.put("id", rs.getInt("id_pedido"));
                respuesta.put("cliente", rs.getString("cliente"));
                respuesta.put("cliente_puntuacion", rs.getDouble("cliente_puntuacion"));
                respuesta.put("cliente_calificaciones", rs.getInt("cliente_calificaciones"));
                respuesta.put("origen_gps", rs.getString("origen_gps") != null ? rs.getString("origen_gps") : "");
                respuesta.put("destino_gps", rs.getString("destino_gps") != null ? rs.getString("destino_gps") : "");
                respuesta.put("tipo_vehiculo", rs.getString("tipo_vehiculo"));
                respuesta.put("metodo_pago", rs.getString("metodo_pago"));
                respuesta.put("estado", rs.getString("estado"));
                respuesta.put("origen_ciudad", rs.getString("origen_ciudad"));
                respuesta.put("origen_barrio", rs.getString("origen_barrio"));
                respuesta.put("destino_ciudad", rs.getString("destino_ciudad"));
                respuesta.put("destino_barrio", rs.getString("destino_barrio"));
                respuesta.put("precio", rs.getDouble("precio_estimado"));
                respuesta.put("fecha_envio", rs.getString("fecha_envio"));
            }
            
            // Detalles de carga
            JSONArray detallesArray = new JSONArray();
            rs = st.executeQuery("SELECT tc.nombre_carga, pdc.cantidad, pdc.descripciones FROM pedidos_detalle_carga pdc " +
                                 "INNER JOIN tipos_carga tc ON pdc.id_tipo_carga = tc.id_tipo_carga " +
                                 "WHERE pdc.id_pedido = " + idPedido);
            while (rs.next()) {
                JSONObject detalle = new JSONObject();
                detalle.put("nombre_carga", rs.getString("nombre_carga"));
                detalle.put("cantidad", rs.getInt("cantidad"));
                detalle.put("descripcion", rs.getString("descripciones") != null ? rs.getString("descripciones") : "");
                detallesArray.put(detalle);
            }
            respuesta.put("detalles", detallesArray);
            
            out.print(respuesta.toString());
        } catch (Exception e) {
            out.print("{\"estado\":\"error\",\"mensaje\":\"" + e.getMessage() + "\"}");
            e.printStackTrace();
        }
    }
    
    // Aceptar pedido: máximo 3 + separación de 2 horas.
else if ("aceptar".equals(tipoop)) {
    response.setContentType("application/json;charset=UTF-8");
    boolean transaccionIniciada = false;
    try {
        int idPedido = Integer.parseInt(idPedidoParam);
        int idVehiculo = Integer.parseInt(idVehiculoParam);

        // La identidad del chofer se toma de la sesión, no del navegador.
        HttpSession sesion = request.getSession(false);
        int idChofer = 0;
        if (sesion != null) {
            Object idObj = sesion.getAttribute("id_usuario");
            if (idObj == null) idObj = sesion.getAttribute("id");
            if (idObj != null) idChofer = Integer.parseInt(idObj.toString());
        }
        if (idChofer <= 0) {
            out.print("{\"estado\":\"error\",\"mensaje\":\"Sesión de chofer no válida\"}");
            return;
        }

        conn.setAutoCommit(false);
        transaccionIniciada = true;

        // Bloquear la fila del chofer evita que dos aceptaciones simultáneas superen el límite de 3.
        pst = conn.prepareStatement("SELECT id_chofer FROM choferes WHERE id_chofer=? FOR UPDATE");
        pst.setInt(1, idChofer);
        rs = pst.executeQuery();
        if (!rs.next()) {
            conn.rollback();
            out.print("{\"estado\":\"error\",\"mensaje\":\"Tu cuenta no está habilitada como chofer\"}");
            return;
        }
        rs.close(); pst.close(); rs=null; pst=null;

        // El vehículo elegido debe pertenecer al mismo chofer.
        pst = conn.prepareStatement("SELECT v.id_vehiculo FROM vehiculos v JOIN pedidos p ON p.id_pedido=? WHERE v.id_vehiculo=? AND v.id_chofer=? AND v.id_tipo_vehiculo=p.id_tipo_vehiculo_solicitado AND NOT EXISTS (SELECT 1 FROM (SELECT DISTINCT id_tipo_carga FROM pedidos_detalle_carga WHERE id_pedido=p.id_pedido) req WHERE NOT EXISTS (SELECT 1 FROM vehiculo_tipos_carga vtc WHERE vtc.id_vehiculo=v.id_vehiculo AND vtc.id_tipo_carga=req.id_tipo_carga))");
        pst.setInt(1, idPedido);
        pst.setInt(2, idVehiculo);
        pst.setInt(3, idChofer);
        rs = pst.executeQuery();
        if (!rs.next()) {
            conn.rollback();
            out.print("{\"estado\":\"error\",\"mensaje\":\"El vehículo seleccionado no pertenece a tu cuenta o no es compatible con todos los tipos de carga del pedido\"}");
            return;
        }
        rs.close(); pst.close(); rs=null; pst=null;

        // Bloquear el pedido y comprobar que sigue disponible.
        pst = conn.prepareStatement("SELECT id_estado_pedido, fecha_hora_envio FROM pedidos WHERE id_pedido=? FOR UPDATE");
        pst.setInt(1, idPedido);
        rs = pst.executeQuery();
        if (!rs.next()) {
            conn.rollback();
            out.print("{\"estado\":\"error\",\"mensaje\":\"Pedido no encontrado\"}");
            return;
        }
        int estadoPedido = rs.getInt("id_estado_pedido");
        Timestamp fechaNueva = rs.getTimestamp("fecha_hora_envio");
        rs.close(); pst.close(); rs=null; pst=null;

        if (estadoPedido != 2) {
            conn.rollback();
            out.print("{\"estado\":\"error\",\"mensaje\":\"El pedido ya no está disponible para aceptar\"}");
            return;
        }
        if (fechaNueva == null) {
            conn.rollback();
            out.print("{\"estado\":\"error\",\"mensaje\":\"El pedido no tiene fecha y hora programadas\"}");
            return;
        }

        // Solo ACEPTADO, CONFIRMADO, EN CURSO y EN_DESTINO ocupan uno de los 3 cupos.
        pst = conn.prepareStatement("SELECT COUNT(*) FROM pedidos WHERE id_chofer=? AND (id_estado_pedido IN (4,5,3) OR (id_estado_pedido=8 AND fecha_fin_envio IS NULL))");
        pst.setInt(1, idChofer);
        rs = pst.executeQuery(); rs.next();
        int cuposUsados = rs.getInt(1);
        rs.close(); pst.close(); rs=null; pst=null;
        if (cuposUsados >= 3) {
            conn.rollback();
            out.print("{\"estado\":\"error\",\"mensaje\":\"Ya tienes 3 viajes programados. Finaliza o cancela uno antes de aceptar otro.\"}");
            return;
        }

        // Debe existir una diferencia de AL MENOS 2 horas respecto de cada viaje reservado.
        pst = conn.prepareStatement(
            "SELECT id_pedido, fecha_hora_envio, " +
            "ABS(EXTRACT(EPOCH FROM (fecha_hora_envio - ?::timestamp)))/3600.0 AS diferencia_horas " +
            "FROM pedidos WHERE id_chofer=? AND (id_estado_pedido IN (4,5,3) OR (id_estado_pedido=8 AND fecha_fin_envio IS NULL)) " +
            "AND ABS(EXTRACT(EPOCH FROM (fecha_hora_envio - ?::timestamp)))/3600.0 < 2 " +
            "ORDER BY diferencia_horas ASC LIMIT 1"
        );
        pst.setTimestamp(1, fechaNueva);
        pst.setInt(2, idChofer);
        pst.setTimestamp(3, fechaNueva);
        rs = pst.executeQuery();
        if (rs.next()) {
            int pedidoConflicto = rs.getInt("id_pedido");
            Timestamp fechaConflicto = rs.getTimestamp("fecha_hora_envio");
            String fechaTxt = new java.text.SimpleDateFormat("dd/MM/yyyy HH:mm").format(fechaConflicto);
            conn.rollback();
            JSONObject error = new JSONObject();
            error.put("estado", "error");
            error.put("mensaje", "No puedes aceptar este pedido: debe haber al menos 2 horas de diferencia con el pedido #" + pedidoConflicto + " (" + fechaTxt + ").");
            out.print(error.toString());
            return;
        }
        rs.close(); pst.close(); rs=null; pst=null;

        pst = conn.prepareStatement(
            "UPDATE pedidos SET id_estado_pedido=4, id_chofer=?, id_vehiculo=?, fecha_aceptacion_chofer=NOW() " +
            "WHERE id_pedido=? AND id_estado_pedido=2"
        );
        pst.setInt(1, idChofer);
        pst.setInt(2, idVehiculo);
        pst.setInt(3, idPedido);
        int actualizados = pst.executeUpdate();
        if (actualizados != 1) {
            conn.rollback();
            out.print("{\"estado\":\"error\",\"mensaje\":\"El pedido fue aceptado por otro chofer antes de completar la operación\"}");
            return;
        }

        conn.commit();
        JSONObject ok = new JSONObject();
        ok.put("estado", "ok");
        ok.put("mensaje", "Pedido aceptado correctamente");
        ok.put("cupos_usados", cuposUsados + 1);
        ok.put("cupos_disponibles", 3 - (cuposUsados + 1));
        out.print(ok.toString());
    } catch (Exception e) {
        try { if (transaccionIniciada) conn.rollback(); } catch (Exception ignored) {}
        JSONObject error = new JSONObject();
        error.put("estado", "error");
        error.put("mensaje", e.getMessage() != null ? e.getMessage() : "No se pudo aceptar el pedido");
        out.print(error.toString());
        e.printStackTrace();
    } finally {
        try { if (transaccionIniciada && conn != null && !conn.isClosed()) conn.setAutoCommit(true); } catch (Exception ignored) {}
        try { if (rs != null) rs.close(); } catch (Exception ignored) {}
        try { if (pst != null) pst.close(); } catch (Exception ignored) {}
        try { if (st != null) st.close(); } catch (Exception ignored) {}
        try { if (conn != null && !conn.isClosed()) conn.close(); } catch (Exception ignored) {}
    }
}

    // Cierre normal para las operaciones que no salieron anticipadamente.
    try { if (rs != null) rs.close(); } catch (Exception ignored) {}
    try { if (pst != null) pst.close(); } catch (Exception ignored) {}
    try { if (st != null) st.close(); } catch (Exception ignored) {}
    try { if (conn != null && !conn.isClosed()) conn.close(); } catch (Exception ignored) {}
%>