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
    String nombre_metodo = request.getParameter("nombre_metodo");
    String cod_metodo_pago = request.getParameter("pk");

    Statement st = null;
    ResultSet rs = null;
    st = conn.createStatement();
    
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
    
    // Listar métodos de pago en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery("SELECT id_metodo_pago, nombre_metodo FROM metodos_pago ORDER BY id_metodo_pago DESC");
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                String nombreMetodo = rs.getString("nombre_metodo");
                
                obj.put("id", rs.getInt("id_metodo_pago"));
                obj.put("nombre", nombreMetodo);
                
                // Escapar comillas simples para el botón
                String nombreEscapado = nombreMetodo.replace("'", "\\'");
                
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Método de Pago\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_metodo_pago") + ", \"" + nombreEscapado + "\")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_metodo_pago") + ")'><i class='fas fa-trash'></i></button>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Cargar nuevo método de pago.
    else if ("cargar".equals(tipoop)) {
        try {
            // Validaciones básicas
            if (nombre_metodo == null || nombre_metodo.trim().isEmpty()) {
                out.print("El nombre del método de pago es obligatorio");
            } else {
                // Verificar si el método de pago ya existe
                rs = st.executeQuery("SELECT COUNT(*) FROM metodos_pago WHERE nombre_metodo = '" + nombre_metodo + "'");
                rs.next();
                if (rs.getInt(1) > 0) {
                    out.print("El método de pago '" + nombre_metodo + "' ya está registrado");
                } else {
                    // Insertar nuevo método de pago
                    st.executeUpdate("INSERT INTO metodos_pago(nombre_metodo) VALUES('" + nombre_metodo + "')");
                    out.print("Método de pago cargado correctamente");
                }
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar método de pago.
    else if ("modificar".equals(tipoop)) {
        try {
            if (nombre_metodo == null || nombre_metodo.trim().isEmpty()) {
                out.print("El nombre del método de pago es obligatorio");
            } else {
                // Verificar si el método de pago ya existe (excluyendo el actual)
                rs = st.executeQuery("SELECT COUNT(*) FROM metodos_pago WHERE nombre_metodo = '" + nombre_metodo + "' AND id_metodo_pago != " + cod_metodo_pago);
                rs.next();
                if (rs.getInt(1) > 0) {
                    out.print("El método de pago '" + nombre_metodo + "' ya está registrado");
                } else {
                    // Actualizar método de pago
                    st.executeUpdate("UPDATE metodos_pago SET nombre_metodo='" + nombre_metodo + "' WHERE id_metodo_pago=" + cod_metodo_pago);
                    out.print("Método de pago modificado correctamente");
                }
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar método de pago.
    else if ("eliminar".equals(tipoop)) {
        try {
            // Verificar si hay pagos asociados a este método de pago
            try {
                rs = st.executeQuery("SELECT COUNT(*) FROM pagos WHERE id_metodo_pago = " + cod_metodo_pago);
                rs.next();
                if (rs.getInt(1) > 0) {
                    out.print("No se puede eliminar el método de pago porque tiene pagos asociados");
                    return;
                }
            } catch (Exception e) {
                // La tabla pagos no existe, ignorar esta validación
                System.out.println("Tabla pagos no existe, omitiendo validación");
            }
            
            st.executeUpdate("DELETE FROM metodos_pago WHERE id_metodo_pago=" + cod_metodo_pago);
            out.print("Método de pago eliminado correctamente");
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>