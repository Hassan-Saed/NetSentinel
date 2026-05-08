package server;

import managers.ClientManager;
import models.Message;
import utils.JsonUtil;

import java.util.Scanner;

public class ServerConsole
        implements Runnable {

    private Server server;

    public ServerConsole(Server server) {

        this.server = server;
    }

    @Override
    public void run() {

        Scanner scanner =
                new Scanner(System.in);

        while (true) {

            System.out.print(
                    "NetSentinel > ");

            String command =
                    scanner.nextLine();

            handleCommand(command);
        }
    }

    public void handleCommand(
            String command) {

        // STOP SERVER
        if(command.equalsIgnoreCase(
                "stop")) {

            System.out.println(
                    "Stopping server...");

            server.shutdownServer();

            System.exit(0);
        }

        // ONLINE USERS
        else if(command.equalsIgnoreCase(
                "online-users")) {

            System.out.println(
                    "===== ONLINE USERS =====");

            ClientManager.getClients()
                    .forEach((username,
                              clientHandler) -> {

                        System.out.println(
                                username);
                    });
        }

        // HELP
        else if(command.equalsIgnoreCase(
                "help")) {

            System.out.println(
                    """
                    ===== COMMANDS =====
                    online-users
                    kick <username>
                    block <username>
                    broadcast <message>
                    stop
                    help
                    """);
        }

        // KICK USER
        else if(command.startsWith(
                "kick ")) {

            String username =
                    command.substring(5);

            ClientHandler client =
                    ClientManager.getClient(
                            username);

            if(client != null) {

                client.sendMessage(
                        "You were kicked "
                                + "from server.");

                client.closeEverything();

                System.out.println(
                        username
                                + " kicked.");
            }
        }

        // BLOCK USER
        else if(command.startsWith(
                "block ")) {

            String username =
                    command.substring(6);

            ClientManager.blockClient(
                    username);

            System.out.println(
                    username
                            + " blocked.");
        }

        // BROADCAST
        else if(command.startsWith(
                "broadcast ")) {

            String msg =
                    command.substring(10);

            Message message =
                    new Message(
                            "SYSTEM",
                            "SERVER",
                            msg);

            String json =
                    JsonUtil.toJson(
                            message);

            ClientManager.getClients()
                    .forEach((username,
                              clientHandler) -> {

                        clientHandler
                                .sendMessage(
                                        json);
                    });

            System.out.println(
                    "Broadcast sent.");
        }

        else {

            System.out.println(
                    "Unknown command.");
        }
    }
}