package client;

import models.Message;
import utils.JsonUtil;

import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.net.Socket;
import java.util.concurrent.CountDownLatch;

public class SimulatedClients {

    public static void main(String[] args)
            throws InterruptedException {

        String host =
                args.length > 0 ? args[0] : "localhost";

        int port =
                args.length > 1 ? Integer.parseInt(args[1]) : 20197;

        int clientsCount =
                args.length > 2 ? Integer.parseInt(args[2]) : 5;

        int messagesPerClient =
                args.length > 3 ? Integer.parseInt(args[3]) : 3;

        CountDownLatch done =
                new CountDownLatch(clientsCount);

        for (int i = 1; i <= clientsCount; i++) {

            final int clientNumber = i;

            Thread thread =
                    new Thread(
                            () -> runClient(
                                    host,
                                    port,
                                    clientNumber,
                                    messagesPerClient,
                                    done),
                            "SimClient-" + clientNumber);

            thread.start();
        }

        done.await();

        System.out.println(
                "Simulated clients finished.");
    }

    private static void runClient(
            String host,
            int port,
            int clientNumber,
            int messagesPerClient,
            CountDownLatch done) {

        String username =
                "sim_user_" + clientNumber;

        try (Socket socket =
                     new Socket(host, port);
             BufferedReader reader =
                     new BufferedReader(
                             new InputStreamReader(
                                     socket.getInputStream()));
             BufferedWriter writer =
                     new BufferedWriter(
                             new OutputStreamWriter(
                                     socket.getOutputStream()))) {

            send(
                    writer,
                    new Message(
                            "AUTH",
                            username,
                            "LOGIN"));

            Thread listener =
                    new Thread(
                            () -> listen(reader, username),
                            username + "-listener");

            listener.setDaemon(true);
            listener.start();

            for (int i = 1; i <= messagesPerClient; i++) {

                send(
                        writer,
                        new Message(
                                "CHAT",
                                username,
                                "Automated message "
                                        + i
                                        + " from "
                                        + username));

                Thread.sleep(600);
            }

            send(
                    writer,
                    new Message(
                            "SYSTEM",
                            username,
                            username + " simulation complete."));

        } catch (Exception e) {

            System.out.println(
                    username
                            + " failed: "
                            + e.getMessage());

        } finally {

            done.countDown();
        }
    }

    private static void send(
            BufferedWriter writer,
            Message message)
            throws IOException {

        writer.write(
                JsonUtil.toJson(
                        message));

        writer.newLine();

        writer.flush();
    }

    private static void listen(
            BufferedReader reader,
            String username) {

        try {

            String line;

            while ((line = reader.readLine()) != null) {

                System.out.println(
                        username
                                + " received: "
                                + line);
            }

        } catch (IOException ignored) {

        }
    }
}
