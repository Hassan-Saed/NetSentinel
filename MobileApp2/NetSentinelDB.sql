create database netsentinel;
USE netsentinel;
CREATE TABLE users (

    id INT PRIMARY KEY AUTO_INCREMENT,

    username VARCHAR(100) UNIQUE,

    device_name VARCHAR(100),

    ip_address VARCHAR(100),

    status VARCHAR(50),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE messages (

    id INT PRIMARY KEY AUTO_INCREMENT,

    sender VARCHAR(100),

    content TEXT,

    message_type VARCHAR(50),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE blocked_clients (

    id INT PRIMARY KEY AUTO_INCREMENT,

    username VARCHAR(100),

    blocked_reason TEXT,

    blocked_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE admin_accounts (

    id INT PRIMARY KEY AUTO_INCREMENT,

    username VARCHAR(100),

    password VARCHAR(255)
);	
CREATE TABLE logs (

    id INT PRIMARY KEY AUTO_INCREMENT,

    log_type VARCHAR(100),

    log_message TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
SELECT * FROM users;
