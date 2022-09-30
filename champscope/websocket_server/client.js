const payload = () => {
    let rnd = Math.random();
    let p = { id: ioClient.id, pos: [rnd, rnd, rnd] };
    return p;
};

const io = require("socket.io-client");
ioClient = io.connect("http://18.27.79.192:8080/");

ioClient.on("welcome", (socket) => {
    // sending to the client
    console.log(socket);

    for (let i = 0; i < 6000; i++) {
        let pos = payload();
        ioClient.emit("position", pos);
    }
});
