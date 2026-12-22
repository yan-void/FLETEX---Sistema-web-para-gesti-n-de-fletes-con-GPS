package com.mycompany.fletex1.util;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;


public final class ConexionDB {

    private static final String URL = "jdbc:postgresql://localhost:5432/fp1";
    private static final String USUARIO = "postgres";

    // Compatibilidad con los dos entornos actuales del proyecto.
    private static final String PASSWORD_CASA = "123456";
    private static final String PASSWORD_ACADEMIA = "ctaticpy";
    private static final String PASSWORD_SERVER = "1";

    static {
        try {
            Class.forName("org.postgresql.Driver");
        } catch (ClassNotFoundException e) {
            throw new ExceptionInInitializerError("No se encontro el driver PostgreSQL: " + e.getMessage());
        }
    }

    private ConexionDB() {
    }

    public static Connection getConnection() throws SQLException {
        String passwordEntorno = System.getenv("FLETEX_DB_PASSWORD");

        if (passwordEntorno != null && !passwordEntorno.trim().isEmpty()) {
            try {
                return DriverManager.getConnection(URL, USUARIO, passwordEntorno.trim());
            } catch (SQLException ex) {
                
            }
        }

        SQLException ultimoError = null;
        String[] passwords = {PASSWORD_CASA, PASSWORD_ACADEMIA, PASSWORD_SERVER};

        for (String password : passwords) {
            try {
                return DriverManager.getConnection(URL, USUARIO, password);
            } catch (SQLException ex) {
                ultimoError = ex;
            }
        }

        throw new SQLException(
                "No fue posible conectar con PostgreSQL usando la configuracion de FLETEX.",
                ultimoError
        );
    }
}
