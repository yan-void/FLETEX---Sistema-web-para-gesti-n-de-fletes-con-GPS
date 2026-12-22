<%@page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@page import="java.sql.*,java.util.*"%>
<%@page import="com.mycompany.fletex1.util.CargaChecklistService"%>
<%
request.setCharacterEncoding("UTF-8");HttpSession sc=request.getSession(false);
if(sc==null||!"1".equals(String.valueOf(sc.getAttribute("logueado")))){response.sendRedirect("../index.jsp");return;}
if(!"POST".equalsIgnoreCase(request.getMethod())){response.setStatus(405);return;}
Integer usuario=null;try{usuario=Integer.valueOf(String.valueOf(sc.getAttribute("id_usuario")));}catch(Exception e){try{usuario=Integer.valueOf(String.valueOf(sc.getAttribute("id")));}catch(Exception ignored){}}
if(usuario==null||Boolean.TRUE.equals(sc.getAttribute("es_admin"))){response.setStatus(403);return;}
String modo=sc.getAttribute("modo_actual")==null?"CLIENTE":String.valueOf(sc.getAttribute("modo_actual"));
String accion=request.getParameter("accion"),fase=request.getParameter("fase");int idPedido=0;
Connection cc=null;String destino="../mis_envios_chofer.jsp";
try {
    idPedido=Integer.parseInt(request.getParameter("idpedido"));
    boolean respuestaCliente="responder_adicional".equals(accion);
    if(respuestaCliente?!"CLIENTE".equals(modo):(!"CHOFER".equals(modo)||!Boolean.TRUE.equals(sc.getAttribute("es_chofer"))))throw new Exception("No tienes permiso para esta operación.");
    destino=(respuestaCliente?"../detalle_carga_envio.jsp":"../checklist_carga.jsp")+"?idpedido="+idPedido;
    cc=com.mycompany.fletex1.util.ConexionDB.getConnection();cc.setAutoCommit(false);
    if("guardar".equals(accion)) {
        String[] ids=request.getParameterValues("id_articulo"),estados=request.getParameterValues("estado_articulo"),cantidades=request.getParameterValues("cantidad_revision"),observaciones=request.getParameterValues("observacion");
        if(ids==null||estados==null||cantidades==null||observaciones==null||ids.length!=estados.length||ids.length!=cantidades.length||ids.length!=observaciones.length)throw new Exception("El checklist está incompleto.");
        List<CargaChecklistService.Revision> lista=new ArrayList<CargaChecklistService.Revision>();
        for(int i=0;i<ids.length;i++)lista.add(new CargaChecklistService.Revision(Integer.parseInt(ids[i]),estados[i],Integer.parseInt(cantidades[i]),observaciones[i]));
        CargaChecklistService.guardar(cc,idPedido,usuario,fase,lista);
        sc.setAttribute("checklist_mensaje","Checklist guardado. Ya puedes continuar el envío desde su pantalla principal.");
        destino="../mis_envios_chofer.jsp";
    }else if("agregar_adicional".equals(accion)) {
        CargaChecklistService.agregarAdicional(cc,idPedido,usuario,Integer.parseInt(request.getParameter("id_tipo_carga")),Integer.parseInt(request.getParameter("cantidad")),request.getParameter("descripcion"),request.getParameter("motivo"));
        sc.setAttribute("checklist_mensaje","Carga adicional registrada para que el cliente la revise. Completa nuevamente el checklist antes de continuar.");
    }else if(respuestaCliente) {
        CargaChecklistService.responderAdicional(cc,idPedido,Integer.parseInt(request.getParameter("id_articulo")),usuario,request.getParameter("decision"),request.getParameter("observacion_cliente"));
        sc.setAttribute("checklist_mensaje","Tu respuesta quedó registrada. Este registro no genera cobros automáticos.");
    }else throw new Exception("Acción no válida.");
    cc.commit();sc.setAttribute("checklist_tipo","success");
}catch(Exception e){try{if(cc!=null)cc.rollback();}catch(Exception ignored){}sc.setAttribute("checklist_mensaje",e.getMessage());sc.setAttribute("checklist_tipo","danger");}
finally{try{if(cc!=null)cc.close();}catch(Exception ignored){}}
response.sendRedirect(destino);
%>
