package server;

import java.io.IOException;
import java.net.ServerSocket;
import java.net.Socket;

public class Server {

    private ServerSocket serverSocket;

    public Server(int port) {

        try {

            serverSocket = new ServerSocket(port);

            System.out.println(
                    "NetSentinel Server Started on Port: "
                            + port);

        } catch (IOException e) {

            e.printStackTrace();
        }
    }

    public void startServer() {

    	while (serverSocket != null
    	        && !serverSocket.isClosed()) {

            try {

                Socket socket = serverSocket.accept();

                System.out.println(
                        "New client connected: "
                                + socket.getInetAddress());

                ClientHandler clientHandler =
                        new ClientHandler(socket);

                Thread thread =
                        new Thread(clientHandler);

                thread.start();

            } catch (IOException e) {

                e.printStackTrace();

                closeServerSocket();
            }
        }
    }
    public void shutdownServer() {

        try {

            // Notify all clients
            for (ClientHandler clientHandler
                    : ClientHandler.clientHandlers.values()) {

                clientHandler.sendMessage(
                        "SERVER: Server is shutting down.");
            }

            // Close all clients
            for (ClientHandler clientHandler
                    : ClientHandler.clientHandlers.values()) {

                clientHandler.closeEverything();
            }

            // Close server socket
            if (serverSocket != null) {

                serverSocket.close();
            }

            System.out.println(
                    "Server shutdown complete.");

        } catch (IOException e) {

            e.printStackTrace();
        }
    }

    public void closeServerSocket() {

        try {

            if (serverSocket != null) {

                serverSocket.close();
            }

        } catch (IOException e) {

            e.printStackTrace();
        }
    }
    
}