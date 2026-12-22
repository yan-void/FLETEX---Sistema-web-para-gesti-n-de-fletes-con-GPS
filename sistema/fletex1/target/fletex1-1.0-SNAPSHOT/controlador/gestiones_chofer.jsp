<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*"%>
<%@page import="com.mycompany.fletex1.util.ChoferRevisionService"%>
<%
request.setCharacterEncoding("UTF-8");
HttpSession sg=request.getSession(false);
if(sg==null||!"1".equals(String.valueOf(sg.getAttribute("logueado")))){response.sendRedirect("../index.jsp");return;}
if(!"POST".equalsIgnoreCase(request.getMethod())){response.setStatus(405);return;}
if(Boolean.TRUE.equals(sg.getAttribute("es_admin"))||!Boolean.TRUE.equals(sg.getAttribute("es_chofer"))||!"CHOFER".equals(String.valueOf(sg.getAttribute("modo_actual")))){response.setStatus(403);return;}
Integer usuario=null;try{usuario=Integer.valueOf(String.valueOf(sg.getAttribute("id_usuario")));}catch(Exception e){try{usuario=Integer.valueOf(String.valueOf(sg.getAttribute("id")));}catch(Exception ignored){}}
if(usuario==null){response.setStatus(401);return;}
Connection cg=null;String destino="../gestiones_chofer.jsp";
try {
    cg=com.mycompany.fletex1.util.ConexionDB.getConnection();cg.setAutoCommit(false);
    String accion=request.getParameter("accion");
    if("revisar_solicitud".equals(accion)) {
        ChoferRevisionService.revisarSolicitud(cg,Integer.parseInt(request.getParameter("id_solicitud")),usuario,request.getParameter("decision"),request.getParameter("observacion"));
        sg.setAttribute("chofer_gestion_mensaje","Revisión enviada. El administrador recibirá tu conformidad u objeción y resolverá la solicitud.");destino+="#revisiones";
    } else if("informar_reintegro".equals(accion)) {
        ChoferRevisionService.informarReintegro(cg,Integer.parseInt(request.getParameter("id_ajuste")),usuario,request.getParameter("referencia"));
        sg.setAttribute("chofer_gestion_mensaje","Transferencia informada. FLETEX verificará la devolución antes de darla por recibida.");destino+="#reintegros";
    } else throw new Exception("Acción no válida.");
    cg.commit();sg.setAttribute("chofer_gestion_tipo","success");
}catch(Exception e){try{if(cg!=null)cg.rollback();}catch(Exception ignored){}sg.setAttribute("chofer_gestion_mensaje",e.getMessage());sg.setAttribute("chofer_gestion_tipo","danger");}
finally{try{if(cg!=null)cg.close();}catch(Exception ignored){}}
response.sendRedirect(destino);
%>
