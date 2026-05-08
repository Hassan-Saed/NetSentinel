package server;
import database.MessageDAO;
import java.io.*;
import java.net.Socket;
import java.util.concurrent.ConcurrentHashMap;
import models.Message;
import utils.JsonUtil;
import managers.ClientManager;
public class ClientHandler implements Runnable {

	public static ConcurrentHashMap<String,
    ClientHandler> clientHandlers
    = new ConcurrentHashMap<>();
	private String clientIP;
    private Socket socket;

    private BufferedReader bufferedReader;

    private BufferedWriter bufferedWriter;

    private String clientUsername;

    private boolean registered;

    public ClientHandler(Socket socket) {

        try {
        	
            this.socket = socket;

            bufferedReader =
                    new BufferedReader(
                            new InputStreamReader(
                                    socket.getInputStream()));
            
            bufferedWriter =
            		new BufferedWriter(
            				new OutputStreamWriter(
            						socket.getOutputStream()));
            clientIP =
        	        socket.getInetAddress()
        	                .getHostAddress();
        	System.out.println(

        		    "Client IP: "
        		            + clientIP);
            String authJson =
                    bufferedReader.readLine();

            Message authMessage =
                    JsonUtil.fromJson(
                            authJson,
                            Message.class);

            clientUsername =
                    authMessage.getSender();
            System.out.println(
                    "[CONNECTED] "
                            + clientUsername
                            + " | "
                            + clientIP);

            boolean added =
                    ClientManager.addClient(
                            clientUsername,
                            this);
            if(!added) {

            	Message errorMessage =
            	        new Message(
            	                "ERROR",
            	                "SERVER",
            	                "Username already exists.");

            	sendMessage(
            	        JsonUtil.toJson(
            	                errorMessage));

                closeEverything();

                return;
            }

            registered = true;
            
            Message systemMessage =
                    new Message(
                            "SYSTEM",
                            "SERVER",
                            clientUsername
                                    + " joined the chat!");

            broadcastMessage(
                    JsonUtil.toJson(
                            systemMessage));

            broadcastOnlineUsers();

        } catch (IOException e) {

            closeEverything();
        }
    }

    @Override
    public void run() {

        String messageFromClient;

        while (socket.isConnected()) {

            try {

                messageFromClient =
                        bufferedReader.readLine();

                // Null Check
                if(messageFromClient == null) {

                    closeEverything();

                    break;
                }

                // Debug
                System.out.println(
                        "RAW JSON: "
                                + messageFromClient);

                Message message =
                        JsonUtil.fromJson(
                                messageFromClient,
                                Message.class);

                // Validation
                if(message == null
                        || message.getType() == null) {

                    System.out.println(
                            "Invalid message received.");

                    continue;
                }

                handleMessage(message);

            } catch (Exception e) {

                System.out.println(
                        "JSON Parsing Error.");

                e.printStackTrace();

                closeEverything();

                break;
            }
        }
    }

    public void broadcastMessage(
            String messageToSend) {

        for(ClientHandler clientHandler
                : ClientManager
                .getClients()
                .values()) {

            try {

                // Skip Sender
                if(!clientHandler
                        .clientUsername
                        .equals(this.clientUsername)) {

                    clientHandler
                            .bufferedWriter
                            .write(messageToSend);

                    clientHandler
                            .bufferedWriter
                            .newLine();

                    clientHandler
                            .bufferedWriter
                            .flush();
                }

            } catch (IOException e) {

                clientHandler
                        .closeEverything();
            }
        }
    }

    public static void broadcastToAll(
            String messageToSend) {

        for(ClientHandler clientHandler
                : ClientManager
                .getClients()
                .values()) {

            clientHandler.sendMessage(
                    messageToSend);
        }
    }

    public static void broadcastOnlineUsers() {

        Message usersMessage =
                new Message(
                        "USERS",
                        "SERVER",
                        JsonUtil.toJson(
                                ClientManager
                                        .getOnlineUsernames()));

        broadcastToAll(
                JsonUtil.toJson(
                        usersMessage));
    }
    public void handleMessage(Message message) {

        switch (message.getType()) {

            case "CHAT":

                handleChatMessage(message);

                break;

            case "SYSTEM":

                handleSystemMessage(message);

                break;

            case "ALERT":

                handleAlertMessage(message);

                break;
            case "AUTH":
               handleAuthMessage(message);
                break;

            default:

                System.out.println(
                        "Unknown message type.");
        }
        
    }
    public void handleAuthMessage(
            Message message) {
    	System.out.println(

    		    "[AUTH] "
    		            + message.getSender()
    		            + " | IP: "
    		            + clientIP);
        Message response =
                new Message(
                        "SYSTEM",
                        "SERVER",
                        message.getSender()
                                + " joined the server.");

        broadcastMessage(
                JsonUtil.toJson(response));
    }
    public void handleAlertMessage(
            Message message) {

        System.out.println(
                "[ALERT] "
                        + message.getContent());

        broadcastMessage(
                JsonUtil.toJson(message));
    }
    public void handleSystemMessage(
            Message message) {

        System.out.println(
                "[SYSTEM] "
                        + message.getContent());

        broadcastMessage(
                JsonUtil.toJson(message));
    }
    public void handleChatMessage(
            Message message) {

        System.out.println(
                "[CHAT] "
                        + message.getSender()
                        + ": "
                        + message.getContent());
       //save to db
        MessageDAO.saveMessage(message);
        //broad cast
        broadcastMessage(
                JsonUtil.toJson(message));
    }

    public void removeClientHandler() {

        if(!registered
                || clientUsername == null) {

            return;
        }

        registered = false;

    	ClientManager.removeClient(
    			clientUsername);
    			Message systemMessage =
    	        new Message(
    	                "SYSTEM",
    	                "SERVER",
    	                clientUsername        
    	                + " left the chat!");

    	broadcastMessage(
    	        JsonUtil.toJson(
    	                systemMessage));

        broadcastOnlineUsers();
    }
    public void sendMessage(String message) {

        try {

            bufferedWriter.write(message);

            bufferedWriter.newLine();

            bufferedWriter.flush();

        } catch (IOException e) {

            closeEverything();
        }
    }

    public void closeEverything() {

        removeClientHandler();

        try {

            if (bufferedReader != null) {

                bufferedReader.close();
            }

            if (bufferedWriter != null) {

                bufferedWriter.close();
            }

            if (socket != null) {

                socket.close();
            }

        } catch (IOException e) {

            e.printStackTrace();
        }
    }
}
