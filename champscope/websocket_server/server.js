// ! Nodemon is a HMR tool for dev:
//  ! run: $ nodemon server.js

// #!/usr/bin/env nodejs
var http = require("http");
var io = require("socket.io")(http);

const server = io.listen(8080);
//  object that holds all positions
let positions = {};

server.on("connection", function (socket) {
    console.log(socket.id, "connected...");
    socket.emit("welcome", "connected to socket server..." + Date.now());

    socket.on("position", function (pos) {
        positions[socket.id] = pos;
        socket.emit("users", positions);
    });

    socket.on("roboscopeSocket", function (grid) {
        console.log(grid);
    });

    socket.on("disconnect", () => {
        delete positions[socket.id];
        console.log(socket.id, "[!] disconnected");
    });
});
