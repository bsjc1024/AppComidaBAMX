import React, { useEffect, useState } from 'react';
import Button from '@mui/material/Button';
import socket from '../services/taxi_socket';
import { TextField, Box, Typography } from '@mui/material';

function Customer(props) {
  const [pickupAddress, setPickupAddress] = useState("Tecnologico de Monterrey, campus Puebla, Mexico");
  const [dropOffAddress, setDropOffAddress] = useState("Triangulo Las Animas, Puebla, Mexico");
  const [apiResponseMsg, setApiResponseMsg] = useState("Haz clic en 'Submit' para solicitar un viaje."); // Mensaje de la API HTTP
  const [socketMsg, setSocketMsg] = useState("..."); // Mensaje del WebSocket

  useEffect(() => {
    // Si no hay nombre de usuario, no hacer nada.
    if (!props.username) return;

    const channel = socket.channel("customer:" + props.username, { token: "123" });

    // --- Registros de depuración ---
    console.log(`Customer (${props.username}): Preparando listener del canal.`);

    channel.on("booking_request", dataFromPush => {
      console.log(`Customer (${props.username}) recibió 'booking_request':`, dataFromPush);
      setSocketMsg(dataFromPush.msg);
    });

    channel.join()
      .receive("ok", resp => { console.log(`Customer (${props.username}): Se unió al canal exitosamente`, resp) })
      .receive("error", resp => { console.error(`Customer (${props.username}): No se pudo unir al canal`, resp) });

    // --- Función de limpieza ---
    return () => {
      console.log(`Customer (${props.username}): Saliendo del canal.`);
      channel.leave();
    };

  }, [props.username]); // El array de dependencias es ahora más específico.

  const submit = () => {
    setApiResponseMsg("Buscando conductores..."); // Feedback inmediato
    setSocketMsg("..."); // Reiniciar mensaje del socket
    fetch(`http://localhost:4000/api/bookings`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ pickup_address: pickupAddress, dropoff_address: dropOffAddress, username: props.username })
    })
    .then(resp => {
      if (!resp.ok) {
        throw new Error('La respuesta de la red no fue exitosa');
      }
      return resp.json();
    })
    .then(dataFromPOST => {
      // El backend no envía un mensaje de éxito en el JSON, así que este estado
      // se quedará como "Buscando conductores...". Las actualizaciones importantes
      // vendrán por el socket.
      // setApiResponseMsg(dataFromPOST.msg);
    })
    .catch(error => {
      console.error('Hubo un problema con la operación fetch:', error);
      setApiResponseMsg("Falló el envío de la solicitud. Revisa la consola.");
    });
  };

  return (
    <div style={{ textAlign: "center", border: "1px solid #ccc", margin: "10px", padding: "10px", borderRadius: "8px" }}>
      <Typography variant="h6">Customer: {props.username}</Typography>
      <Box sx={{ p: 2 }}>
        <TextField
          id="pickup-address"
          label="Dirección de Recogida"
          fullWidth
          onChange={ev => setPickupAddress(ev.target.value)}
          value={pickupAddress}
          sx={{ mb: 2 }}
        />
        <TextField
          id="dropoff-address"
          label="Dirección de Destino"
          fullWidth
          onChange={ev => setDropOffAddress(ev.target.value)}
          value={dropOffAddress}
          sx={{ mb: 2 }}
        />
        <Button onClick={submit} variant="contained" color="primary">Solicitar Viaje</Button>
      </Box>
      <Box sx={{ p: 2, backgroundColor: "#e0f7fa", minHeight: "50px", borderRadius: "4px", mb: 1 }}>
        <Typography variant="body1">Estado API: {apiResponseMsg}</Typography>
      </Box>
      <Box sx={{ p: 2, backgroundColor: "#e3f2fd", minHeight: "50px", borderRadius: "4px" }}>
        <Typography variant="body1">Actualizaciones del Conductor: {socketMsg}</Typography>
      </Box>
    </div>
  );
}

export default Customer;
