package models;

public class Message {

    private String type;

    private String sender;

    private String content;

    public Message(String type,
                   String sender,
                   String content) {

        this.type = type;
        this.sender = sender;
        this.content = content;
    }

    public String getType() {
        return type;
    }

    public String getSender() {
        return sender;
    }

    public String getContent() {
        return content;
    }
}