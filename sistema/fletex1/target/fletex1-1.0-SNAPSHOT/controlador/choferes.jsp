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
    
    // Listar choferes en formato json.
    if ("listar".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery(
                "SELECT c.id_chofer, c.licencia, c.disponible, " +
                "u.id_usuario, u.nombre, u.apellido, u.telefono, u.puntuacion, u.documento " +
                "FROM choferes c " +
                "INNER JOIN usuarios u ON c.id_chofer = u.id_usuario " +
                "ORDER BY c.id_chofer DESC"
            );
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_chofer"));
                obj.put("nombre_completo", rs.getString("nombre") + " " + rs.getString("apellido"));
                obj.put("telefono", rs.getString("telefono") != null ? rs.getString("telefono") : "");
                obj.put("licencia", rs.getString("licencia"));
                String documento = rs.getString("documento");
                documento = documento == null ? "" : documento.trim();
                obj.put("documento", documento.isEmpty() ? "Sin documento" : documento);
                obj.put("disponible", rs.getBoolean("disponible") ? "<span class='badge badge-success'>Sí</span>" : "<span class='badge badge-danger'>No</span>");
                obj.put("puntuacion", rs.getDouble("puntuacion"));
                String licenciaJs = (rs.getString("licencia") == null ? "" : rs.getString("licencia")).replace("\\", "\\\\").replace("\"", "\\\"").replace("'", "\\'");
                String documentoJs = (documento.isEmpty()?"Sin documento":documento).replace("\\", "\\\\").replace("\"", "\\\"").replace("'", "\\'");
                String nombreJs = (rs.getString("nombre") + " " + rs.getString("apellido")).replace("\\", "\\\\").replace("\"", "\\\"").replace("'", "\\'");
                String telefonoJs = (rs.getString("telefono") != null ? rs.getString("telefono") : "").replace("\\", "\\\\").replace("\"", "\\\"").replace("'", "\\'");
                obj.put("accion", 
                    "<button type='button' class='btn btn-warning btn-sm' data-toggle='modal' data-target='#exampleModal' " +
                    "onclick='titulo(\"Editar Chofer\", \"modificar\", \"Modificar\"); rellenar(" + 
                    rs.getInt("id_chofer") + ", " + 
                    rs.getInt("id_usuario") + ", \"" + 
                    licenciaJs + "\", \"" + 
                    documentoJs + "\", " + 
                    rs.getBoolean("disponible") + ", \"" + 
                    nombreJs + "\", \"" + 
                    telefonoJs + "\", " + 
                    rs.getDouble("puntuacion") + ")'><i class='fas fa-edit'></i></button> " +
                    "<button type='button' class='btn btn-danger btn-sm' data-toggle='modal' data-target='#exampleModalE' " +
                    "onclick='bntdelete(" + rs.getInt("id_chofer") + ")'><i class='fas fa-trash'></i></button> " +
                    "<button type='button' class='btn btn-dark btn-sm' title='Ver datos bancarios' onclick='verDatosBancarios(" + rs.getInt("id_chofer") + ")'><i class='fas fa-university text-warning'></i></button> " +
                    "<a class='fletex-report-action' target='_blank' title='Ver reporte detallado' href='controlador/reporte_admin.jsp?tipo=chofer_detalle&id=" + rs.getInt("id_chofer") + "'><i class='fas fa-file-alt'></i></a>"
                );
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
            e.printStackTrace();
        }
    }
    // Listar usuarios disponibles en formato json.
    else if ("listar_usuarios_disponibles".equals(tipoop)) {
        JSONArray jsonArray = new JSONArray();
        try {
            rs = st.executeQuery(
                "SELECT id_usuario, nombre, apellido, documento " +
                "FROM usuarios " +
                "WHERE es_chofer = false AND es_admin = false " +
                "AND id_usuario NOT IN (SELECT id_chofer FROM choferes) " +
                "ORDER BY nombre, apellido"
            );
            while (rs.next()) {
                JSONObject obj = new JSONObject();
                obj.put("id", rs.getInt("id_usuario"));
                obj.put("nombre", rs.getString("nombre") + " " + rs.getString("apellido"));String doc=rs.getString("documento");obj.put("documento",doc==null?"":doc);
                jsonArray.put(obj);
            }
            out.print(jsonArray.toString());
        } catch (Exception e) {
            out.print("[]");
        }
    }
    // CONSULTAR DATOS BANCARIOS DEL CHOFER (solo administrador)
    else if ("datos_bancarios".equals(tipoop)) {
        JSONObject obj = new JSONObject();
        try {
            HttpSession sa = request.getSession(false);
            boolean esAdmin = sa != null && Boolean.TRUE.equals(sa.getAttribute("es_admin"));
            if (!esAdmin) {
                obj.put("ok", false);
                obj.put("mensaje", "No tienes permisos para consultar esta información.");
                out.print(obj.toString());
            } else {
                int idChofer = Integer.parseInt(request.getParameter("id_chofer"));
                PreparedStatement psBanco = conn.prepareStatement(
                    "SELECT u.nombre,u.apellido,cb.banco,cb.numero_cuenta,cb.titular " +
                    "FROM choferes c INNER JOIN usuarios u ON u.id_usuario=c.id_chofer " +
                    "LEFT JOIN cuentas_bancarias_chofer cb ON cb.id_chofer=c.id_chofer " +
                    "WHERE c.id_chofer=?"
                );
                psBanco.setInt(1, idChofer);
                ResultSet rb = psBanco.executeQuery();
                if (rb.next()) {
                    obj.put("ok", true);
                    obj.put("chofer", rb.getString("nombre") + " " + rb.getString("apellido"));
                    String banco = rb.getString("banco");
                    obj.put("registrada", banco != null);
                    obj.put("banco", banco != null ? banco : "");
                    obj.put("numero_cuenta", rb.getString("numero_cuenta") != null ? rb.getString("numero_cuenta") : "");
                    obj.put("titular", rb.getString("titular") != null ? rb.getString("titular") : "");
                } else {
                    obj.put("ok", false);
                    obj.put("mensaje", "No se encontró el chofer.");
                }
                rb.close();
                psBanco.close();
                out.print(obj.toString());
            }
        } catch (Exception e) {
            obj.put("ok", false);
            obj.put("mensaje", "No se pudieron consultar los datos bancarios.");
            out.print(obj.toString());
        }
    }
    // Cargar nuevo chofer.
    else if ("cargar".equals(tipoop)) {
        String id_usuario = request.getParameter("id_usuario");
        String licencia = request.getParameter("licencia");
        
        try {
            // Verificar licencia única
            rs = st.executeQuery("SELECT COUNT(*) FROM choferes WHERE licencia = '" + licencia + "'");
            rs.next();
            if (rs.getInt(1) > 0) {
                out.print("La licencia ya está registrada");
            } else {
                PreparedStatement pu=conn.prepareStatement("SELECT documento FROM usuarios WHERE id_usuario=?");pu.setInt(1,Integer.parseInt(id_usuario));ResultSet ru=pu.executeQuery();
                if(!ru.next()){out.print("No se encontró el usuario");} else {
                    String documento=ru.getString("documento");
                    if(documento==null||documento.trim().isEmpty()){out.print("El usuario debe registrar un documento antes de ser chofer.");}
                    else {
                        PreparedStatement pi=conn.prepareStatement("INSERT INTO choferes(id_chofer,licencia,disponible) VALUES(?,?,true)");
                        pi.setInt(1,Integer.parseInt(id_usuario));pi.setString(2,licencia);pi.executeUpdate();pi.close();
                        PreparedStatement pe=conn.prepareStatement("UPDATE usuarios SET es_chofer=true WHERE id_usuario=?");pe.setInt(1,Integer.parseInt(id_usuario));pe.executeUpdate();pe.close();
                        out.print("Chofer cargado correctamente");
                    }
                }
                ru.close();pu.close();
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Modificar chofer.
    else if ("modificar".equals(tipoop)) {
        String cod_chofer = request.getParameter("pk");
        String licencia = request.getParameter("licencia");
        String disponible = request.getParameter("disponible");
        
        try {
            String updateQuery = "UPDATE choferes SET ";
            boolean hayCampos = false;
            
            if (licencia != null && !licencia.trim().isEmpty()) {
                updateQuery += "licencia='" + licencia + "'";
                hayCampos = true;
            }
            if (disponible != null && !disponible.isEmpty()) {
                if (hayCampos) updateQuery += ", ";
    
                // Convertir explícitamente a boolean
                boolean disponibleBoolean = "true".equals(disponible);
    
                updateQuery += "disponible=" + disponibleBoolean;
                hayCampos = true;
            }
            
            if (hayCampos) {
                updateQuery += " WHERE id_chofer=" + cod_chofer;
                st.executeUpdate(updateQuery);
                out.print("Chofer modificado correctamente");
            } else {
                out.print("No se realizaron cambios");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
    // Eliminar chofer.
    else if ("eliminar".equals(tipoop)) {
        String cod_chofer = request.getParameter("pk");
        try {
            // Obtener el id_usuario antes de eliminar
            rs = st.executeQuery("SELECT id_chofer FROM choferes WHERE id_chofer=" + cod_chofer);
            if (rs.next()) {
                int idUsuario = rs.getInt("id_chofer");
                st.executeUpdate("DELETE FROM choferes WHERE id_chofer=" + cod_chofer);
                st.executeUpdate("UPDATE usuarios SET es_chofer = false WHERE id_usuario=" + idUsuario);
                out.print("Chofer eliminado correctamente");
            } else {
                out.print("No se encontró el chofer");
            }
        } catch (Exception e) {
            out.print("Error: " + e.getMessage());
        }
    }
%>