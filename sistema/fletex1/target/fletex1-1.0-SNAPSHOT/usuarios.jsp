<%@page pageEncoding="UTF-8"%>
<%@include file="header.jsp"%> 

<%
// Verifica la sesión antes de procesar contenido protegido.
if (request.getSession(false) == null || !"1".equals(String.valueOf(request.getSession(false).getAttribute("logueado")))) {
    response.sendRedirect("index.jsp");
    return;
}
%>
<div class="content-wrapper">
    <div class="content-header">
        <div class="container-fluid">
            <div class="row mb-2">
                <div class="col-12 col-sm-6">
                    <h1 class="m-0">
                        <i class="fas fa-users"></i> Usuarios
                    </h1>
                </div>
                <div class="col-12 col-sm-6">
                    <ol class="breadcrumb float-sm-right">
                        <li class="breadcrumb-item"><a href="dashboard.jsp"><i class="fas fa-home"></i> Inicio</a></li>
                        <li class="breadcrumb-item active">Usuarios</li>
                    </ol>
                </div>
            </div>
        </div>
    </div>

    <div class="content">
        <div class="container-fluid">
            <div class="row">
                <div class="col-12">
                    <div class="card card-primary card-outline">
                        <div class="card-header">
                            <h3 class="card-title">
                                <button type="button" class="btn btn-primary" data-toggle="modal" data-target="#exampleModal" onclick="titulo('Nuevo Usuario', 'cargar', 'Guardar')">
                                    <i class="fas fa-user-plus"></i> Nuevo Usuario
                                </button>
                                <a href="controlador/reporte_admin.jsp?tipo=usuarios_general" target="_blank" class="btn btn-dark ml-2 fletex-report-btn" title="Reporte general de usuarios">
                                    <i class="fas fa-file-pdf mr-1"></i> Reporte general
                                </a>
                            </h3>
                            <div class="card-tools">
                                <button type="button" class="btn btn-tool" data-card-widget="collapse">
                                    <i class="fas fa-minus"></i>
                                </button>
                            </div>
                        </div>
                        <div class="card-body">
                            <div class="table-responsive">
                                <table id="tablaDatos" class="table table-bordered table-striped table-hover">
                                    <thead class="bg-primary text-white">
                                        <tr>
                                            <th>ID</th>
                                            <th>NOMBRE</th>
                                            <th>APELLIDO</th>
                                            <th>EMAIL</th>
                                            <th>CONTRASEÑA</th>
                                            <th>TELÉFONO</th>
                                            <th>DOCUMENTO</th>
                                            <th>CHOFER</th>
                                            <th>ADMIN</th>
                                            <th>PUNT.</th>
                                            <th>FECHA REG.</th>
                                            
                                            <th>ACCIÓN</th>
                                        </tr>
                                    </thead>
                                    <tbody id="tbllistado">
                                        <!-- Los datos se cargan vía AJAX -->
                                    </tbody>
                                </table>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
</div>

<!-- Modal -->
<div class="modal fade" id="exampleModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-primary text-white">
                <h5 class="modal-title" id="exampleModalLabel"><i class="fas fa-user"></i> Título</h5>
                <button type="button" class="close text-white" data-dismiss="modal"><span>&times;</span></button>
            </div>
            <div class="modal-body">
                <form id="form">
                    <input type="hidden" id="tipo" name="tipo">
                    <input type="hidden" id="pk" name="pk">
                    <div class="form-group">
                        <label><i class="fas fa-user"></i> Nombre <span class="text-danger">*</span></label>
                        <input type="text" class="form-control" id="nombre" name="nombre" required>
                    </div>
                    <div class="form-group">
                        <label><i class="fas fa-user"></i> Apellido <span class="text-danger">*</span></label>
                        <input type="text" class="form-control" id="apellido" name="apellido" required>
                    </div>
                    <div class="form-group">
                        <label><i class="fas fa-envelope"></i> Email <span class="text-danger">*</span></label>
                        <input type="email" class="form-control" id="email" name="email" required>
                    </div>
                    <div class="form-group">
                        <label><i class="fas fa-lock"></i> Contraseña <span class="text-danger" id="required_star">*</span></label>
                        <input type="password" class="form-control" id="password" name="password">
                        <small class="text-muted">Dejar vacío si no desea cambiar</small>
                    </div>
                    <div class="form-group">
                        <label><i class="fas fa-phone"></i> Teléfono</label>
                        <input type="text" class="form-control" id="telefono" name="telefono">
                    </div>
                    <div class="form-group">
                        <label><i class="fas fa-id-card"></i> Documento</label>
                        <input type="text" class="form-control" id="documento" name="documento" maxlength="30" placeholder="RUC o cédula de identidad">
                        <small class="text-muted">Ingresa el RUC o, si no dispone de uno, la cédula de identidad.</small>
                    </div>
                    <div class="form-group">
    
</div>
<div class="form-group form-check">
    <input type="checkbox" class="form-check-input" id="es_admin" >
    <label class="form-check-label" for="es_admin">
        <i class="fas fa-user-shield"></i> ¿Es administrador?
    </label>
</div>
                    
                </form>
                <div id="mensaje"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal"><i class="fas fa-times"></i> Cancelar</button>
                <button type="button" class="btn btn-primary" id="bton"><i class="fas fa-save"></i> Guardar</button>
            </div>
        </div>
    </div>
</div>

<!-- Modal Eliminar -->
<div class="modal fade" id="exampleModalE" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-danger text-white">
                <h5 class="modal-title"><i class="fas fa-exclamation-triangle"></i> Confirmar Eliminación</h5>
                <button type="button" class="close text-white" data-dismiss="modal"><span>&times;</span></button>
            </div>
            <div class="modal-body text-center">
                <i class="fas fa-exclamation-triangle fa-4x text-warning mb-3"></i>
                <input type="hidden" id="pk_e">
                <h5>¿Está seguro que desea eliminar este usuario?</h5>
            </div>
            <div id="mensajeEli"></div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal"><i class="fas fa-ban"></i> Cancelar</button>
                <button type="button" class="btn btn-danger" id="btton"><i class="fas fa-trash"></i> Eliminar</button>
            </div>
        </div>
    </div>
</div>


<style>
.fletex-report-btn{background:#1a1a1a!important;border-color:#1a1a1a!important;color:#ffc107!important;font-weight:600;box-shadow:0 3px 10px rgba(0,0,0,.12);}
.fletex-report-btn:hover{background:#2d2d2d!important;color:#ffdb4d!important;transform:translateY(-1px);}
.fletex-report-action{display:inline-flex;align-items:center;justify-content:center;width:32px;height:31px;border-radius:6px;background:#1a1a1a;color:#ffc107!important;margin-left:2px;transition:.2s;}
.fletex-report-action:hover{background:#ffc107;color:#1a1a1a!important;text-decoration:none;transform:translateY(-1px);}
</style>
<script>
// Variable global para el DataTable
var miTabla = null;

$(document).ready(function() {
    // Inicializar DataTable vacío primero
    miTabla = $('#tablaDatos').DataTable({
        "responsive": true,
        "lengthChange": false,
        "autoWidth": false,
        "language": {
            "url": "js/Spanish.json"
        },
        "order": [[0, "desc"]],
        "data": [],  // Datos vacíos inicialmente
        "columns": [
            { "data": "id" },
            { "data": "nombre" },
            { "data": "apellido" },
            { "data": "email" },
            { "data": "password" },
            { "data": "telefono" },
            { "data": "documento" },
            { "data": "es_chofer" },
            { "data": "es_admin" },
            { "data": "puntuacion" },
            { "data": "fecha_registro" },
            
            { "data": "accion" }
        ]
    });
    
    // Cargar datos iniciales
    cargarDatos();
});

function titulo(dato, funcion, boton) {
    $("#exampleModalLabel").html('<i class="fas fa-user"></i> ' + dato);
    $("#tipo").val(funcion);
    $("#bton").html('<i class="fas fa-save"></i> ' + boton);
    if (funcion === 'cargar') {
        $("#password").prop('required', true);
        $("#required_star").show();
        $("#password").val('');
        $("#es_admin").prop('checked', false);
    } else {
        $("#password").prop('required', false);
        $("#required_star").hide();
    }
}

function cargarDatos() {
    $.ajax({
        type: "GET",
        url: "controlador/usuarios.jsp",
        data: {tipo: 'listar'},
        dataType: "json",
        success: function(data) {
            if (miTabla) {
                // Limpiar datos existentes
                miTabla.clear();
                // Agregar nuevos datos
                miTabla.rows.add(data);
                // Redibujar la tabla
                miTabla.draw();
            }
            console.log("Datos cargados: " + data.length + " registros");
        },
        error: function(xhr, status, error) {
            console.error("Error al cargar datos:", error);
        }
    });
}

$("#bton").click(function() {
    // Validaciones
    if (!$("#nombre").val().trim()) { 
        mostrarMensaje("#mensaje", "Ingrese el nombre", "danger"); 
        $("#nombre").focus();
        return; 
    }
    if (!$("#apellido").val().trim()) { 
        mostrarMensaje("#mensaje", "Ingrese el apellido", "danger"); 
        $("#apellido").focus();
        return; 
    }
    if (!$("#email").val().trim()) { 
        mostrarMensaje("#mensaje", "Ingrese el email", "danger"); 
        $("#email").focus();
        return; 
    }
    if ($("#tipo").val() === 'cargar' && !$("#password").val()) { 
        mostrarMensaje("#mensaje", "Ingrese la contraseña", "danger"); 
        $("#password").focus();
        return; 
    }
    
    var datosForm = $("#form").serialize();
    datosForm += "&es_admin=" + ($("#es_admin").is(':checked') ? "true" : "false");
    
    $.ajax({
        type: "POST",
        url: "controlador/usuarios.jsp",
        data: datosForm,
        dataType: "text",
        success: function(response) {
            mostrarMensaje("#mensaje", response, "success");
            setTimeout(function() {
                cargarDatos();
                $('#exampleModal').modal('hide');
                $("#mensaje").html('');
                $("#form")[0].reset();
            }, 1000);
        },
        error: function(xhr, status, error) {
            mostrarMensaje("#mensaje", "Error: " + error, "danger");
        }
    });
});

$("#btton").click(function() {
    var cod = $("#pk_e").val();
    
    $.ajax({
        type: "POST",
        url: "controlador/usuarios.jsp",
        data: {tipo: 'eliminar', pk: cod},
        dataType: "text",
        success: function(response) {
            mostrarMensaje("#mensajeEli", response, "success");
            // Recargar los datos después de eliminar
            setTimeout(function() {
                cargarDatos();  // Recargar tabla
                $('#exampleModalE').modal('hide');
                $("#mensajeEli").html('');
            }, 1000);
        },
        error: function(xhr, status, error) {
            mostrarMensaje("#mensajeEli", "Error: " + error, "danger");
        }
    });
});

function rellenar(cod, nom, apel, email, tel) {
    $("#pk").val(cod);
    $("#nombre").val(nom);
    $("#apellido").val(apel);
    $("#email").val(email);
    $("#telefono").val(tel || '');
    $("#password").val('');
    
    $.ajax({
        type: "GET",
        url: "controlador/usuarios.jsp",
        data: {tipo: 'buscar', pk: cod},
        dataType: "json",
        success: function(data) {
            if (data) {
                $("#nombre").val(data.nombre);
                $("#apellido").val(data.apellido);
                $("#email").val(data.email);
                $("#telefono").val(data.telefono || '');
                $("#documento").val(data.documento || '');
                $("#es_admin").prop('checked', data.es_admin === true || data.es_admin === "true");
            }
        }
    });
}

function bntdelete(cod) { 
    $("#pk_e").val(cod); 
}

function mostrarMensaje(elemento, mensaje, tipo) {
    var icono = tipo === 'success' ? 'check-circle' : 'exclamation-triangle';
    var html = '<div class="alert alert-' + tipo + ' alert-dismissible fade show" role="alert">' +
               '<i class="fas fa-' + icono + '"></i> ' + mensaje +
               '<button type="button" class="close" data-dismiss="alert">' +
               '<span>&times;</span></button></div>';
    $(elemento).html(html);
    
    setTimeout(function() {
        $(elemento).html('');
    }, 3000);
}


$('#exampleModal').on('hidden.bs.modal', function() { 
    $("#form")[0].reset(); 
    $("#mensaje").html(''); 
});
</script>

<%@include file="footer.jsp"%>