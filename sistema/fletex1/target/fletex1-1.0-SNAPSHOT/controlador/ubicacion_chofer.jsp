<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="org.json.JSONObject"%>
<%@page import="java.util.concurrent.ConcurrentHashMap"%>

<%
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
%>
<%
    HttpSession sesionUbicacion = request.getSession(false);
    if (sesionUbicacion == null || !"1".equals(String.valueOf(sesionUbicacion.getAttribute("logueado")))) {
        response.setStatus(401);
        out.print("{\"estado\":\"error\",\"mensaje\":\"Debes iniciar sesión.\"}");
        return;
    }
    boolean ubicacionEsAdmin = Boolean.TRUE.equals(sesionUbicacion.getAttribute("es_admin"));
    if (ubicacionEsAdmin) {
        response.setStatus(403);
        out.print("{\"estado\":\"error\",\"mensaje\":\"La cuenta administradora no puede utilizar el seguimiento operativo.\"}");
        return;
    }
    Integer idUsuarioUbicacion = null;
    try { idUsuarioUbicacion = Integer.valueOf(String.valueOf(sesionUbicacion.getAttribute("id_usuario"))); }
    catch (Exception e) {
        try { idUsuarioUbicacion = Integer.valueOf(String.valueOf(sesionUbicacion.getAttribute("id"))); }
        catch (Exception ignore) {}
    }

%>
<%@ include file="conexion.jsp" %>
<%
    // Conexion del mismo FLETEX, a la misma base de datos que la API movil.
    // El archivo conexion.jsp ya define la variable conn.

    // Mapa estático para guardar ubicaciones en memoria
    ConcurrentHashMap<Integer, JSONObject> ubicaciones = 
        (ConcurrentHashMap<Integer, JSONObject>) application.getAttribute("ubicacionesChoferes");
    
    if (ubicaciones == null) {
        ubicaciones = new ConcurrentHashMap<>();
        application.setAttribute("ubicacionesChoferes", ubicaciones);
    }
    
    String tipoop = request.getParameter("tipo");
    
    // ============ ACTUALIZAR UBICACIÓN (Chofer) ============
    if ("actualizar_ubicacion".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        JSONObject respuesta = new JSONObject();
        
        try {
            int idPedido = Integer.parseInt(request.getParameter("idpedido"));
            if (!Boolean.TRUE.equals(sesionUbicacion.getAttribute("es_chofer")) ||
                !"CHOFER".equals(String.valueOf(sesionUbicacion.getAttribute("modo_actual"))) ||
                idUsuarioUbicacion == null) {
                throw new Exception("Debes estar en modo chofer para actualizar la ubicación.");
            }
            int idChofer = idUsuarioUbicacion;
            double lat = Double.parseDouble(request.getParameter("lat"));
            double lng = Double.parseDouble(request.getParameter("lng"));
            String nombreChofer = request.getParameter("nombreChofer") != null ? request.getParameter("nombreChofer") : "Chofer";
            
            if (!Double.isFinite(lat) || !Double.isFinite(lng)
                    || Math.abs(lat) > 90 || Math.abs(lng) > 180) {
                throw new Exception("Coordenadas GPS invalidas.");
            }

            // VALIDAR: solo el chofer asignado a este pedido puede publicar ubicacion.
            try (java.sql.PreparedStatement validar = conn.prepareStatement(
                    "SELECT id_pedido FROM pedidos WHERE id_pedido=? AND id_chofer=?")) {
                validar.setInt(1, idPedido);
                validar.setInt(2, idChofer);
                try (java.sql.ResultSet ver = validar.executeQuery()) {
                    if (!ver.next()) {
                        response.setStatus(403);
                        throw new Exception("El pedido no esta asignado a este chofer.");
                    }
                }
            }

            // NUEVO: guardar la misma posicion para el seguimiento de Flutter.
            // Se ejecuta ANTES de confirmar al simulador que se guardo correctamente.
            try (java.sql.PreparedStatement guardar = conn.prepareStatement(
                    "INSERT INTO seguimiento_ubicacion " +
                    "(id_pedido,id_chofer,latitud,longitud) VALUES (?,?,?,?)")) {
                guardar.setInt(1, idPedido);
                guardar.setInt(2, idChofer);
                guardar.setDouble(3, lat);
                guardar.setDouble(4, lng);
                guardar.executeUpdate();
            }

            JSONObject ubicacion = new JSONObject();
            ubicacion.put("lat", lat);
            ubicacion.put("lng", lng);
            ubicacion.put("timestamp", System.currentTimeMillis());
            ubicacion.put("nombreChofer", nombreChofer);
            ubicacion.put("idChofer", idChofer);
            
            ubicaciones.put(idPedido, ubicacion);
            
            respuesta.put("estado", "ok");
            respuesta.put("mensaje", "Ubicación actualizada");
            out.print(respuesta.toString());
            
        } catch (Exception e) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage());
            out.print(respuesta.toString());
            e.printStackTrace();
        }
    }
    
    // ============ OBTENER UBICACIÓN (Cliente) ============
    else if ("obtener_ubicacion".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        JSONObject respuesta = new JSONObject();
        
        try {
            int idPedido = Integer.parseInt(request.getParameter("idpedido"));
            
            JSONObject ubicacion = ubicaciones.get(idPedido);
            
            if (ubicacion != null) {
                long tiempoTranscurrido = System.currentTimeMillis() - ubicacion.getLong("timestamp");
                boolean esReciente = tiempoTranscurrido < 30000;
                
                respuesta.put("estado", "ok");
                respuesta.put("lat", ubicacion.getDouble("lat"));
                respuesta.put("lng", ubicacion.getDouble("lng"));
                respuesta.put("timestamp", ubicacion.getLong("timestamp"));
                respuesta.put("es_reciente", esReciente);
                respuesta.put("nombre_chofer", ubicacion.getString("nombreChofer"));
            } else {
                respuesta.put("estado", "error");
                respuesta.put("mensaje", "No hay ubicación disponible");
            }
            out.print(respuesta.toString());
            
        } catch (Exception e) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage());
            out.print(respuesta.toString());
            e.printStackTrace();
        }
    }
    
    // ============ LIMPIAR UBICACIÓN ============
    else if ("limpiar_ubicacion".equals(tipoop)) {
        response.setContentType("application/json;charset=UTF-8");
        JSONObject respuesta = new JSONObject();
        
        try {
            int idPedido = Integer.parseInt(request.getParameter("idpedido"));
            ubicaciones.remove(idPedido);
            
            respuesta.put("estado", "ok");
            respuesta.put("mensaje", "Ubicación eliminada");
            out.print(respuesta.toString());
            
        } catch (Exception e) {
            respuesta.put("estado", "error");
            respuesta.put("mensaje", e.getMessage());
            out.print(respuesta.toString());
            e.printStackTrace();
        }
    }
    try { if (conn != null && !conn.isClosed()) conn.close(); }
    catch (Exception cierreError) { application.log("Error cerrando conexion GPS", cierreError); }
%>