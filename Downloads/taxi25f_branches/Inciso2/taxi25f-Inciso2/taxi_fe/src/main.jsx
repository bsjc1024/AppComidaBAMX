import React from 'react'; // Cambiado de { StrictMode } a React
import { createRoot } from 'react-dom/client';
import './index.css';
import App from './App.jsx';

createRoot(document.getElementById('root')).render(
  // <React.StrictMode>  // <--- COMENTAMOS ESTA LÍNEA
    <App />
  // </React.StrictMode> // <--- Y ESTA TAMBIÉN
);
