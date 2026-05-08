package server;

import java.io.File;
import java.io.IOException;

public class ServerLauncher {

    public static void main(String[] args) {

        try {

            String projectPath =
                    System.getProperty("user.dir");

            new ProcessBuilder(
                    "cmd",
                    "/c",
                    "start",
                    "cmd",
                    "/k",
                    "mvn exec:java -Dexec.mainClass=Main"
            )
                    .directory(new File(projectPath))
                    .start();

        } catch (IOException e) {

            e.printStackTrace();
        }
    }
}