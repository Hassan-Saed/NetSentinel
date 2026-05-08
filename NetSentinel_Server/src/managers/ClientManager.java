package managers;

import server.ClientHandler;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ConcurrentHashMap;

public class ClientManager {

    // Online Clients
    private static final
    ConcurrentHashMap<String,
            ClientHandler> clients
            = new ConcurrentHashMap<>();

    // Blocked Clients
    private static final
    ConcurrentHashMap<String,
            String> blockedClients
            = new ConcurrentHashMap<>();

    // Add Client
    public static boolean addClient(
            String username,
            ClientHandler clientHandler) {

        if(clients.containsKey(username)) {

            return false;
        }

        clients.put(username,
                clientHandler);

        return true;
    }

    // Remove Client
    public static void removeClient(
            String username) {

        clients.remove(username);
    }

    // Get Client
    public static ClientHandler getClient(
            String username) {

        return clients.get(username);
    }

    // Check Online
    public static boolean isOnline(
            String username) {

        return clients.containsKey(username);
    }

    // Block Client
    public static void blockClient(
            String username) {

        blockedClients.put(
                username,
                "BLOCKED");
    }

    // Unblock Client
    public static void unblockClient(
            String username) {

        blockedClients.remove(username);
    }

    // Check Blocked
    public static boolean isBlocked(
            String username) {

        return blockedClients
                .containsKey(username);
    }

    // Get All Clients
    public static ConcurrentHashMap<String,
            ClientHandler> getClients() {

        return clients;
    }

    public static List<String> getOnlineUsernames() {

        return new ArrayList<>(
                clients.keySet());
    }
}
