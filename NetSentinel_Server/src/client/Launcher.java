package client;

import java.io.IOException;

public class Launcher {

    public static void main(String[] args) {

        int clients = 3;

        for(int i = 0; i < clients; i++) {

            try {

                new ProcessBuilder(
                        "cmd",
                        "/c",
                        "start",
                        "cmd",
                        "/k",
                        "java client.Client"
                ).start();

            } catch (IOException e) {

                e.printStackTrace();
            }
        }
    }
}