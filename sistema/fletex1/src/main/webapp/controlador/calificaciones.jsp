<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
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

    HttpSession sesionCalificacion = request.getSession(false);
    JSONObject respuesta = new JSONObject();
    if (sesionCalificacion == null || !"1".equals(String.valueOf(sesionCalificacion.getAttribute("logueado")))) {
        response.setStatus(401);
        respuesta.put("estado", "error");
        respuesta.put("mensaje", "Debes iniciar sesión.");
        out.print(respuesta.toString());
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    if (Boolean.TRUE.equals(sesionCalificacion.getAttribute("es_admin"))) {
        response.setStatus(403);
        respuesta.put("estado", "error");
        respuesta.put("mensaje", "La cuenta administradora no puede calificar pedidos.");
        out.print(respuesta.toString());
        try { if (conn != null) conn.close(); } catch (Exception ignore) {}
        return;
    }
    Integer usuarioSesionCalificacion = null;
    try { usuarioSesionCalificacion = Integer.valueOf(String.valueOf(sesionCalificacion.getAttribute("id_usuario"))); }
    catch (Exception e) {
        try { usuarioSesionCalificacion = Integer.valueOf(String.valueOf(sesionCalificacion.getAttribute("id"))); }
        catch (Exception ignore) {}
    }
    String modoCalificacion = sesionCalificacion.getAttribute("modo_actual") != null
        ? String.valueOf(sesionCalificacion.getAttribute("modo_actual")) : "CLIENTE";

    String tipoop = request.getParameter("tipo");
    PreparedStatement pst = null;
    ResultSet rs = null;
    boolean transaccionIniciada = false;

    try {
        if (!"guardar_calificacion".equals(tipoop)) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "Operación no válida");
            out.print(respuesta.toString());
            return;
        }

        int idPedido = Integer.parseInt(request.getParameter("idpedido"));
        int puntuacion = Integer.parseInt(request.getParameter("puntuacion"));
        String comentario = request.getParameter("comentario");
        String tipoCalificador = request.getParameter("tipo_calificador");

        if (puntuacion < 1 || puntuacion > 5) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "La puntuación debe estar entre 1 y 5");
            out.print(respuesta.toString());
            return;
        }

        // Todo el guardado se realiza como una sola transacción:
        // 1) guardar la calificación y 2) actualizar el promedio del usuario calificado.
        conn.setAutoCommit(false);
        transaccionIniciada = true;

        pst = conn.prepareStatement(
            "SELECT id_cliente, id_chofer, id_estado_pedido FROM pedidos WHERE id_pedido = ?"
        );
        pst.setInt(1, idPedido);
        rs = pst.executeQuery();

        if (!rs.next()) {
            conn.rollback();
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "Pedido no encontrado");
            out.print(respuesta.toString());
            return;
        }

        int idCliente = rs.getInt("id_cliente");
        int idChofer = rs.getInt("id_chofer");
        boolean choferNulo = rs.wasNull();
        int idEstado = rs.getInt("id_estado_pedido");

        if (idEstado != 6) {
            conn.rollback();
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "El pedido debe estar PAGADO antes de calificar");
            out.print(respuesta.toString());
            return;
        }
        if (choferNulo) {
            conn.rollback();
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "El pedido no tiene chofer asignado");
            out.print(respuesta.toString());
            return;
        }

        int calificadorId;
        int calificadoId;
        if ("cliente".equalsIgnoreCase(tipoCalificador)) {
            // Cliente -> Chofer
            calificadorId = idCliente;
            calificadoId = idChofer;
        } else if ("chofer".equalsIgnoreCase(tipoCalificador)) {
            // Chofer -> Cliente
            calificadorId = idChofer;
            calificadoId = idCliente;
        } else {
            conn.rollback();
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "Tipo de calificador inválido");
            out.print(respuesta.toString());
            return;
        }

        // La identidad del calificador y el modo deben coincidir con la sesión.
        boolean modoValido = ("cliente".equalsIgnoreCase(tipoCalificador) && "CLIENTE".equals(modoCalificacion))
                           || ("chofer".equalsIgnoreCase(tipoCalificador) && "CHOFER".equals(modoCalificacion));
        if (usuarioSesionCalificacion == null || usuarioSesionCalificacion.intValue() != calificadorId || !modoValido) {
            conn.rollback();
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "No tienes permiso para realizar esta calificación.");
            out.print(respuesta.toString());
            return;
        }

        try { rs.close(); } catch (Exception ignored) {}
        rs = null;
        try { pst.close(); } catch (Exception ignored) {}
        pst = null;

        // Una calificación por participante y por pedido.
        pst = conn.prepareStatement(
            "SELECT 1 FROM calificaciones WHERE id_pedido = ? AND calificador_id = ?"
        );
        pst.setInt(1, idPedido);
        pst.setInt(2, calificadorId);
        rs = pst.executeQuery();
        if (rs.next()) {
            conn.rollback();
            respuesta.put("estado", "error");
            respuesta.put("mensaje", "Ya realizaste tu calificación para este pedido");
            out.print(respuesta.toString());
            return;
        }

        try { rs.close(); } catch (Exception ignored) {}
        rs = null;
        try { pst.close(); } catch (Exception ignored) {}
        pst = null;

        pst = conn.prepareStatement(
            "INSERT INTO calificaciones " +
            "(id_pedido, calificador_id, calificado_id, puntuacion, comentario) " +
            "VALUES (?, ?, ?, ?, ?)"
        );
        pst.setInt(1, idPedido);
        pst.setInt(2, calificadorId);
        pst.setInt(3, calificadoId);
        pst.setInt(4, puntuacion);
        pst.setString(5, comentario != null ? comentario.trim() : "");
        pst.executeUpdate();

        try { pst.close(); } catch (Exception ignored) {}
        pst = null;

        // Recalcular el promedio SOLO con las calificaciones recibidas por esa persona.
        // Ejemplo: 5, 4 y 3 => 4.00.
        pst = conn.prepareStatement(
            "UPDATE usuarios u " +
            "SET puntuacion = (" +
            "    SELECT ROUND(AVG(c.puntuacion)::numeric, 2) " +
            "    FROM calificaciones c " +
            "    WHERE c.calificado_id = u.id_usuario" +
            ") " +
            "WHERE u.id_usuario = ?"
        );
        pst.setInt(1, calificadoId);
        pst.executeUpdate();

        try { pst.close(); } catch (Exception ignored) {}
        pst = null;

        // Leer el promedio que quedó guardado para devolverlo a la interfaz.
        pst = conn.prepareStatement("SELECT puntuacion FROM usuarios WHERE id_usuario = ?");
        pst.setInt(1, calificadoId);
        rs = pst.executeQuery();
        double nuevoPromedio = 5.0;
        if (rs.next()) {
            nuevoPromedio = rs.getDouble("puntuacion");
        }

        conn.commit();
        transaccionIniciada = false;

        respuesta.put("estado", "ok");
        respuesta.put("mensaje", "Calificación guardada correctamente");
        respuesta.put("calificado_id", calificadoId);
        respuesta.put("nuevo_promedio", nuevoPromedio);
        out.print(respuesta.toString());

    } catch (SQLException e) {
        try {
            if (transaccionIniciada && conn != null) conn.rollback();
        } catch (Exception ignored) {}

        respuesta = new JSONObject();
        respuesta.put("estado", "error");
        if ("23505".equals(e.getSQLState())) {
            respuesta.put("mensaje", "Ya existe una calificación de este usuario para el pedido.");
        } else {
            respuesta.put("mensaje", e.getMessage() != null ? e.getMessage() : "Error de base de datos");
        }
        out.print(respuesta.toString());
        e.printStackTrace();
    } catch (Exception e) {
        try {
            if (transaccionIniciada && conn != null) conn.rollback();
        } catch (Exception ignored) {}

        respuesta = new JSONObject();
        respuesta.put("estado", "error");
        respuesta.put("mensaje", e.getMessage() != null ? e.getMessage() : "Error al guardar la calificación");
        out.print(respuesta.toString());
        e.printStackTrace();
    } finally {
        try { if (rs != null) rs.close(); } catch (Exception ignored) {}
        try { if (pst != null) pst.close(); } catch (Exception ignored) {}
        try {
            if (conn != null && !conn.isClosed()) {
                try { conn.setAutoCommit(true); } catch (Exception ignored) {}
                conn.close();
            }
        } catch (Exception ignored) {}
    }
%>
