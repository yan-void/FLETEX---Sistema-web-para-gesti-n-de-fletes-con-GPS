<%@page contentType="application/json; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="org.json.JSONArray"%>
<%@page import="org.json.JSONObject"%>
<%
request.setCharacterEncoding("UTF-8");
response.setCharacterEncoding("UTF-8");
%>
<%
// Control de acceso para operaciones administrativas.
HttpSession seguridadAdmin = request.getSession(false);
if (seguridadAdmin == null || !"1".equals(String.valueOf(seguridadAdmin.getAttribute("logueado"))) || !Boolean.TRUE.equals(seguridadAdmin.getAttribute("es_admin"))) {
    response.setStatus(seguridadAdmin == null ? 401 : 403);
    out.print("{\"error\":\"Acceso administrativo no autorizado.\"}");
    return;
}
%>
<%@ include file="conexion.jsp" %>

<%
    String tipoop = request.getParameter("tipo");
    String nombre_estado = request.getParameter("nombre_estado");
    String cod_estado_pedido = request.getParameter("pk");

    Statement st = null;
    ResultSet rs = null;
    st = conn.createStatement();
    
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
    
    // Listar estados de pedido en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_estado_pedido, nombre_estado FROM estados_pedido ORDER BY id_estado_pedido DESC");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                String nombreEstado = rs.getString("nombre_estado");
                
                obj.put("id", rs.getInt("id_estado_pedido"));
                obj.put("nombre", nombreEstado);
                
                // Escapar comillas simples para el botón
                String nombreEscapado = nombreEstado.replace("'", "\\'");
                
                // Solo botones de editar y eliminar.
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Estado de Pedido\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_estado_pedido") + ", \"" + nombreEscapado + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_estado_pedido") + ")'><i class='fas fa-trash'></i></button>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Cargar nuevo estado de pedido.
    else if ("cargar".equals(tipoop)) {
        try {
            // Validaciones básicas
            if (nombre_estado == null || nombre_estado.trim().isEmpty()) {
                out.print("El nombre del estado es obligatorio");
            } else {
                // Verificar si el estado ya existe
                rs = st.executeQuery("SELECT COUNT(*) FROM estados_pedido WHERE nombre_estado = '" + nombre_estado + "'");
                rs.next();
                if (rs.getInt(1) > 0) {
                    out.print("El estado '" + nombre_estado + "' ya está registrado");
                } else {
                    // Insertar nuevo estado
                    st.executeUpdate("INSERT INTO estados_pedido(nombre_estado) VALUES('" + nombre_estado + "')");
                    out.print("Estado de pedido cargado correctamente");
                }
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar estado de pedido.
    else if ("modificar".equals(tipoop)) {
        try {
            if (nombre_estado == null || nombre_estado.trim().isEmpty()) {
                out.print("El nombre del estado es obligatorio");
            } else {
                // Verificar si el estado ya existe (excluyendo el actual)
                rs = st.executeQuery("SELECT COUNT(*) FROM estados_pedido WHERE nombre_estado = '" + nombre_estado + "' AND id_estado_pedido != " + cod_estado_pedido);
                rs.next();
                if (rs.getInt(1) > 0) {
                    out.print("El estado '" + nombre_estado + "' ya está registrado");
                } else {
                    // Actualizar estado
                    st.executeUpdate("UPDATE estados_pedido SET nombre_estado='" + nombre_estado + "' WHERE id_estado_pedido=" + cod_estado_pedido);
                    out.print("Estado de pedido modificado correctamente");
                }
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar estado de pedido.
    else if ("eliminar".equals(tipoop)) {
        try {
            // Verificar si hay pedidos asociados a este estado
            try {
                rs = st.executeQuery("SELECT COUNT(*) FROM pedidos WHERE id_estado_pedido = " + cod_estado_pedido);
                rs.next();
                if (rs.getInt(1) > 0) {
                    out.print("No se puede eliminar el estado porque tiene pedidos asociados");
                    return;
                }
            } catch (Exception e) {
                // La tabla pedidos no existe, ignorar esta validación
                System.out.println("Tabla pedidos no existe, omitiendo validación");
            }
            
            st.executeUpdate("DELETE FROM estados_pedido WHERE id_estado_pedido=" + cod_estado_pedido);
            out.print("Estado de pedido eliminado correctamente");
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>