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
    Statement st = null;
    ResultSet rs = null;
    st = conn.createStatement();
    
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
    
    // Listar modelos en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery(
                "SELECT m.id_modelo, m.nombre_modelo, m.id_marca, ma.nombre_marca " +
                "FROM modelos_vehiculo m " +
                "INNER JOIN marcas_vehiculo ma ON m.id_marca = ma.id_marca " +
                "ORDER BY m.id_modelo DESC"
            );
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_modelo"));
                obj.put("marca", rs.getString("nombre_marca"));
                obj.put("modelo", rs.getString("nombre_modelo"));
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Modelo\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_modelo") + ", " + 
                    rs.getInt("id_marca") + ", \"" + 
                    rs.getString("nombre_modelo") + "\", \"" + 
                    rs.getString("nombre_marca") + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_modelo") + ")'><i class='fas fa-trash'></i></button>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Listar marcas para el select.
    else if ("listar_marcas".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_marca, nombre_marca FROM marcas_vehiculo ORDER BY nombre_marca");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_marca"));
                obj.put("nombre", rs.getString("nombre_marca"));
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
        }
    }
    // Cargar nuevo modelo.
    else if ("cargar".equals(tipoop)) {
        String id_marca = request.getParameter("id_marca");
        String nombre_modelo = request.getParameter("nombre_modelo");
        
        try {
            // Verificar si el modelo ya existe para esa marca
            rs = st.executeQuery("SELECT COUNT(*) FROM modelos_vehiculo WHERE id_marca = " + id_marca + 
                                " AND nombre_modelo = '" + nombre_modelo + "'");
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("El modelo '" + nombre_modelo + "' ya existe para esta marca");
            } else {
                st.executeUpdate("INSERT INTO modelos_vehiculo(id_marca, nombre_modelo) VALUES(" + id_marca + ", '" + nombre_modelo + "')");
                out.print("Modelo cargado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar modelo.
    else if ("modificar".equals(tipoop)) {
        String cod_modelo = request.getParameter("pk");
        String nombre_modelo = request.getParameter("nombre_modelo");
        
        try {
            // Obtener el id_marca actual del modelo
            rs = st.executeQuery("SELECT id_marca FROM modelos_vehiculo WHERE id_modelo = " + cod_modelo);
            rs.next();
            String marcaActual = rs.getString("id_marca");
            
            // Verificar si el modelo ya existe para esa marca (excluyendo el actual)
            rs = st.executeQuery("SELECT COUNT(*) FROM modelos_vehiculo WHERE id_marca = " + marcaActual + 
                                " AND nombre_modelo = '" + nombre_modelo + "' AND id_modelo != " + cod_modelo);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("El modelo '" + nombre_modelo + "' ya existe para esta marca");
            } else {
                st.executeUpdate("UPDATE modelos_vehiculo SET nombre_modelo='" + nombre_modelo + "' WHERE id_modelo=" + cod_modelo);
                out.print("Modelo modificado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar modelo.
    else if ("eliminar".equals(tipoop)) {
        String cod_modelo = request.getParameter("pk");
        try {
            // Verificar si hay vehículos asociados
            rs = st.executeQuery("SELECT COUNT(*) FROM vehiculos WHERE id_modelo = " + cod_modelo);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("No se puede eliminar el modelo porque tiene vehículos asociados");
            } else {
                st.executeUpdate("DELETE FROM modelos_vehiculo WHERE id_modelo=" + cod_modelo);
                out.print("Modelo eliminado correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>