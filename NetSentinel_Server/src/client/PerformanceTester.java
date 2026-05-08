package client;

import models.Message;
import utils.JsonUtil;

import java.io.BufferedReader;
import java.io.BufferedWriter;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.net.Socket;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.atomic.AtomicInteger;

public class PerformanceTester {

    public static void main(String[] args)
            throws InterruptedException {

        String host =
                args.length > 0 ? args[0] : "localhost";

        int port =
                args.length > 1 ? Integer.parseInt(args[1]) : 20197;

        int clientsCount =
                args.length > 2 ? Integer.parseInt(args[2]) : 10;

        int messagesPerClient =
                args.length > 3 ? Integer.parseInt(args[3]) : 20;

        int totalMessages =
                clientsCount * messagesPerClient;

        CountDownLatch ready =
                new CountDownLatch(clientsCount);

        CountDownLatch finished =
                new CountDownLatch(clientsCount);

        AtomicInteger sentMessages =
                new AtomicInteger();

        long start =
                System.nanoTime();

        for (int i = 1; i <= clientsCount; i++) {

            final int clientNumber = i;

            new Thread(
                    () -> runLoadClient(
                            host,
                            port,
                            clientNumber,
                            messagesPerClient,
                            ready,
                            finished,
                            sentMessages),
                    "PerfClient-" + clientNumber)
                    .start();
        }

        ready.await();

        finished.await();

        long elapsedNanos =
                System.nanoTime() - start;

        double elapsedSeconds =
                elapsedNanos / 1_000_000_000.0;

        double throughput =
                sentMessages.get() / elapsedSeconds;

        System.out.println(
                "===== NetSentinel Performance Test =====");

        System.out.println(
                "Clients: "
                        + clientsCount);

        System.out.println(
                "Messages per client: "
                        + messagesPerClient);

        System.out.println(
                "Total submitted messages: "
                        + sentMessages.get()
                        + "/"
                        + totalMessages);

        System.out.printf(
                "Elapsed time: %.3f seconds%n",
                elapsedSeconds);

        System.out.printf(
                "Throughput: %.2f messages/second%n",
                throughput);
    }

    private static void runLoadClient(
            String host,
            int port,
            int clientNumber,
            int messagesPerClient,
            CountDownLatch ready,
            CountDownLatch finished,
            AtomicInteger sentMessages) {

        String username =
                "perf_user_" + clientNumber;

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
                            () -> drainServerMessages(reader),
                            username + "-drain");

            listener.setDaemon(true);
            listener.start();

            ready.countDown();

            for (int i = 1; i <= messagesPerClient; i++) {

                send(
                        writer,
                        new Message(
                                "CHAT",
                                username,
                                "load-test-message-" + i));

                sentMessages.incrementAndGet();
            }

        } catch (Exception e) {

            System.out.println(
                    username
                            + " failed: "
                            + e.getMessage());

        } finally {

            ready.countDown();

            finished.countDown();
        }
    }

    private static void send(
            BufferedWriter writer,
            Message message)
            throws Exception {

        writer.write(
                JsonUtil.toJson(
                        message));

        writer.newLine();

        writer.flush();
    }

    private static void drainServerMessages(
            BufferedReader reader) {

        try {

            while (reader.readLine() != null) {

            }

        } catch (Exception ignored) {

        }
    }
}
