<%@page contentType="application/pdf" pageEncoding="UTF-8"%>
<%@page import="net.sf.jasperreports.engine.*"%>
<%@page import="java.sql.*"%>
<%@page import="java.util.*"%>
<%@page import="java.io.*"%>
<%
    Connection cn = null;
    try {
        request.setCharacterEncoding("UTF-8");
        HttpSession sesionAdmin = request.getSession(false);
        if (sesionAdmin == null || !"1".equals(String.valueOf(sesionAdmin.getAttribute("logueado")))) {
            response.reset();
            response.setContentType("text/plain;charset=UTF-8");
            response.setStatus(401);
            out.print("Debes iniciar sesión para acceder a los reportes.");
            return;
        }
        if (!Boolean.TRUE.equals(sesionAdmin.getAttribute("es_admin"))) {
            response.reset();
            response.setContentType("text/plain;charset=UTF-8");
            response.setStatus(403);
            out.print("Este reporte está disponible únicamente para administradores.");
            return;
        }

        String tipo = request.getParameter("tipo");
        if (tipo == null) tipo = "";

        Map<String, String> archivos = new HashMap<String, String>();
        archivos.put("usuarios_general", "admin_usuarios_general.jrxml");
        archivos.put("usuario_detalle", "admin_usuario_detalle.jrxml");
        archivos.put("choferes_general", "admin_choferes_general.jrxml");
        archivos.put("chofer_detalle", "admin_chofer_detalle.jrxml");
        archivos.put("vehiculos_general", "admin_vehiculos_general.jrxml");
        archivos.put("vehiculo_detalle", "admin_vehiculo_detalle.jrxml");
        archivos.put("pagos_general", "admin_pagos_general.jrxml");
        archivos.put("liquidaciones_general", "admin_liquidaciones_general.jrxml");

        Map<String, String> nombres = new HashMap<String, String>();
        nombres.put("usuarios_general", "Fletex_Usuarios_General.pdf");
        nombres.put("usuario_detalle", "Fletex_Usuario_Detalle.pdf");
        nombres.put("choferes_general", "Fletex_Choferes_General.pdf");
        nombres.put("chofer_detalle", "Fletex_Chofer_Detalle.pdf");
        nombres.put("vehiculos_general", "Fletex_Vehiculos_General.pdf");
        nombres.put("vehiculo_detalle", "Fletex_Vehiculo_Detalle.pdf");
        nombres.put("pagos_general", "Fletex_Pagos_Clientes.pdf");
        nombres.put("liquidaciones_general", "Fletex_Liquidaciones_Choferes.pdf");

        if (!archivos.containsKey(tipo)) {
            response.reset();
            response.setContentType("text/plain;charset=UTF-8");
            response.setStatus(400);
            out.print("Tipo de reporte no válido.");
            return;
        }

        Map<String, Object> parametros = new HashMap<String, Object>();
        parametros.put("LOGO_HORIZONTAL", application.getRealPath("/dist/img/fletex/fletex-horizontal.png"));
        parametros.put("LOGO_ISOTIPO", application.getRealPath("/dist/img/fletex/fletex-isotipo.png"));
        parametros.put("LOGO_PRINCIPAL", application.getRealPath("/dist/img/fletex/fletex-logo.png"));
        parametros.put("FECHA_REPORTE", new java.util.Date());
        parametros.put("USUARIO_IMPRESION", String.valueOf(sesionAdmin.getAttribute("user")));
        boolean esDetalle = tipo.endsWith("_detalle");
        if (esDetalle) {
            String idParam = request.getParameter("id");
            if (idParam == null || idParam.trim().isEmpty()) {
                response.reset();
                response.setContentType("text/plain;charset=UTF-8");
                response.setStatus(400);
                out.print("Falta el registro que deseas consultar.");
                return;
            }
            try {
                int id = Integer.parseInt(idParam);
                if (id <= 0) throw new NumberFormatException();
                parametros.put("ID_REGISTRO", id);
                String base = nombres.get(tipo).replace(".pdf", "");
                nombres.put(tipo, base + "_" + id + ".pdf");
            } catch (NumberFormatException ex) {
                response.reset();
                response.setContentType("text/plain;charset=UTF-8");
                response.setStatus(400);
                out.print("El identificador del registro no es válido.");
                return;
            }
        }

        Class.forName("org.postgresql.Driver");
        cn = com.mycompany.fletex1.util.ConexionDB.getConnection();

        if (esDetalle) {
            int id = ((Integer)parametros.get("ID_REGISTRO")).intValue();
            String sqlCheck = null;
            if ("usuario_detalle".equals(tipo)) sqlCheck = "SELECT 1 FROM usuarios WHERE id_usuario=?";
            else if ("chofer_detalle".equals(tipo)) sqlCheck = "SELECT 1 FROM choferes WHERE id_chofer=?";
            else if ("vehiculo_detalle".equals(tipo)) sqlCheck = "SELECT 1 FROM vehiculos WHERE id_vehiculo=?";
            if (sqlCheck != null) {
                PreparedStatement pc = cn.prepareStatement(sqlCheck); pc.setInt(1,id); ResultSet rc=pc.executeQuery(); boolean existe=rc.next(); rc.close(); pc.close();
                if (!existe) { response.reset(); response.setContentType("text/html;charset=UTF-8"); out.print("<!doctype html><html><head><meta charset='UTF-8'><title>Sin resultados</title><style>body{font-family:Arial,sans-serif;background:#f4f5f7;margin:0;display:flex;align-items:center;justify-content:center;min-height:100vh}.box{background:#fff;border-radius:16px;padding:34px 42px;text-align:center;box-shadow:0 8px 25px rgba(0,0,0,.08);max-width:480px}.mark{font-size:34px;color:#f5b400}.box h2{color:#1a1a1a}.box p{color:#666}</style></head><body><div class='box'><div class='mark'>&#128269;</div><h2>Sin resultados encontrados</h2><p>El registro seleccionado ya no existe o no se encuentra disponible.</p></div></body></html>"); return; }
            }
        }

        String jrxmlPath = application.getRealPath("/reportes/" + archivos.get(tipo));
        JasperReport reporte = com.mycompany.fletex1.util.ReporteJasperUtil.cargarOCompilar(jrxmlPath);
        byte[] pdf = JasperRunManager.runReportToPdf(reporte, parametros, cn);

        response.reset();
        response.setContentType("application/pdf");
        response.setHeader("Content-Disposition", "inline; filename=" + nombres.get(tipo));
        response.setContentLength(pdf.length);
        OutputStream salida = response.getOutputStream();
        salida.write(pdf);
        salida.flush();
        salida.close();
    } catch (Exception e) {
        e.printStackTrace();
        try {
            response.reset();
            response.setContentType("text/plain;charset=UTF-8");
            response.setStatus(500);
            out.print("Error al generar el reporte administrativo: " + (e.getMessage() == null ? e.toString() : e.getMessage()));
        } catch (Exception ignored) {}
    } finally {
        try { if (cn != null && !cn.isClosed()) cn.close(); } catch (Exception ignored) {}
    }
%>
