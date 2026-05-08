package client;

import java.io.*;
import java.net.Socket;
import java.util.Scanner;
import models.Message;
import utils.JsonUtil;
public class Client {

    private Socket socket;

    private BufferedReader bufferedReader;

    private BufferedWriter bufferedWriter;

    private String username;

    public Client(Socket socket, String username) {

        try {

            this.socket = socket;

            this.bufferedWriter =
                    new BufferedWriter(
                            new OutputStreamWriter(
                                    socket.getOutputStream()));

            this.bufferedReader =
                    new BufferedReader(
                            new InputStreamReader(
                                    socket.getInputStream()));

            this.username = username;

        } catch (IOException e) {

            closeEverything();
        }
    }

    public void sendMessage() {

        try {

        	Message authMessage =
        	        new Message(
        	                "AUTH",
        	                username,
        	                "LOGIN");

        	String authJson =
        	        JsonUtil.toJson(authMessage);

        	bufferedWriter.write(authJson);

            bufferedWriter.newLine();

            bufferedWriter.flush();

            Scanner scanner =
                    new Scanner(System.in);

            while (socket.isConnected()) {

                String messageToSend =
                        scanner.nextLine();

                // Exit Command
                if (messageToSend.equalsIgnoreCase("/exit")) {

                    System.out.println(
                            "Disconnected from server.");

                    closeEverything();

                    break;
                }

                Message message =
                        new Message(
                                "CHAT",
                                username,
                                messageToSend);

                String json =
                        JsonUtil.toJson(message);

                bufferedWriter.write(json);
                bufferedWriter.newLine();

                bufferedWriter.flush();
            }

        } catch (IOException e) {

            closeEverything();
        }
    }

    public void listenForMessage() {

        new Thread(() -> {

            String jsonMessage;

            while (socket.isConnected()) {

                try {

                    jsonMessage =
                            bufferedReader.readLine();

                    // Parse JSON
                    Message message =
                            JsonUtil.fromJson(
                                    jsonMessage,
                                    Message.class);

                    // Display Clean Message
                    System.out.println(
                            message.getSender()
                                    + ": "
                                    + message.getContent());

                } catch (IOException e) {

                    closeEverything();
                }
            }

        }).start();
    }

    public void closeEverything() {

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

    public static void main(String[] args)
            throws IOException {

        Scanner scanner =
                new Scanner(System.in);

        System.out.println("Enter your username:");

        String username =
                scanner.nextLine();

        Socket socket =
                new Socket("localhost", 20197);

        Client client =
                new Client(socket, username);

        client.listenForMessage();

        client.sendMessage();
    }
}