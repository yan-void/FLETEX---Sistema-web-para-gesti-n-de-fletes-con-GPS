(function() {
    'use strict';
    document.querySelectorAll('.fx-carga-row').forEach(function(fila) {
        var estado=fila.querySelector('select[name="estado_articulo"]');
        var cantidad=fila.querySelector('input[name="cantidad_revision"]');
        var observacion=fila.querySelector('textarea[name="observacion"]');
        if(!estado||!cantidad||!observacion)return;
        function actualizar(cambioEstado) {
            var maximo=Number(fila.getAttribute('data-maximo'));
            var origen=fila.getAttribute('data-fase')==='ORIGEN';
            var valor=estado.value;
            if(cambioEstado) {
                if(valor==='NO_CARGADO'||valor==='NO_TRANSPORTADO')cantidad.value='0';
                else if(valor==='ENTREGADO_BIEN'||(valor==='CARGADO'&&Number(cantidad.value)===0))cantidad.value=String(maximo);
            }
            observacion.required=valor==='NO_CARGADO'||valor==='NO_TRANSPORTADO'||valor==='ENTREGADO_DANADO'||valor==='FALTANTE'||(origen&&valor==='CARGADO'&&Number(cantidad.value)<maximo);
            observacion.minLength=observacion.required?5:0;
        }
        estado.addEventListener('change',function(){actualizar(true);});
        cantidad.addEventListener('input',function(){actualizar(false);});
        actualizar(false);
    });
})();
