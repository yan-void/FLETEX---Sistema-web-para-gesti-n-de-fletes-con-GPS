(function(global) {
    'use strict';
    var MAX_CANTIDAD = 2147483647;

    function enteroPositivo(valor) {
        var texto = String(valor).trim();
        var numero = Number(texto);
        return /^[1-9]\d*$/.test(texto) && numero <= MAX_CANTIDAD ? numero : null;
    }

    function copiar(d) {
        return {idTipoCarga: d.idTipoCarga, nombre: d.nombre, cantidad: d.cantidad, descripcion: d.descripcion};
    }

    // Mantiene la propuesta en el navegador hasta que el cliente envia la solicitud.
    function Editor(tipos, detalles) {
        this.tipos = Object.create(null);
        this.detalles = [];
        var self = this;
        Object.keys(tipos).forEach(function(id) { self.tipos[id] = tipos[id]; });
        (detalles || []).forEach(function(d) {
            var actual = self.detalles.filter(function(fila) { return fila.idTipoCarga === Number(d.idTipoCarga); })[0];
            if (actual) {
                actual.cantidad += Number(d.cantidad);
                actual.descripcion = [actual.descripcion, String(d.descripcion || '')].filter(Boolean).join('\n');
            } else {
                self.detalles.push({idTipoCarga: Number(d.idTipoCarga), nombre: d.nombre,
                    cantidad: Number(d.cantidad), descripcion: String(d.descripcion || '')});
            }
        });
    }

    Editor.prototype.comprobar = function(id, cantidad, descripcion) {
        if (!this.tipos[id]) throw new Error('Selecciona un tipo de carga habilitado para el vehículo de este envío.');
        if (!enteroPositivo(cantidad)) throw new Error('Ingresa una cantidad entera válida, mayor a cero.');
        if (!String(descripcion).trim()) throw new Error('Ingresa una descripción de lo transportado.');
        if (String(descripcion).length > 1000) throw new Error('La descripción de cada tipo de carga puede tener hasta 1000 caracteres.');
    };

    Editor.prototype.guardar = function(id, cantidad, descripcion, indice) {
        id = enteroPositivo(id);
        cantidad = enteroPositivo(cantidad);
        descripcion = String(descripcion || '').trim();
        this.comprobar(id, cantidad, descripcion);
        var editando = indice !== null && indice !== undefined;
        if (editando && !this.detalles[indice]) throw new Error('El detalle seleccionado ya no está disponible.');
        var siguientes = this.detalles.map(copiar);
        if (editando) siguientes.splice(indice, 1);
        var texto = editando ? descripcion : cantidad + ' x ' + descripcion;
        var existente = siguientes.filter(function(d) { return d.idTipoCarga === id; })[0];
        if (existente) {
            cantidad += existente.cantidad;
            texto = [existente.descripcion, texto].filter(Boolean).join('\n');
        }
        this.comprobar(id, cantidad, texto);
        if (existente) {
            existente.cantidad = cantidad;
            existente.descripcion = texto;
        } else {
            var nuevo = {idTipoCarga: id, nombre: this.tipos[id], cantidad: cantidad, descripcion: texto};
            if (editando) siguientes.splice(Math.min(indice, siguientes.length), 0, nuevo);
            else siguientes.push(nuevo);
        }
        this.detalles = siguientes;
    };

    Editor.prototype.quitar = function(indice) { this.detalles.splice(indice, 1); };
    Editor.prototype.validar = function() {
        if (!this.detalles.length) throw new Error('Agrega al menos un tipo de carga al detalle corregido.');
        var self = this;
        this.detalles.forEach(function(d) { self.comprobar(d.idTipoCarga, d.cantidad, d.descripcion); });
    };

    function iniciar() {
        var form = document.getElementById('formSolicitudFactura');
        if (!form) return;
        var tipo = document.getElementById('tipoCargaCorreccion');
        var cantidad = document.getElementById('cantidadCorreccion');
        var descripcion = document.getElementById('descripcionCorreccion');
        var agregar = document.getElementById('agregarDetalleCorreccion');
        var tabla = document.getElementById('filasDetalleCorreccion');
        var solicitud = document.getElementById('tipoSolicitudFactura');
        var error = document.getElementById('errorCorreccionFactura');
        var tipos = Object.create(null), iniciales = [];
        Array.prototype.forEach.call(tipo.options, function(opcion) {
            if (opcion.value) tipos[opcion.value] = opcion.textContent;
        });
        Array.prototype.forEach.call(tabla.querySelectorAll('[data-detalle-correccion]'), function(fila) {
            iniciales.push({idTipoCarga: fila.querySelector('[name="id_tipo_carga"]').value,
                nombre: fila.getAttribute('data-nombre-carga'),
                cantidad: fila.querySelector('[name="cantidad"]').value,
                descripcion: fila.querySelector('[name="descripcion"]').value});
        });
        var editor = new Editor(tipos, iniciales), indiceEdicion = null;

        function aviso(mensaje) {
            error.textContent = mensaje || '';
            error.classList.toggle('d-none', !mensaje);
        }

        function reiniciar() {
            indiceEdicion = null;
            tipo.value = '';
            cantidad.value = '1';
            descripcion.value = '';
            agregar.innerHTML = '<i class="fas fa-plus mr-1"></i>Agregar';
            document.getElementById('avisoEdicionCorreccion').classList.add('d-none');
            aviso('');
        }

        function hidden(celda, nombre, valor) {
            var input = document.createElement('input');
            input.type = 'hidden'; input.name = nombre; input.value = valor;
            celda.appendChild(input);
        }

        function editar(indice) {
            var detalle = editor.detalles[indice];
            indiceEdicion = indice;
            tipo.value = editor.tipos[detalle.idTipoCarga] ? String(detalle.idTipoCarga) : '';
            cantidad.value = detalle.cantidad;
            descripcion.value = detalle.descripcion;
            agregar.innerHTML = '<i class="fas fa-check mr-1"></i>Guardar cambio';
            document.getElementById('avisoEdicionCorreccion').classList.remove('d-none');
            aviso(tipo.value ? '' : 'Este tipo ya no está habilitado para el vehículo. Elige uno compatible o quita el detalle.');
            tipo.focus();
        }

        function renderizar() {
            tabla.textContent = '';
            if (!editor.detalles.length) {
                var vacia = document.createElement('tr'), celdaVacia = document.createElement('td');
                celdaVacia.colSpan = 4;
                celdaVacia.className = 'text-center text-muted';
                celdaVacia.textContent = 'No hay detalles agregados';
                vacia.appendChild(celdaVacia); tabla.appendChild(vacia);
            }
            editor.detalles.forEach(function(d, indice) {
                var fila = document.createElement('tr');
                var celdaTipo = document.createElement('td'), celdaCantidad = document.createElement('td');
                var celdaDescripcion = document.createElement('td'), acciones = document.createElement('td');
                celdaTipo.textContent = d.nombre;
                celdaCantidad.textContent = d.cantidad;
                celdaDescripcion.textContent = d.descripcion;
                celdaDescripcion.className = 'fx-correccion-descripcion';
                if (!editor.tipos[d.idTipoCarga]) {
                    fila.className = 'fx-correccion-incompatible';
                    var advertencia = document.createElement('div');
                    advertencia.className = 'small text-danger mt-1';
                    advertencia.textContent = 'Tipo no habilitado para este vehículo. Modifica o quita este detalle.';
                    celdaTipo.appendChild(advertencia);
                }
                hidden(celdaTipo, 'id_tipo_carga', d.idTipoCarga);
                hidden(celdaCantidad, 'cantidad', d.cantidad);
                hidden(celdaDescripcion, 'descripcion', d.descripcion);
                acciones.className = 'fx-correccion-acciones';
                var btnEditar = document.createElement('button'), btnQuitar = document.createElement('button');
                btnEditar.type = btnQuitar.type = 'button';
                btnEditar.className = 'btn btn-sm btn-outline-dark mr-1';
                btnEditar.innerHTML = '<i class="fas fa-pen mr-1"></i>Editar';
                btnEditar.addEventListener('click', function() { editar(indice); });
                btnQuitar.className = 'btn btn-sm btn-outline-danger';
                btnQuitar.innerHTML = '<i class="fas fa-trash mr-1"></i>Quitar';
                btnQuitar.addEventListener('click', function() { editor.quitar(indice); reiniciar(); renderizar(); });
                acciones.appendChild(btnEditar); acciones.appendChild(btnQuitar);
                fila.appendChild(celdaTipo); fila.appendChild(celdaCantidad);
                fila.appendChild(celdaDescripcion); fila.appendChild(acciones); tabla.appendChild(fila);
            });
            document.getElementById('resumenDetalleFactura').textContent = 'Tipos de carga en la propuesta: ' + editor.detalles.length;
            global.actualizarTipoSolicitud();
        }

        global.actualizarTipoSolicitud = function() {
            var correccion = solicitud.value === 'CORRECCION_DETALLE';
            document.getElementById('bloqueDetallesCorreccion').style.display = correccion ? '' : 'none';
            document.getElementById('avisoCorreccion').style.display = correccion ? '' : 'none';
            document.getElementById('avisoNoRealizado').classList.toggle('d-none', correccion);
            var sinTipos = Object.keys(editor.tipos).length === 0;
            tipo.disabled = cantidad.disabled = descripcion.disabled = agregar.disabled = !correccion || sinTipos;
            Array.prototype.forEach.call(tabla.querySelectorAll('input'), function(input) { input.disabled = !correccion; });
            aviso('');
        };

        agregar.addEventListener('click', function() {
            try {
                editor.guardar(tipo.value, cantidad.value, descripcion.value, indiceEdicion);
                reiniciar(); renderizar(); tipo.focus();
            } catch (e) { aviso(e.message); }
        });
        document.getElementById('cancelarEdicionCorreccion').addEventListener('click', reiniciar);

        global.validarSolicitudFactura = function(formulario) {
            if (solicitud.value === 'CORRECCION_DETALLE') {
                try {
                    if (indiceEdicion !== null || tipo.value || descripcion.value.trim() || cantidad.value !== '1') {
                        throw new Error('Pulsa Agregar o Guardar cambio antes de enviar la solicitud. Puedes cancelar la edición si deseas descartarla.');
                    }
                    editor.validar();
                } catch (e) { aviso(e.message); return false; }
            }
            return global.fletexConfirmForm(formulario, '¿Enviar esta propuesta a revisión? La factura actual seguirá vigente hasta que sea aprobada.');
        };
        renderizar();
    }

    global.FletexCorreccionFactura = {Editor: Editor, iniciar: iniciar};
})(window);
