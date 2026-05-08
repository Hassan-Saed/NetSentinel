package utils;

import com.google.gson.Gson;

public class JsonUtil {

    private static final Gson gson =
            new Gson();

    // Object -> JSON
    public static String toJson(Object object) {

        return gson.toJson(object);
    }

    // JSON -> Object
    public static <T> T fromJson(
            String json,
            Class<T> clazz) {

        return gson.fromJson(json, clazz);
    }
}