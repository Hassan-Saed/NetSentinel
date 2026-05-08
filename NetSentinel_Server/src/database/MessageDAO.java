package database;

import models.Message;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;

public class MessageDAO {

    public static void saveMessage(
            Message message) {

        String sql =
                "INSERT INTO messages "
                        + "(sender, content, message_type) "
                        + "VALUES (?, ?, ?)";

        try {

            Connection connection =
                    DatabaseManager
                            .getConnection();

            PreparedStatement statement =
                    connection.prepareStatement(sql);

            statement.setString(
                    1,
                    message.getSender());

            statement.setString(
                    2,
                    message.getContent());

            statement.setString(
                    3,
                    message.getType());

            statement.executeUpdate();

            System.out.println(
                    "Message Saved To Database.");

        } catch (SQLException e) {

            System.out.println(
                    "Failed To Save Message.");

            e.printStackTrace();
        }
    }
}