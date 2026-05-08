package database;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class DatabaseManager {

    private static final String URL =
            "jdbc:mysql://localhost:3306/netsentinel";

    private static final String USER =
            "root";

    private static final String PASSWORD =
            "Dark_Joker1225";

    private static Connection connection;

    public static void connect() {

        try {

            connection =
                    DriverManager.getConnection(
                            URL,
                            USER,
                            PASSWORD);

            System.out.println(
                    "MySQL Connected Successfully.");

        } catch (SQLException e) {

            System.out.println(
                    "Database Connection Failed.");

            e.printStackTrace();
        }
    }

    public static Connection getConnection() {

        return connection;
    }
}