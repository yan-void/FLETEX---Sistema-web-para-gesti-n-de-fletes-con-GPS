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
                        <i class="fas fa-truck"></i> Vehículos
                    </h1>
                </div>
                <div class="col-12 col-sm-6">
                    <ol class="breadcrumb float-sm-right">
                        <li class="breadcrumb-item"><a href="dashboard.jsp"><i class="fas fa-home"></i> Inicio</a></li>
                        <li class="breadcrumb-item active">Vehículos</li>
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
                                <button type="button" class="btn btn-primary" data-toggle="modal" data-target="#exampleModal" onclick="cargarSelects(); titulo('Nuevo Vehículo', 'cargar', 'Guardar')">
                                    <i class="fas fa-plus-circle"></i> Nuevo Vehículo
                                </button>
                                <a href="controlador/reporte_admin.jsp?tipo=vehiculos_general" target="_blank" class="btn btn-dark ml-2 fletex-report-btn" title="Reporte general de vehículos">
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
                                            <th>CHOFER</th>
                                            <th>MARCA</th>
                                            <th>MODELO</th>
                                            <th>COLOR</th>
                                            <th>TIPO</th>
                                            <th>CHAPA</th>
                                            <th>CÉDULA VERDE</th>
                                            <th>CAPACIDAD (kg)</th>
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

<!-- Modal para crear/editar -->
<div class="modal fade" id="exampleModal" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-primary text-white">
                <h5 class="modal-title" id="exampleModalLabel">
                    <i class="fas fa-truck"></i> Título
                </h5>
                <button type="button" class="close text-white" data-dismiss="modal">
                    <span>&times;</span>
                </button>
            </div>
            <div class="modal-body">
                <form id="form">
                    <input type="hidden" id="tipo" name="tipo">
                    <input type="hidden" id="pk" name="pk">
                    
                    <div class="row">
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="id_chofer">
                                    <i class="fas fa-id-card"></i> Chofer <span class="text-danger">*</span>
                                </label>
                                <select class="form-control" id="id_chofer" name="id_chofer" required>
                                    <option value="">Seleccione un chofer</option>
                                </select>
                            </div>
                        </div>
                        
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="id_marca">
                                    <i class="fas fa-trademark"></i> Marca <span class="text-danger">*</span>
                                </label>
                                <select class="form-control" id="id_marca" name="id_marca" required>
                                    <option value="">Seleccione una marca</option>
                                </select>
                            </div>
                        </div>
                    </div>
                    
                    <div class="row">
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="id_modelo">
                                    <i class="fas fa-car"></i> Modelo <span class="text-danger">*</span>
                                </label>
                                <select class="form-control" id="id_modelo" name="id_modelo" required>
                                    <option value="">Primero seleccione una marca</option>
                                </select>
                            </div>
                        </div>
                        
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="id_color">
                                    <i class="fas fa-palette"></i> Color <span class="text-danger">*</span>
                                </label>
                                <select class="form-control" id="id_color" name="id_color" required>
                                    <option value="">Seleccione un color</option>
                                </select>
                            </div>
                        </div>
                    </div>
                    
                    <div class="row">
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="id_tipo_vehiculo">
                                    <i class="fas fa-taxi"></i> Tipo de Vehículo <span class="text-danger">*</span>
                                </label>
                                <select class="form-control" id="id_tipo_vehiculo" name="id_tipo_vehiculo" required>
                                    <option value="">Seleccione un tipo</option>
                                </select>
                            </div>
                        </div>
                        
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="capacidad_carga">
                                    <i class="fas fa-weight-hanging"></i> Capacidad de Carga (kg) <span class="text-danger">*</span>
                                </label>
                                <input type="number" step="0.01" class="form-control" id="capacidad_carga" name="capacidad_carga" required 
                                       placeholder="Ej: 1500.50">
                            </div>
                        </div>
                    </div>
                    
                    <div class="row">
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="chapa">
                                    <i class="fas fa-gavel"></i> Chapa <span class="text-danger">*</span>
                                </label>
                                <input type="text" class="form-control" id="chapa" name="chapa" required 
                                       placeholder="Ej: ABC-1234">
                                <small class="text-muted">Formato: AAA-1234</small>
                            </div>
                        </div>
                        
                        <div class="col-md-6">
                            <div class="form-group">
                                <label for="cedula_verde">
                                    <i class="fas fa-file-alt"></i> Cédula Verde <span class="text-danger">*</span>
                                </label>
                                <input type="text" class="form-control" id="cedula_verde" name="cedula_verde" required 
                                       placeholder="Ej: CV-12345678">
                            </div>
                        </div>
                    </div>
                </form>
                <div id="mensaje"></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">
                    <i class="fas fa-times"></i> Cancelar
                </button>
                <button type="button" class="btn btn-primary" id="bton">
                    <i class="fas fa-save"></i> Guardar
                </button>
            </div>
        </div>
    </div>
</div>

<!-- Modal para eliminar -->
<div class="modal fade" id="exampleModalE" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header bg-danger text-white">
                <h5 class="modal-title">
                    <i class="fas fa-exclamation-triangle"></i> Confirmar Eliminación
                </h5>
                <button type="button" class="close text-white" data-dismiss="modal">
                    <span>&times;</span>
                </button>
            </div>
            <div class="modal-body text-center">
                <i class="fas fa-exclamation-triangle fa-4x text-warning mb-3"></i>
                <input type="hidden" id="pk_e">
                <h5>¿Está seguro que desea eliminar este vehículo?</h5>
                <p class="text-muted">
                    <i class="fas fa-info-circle"></i> Si hay envíos asociados, no se podrá eliminar.
                </p>
            </div>
            <div id="mensajeEli"></div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary" data-dismiss="modal">
                    <i class="fas fa-ban"></i> Cancelar
                </button>
                <button type="button" class="btn btn-danger" id="btton">
                    <i class="fas fa-trash"></i> Eliminar
                </button>
            </div>
        </div>
    </div>
</div>

<style>
    .table-hover tbody tr:hover {
        background-color: rgba(0, 123, 255, 0.08);
        cursor: pointer;
    }
    
    @media (max-width: 768px) {
        .table-responsive {
            font-size: 12px;
        }
        .btn-sm {
            padding: 0.2rem 0.4rem;
        }
        .modal-footer {
            flex-direction: column;
        }
        .modal-footer .btn {
            width: 100%;
            margin: 5px 0;
        }
        .card-header {
            flex-direction: column;
            text-align: center;
        }
        .card-header .btn {
            margin-bottom: 10px;
        }
        .card-tools {
            margin-top: 10px;
        }
    }
    
    .capacidad-alta {
        background-color: #28a745;
        color: white;
        padding: 3px 8px;
        border-radius: 15px;
        font-size: 11px;
    }
    .capacidad-media {
        background-color: #ffc107;
        color: #333;
        padding: 3px 8px;
        border-radius: 15px;
        font-size: 11px;
    }
    .capacidad-baja {
        background-color: #dc3545;
        color: white;
        padding: 3px 8px;
        border-radius: 15px;
        font-size: 11px;
    }
</style>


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
            { "data": "chofer" },
            { "data": "marca" },
            { "data": "modelo" },
            { "data": "color" },
            { "data": "tipo" },
            { "data": "chapa" },
            { "data": "cedula_verde" },
            { "data": "capacidad" },
            { "data": "accion" }
        ]
    });
    
    // Cargar datos iniciales
    cargarDatos();
});

function titulo(dato, funcion, boton) {
    $("#exampleModalLabel").html('<i class="fas fa-truck"></i> ' + dato);
    $("#tipo").val(funcion);
    $("#bton").html('<i class="fas fa-save"></i> ' + boton);
}

function cargarDatos() {
    $.ajax({
        type: "GET",
        url: "controlador/vehiculos.jsp",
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

function cargarSelects() {
    // Cargar choferes
    $.ajax({
        type: "GET",
        url: "controlador/vehiculos.jsp",
        data: {tipo: 'listar_choferes'},
        dataType: "json",
        success: function(response) {
            var options = '<option value="">Seleccione un chofer</option>';
            for (var i = 0; i < response.length; i++) {
                options += '<option value="' + response[i].id + '">' + response[i].nombre + '</option>';
            }
            $("#id_chofer").html(options);
        },
        error: function() {
            $("#id_chofer").html('<option value="">Error al cargar choferes</option>');
        }
    });
    
    // Cargar marcas
    $.ajax({
        type: "GET",
        url: "controlador/vehiculos.jsp",
        data: {tipo: 'listar_marcas'},
        dataType: "json",
        success: function(response) {
            var options = '<option value="">Seleccione una marca</option>';
            for (var i = 0; i < response.length; i++) {
                options += '<option value="' + response[i].id + '">' + response[i].nombre + '</option>';
            }
            $("#id_marca").html(options);
        },
        error: function() {
            $("#id_marca").html('<option value="">Error al cargar marcas</option>');
        }
    });
    
    // Cargar colores
    $.ajax({
        type: "GET",
        url: "controlador/vehiculos.jsp",
        data: {tipo: 'listar_colores'},
        dataType: "json",
        success: function(response) {
            var options = '<option value="">Seleccione un color</option>';
            for (var i = 0; i < response.length; i++) {
                options += '<option value="' + response[i].id + '">' + response[i].nombre + '</option>';
            }
            $("#id_color").html(options);
        },
        error: function() {
            $("#id_color").html('<option value="">Error al cargar colores</option>');
        }
    });
    
    // Cargar tipos de vehículo
    $.ajax({
        type: "GET",
        url: "controlador/vehiculos.jsp",
        data: {tipo: 'listar_tipos'},
        dataType: "json",
        success: function(response) {
            var options = '<option value="">Seleccione un tipo</option>';
            for (var i = 0; i < response.length; i++) {
                options += '<option value="' + response[i].id + '">' + response[i].nombre + '</option>';
            }
            $("#id_tipo_vehiculo").html(options);
        },
        error: function() {
            $("#id_tipo_vehiculo").html('<option value="">Error al cargar tipos</option>');
        }
    });
}

// Cargar modelos según la marca seleccionada
$("#id_marca").change(function() {
    var id_marca = $(this).val();
    if (id_marca) {
        $.ajax({
            type: "GET",
            url: "controlador/vehiculos.jsp",
            data: {tipo: 'listar_modelos', id_marca: id_marca},
            dataType: "json",
            success: function(response) {
                var options = '<option value="">Seleccione un modelo</option>';
                for (var i = 0; i < response.length; i++) {
                    options += '<option value="' + response[i].id + '">' + response[i].nombre + '</option>';
                }
                $("#id_modelo").html(options);
            },
            error: function() {
                $("#id_modelo").html('<option value="">Error al cargar modelos</option>');
            }
        });
    } else {
        $("#id_modelo").html('<option value="">Primero seleccione una marca</option>');
    }
});

$("#bton").click(function() {
    if (!$("#id_chofer").val()) { mostrarMensaje("#mensaje", "Seleccione un chofer", "danger"); return; }
    if (!$("#id_marca").val()) { mostrarMensaje("#mensaje", "Seleccione una marca", "danger"); return; }
    if (!$("#id_modelo").val()) { mostrarMensaje("#mensaje", "Seleccione un modelo", "danger"); return; }
    if (!$("#id_color").val()) { mostrarMensaje("#mensaje", "Seleccione un color", "danger"); return; }
    if (!$("#id_tipo_vehiculo").val()) { mostrarMensaje("#mensaje", "Seleccione un tipo", "danger"); return; }
    if (!$("#chapa").val().trim()) { mostrarMensaje("#mensaje", "Ingrese la chapa", "danger"); return; }
    if (!$("#cedula_verde").val().trim()) { mostrarMensaje("#mensaje", "Ingrese la cédula verde", "danger"); return; }
    if (!$("#capacidad_carga").val()) { mostrarMensaje("#mensaje", "Ingrese la capacidad", "danger"); return; }
    
    $.ajax({
        type: "POST",
        url: "controlador/vehiculos.jsp",
        data: $("#form").serialize(),
        dataType: "text",
        success: function(response) {
            mostrarMensaje("#mensaje", response, "success");
            setTimeout(function() {
                cargarDatos();  // Recargar tabla
                $('#exampleModal').modal('hide');
                $("#mensaje").html('');
                $("#form")[0].reset();
                $("#id_modelo").html('<option value="">Primero seleccione una marca</option>');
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
        url: "controlador/vehiculos.jsp",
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

function rellenar(cod, id_chofer, id_marca, id_modelo, id_color, id_tipo_vehiculo, chapa, cedula_verde, capacidad_carga, 
                 nombre_chofer, nombre_marca, nombre_modelo, nombre_color, nombre_tipo) {
    $("#pk").val(cod);
    $("#chapa").val(chapa);
    $("#cedula_verde").val(cedula_verde);
    $("#capacidad_carga").val(capacidad_carga);
    
    $("#id_chofer").html('<option value="' + id_chofer + '" selected>' + nombre_chofer + '</option>');
    $("#id_marca").html('<option value="' + id_marca + '" selected>' + nombre_marca + '</option>');
    $("#id_modelo").html('<option value="' + id_modelo + '" selected>' + nombre_modelo + '</option>');
    $("#id_color").html('<option value="' + id_color + '" selected>' + nombre_color + '</option>');
    $("#id_tipo_vehiculo").html('<option value="' + id_tipo_vehiculo + '" selected>' + nombre_tipo + '</option>');
    
    $("#id_chofer").prop('disabled', true);
    $("#id_marca").prop('disabled', true);
    $("#id_modelo").prop('disabled', true);
    $("#id_color").prop('disabled', true);
    $("#id_tipo_vehiculo").prop('disabled', true);
}

function bntdelete(cod_vehiculo) {
    $("#pk_e").val(cod_vehiculo);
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
    $("#id_chofer").prop('disabled', false);
    $("#id_marca").prop('disabled', false);
    $("#id_modelo").prop('disabled', false);
    $("#id_color").prop('disabled', false);
    $("#id_tipo_vehiculo").prop('disabled', false);
    $("#form")[0].reset();
    $("#id_modelo").html('<option value="">Primero seleccione una marca</option>');
    $("#mensaje").html('');
});
</script>

<%@include file="footer.jsp"%>