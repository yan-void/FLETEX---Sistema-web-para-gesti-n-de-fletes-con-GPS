<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="org.json.JSONArray"%>
<%@page import="org.json.JSONObject"%>
<%@page import="com.mycompany.fletex1.util.CargaChecklistService"%>
<%
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
%>
<%@ include file="conexion.jsp" %>

<%
    HttpSession sesionEnviosChofer = request.getSession(false);
    if (sesionEnviosChofer == null || !"1".equals(String.valueOf(sesionEnviosChofer.getAttribute("logueado")))) {
        response.setStatus(401);
        out.print("{\"estado\":\"error\",\"mensaje\":\"Debes iniciar sesión.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    boolean enviosEsAdmin = Boolean.TRUE.equals(sesionEnviosChofer.getAttribute("es_admin"));
    boolean enviosEsChofer = Boolean.TRUE.equals(sesionEnviosChofer.getAttribute("es_chofer"));
    String enviosModo = sesionEnviosChofer.getAttribute("modo_actual") != null
        ? String.valueOf(sesionEnviosChofer.getAttribute("modo_actual")) : "CLIENTE";
    if (enviosEsAdmin || !enviosEsChofer || !"CHOFER".equals(enviosModo)) {
        response.setStatus(403);
        out.print("{\"estado\":\"error\",\"mensaje\":\"Esta operación está disponible únicamente en modo chofer.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    Integer idChoferSesionEnvios = null;
    try { idChoferSesionEnvios = Integer.valueOf(String.valueOf(sesionEnviosChofer.getAttribute("id_usuario"))); }
    catch (Exception e) {
        try { idChoferSesionEnvios = Integer.valueOf(String.valueOf(sesionEnviosChofer.getAttribute("id"))); }
        catch (Exception ignore) {}
    }
    if (idChoferSesionEnvios == null) {
        response.setStatus(401);
        out.print("{\"estado\":\"error\",\"mensaje\":\"No se pudo identificar al chofer de la sesión.\"}");
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }

    String tipoop = request.getParameter("tipo");
    // Siempre se usa el chofer autenticado; se ignora cualquier idchofer del navegador.
    String idChoferParam = String.valueOf(idChoferSesionEnvios);
    String idPedidoParam = request.getParameter("idpedido");
    String motivo = request.getParameter("motivo");
    String latParam = request.getParameter("lat");
    String lngParam = request.getParameter("lng");
    
    Statement st = null;
    PreparedStatement pst = null;
    ResultSet rs = null;
    st = conn.createStatement();
    
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
    
    // Listar envíos del chofer.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            int idChofer = Integer.parseInt(idChoferParam);
            
            String sql = "SELECT p.id_pedido, " +
                         "u.nombre || ' ' || u.apellido as cliente, " +
                         "ep.nombre_estado as estado, " +
                         "ci_origen.nombre_ciudad || ' - ' || b_origen.nombre_barrio as origen, " +
                         "ci_destino.nombre_ciudad || ' - ' || b_destino.nombre_barrio as destino, " +
                         "p.precio_estimado as precio, " +
                         "TO_CHAR(p.fecha_hora_envio, 'YYYY-MM-DD HH24:MI:SS') as fecha_envio, " +
                         "TO_CHAR(p.fecha_hora_envio, 'YYYY-MM-DD') as fecha_iso, " +
                         "p.origen_gps, p.destino_gps, p.fecha_fin_envio, " +
                         "l.monto_liquidar, l.monto_comision, l.porcentaje_comision, l.estado AS estado_liquidacion, l.referencia_transferencia AS referencia_liquidacion, l.fecha_pago AS fecha_pago_liquidacion, " +
                         "EXISTS (SELECT 1 FROM calificaciones cal WHERE cal.id_pedido=p.id_pedido AND cal.calificador_id=p.id_chofer) AS chofer_califico, " +
                         "CASE WHEN p.id_pedido = (" +
                         "SELECT p2.id_pedido FROM pedidos p2 WHERE p2.id_chofer=p.id_chofer " +
                         "AND (p2.id_estado_pedido IN (4,5,3) OR (p2.id_estado_pedido=8 AND p2.fecha_fin_envio IS NULL)) " +
                         "ORDER BY CASE WHEN p2.id_estado_pedido IN (5,3,8) THEN 0 ELSE 1 END, p2.fecha_hora_envio ASC, p2.id_pedido ASC LIMIT 1" +
                         ") THEN TRUE ELSE FALSE END AS es_prioritario " +
                         "FROM pedidos p " +
                         "INNER JOIN usuarios u ON p.id_cliente = u.id_usuario " +
                         "INNER JOIN estados_pedido ep ON p.id_estado_pedido = ep.id_estado_pedido " +
                         "INNER JOIN ciudades ci_origen ON p.origen_ciudad = ci_origen.id_ciudad " +
                         "INNER JOIN barrios b_origen ON p.origen_barrio = b_origen.id_barrio " +
                         "INNER JOIN ciudades ci_destino ON p.destino_ciudad = ci_destino.id_ciudad " +
                         "INNER JOIN barrios b_destino ON p.destino_barrio = b_destino.id_barrio " +
                         "LEFT JOIN liquidaciones_chofer l ON l.id_pedido=p.id_pedido AND l.id_chofer=p.id_chofer " +
                         "WHERE p.id_chofer = " + idChofer + " " +
                         "AND p.id_estado_pedido IN (4, 5, 3, 8, 6, 7) " +
                         "ORDER BY CASE WHEN p.id_estado_pedido IN (4,5,3,8) THEN 0 ELSE 1 END, " +
                         "CASE WHEN p.id_estado_pedido IN (5,3,8) THEN 0 ELSE 1 END, " +
                         "CASE WHEN p.id_estado_pedido IN (4,5,3,8) THEN p.fecha_hora_envio END ASC, " +
                         "COALESCE(p.fecha_fin_envio,p.fecha_creacion) DESC";
            
            rs = st.executeQuery(sql);
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_pedido"));
                obj.put("cliente", rs.getString("cliente") != null ? rs.getString("cliente") : "");
                obj.put("estado", rs.getString("estado") != null ? rs.getString("estado") : "");
                obj.put("origen", rs.getString("origen") != null ? rs.getString("origen") : "");
                obj.put("destino", rs.getString("destino") != null ? rs.getString("destino") : "");
                obj.put("precio", rs.getDouble("precio"));
                obj.put("fecha_envio", rs.getString("fecha_envio") != null ? rs.getString("fecha_envio") : "");
                obj.put("fecha_iso", rs.getString("fecha_iso") != null ? rs.getString("fecha_iso") : "");
                obj.put("origen_gps", rs.getString("origen_gps") != null ? rs.getString("origen_gps") : "");
                obj.put("destino_gps", rs.getString("destino_gps") != null ? rs.getString("destino_gps") : "");
                obj.put("entrega_finalizada", rs.getTimestamp("fecha_fin_envio") != null);
                obj.put("es_prioritario", rs.getBoolean("es_prioritario"));
                obj.put("chofer_califico", rs.getBoolean("chofer_califico"));
                obj.put("monto_liquidar", rs.getObject("monto_liquidar") != null ? rs.getDouble("monto_liquidar") : 0);
                obj.put("monto_comision", rs.getObject("monto_comision") != null ? rs.getDouble("monto_comision") : 0);
                obj.put("porcentaje_comision", rs.getObject("porcentaje_comision") != null ? rs.getDouble("porcentaje_comision") : 30);
                obj.put("estado_liquidacion", rs.getString("estado_liquidacion") != null ? rs.getString("estado_liquidacion") : "");
                obj.put("referencia_liquidacion", rs.getString("referencia_liquidacion") != null ? rs.getString("referencia_liquidacion") : "");
                obj.put("fecha_pago_liquidacion", rs.getTimestamp("fecha_pago_liquidacion") != null ? rs.getTimestamp("fecha_pago_liquidacion").toString() : "");
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    
    // Llegar al origen.
    else if ("llegar_origen".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        JSONObject respuesta = new JSONObject();
        try {
            int idPedido = Integer.parseInt(idPedidoParam);
            int idChofer = Integer.parseInt(idChoferParam);
            
            // Verificar que el pedido pertenezca al chofer
            rs = st.executeQuery(
                "SELECT id_chofer, id_estado_pedido, origen_gps FROM pedidos WHERE id_pedido = " + idPedido
            );
            
            if (!rs.next()) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Pedido no encontrado");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            
            if (rs.getInt("id_chofer") != idChofer) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "No tienes permiso");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            if (!esPedidoPrioritario(conn, idChofer, idPedido)) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Este viaje está programado para después. Debes completar primero el viaje actual de tu agenda.");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
                return;
            }

            
            int estadoActual = rs.getInt("id_estado_pedido");
            if (estadoActual != 4) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "El pedido no está en estado ACEPTADO");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            
            // Verificar proximidad al origen si se proporcionan coordenadas
            if (latParam != null && lngParam != null && !latParam.isEmpty() && !lngParam.isEmpty()) {
                String origenGPS = rs.getString("origen_gps");
                if (origenGPS != null && !origenGPS.isEmpty()) {
                    String[] partes = origenGPS.split(",");
                    if (partes.length == 2) {
                        double latOrigen = Double.parseDouble(partes[0].trim());
                        double lngOrigen = Double.parseDouble(partes[1].trim());
                        double latActual = Double.parseDouble(latParam);
                        double lngActual = Double.parseDouble(lngParam);
                        
                        // Calcular distancia en línea recta (fórmula de Haversine)
                        double distancia = calcularDistancia(latActual, lngActual, latOrigen, lngOrigen);
                        
                        if (distancia > 0.5) {
                            respuesta.put("estado", "error");
                            respuesta.put("mensaje", "Estás a " + String.format("%.2f", distancia) + " km del origen. Debes estar dentro de un radio de 0,5 km.");
                            out.print(respuesta.toString());
                            cerrarRecursos(conn, rs, st, pst);
            return;
                        }
                    }
                }
            }
            
            // CONFIRMADO = 5
            pst = conn.prepareStatement(
                "UPDATE pedidos SET id_estado_pedido = 5 WHERE id_pedido = ? AND id_estado_pedido = 4"
            );
            pst.setInt(1, idPedido);
            pst.executeUpdate();

            respuesta.put("estado", "ok");
            respuesta.put("mensaje", "Llegaste al origen. Puedes iniciar el envío cuando llegue la hora acordada.");
            out.print(respuesta.toString());
            
        } catch (Exception e) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage());
            out.print(respuesta.toString());
            e.printStackTrace();
        }
    }
    
    // Iniciar envío.
    else if ("iniciar_envio".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        JSONObject respuesta = new JSONObject();
        try {
            conn.setAutoCommit(false);
            int idPedido = Integer.parseInt(idPedidoParam);
            int idChofer = Integer.parseInt(idChoferParam);
            
            // Verificar que el pedido pertenezca al chofer
            rs = st.executeQuery(
                "SELECT id_chofer, id_estado_pedido FROM pedidos WHERE id_pedido = " + idPedido
            );
            
            if (!rs.next()) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Pedido no encontrado");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            
            if (rs.getInt("id_chofer") != idChofer) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "No tienes permiso");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            if (!esPedidoPrioritario(conn, idChofer, idPedido)) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Este viaje está programado para después. Debes completar primero el viaje actual de tu agenda.");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
                return;
            }

            
            if (rs.getInt("id_estado_pedido") != 5) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Primero debes confirmar que llegaste al origen");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            
            // Cambiar a EN_CURSO (3)
            // El envío solo puede comenzar en la fecha/hora acordada.
            rs = st.executeQuery("SELECT fecha_hora_envio FROM pedidos WHERE id_pedido = " + idPedido);
            if (!rs.next()) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "No se pudo obtener la fecha del envío");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            Timestamp fechaEnvio = rs.getTimestamp("fecha_hora_envio");
            if (fechaEnvio != null && new java.util.Date().before(fechaEnvio)) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Puedes llegar antes al origen, pero no puedes iniciar el envío antes de la hora acordada: " + fechaEnvio);
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }

            CargaChecklistService.exigirCompleto(conn,idPedido,idChofer,"ORIGEN");

            pst = conn.prepareStatement(
                "UPDATE pedidos SET id_estado_pedido = 3, fecha_inicio_envio = NOW() WHERE id_pedido = ? AND id_estado_pedido = 5"
            );
            pst.setInt(1, idPedido);
            int filasActualizadas = pst.executeUpdate();

            if (filasActualizadas == 0) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "No se pudo iniciar el envio. El pedido ya no esta en CONFIRMADO.");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }

            conn.commit();
            respuesta.put("estado", "ok");
            respuesta.put("estado_pedido", "EN_CURSO");
            respuesta.put("mensaje", "Envio iniciado correctamente");
            out.print(respuesta.toString());
            
        } catch (Exception e) {
            try{conn.rollback();}catch(Exception ignored){}
            if(e instanceof CargaChecklistService.ChecklistPendienteException){respuesta.put("requiere_checklist",true);respuesta.put("fase_checklist",((CargaChecklistService.ChecklistPendienteException)e).fase);}
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage());
            out.print(respuesta.toString());
            e.printStackTrace();
        }
    }
    
    // Llegar al destino.
    // Llegar al destino.
else if ("llegar_destino".equals(tipoop)) {
    response.setContentType("application/json;charset=UTF-8");
    JSONObject respuesta = new JSONObject();
    try {
        int idPedido = Integer.parseInt(idPedidoParam);
        int idChofer = Integer.parseInt(idChoferParam);
        
        // Verificar que el pedido pertenezca al chofer
        rs = st.executeQuery(
            "SELECT id_chofer, id_estado_pedido, destino_gps FROM pedidos WHERE id_pedido = " + idPedido
        );
        
        if (!rs.next()) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "Pedido no encontrado");
            out.print(respuesta.toString());
            cerrarRecursos(conn, rs, st, pst);
            return;
        }
        
        if (rs.getInt("id_chofer") != idChofer) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "No tienes permiso");
            out.print(respuesta.toString());
            cerrarRecursos(conn, rs, st, pst);
            return;
        }
            if (!esPedidoPrioritario(conn, idChofer, idPedido)) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Este viaje está programado para después. Debes completar primero el viaje actual de tu agenda.");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
                return;
            }

        
        if (rs.getInt("id_estado_pedido") != 3) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "El pedido no está en estado EN_CURSO");
            out.print(respuesta.toString());
            cerrarRecursos(conn, rs, st, pst);
            return;
        }
        
        // Verificar proximidad al destino SOLO si se proporcionan coordenadas
        boolean verificarProximidad = false;
        double distancia = 0;
        
        if (latParam != null && lngParam != null && !latParam.isEmpty() && !lngParam.isEmpty()) {
            String destinoGPS = rs.getString("destino_gps");
            if (destinoGPS != null && !destinoGPS.isEmpty()) {
                String[] partes = destinoGPS.split(",");
                if (partes.length == 2) {
                    try {
                        double latDestino = Double.parseDouble(partes[0].trim());
                        double lngDestino = Double.parseDouble(partes[1].trim());
                        double latActual = Double.parseDouble(latParam);
                        double lngActual = Double.parseDouble(lngParam);
                        
                        // Calcular distancia en línea recta
                        distancia = calcularDistancia(latActual, lngActual, latDestino, lngDestino);
                        verificarProximidad = true;
                        
                        if (distancia > 0.5) {
                            respuesta.put("estado", "error");
                            respuesta.put("mensaje", "Estás a " + String.format("%.2f", distancia) + " km del destino. Debes estar dentro de un radio de 0,5 km.");
                            out.print(respuesta.toString());
                            cerrarRecursos(conn, rs, st, pst);
            return;
                        }
                    } catch (NumberFormatException e) {
                        // Si hay error en las coordenadas, no verificar proximidad
                        verificarProximidad = false;
                    }
                }
            }
        }
        
        // Si no se verifica proximidad o la distancia es menor a 1 km, cambiar estado
        // Cambiar a EN_DESTINO (8)
        pst = conn.prepareStatement(
            "UPDATE pedidos SET id_estado_pedido = 8 WHERE id_pedido = ? AND id_estado_pedido = 3"
        );
        pst.setInt(1, idPedido);
        int filasActualizadas = pst.executeUpdate();

        if (filasActualizadas == 0) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "No se pudo marcar EN_DESTINO porque el pedido ya no esta EN_CURSO.");
            out.print(respuesta.toString());
            cerrarRecursos(conn, rs, st, pst);
            return;
        }

        respuesta.put("estado", "ok");
        respuesta.put("estado_pedido", "EN_DESTINO");
        out.print(respuesta.toString());
        
    } catch (Exception e) {
        respuesta.put("estado", "error");
        respuesta.put("mensaje", e.getMessage());
        out.print(respuesta.toString());
        e.printStackTrace();
    }
}
    
    // Finalizar envío.
    else if ("finalizar_envio".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        JSONObject respuesta = new JSONObject();
        try {
            conn.setAutoCommit(false);
            int idPedido = Integer.parseInt(idPedidoParam);
            int idChofer = Integer.parseInt(idChoferParam);
            
            // Verificar que el pedido pertenezca al chofer
            rs = st.executeQuery(
                "SELECT id_chofer, id_estado_pedido FROM pedidos WHERE id_pedido = " + idPedido
            );
            
            if (!rs.next()) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Pedido no encontrado");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            
            if (rs.getInt("id_chofer") != idChofer) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "No tienes permiso");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            if (!esPedidoPrioritario(conn, idChofer, idPedido)) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Este viaje está programado para después. Debes completar primero el viaje actual de tu agenda.");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
                return;
            }

            
            if (rs.getInt("id_estado_pedido") != 8) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Primero debes confirmar que llegaste al destino");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            
            CargaChecklistService.exigirCompleto(conn,idPedido,idChofer,"DESTINO");

            // Fase 7: el chofer solo confirma la ENTREGA física. El pago lo confirma FLETEX.
            pst = conn.prepareStatement(
                "UPDATE pedidos SET fecha_fin_envio = COALESCE(fecha_fin_envio, NOW()) WHERE id_pedido = ? AND id_estado_pedido = 8"
            );
            pst.setInt(1, idPedido);
            if (pst.executeUpdate() != 1) throw new Exception("No se pudo finalizar la entrega.");
            
            conn.commit();
            respuesta.put("estado", "ok");
            respuesta.put("mensaje", "Entrega finalizada. El viaje quedó liberado y el pago será gestionado por FLETEX.");
            respuesta.put("mostrar_calificacion", false);
            out.print(respuesta.toString());
            
        } catch (Exception e) {
            try{conn.rollback();}catch(Exception ignored){}
            if(e instanceof CargaChecklistService.ChecklistPendienteException){respuesta.put("requiere_checklist",true);respuesta.put("fase_checklist",((CargaChecklistService.ChecklistPendienteException)e).fase);}
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage());
            out.print(respuesta.toString());
            e.printStackTrace();
        }
    }
    
    // Cancelar envío.
    else if ("cancelar_envio".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        JSONObject respuesta = new JSONObject();
        try {
            int idPedido = Integer.parseInt(idPedidoParam);
            int idChofer = Integer.parseInt(idChoferParam);
            
            if (motivo == null || motivo.trim().isEmpty()) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "Debes ingresar un motivo");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            
            rs = st.executeQuery(
                "SELECT id_chofer FROM pedidos WHERE id_pedido = " + idPedido
            );
            
            if (!rs.next() || rs.getInt("id_chofer") != idChofer) {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "No tienes permiso");
                out.print(respuesta.toString());
                cerrarRecursos(conn, rs, st, pst);
            return;
            }
            
            pst = conn.prepareStatement(
                "UPDATE pedidos SET id_estado_pedido = 7, cancelado_por = ?, motivo_cancelacion = ? WHERE id_pedido = ?"
            );
            pst.setInt(1, idChofer);
            pst.setString(2, motivo.trim());
            pst.setInt(3, idPedido);
            pst.executeUpdate();
            
            respuesta.put("estado", "ok");
            respuesta.put("mensaje", "Envío cancelado correctamente");
            out.print(respuesta.toString());
            
        } catch (Exception e) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage());
            out.print(respuesta.toString());
            e.printStackTrace();
        }
    }
    
    // Cerrar recursos incluso cuando hubo una salida normal del controlador.
    cerrarRecursos(conn, rs, st, pst);
%>

<%!
    private void cerrarRecursos(java.sql.Connection conexion, java.sql.ResultSet rs,
                                java.sql.Statement st, java.sql.PreparedStatement pst) {
        try { if (rs != null) rs.close(); } catch (Exception ignored) {}
        try { if (st != null) st.close(); } catch (Exception ignored) {}
        try { if (pst != null) pst.close(); } catch (Exception ignored) {}
        try { if (conexion != null && !conexion.isClosed()) conexion.close(); } catch (Exception ignored) {}
    }

    private boolean esPedidoPrioritario(java.sql.Connection conexion, int idChofer, int idPedido) throws java.sql.SQLException {
        java.sql.PreparedStatement ps = null;
        java.sql.ResultSet r = null;
        try {
            ps = conexion.prepareStatement(
                "SELECT id_pedido FROM pedidos WHERE id_chofer=? AND (id_estado_pedido IN (4,5,3) OR (id_estado_pedido=8 AND fecha_fin_envio IS NULL)) " +
                "ORDER BY CASE WHEN id_estado_pedido IN (5,3,8) THEN 0 ELSE 1 END, fecha_hora_envio ASC, id_pedido ASC LIMIT 1"
            );
            ps.setInt(1, idChofer);
            r = ps.executeQuery();
            return r.next() && r.getInt("id_pedido") == idPedido;
        } finally {
            try { if (r != null) r.close(); } catch (Exception ignored) {}
            try { if (ps != null) ps.close(); } catch (Exception ignored) {}
        }
    }

    // Función para calcular distancia en línea recta usando la fórmula de Haversine
    private double calcularDistancia(double lat1, double lng1, double lat2, double lng2) {
        double R = 6371; // Radio de la Tierra en km
        double dLat = Math.toRadians(lat2 - lat1);
        double dLng = Math.toRadians(lng2 - lng1);
        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
                   Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2)) *
                   Math.sin(dLng / 2) * Math.sin(dLng / 2);
        double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
        return R * c;
    }
%>