import React, { useEffect, useState } from 'react';
import Button from '@mui/material/Button';
import socket from '../services/taxi_socket';
import { Card, CardContent, Typography } from '@mui/material';

function Driver(props) {
  const [message, setMessage] = useState("Esperando solicitudes de viaje...");
  const [bookingId, setBookingId] = useState(null);
  const [isOfferVisible, setIsOfferVisible] = useState(false);

  useEffect(() => {
    if (!props.username) return;

    const channel = socket.channel("driver:" + props.username, { token: "123" });

    const resetState = (newMessage) => {
      setIsOfferVisible(false);
      setMessage(newMessage);
      setBookingId(null);
    }

    // Llega una nueva oferta de viaje
    channel.on("booking_request", data => {
      console.log(`Driver (${props.username}) received 'booking_request':`, data);
      setMessage(data.msg);
      setBookingId(data.bookingId);
      setIsOfferVisible(true);
    });

    // Otro conductor aceptó el viaje
    channel.on("booking_taken", data => {
      console.log(`Driver (${props.username}) recibió 'booking_taken':`, data);
      resetState(data.msg || "El viaje ya fue asignado.");
    });

    // Se acabó el tiempo para el grupo
    channel.on("booking_cancelled_timeout", data => {
      console.log(`Driver (${props.username}) recibió 'booking_cancelled_timeout':`, data);
      resetState(data.msg || "La solicitud ha expirado.");
    });

    channel.join()
      .receive("ok", () => { console.log(`Driver (${props.username}): Canal unido.`) })
      .receive("error", () => { console.error(`Driver (${props.username}): No se pudo unir al canal.`) });

    return () => {
      channel.leave();
      console.log(`Driver (${props.username}): Canal cerrado.`);
    };
  }, [props.username]);

  const reply = (decision) => {
    if (!bookingId) return;
    
    // Al responder, la tarjeta se oculta inmediatamente para este conductor.
    setIsOfferVisible(false); 

    fetch(`http://localhost:4000/api/bookings/${bookingId}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ action: decision, username: props.username })
    })
    .then(resp => {
      if(resp.ok) {
        setMessage(decision === 'accept' ? "¡Viaje aceptado!" : "Rechazaste el viaje.");
      } else {
        setMessage("Error al procesar la respuesta.");
      }
    });
  };

  return (
    <div style={{ textAlign: "center", border: "1px solid #ccc", margin: "10px", padding: "10px", borderRadius: "8px" }}>
      <Typography variant="h6">Driver: {props.username}</Typography>
      <div style={{ backgroundColor: "#f0f8ff", minHeight: "120px", display: "flex", alignItems: "center", justifyContent: "center", padding: "10px", borderRadius: "4px" }}>
        {isOfferVisible ? (
          <Card variant="outlined" style={{ margin: "auto", width: "100%", maxWidth: "600px" }}>
            <CardContent>
              <Typography>{message}</Typography>
            </CardContent>
            <div style={{ padding: "8px" }}>
              <Button onClick={() => reply("accept")} variant="contained" color="primary" style={{ marginRight: "8px" }}>Accept</Button>
              <Button onClick={() => reply("reject")} variant="outlined" color="secondary">Reject</Button>
            </div>
          </Card>
        ) : (
          <Typography color="textSecondary">{message}</Typography>
        )}
      </div>
    </div>
  );
}

export default Driver;
