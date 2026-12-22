package com.mycompany.fletex1.util;

import java.io.File;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Locale;
import java.util.stream.Stream;
import net.sf.jasperreports.engine.JRException;
import net.sf.jasperreports.engine.JasperCompileManager;
import net.sf.jasperreports.engine.JasperReport;
import net.sf.jasperreports.engine.util.JRLoader;
import net.sf.jasperreports.engine.util.JRSaver;

/**
 * Centraliza la carga y compilación de los reportes Jasper de FLETEX.
 */
public final class ReporteJasperUtil {

    private ReporteJasperUtil() {
    }

    /**
     * Usa el archivo .jasper cuando está actualizado y recompila el .jrxml cuando hace falta.
     */
    public static JasperReport cargarOCompilar(String jrxmlPath) throws JRException {
        File jrxml = new File(jrxmlPath);
        if (!jrxml.isFile()) {
            throw new JRException("No se encontró el diseño Jasper: " + jrxmlPath);
        }

        String nombre = jrxml.getName();
        String base = nombre.toLowerCase(Locale.ROOT).endsWith(".jrxml")
                ? nombre.substring(0, nombre.length() - 6)
                : nombre;
        File jasper = new File(jrxml.getParentFile(), base + ".jasper");

        if (jasper.isFile() && jasper.lastModified() >= jrxml.lastModified()) {
            return (JasperReport) JRLoader.loadObject(jasper);
        }

        JasperReport reporte = JasperCompileManager.compileReport(jrxml.getAbsolutePath());
        try {
            JRSaver.saveObject(reporte, jasper);
        } catch (JRException ex) {
            // El reporte sigue siendo utilizable aunque el entorno desplegado no permita escribir archivos.
        }
        return reporte;
    }

    /**
     * Compila todos los diseños .jrxml de una carpeta y guarda sus archivos .jasper junto a ellos.
     */
    public static int compilarDirectorio(String directorio) throws Exception {
        Path dir = Paths.get(directorio).toAbsolutePath().normalize();
        if (!Files.isDirectory(dir)) {
            throw new IllegalArgumentException("No existe la carpeta de reportes: " + dir);
        }

        int compilados = 0;
        try (Stream<Path> archivos = Files.list(dir)) {
            for (Path jrxml : (Iterable<Path>) archivos
                    .filter(p -> p.getFileName().toString().toLowerCase(Locale.ROOT).endsWith(".jrxml"))
                    .sorted()::iterator) {
                JasperReport reporte = JasperCompileManager.compileReport(jrxml.toString());
                Path destino = dir.resolve(jrxml.getFileName().toString().replaceFirst("(?i)\\.jrxml$", ".jasper"));
                JRSaver.saveObject(reporte, destino.toFile());
                compilados++;
                System.out.println("Jasper compilado: " + destino.getFileName());
            }
        }
        return compilados;
    }

    /**
     * Permite regenerar los .jasper desde NetBeans o mediante Maven.
     */
    public static void main(String[] args) throws Exception {
        String carpeta = args.length > 0 ? args[0] : "src/main/webapp/reportes";
        int total = compilarDirectorio(carpeta);
        System.out.println("Reportes Jasper compilados: " + total);
    }
}
