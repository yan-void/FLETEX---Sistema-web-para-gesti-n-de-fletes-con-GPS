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
    
    // Listar marcas en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_marca, nombre_marca FROM marcas_vehiculo ORDER BY id_marca DESC");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_marca"));
                obj.put("nombre", rs.getString("nombre_marca"));
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Marca\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_marca") + ", \"" + 
                    rs.getString("nombre_marca") + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_marca") + ")'><i class='fas fa-trash'></i></button>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Cargar nueva marca.
    else if ("cargar".equals(tipoop)) {
        String nombre_marca = request.getParameter("nombre_marca");
        
        try {
            // Verificar si ya existe
            rs = st.executeQuery("SELECT COUNT(*) FROM marcas_vehiculo WHERE nombre_marca = '" + nombre_marca + "'");
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("La marca '" + nombre_marca + "' ya está registrada");
            } else {
                st.executeUpdate("INSERT INTO marcas_vehiculo(nombre_marca) VALUES('" + nombre_marca + "')");
                out.print("Marca cargada correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar marca.
    else if ("modificar".equals(tipoop)) {
        String cod_marca = request.getParameter("pk");
        String nombre_marca = request.getParameter("nombre_marca");
        
        try {
            // Verificar si ya existe (excluyendo la actual)
            rs = st.executeQuery("SELECT COUNT(*) FROM marcas_vehiculo WHERE nombre_marca = '" + nombre_marca + "' AND id_marca != " + cod_marca);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("La marca '" + nombre_marca + "' ya está registrada");
            } else {
                st.executeUpdate("UPDATE marcas_vehiculo SET nombre_marca='" + nombre_marca + "' WHERE id_marca=" + cod_marca);
                out.print("Marca modificada correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar marca.
    else if ("eliminar".equals(tipoop)) {
        String cod_marca = request.getParameter("pk");
        try {
            // Verificar si hay modelos asociados
            rs = st.executeQuery("SELECT COUNT(*) FROM modelos_vehiculo WHERE id_marca = " + cod_marca);
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("No se puede eliminar la marca porque tiene modelos asociados");
            } else {
                st.executeUpdate("DELETE FROM marcas_vehiculo WHERE id_marca=" + cod_marca);
                out.print("Marca eliminada correctamente");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>