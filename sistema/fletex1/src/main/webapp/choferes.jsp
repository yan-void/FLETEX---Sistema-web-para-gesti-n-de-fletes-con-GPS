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
                        <i class="fas fa-id-card"></i> Choferes
                    </h1>
                </div>
                <div class="col-12 col-sm-6">
                    <ol class="breadcrumb float-sm-right">
                        <li class="breadcrumb-item"><a href="dashboard.jsp"><i class="fas fa-home"></i> Inicio</a></li>
                        <li class="breadcrumb-item active">Choferes</li>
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
                                <button type="button" class="btn btn-primary" data-toggle="modal" data-target="#exampleModal" onclick="cargarUsuarios(); titulo('Nuevo Chofer', 'cargar', 'Guardar')">
                                    <i class="fas fa-user-plus"></i> Nuevo Chofer
                                </button>
                                <a href="controlador/reporte_admin.jsp?tipo=choferes_general" target="_blank" class="btn btn-dark ml-2 fletex-report-btn" title="Reporte general de choferes">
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
                                            <th>NOMBRE COMPLETO</th>
                                            <th>TELÉFONO</th>
                                            <th>LICENCIA</th>
                                            <th>DOCUMENTO</th>
                                            <th>DISPONIBLE</th>
                                            <th>PUNTUACIÓN</th>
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
                <h5 class="modal-title" id="exampleModalLabel"><i class="fas fa-id-card"></i> Título</h5>
                <button type="button" class="close text-white" data-dismiss="modal"><span>&times;</span></button>
            </div>
            <div class="modal-body">
                <form id="form">
                    <input type="hidden" id="tipo" name="tipo">
                    <input type="hidden" id="pk" name="pk">
                    
                    <div class="form-group">
                        <label><i class="fas fa-user"></i> Usuario <span class="text-danger">*</span></label>
                        <select class="form-control" id="id_usuario" name="id_usuario" required>
                            <option value="">Seleccione un usuario</option>
                        </select>
                    </div>
                    
                    <div class="form-group">
                        <label><i class="fas fa-id-card"></i> Licencia <span class="text-danger">*</span></label>
                        <input type="text" class="form-control" id="licencia" name="licencia" required>
                    </div>
                    
                    <div class="form-group">
                        <label><i class="fas fa-address-card"></i> Documento del usuario</label>
                        <input type="text" class="form-control" id="documento_usuario" readonly placeholder="Se toma del usuario seleccionado">
                        <small class="text-muted">El documento se administra desde el perfil del usuario. Se prioriza RUC y, si no posee, se utiliza CI.</small>
                    </div>
                    
                    <div class="form-group" id="div_disponible" style="display: none;">
                        <label><i class="fas fa-check-circle"></i> Disponible</label>
                        <select class="form-control" id="disponible" name="disponible">
                            <option value="true">Sí</option>
                            <option value="false">No</option>
                        </select>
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

<!-- Modal Datos Bancarios -->
<div class="modal fade" id="modalBancoChofer" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-dark text-white">
                <h5 class="modal-title"><i class="fas fa-university text-warning mr-1"></i> Datos bancarios del chofer</h5>
                <button type="button" class="close text-white" data-dismiss="modal"><span>&times;</span></button>
            </div>
            <div class="modal-body" id="contenidoBancoChofer">
                <div class="text-center text-muted py-4"><i class="fas fa-spinner fa-spin mr-1"></i> Cargando...</div>
            </div>
            <div class="modal-footer"><button type="button" class="btn btn-secondary" data-dismiss="modal">Cerrar</button></div>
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
                <h5>¿Está seguro que desea eliminar este chofer?</h5>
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
        "data": [],
        "columns": [
            { "data": "id" },
            { "data": "nombre_completo" },
            { "data": "telefono" },
            { "data": "licencia" },
            { "data": "documento" },
            { "data": "disponible" },
            { "data": "puntuacion" },
            { "data": "accion" }
        ]
    });
    
    // Cargar datos iniciales
    cargarDatos();
});

function titulo(dato, funcion, boton) {
    $("#exampleModalLabel").html('<i class="fas fa-id-card"></i> ' + dato);
    $("#tipo").val(funcion);
    $("#bton").html('<i class="fas fa-save"></i> ' + boton);
    if (funcion === 'cargar') {
        $("#div_disponible").hide();
        $("#id_usuario").prop('disabled', false);
    } else {
        $("#div_disponible").show();
    }
}

function cargarUsuarios() {
    $.ajax({
        type: "GET",
        url: "controlador/choferes.jsp",
        data: {tipo: 'listar_usuarios_disponibles'},
        dataType: "json",
        success: function(response) {
            var options = '<option value="">Seleccione un usuario</option>';
            for (var i = 0; i < response.length; i++) {
                options += '<option value="' + response[i].id + '" data-documento="' + escapeHtml(response[i].documento || '') + '">' + response[i].nombre + '</option>';
            }
            $("#id_usuario").html(options).off('change.doc').on('change.doc',function(){var opt=$(this).find('option:selected');$('#documento_usuario').val(opt.data('documento')||'');});
        },
        error: function() {
            $("#id_usuario").html('<option value="">Error al cargar usuarios</option>');
        }
    });
}

function cargarDatos() {
    $.ajax({
        type: "GET",
        url: "controlador/choferes.jsp",
        data: {tipo: 'listar'},
        dataType: "json",
        success: function(data) {
            if (miTabla) {
                miTabla.clear();
                miTabla.rows.add(data);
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
    if (!$("#id_usuario").val()) { mostrarMensaje("#mensaje", "Seleccione un usuario", "danger"); return; }
    if (!$("#licencia").val().trim()) { mostrarMensaje("#mensaje", "Ingrese la licencia", "danger"); return; }
    
    $.ajax({
        type: "POST",
        url: "controlador/choferes.jsp",
        data: $("#form").serialize(),
        dataType: "text",
        success: function(response) {
            mostrarMensaje("#mensaje", response, "success");
            setTimeout(function() {
                cargarDatos();  // Recargar tabla
                $('#exampleModal').modal('hide');
                $("#mensaje").html('');
                $("#form")[0].reset();
                $("#id_usuario").prop('disabled', false);
                $("#id_usuario").html('<option value="">Seleccione un usuario</option>');
                $("#div_disponible").hide();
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
        url: "controlador/choferes.jsp",
        data: {tipo: 'eliminar', pk: cod},
        dataType: "text",
        success: function(response) {
            mostrarMensaje("#mensajeEli", response, "success");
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

function rellenar(id_chofer, id_usuario, licencia, documento, disponible, usuario_nombre, usuario_telefono, usuario_puntuacion) {
    $("#pk").val(id_chofer);
    $("#licencia").val(licencia);
    $("#documento_usuario").val(documento || '');
    $("#disponible").val(disponible ? 'true' : 'false');
    $("#id_usuario").html('<option value="' + id_usuario + '" selected>' + usuario_nombre + '</option>');
    $("#id_usuario").prop('disabled', true);
}

function bntdelete(cod) { 
    $("#pk_e").val(cod); 
}

function verDatosBancarios(idChofer) {
    $("#contenidoBancoChofer").html('<div class="text-center text-muted py-4"><i class="fas fa-spinner fa-spin mr-1"></i> Cargando...</div>');
    $("#modalBancoChofer").modal('show');
    $.ajax({
        type: "GET",
        url: "controlador/choferes.jsp",
        data: {tipo: 'datos_bancarios', id_chofer: idChofer},
        dataType: "json",
        success: function(r) {
            if (!r.ok) {
                $("#contenidoBancoChofer").html('<div class="alert alert-warning mb-0">' + (r.mensaje || 'No se pudieron consultar los datos bancarios.') + '</div>');
                return;
            }
            if (!r.registrada) {
                $("#contenidoBancoChofer").html('<h5 class="font-weight-bold mb-3">' + escapeHtml(r.chofer) + '</h5><div class="alert alert-info mb-0"><i class="fas fa-info-circle mr-1"></i> Este chofer todavía no registró una cuenta bancaria.</div>');
                return;
            }
            var html = '<h5 class="font-weight-bold mb-3">' + escapeHtml(r.chofer) + '</h5>' +
                       '<div class="form-group"><label class="text-muted mb-1">Banco</label><div class="font-weight-bold">' + escapeHtml(r.banco) + '</div></div>' +
                       '<div class="form-group"><label class="text-muted mb-1">Número de cuenta</label><div class="font-weight-bold">' + escapeHtml(r.numero_cuenta) + '</div></div>' +
                       '<div class="form-group mb-0"><label class="text-muted mb-1">Titular</label><div class="font-weight-bold">' + escapeHtml(r.titular) + '</div></div>';
            $("#contenidoBancoChofer").html(html);
        },
        error: function() {
            $("#contenidoBancoChofer").html('<div class="alert alert-danger mb-0">No se pudieron cargar los datos bancarios.</div>');
        }
    });
}

function escapeHtml(v) {
    return $('<div>').text(v == null ? '' : v).html();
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
    $("#id_usuario").prop('disabled', false);
    $("#id_usuario").html('<option value="">Seleccione un usuario</option>');
    $("#div_disponible").hide();
    $("#form")[0].reset();
    $("#mensaje").html('');
});
</script>

<%@include file="footer.jsp"%>