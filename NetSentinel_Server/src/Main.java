import server.Server;
import server.ServerConsole;
import database.DatabaseManager;
public class Main {

    public static void main(String[] args) {
    	DatabaseManager.connect();
        Server server =
                new Server(20197);

        // Server Thread
        Thread serverThread =
                new Thread(() -> {

                    server.startServer();

                });

        // Console Thread
        ServerConsole console =
                new ServerConsole(server);

        Thread consoleThread =
                new Thread(console);

        // Start Threads
        serverThread.start();

        consoleThread.start();

        System.out.println(
                "NetSentinel Started Successfully.");
    }
}