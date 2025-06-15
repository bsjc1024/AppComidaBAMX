import { Socket } from 'phoenix-socket';

// La URL del WebSocket de tu backend
const SOCKET_URL = 'ws://localhost:4000/socket';

console.log("Creando instancia de Socket...");

const socket = new Socket(SOCKET_URL, {
  params: { userToken: '123' },
  logger: (kind, msg, data) => {
    // Logger detallado para ver todo lo que hace el socket
    console.log(`SOCKET ${kind}: ${msg}`, data);
  }
});

// Listeners para el estado de la conexión principal
socket.onOpen(() => console.log("SOCKET CONECTADO: La conexión está abierta."));
socket.onError(err => console.error("SOCKET ERROR:", err));
socket.onClose(() => console.log("SOCKET DESCONECTADO."));

// Conectamos al socket
socket.connect();

// Exportamos la única instancia del socket para que la use toda la app
export default socket;
